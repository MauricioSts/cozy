class_name Fisica extends Node3D
## Um corpo rigido por tras de cada objeto. Nada entra em nada.
## FIXO: o no manda e o corpo acompanha (animacoes). MAO: o corpo persegue a mao. SOLTO: gravidade, empurrao e atrito.
enum {FIXO, MAO, SOLTO}
const G := 62.0 ## 1 unidade = 3 cm: gravidade maior que a real pareceria pedra, menor pareceria lua
const FOLGA := 0.07
var j: Jogo
var c := {} ## no -> {corpo, modo, som, livre, r, ant, atual}
var _estatico := StaticBody3D.new()
var _mudo := 0.6
func _init(jogo: Jogo) -> void: j = jogo
func _ready() -> void:
	process_priority = -10
	_estatico.physics_material_override = _mat(0.7, 0.05)
	add_child(_estatico)
static func _mat(atrito: float, pulo: float) -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.friction = atrito; m.bounce = pulo
	return m
func bloco(centro: Vector3, tam: Vector3) -> void: ## parte parada da cozinha
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	s.shape = b; s.position = centro
	_estatico.add_child(s)
## forma oca (tigela, caixa): malha exata, so para corpos que nao caem
static func oca(m: Mesh) -> Shape3D:
	var f := m.create_trimesh_shape()
	f.backface_collision = true
	return f
static var _cache := {}
static func _formas(n: Node3D) -> Array: ## [[forma, transformacao local]]
	if n.has_method("formas"): return n.call("formas") # comida feita aqui sabe do seu proprio corpo
	var r: Array = []
	var l: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: l.append(n)
	for m: MeshInstance3D in l:
		if m.mesh == null or m.has_meta("sem_corpo"): continue
		if not _cache.has(m.mesh): _cache[m.mesh] = m.mesh.create_convex_shape(true, true)
		var t := Transform3D.IDENTITY
		var p: Node3D = m
		while p != n: t = p.transform * t; p = p.get_parent()
		r.append([_cache[m.mesh], t])
	return r
## som = familia do toque (mole, plastico, madeira, metal). livre = pode tombar
func poe(n: Node3D, som := "mole", massa := 1.0, livre := false, formas: Array = []) -> void:
	if c.has(n): return
	var b := RigidBody3D.new()
	b.freeze = true; b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	b.mass = massa; b.gravity_scale = G / 9.8
	b.continuous_cd = true; b.can_sleep = true
	b.linear_damp = 1.2; b.angular_damp = 4.0
	b.physics_material_override = _mat(0.55, 0.12)
	b.contact_monitor = true; b.max_contacts_reported = 4
	for f: Array in (formas if not formas.is_empty() else _formas(n)):
		var s := CollisionShape3D.new()
		s.shape = f[0]; s.transform = f[1]
		b.add_child(s)
	b.transform = _reto(n) # antes de entrar na cena: senao ele passa um instante na origem, dentro da lancheira
	add_child(b)
	c[n] = {"corpo": b, "modo": FIXO, "som": som, "livre": livre, "ant": b.global_transform, "atual": b.global_transform, "vel": 0.0, "bateu": 0.0, "lim": Pecas.limites(n), "vai": null} # vai: onde vai pousar, enquanto volta pelo ar
	b.set_meta("no", n)
	b.body_entered.connect(_bateu.bind(b))
func tira(n: Node3D) -> void:
	if not c.has(n): return
	var b: RigidBody3D = c[n].corpo
	b.collision_layer = 0; b.collision_mask = 0 # ele so sai de verdade no fim do quadro: sem camada, ninguem esbarra no que sobrou
	b.queue_free()
	c.erase(n)
static func _reto(n: Node3D) -> Transform3D: return Transform3D(n.global_basis.orthonormalized(), n.global_position)
func tem(n: Node3D) -> bool: return c.has(n)
func modo(n: Node3D, m: int) -> void:
	if not c.has(n) or c[n].modo == m: return
	var d: Dictionary = c[n]
	var b: RigidBody3D = d.corpo
	d.modo = m; d.vai = null
	# na mao ou no balcao so gira em pe; preso ao no, acompanha qualquer inclinacao
	b.axis_lock_angular_x = m != FIXO and not d.livre; b.axis_lock_angular_z = m != FIXO and not d.livre
	if m == FIXO:
		b.freeze = true
		b.global_transform = _reto(n)
	else:
		b.global_transform = _reto(n)
		b.collision_layer = 1; b.collision_mask = 1 # escondido e parado ele nao esbarra em ninguem; solto assim, cairia pelo balcao
		b.freeze = false
		b.gravity_scale = 0.0 if m == MAO else G / 9.8
		b.linear_velocity = b.linear_velocity.limit_length(9.0) if m == SOLTO else Vector3.ZERO
		b.angular_velocity = Vector3.ZERO
		b.linear_damp = 0.0 if m == MAO else 1.2
		b.sleeping = false
	d.ant = b.global_transform; d.atual = d.ant
func larga(n: Node3D) -> void: modo(n, SOLTO)
func dorme(n: Node3D, v := true) -> void: ## encaixado na lancheira: a grade ja garante o espaco
	if not c.has(n): return
	var b: RigidBody3D = c[n].corpo
	if not v: # o corpo ficou onde a mao soltou a peca. Acorda onde ela esta agora: senao ele varre o caminho ate ela e da um tranco em quem estiver ali
		b.global_transform = _reto(n)
		b.linear_velocity = Vector3.ZERO; b.angular_velocity = Vector3.ZERO
		c[n].ant = b.global_transform; c[n].atual = b.global_transform
	c[n]["dorme"] = v; b.process_mode = Node.PROCESS_MODE_DISABLED if v else Node.PROCESS_MODE_INHERIT
func puxa(n: Node3D, alvo: Vector3, forca := 20.0) -> void: ## a mao puxa com mola, sem teleporte
	var b: RigidBody3D = c[n].corpo
	if not b.global_position.is_finite(): _conserta(n)
	if not alvo.is_finite(): return
	b.sleeping = false
	b.linear_velocity = ((alvo - b.global_position) * forca).limit_length(95.0)
## numa trombada exata, um corpo no mesmissimo lugar do outro, o motor as vezes responde um numero invalido, e a comida sumiria da mao: volta para o ultimo lugar que valia
func _conserta(n: Node3D) -> void:
	var d: Dictionary = c[n]
	var b: RigidBody3D = d.corpo
	var bom: Transform3D = d.atual if (d.atual as Transform3D).is_finite() else d.ant
	b.global_transform = bom
	b.linear_velocity = Vector3.ZERO; b.angular_velocity = Vector3.ZERO
	d.ant = bom; d.atual = bom
func _physics_process(dt: float) -> void:
	_mudo = maxf(0.0, _mudo - dt)
	for n: Variant in c.keys():
		if not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
			(c[n].corpo as Node).queue_free(); c.erase(n); continue
		var d: Dictionary = c[n]
		if d.get("dorme", false): continue
		var b: RigidBody3D = d.corpo
		d.ant = d.atual
		d.bateu = maxf(0.0, d.bateu - dt)
		match d.modo:
			FIXO:
				var v: bool = (n as Node3D).is_visible_in_tree()
				var q := _reto(n)
				if not q.is_equal_approx(b.global_transform): b.global_transform = q
				b.collision_layer = 1 if v else 0; b.collision_mask = 1 if v else 0
			MAO: b.global_basis = _reto(n).basis; _freia(b, dt)
			SOLTO:
				if b.global_position.y < -6.0: b.global_position = Vector3(-7.4, 1.0, 1.0); b.linear_velocity = Vector3.ZERO
				var lado := Vector2(b.linear_velocity.x, b.linear_velocity.z).limit_length(12.0) # um tranco da mao empurra, nao arremessa
				b.linear_velocity = Vector3(lado.x, b.linear_velocity.y, lado.y)
		if d.modo != FIXO and not (b.global_transform.is_finite() and b.linear_velocity.is_finite()): _conserta(n)
		d.vel = b.linear_velocity.length()
		d.atual = b.global_transform
## A mao e mais rapida do que os outros conseguem sair da frente. Por passo, a peca anda so ate encostar; dali em diante empurra devagar e
## escorrega ao longo de quem encontrou: nunca entra.
const EMPURRA := 2.5
func _freia(b: RigidBody3D, dt: float) -> void:
	var v := b.linear_velocity
	if not v.is_finite(): b.linear_velocity = Vector3.ZERO; return
	for i in 3:
		if v.length() <= EMPURRA: break
		var bate := b.move_and_collide(v * dt, true, 0.02, true, 4)
		if bate == null: break
		var mudou := false
		var anda := bate.get_travel()
		if not anda.is_finite(): anda = Vector3.ZERO
		for k in bate.get_collision_count():
			var fora := bate.get_normal(k)
			if not fora.is_finite(): continue # sem direcao nao ha para onde escorregar: os outros pontos do mesmo toque respondem por ele
			var entra := -v.dot(fora)
			var pode := maxf(EMPURRA, -anda.dot(fora) / dt)
			if entra > pode + 0.01: v += fora * (entra - pode); mudou = true
		if not mudou: break
	b.linear_velocity = v
func _process(_dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for n: Variant in c:
		if not is_instance_valid(n) or c[n].modo == FIXO: continue
		var d: Dictionary = c[n]
		var p: Vector3 = (d.ant as Transform3D).origin.lerp((d.atual as Transform3D).origin, f)
		if d.modo == SOLTO:
			var q := (d.ant as Transform3D).basis.get_rotation_quaternion().slerp((d.atual as Transform3D).basis.get_rotation_quaternion(), f)
			n.global_basis = Basis(q).scaled_local((n as Node3D).scale)
		n.global_position = p
func _bateu(_o: Node, b: RigidBody3D) -> void:
	var n: Variant = b.get_meta("no") # o objeto pode ter sumido neste mesmo quadro, como a banana na hora do corte
	if _mudo > 0.0 or not is_instance_valid(n) or not c.has(n): return
	var d: Dictionary = c[n]
	if d.modo == FIXO or d.bateu > 0.0 or d.vel < 1.6: return
	d.bateu = 0.12
	Som.toca_em("toque_" + d.som, j.lado(n.global_position), clampf(d.vel * 0.05, 0.12, 0.7))
# ---------------------------------------------------------------- consultas
func caixa(n: Node3D) -> AABB: return n.global_transform * ((c[n].lim as AABB) if c.has(n) else Pecas.limites(n))
## altura do que ha embaixo de n se ele estivesse em p. rodando = conta tambem quem ele varre ao girar
func topo(n: Node3D, p: Vector3, rodando := false) -> float:
	var a := caixa(n)
	var m := Vector2(a.size.x, a.size.z) * 0.5
	if rodando: m = Vector2.ONE * m.length()
	var of := a.get_center() - n.global_position
	var t := 0.0
	for o: Variant in c:
		if o == n or not is_instance_valid(o) or not (o as Node3D).is_visible_in_tree() or (o as Node).has_meta("ignora_topo") or n.is_ancestor_of(o): continue
		var b := caixa(o)
		var k := b.get_center()
		var dx := absf(k.x - p.x - of.x) - (m.x + b.size.x * 0.5)
		var dz := absf(k.z - p.z - of.z) - (m.y + b.size.z * 0.5)
		if dx < 0.25 and dz < 0.25: ## comeca a subir um pouco antes de chegar
			var perto := 1.0 - clampf(maxf(dx, dz) / 0.25, 0.0, 1.0)
			t = maxf(t, b.end.y * perto)
	return t
## n, que nao tem corpo proprio (a lancheira inteira), entraria em alguem ao ir para p? Devolve a altura de quem barra; 0 = livre
func barra(n: Node3D, p: Vector3) -> float:
	var vai := caixa(n)
	var aqui := vai
	vai.position += p - n.global_position
	aqui.position.y = vai.position.y
	var t := 0.0
	for o: Variant in c:
		if o == n or not is_instance_valid(o) or not (o as Node3D).is_visible_in_tree() or n.is_ancestor_of(o): continue
		var b := caixa(o)
		if vai.intersects(b) and not aqui.intersects(b): t = maxf(t, b.end.y)
	return t
## quem voa sozinho de volta espera a mao passar
func cede(n: Node3D, p: Vector3) -> bool:
	for o: Variant in c:
		if is_instance_valid(o) and o != n and c[o].modo == MAO:
			var a := caixa(n)
			a.position += p - n.global_position
			if a.grow(0.15).intersects(caixa(o)): return true
	return false
## n em p atravessaria algo? Com a forma de verdade, contando a altura
func toca(n: Node3D, p: Vector3, tol := 0.08) -> bool: return toca_em(n, Transform3D(n.global_basis.orthonormalized(), p), tol)
func toca_em(n: Node3D, t: Transform3D, tol := 0.08) -> bool:
	if not c.has(n): return false
	var b: RigidBody3D = c[n].corpo
	for s in b.get_children():
		if not s is CollisionShape3D or (s as CollisionShape3D).shape is ConcavePolygonShape3D: continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = (s as CollisionShape3D).shape; q.exclude = [b.get_rid()]
		q.transform = t * (s as CollisionShape3D).transform
		if not _dentro(get_world_3d().direct_space_state, q, tol).is_empty(): return true
	return false
func livre(n: Node3D, p: Vector3) -> bool: return _cabe(_vizinhos(n), p)
## o que pode atrapalhar n: [centro x, centro z, meia largura somada, meio fundo somado, se e tabua ou prato, folga da borda (2), quanto pesa encostar nele, se e so um lugar marcado]
func _vizinhos(n: Node3D, area := Rect2(-1e4, -1e4, 2e4, 2e4)) -> Array:
	var a := caixa(n)
	var m := Vector2(a.size.x, a.size.z) * 0.5
	var of := a.get_center() - n.global_position
	var r: Array = []
	for o: Variant in c:
		if o == n or not is_instance_valid(o) or not (o as Node3D).is_visible_in_tree() and c[o].vai == null: continue
		var b := caixa(o)
		var res: bool = c[o].vai != null # quem ainda esta no ar ja tem lugar marcado: conta la, e nao onde esta agora
		if res: b.position += (c[o].vai as Vector3) - (o as Node3D).global_position
		if not area.grow_individual(m.x, m.y, m.x, m.y).grow(0.5).intersects(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)): continue
		var k := b.get_center()
		r.append([k.x - of.x, k.z - of.z, m.x + b.size.x * 0.5, m.y + b.size.z * 0.5, (o as Node).has_meta("chao"), b.size.x * 0.5 - m.x + 0.2, b.size.z * 0.5 - m.y + 0.2, 12.0 if c[o].modo == FIXO else 1.0, res])
	return r
static func _na_borda(v: Array, p: Vector3) -> bool: ## tabua e prato: inteira em cima ou inteira fora, nunca atravessada na borda
	if not v[4]: return false
	var dx := absf(v[0] - p.x)
	var dz := absf(v[1] - p.z)
	return dx < v[2] and dz < v[3] and (dx > v[5] or dz > v[6])
func _cabe(l: Array, p: Vector3) -> bool:
	for v: Array in l:
		if v[4]:
			if _na_borda(v, p): return false
		elif absf(v[0] - p.x) < v[2] + FOLGA and absf(v[1] - p.z) < v[3] + FOLGA: return false
	return true
func _aperto(l: Array, p: Vector3, teto: float) -> float: ## quanto n em p ficaria por cima dos outros; para de contar ao passar do teto
	var t := 0.0
	for v: Array in l:
		var dx := absf(v[0] - p.x)
		var dz := absf(v[1] - p.z)
		if v[4]:
			if dx < v[2] and dz < v[3] and (dx > v[5] or dz > v[6]): t += 1.0
		elif dx < v[2] + FOLGA and dz < v[3] + FOLGA: t += 1.0 + (v[2] + FOLGA - dx) * (v[3] + FOLGA - dz) * 4.0 * v[7]
		if t >= teto: return t
	return t
## lugar vago mais perto de p dentro da area: primeiro em volta, depois a area toda. Mesa lotada: onde aperta menos
func vaga(n: Node3D, p: Vector3, area: Rect2) -> Vector3:
	var b := Vector3(clampf(p.x, area.position.x, area.end.x), 0, clampf(p.z, area.position.y, area.end.y))
	var l := _vizinhos(n, area)
	if not l.any(func(v: Array) -> bool: return _na_borda(v, b) or (v[8] and absf(v[0] - b.x) < v[2] and absf(v[1] - b.z) < v[3])): # com a forma de verdade cabe ali mesmo, entre os vizinhos?
		var ali := b + Vector3.UP * chao(b)
		if not toca(n, ali + Vector3.UP * 0.04, 0.03): return ali
	for i in 220:
		var r := 0.17 * sqrt(float(i)) * 1.6
		var q := b + Vector3(cos(i * 2.39996), 0, sin(i * 2.39996)) * r
		if area.has_point(Vector2(q.x, q.z)) and _cabe(l, q):
			q.y = chao(q)
			return q
	var melhor := b
	var menos := INF
	for z in int(area.size.y / 0.4) + 1:
		for x in int(area.size.x / 0.4) + 1:
			var q := Vector3(area.position.x + x * 0.4, 0, area.position.y + z * 0.4)
			var k := q.distance_to(b) * 0.05
			if k < menos: k += _aperto(l, q, menos - k)
			if k < menos: menos = k; melhor = q
	b = melhor
	b.y = chao(b)
	return b
func chao(p: Vector3) -> float: ## balcao ou tabua
	for o: Variant in c:
		if is_instance_valid(o) and (o as Node).has_meta("chao"):
			var b := caixa(o)
			if p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z: return b.end.y
	return 0.0
## para o robo de teste: pares que se atravessam mais que o tolerado
var onde := Vector3.ZERO ## ponto do ultimo cruzamento, para o relatorio do teste
var quem: Node3D
var outro := Vector3.ZERO
func cruzados(tol := 0.10, sem_corpo: Array = []) -> Array: ## sem_corpo = nos que so se mexem por animacao, para o robo vigiar tambem
	var r: Array = []
	var e := get_world_3d().direct_space_state
	for n: Node3D in sem_corpo:
		for f: Array in _formas(n):
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = f[0]; q.transform = (n.global_transform * (f[1] as Transform3D)).orthonormalized()
			var g := _dentro(e, q, tol)
			if not g.is_empty(): r.append("%s x %s %.2f" % [n.name, ",".join(g.map(func(x: Dictionary) -> String: return _nome(x.collider))), tol]); onde = n.global_position; quem = n; outro = (g[0].collider as Node3D).global_position
	for n: Variant in c:
		if not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree() or c[n].get("dorme", false): continue
		var d: Dictionary = c[n]
		for s in (d.corpo as Node).get_children():
			if not s is CollisionShape3D or (s as CollisionShape3D).shape is ConcavePolygonShape3D: continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = (s as CollisionShape3D).shape; q.transform = (s as CollisionShape3D).global_transform
			q.exclude = [(d.corpo as RigidBody3D).get_rid()]
			var p := e.collide_shape(q, 8)
			for i in range(0, p.size(), 2):
				if p[i].distance_to(p[i + 1]) > tol:
					var g := _dentro(e, q, tol).filter(func(x: Dictionary) -> bool: return _vivo(x.collider))
					if g.is_empty(): break
					var nomes := g.map(func(x: Dictionary) -> String: return _nome(x.collider))
					r.append("%s x %s %.2f" % [n.name, ",".join(nomes), p[i].distance_to(p[i + 1])]); onde = p[i]; quem = n; outro = (g[0].collider as Node3D).global_position if not g.is_empty() else Vector3.ZERO
					break
	return r
## o que a forma atravessa de verdade: nenhum empurrao de tol a solta. (Peca so apoiada confunde a medida do motor, que as vezes responde a espessura do balcao inteiro.)
func _dentro(e: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, tol: float) -> Array:
	var g := e.intersect_shape(q, 8)
	if g.is_empty(): return g
	var t0 := q.transform
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		q.transform = Transform3D(t0.basis, t0.origin + d * tol)
		var h := e.intersect_shape(q, 8).map(func(x: Dictionary) -> RID: return x.rid)
		g = g.filter(func(x: Dictionary) -> bool: return x.rid in h)
	q.transform = t0
	return g
func cabe(f: Shape3D, t: Transform3D) -> bool: ## esta forma, neste lugar, nao encosta em ninguem
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f; q.transform = t
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _vivo(b: Object) -> bool: ## o corpo de quem acabou de ser apagado ainda dura um passo da fisica: e so um eco, ninguem ve
	if not b.has_meta("no"): return true
	var n: Variant = b.get_meta("no")
	return is_instance_valid(n) and not (n as Node).is_queued_for_deletion()
func _nome(b: Object) -> String:
	if b == _estatico: return "BALCAO"
	for n: Variant in c:
		if is_instance_valid(n) and c[n].corpo == b: return n.name
	return "?"
