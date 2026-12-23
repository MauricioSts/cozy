class_name Etapas extends Node
## As 12 etapas da fase, em ordem. Cada gesto espera a mao do jogador.
signal quadro(dt: float)
const CEL := 0.6
var j: Jogo
var m: Mao
var pecas: Array[Dictionary] = []
var grade: Grade
var pediu_desfazer := false
var historico: Array = []
var bowl: MeshInstance3D
var tabua: MeshInstance3D
var faca: Node3D
var garrafa: Node3D
var trouxa: Node3D
var pote: Node3D
var _fantasma: MeshInstance3D
var _res := 0.0
func _init(jogo: Jogo) -> void:
	j = jogo; m = jogo.mao
	grade = Grade.new(j.fase)
func comeca(n: int) -> void:
	bowl = poe("composteira", Vector3(-12.9, 0, -2.6))
	tabua = poe("tabua", Vector3(-7.2, 0, 0.3))
	if n > 0 and n < 12: await arruma(n)
	elif n >= 12: n = 0; Salvo.zera_fase()
	var nomes := ["abrir", "preparar", "encaixar", "completar", "fechar", "personalizar", "bilhete", "entregar", "dia", "volta", "lavar", "guardar"]
	for i in range(n, 12):
		j.etapa = i
		print("ETAPA ", i + 1, " ", nomes[i], " t=", Time.get_ticks_msec() / 1000.0)
		await call(["abrir", "preparar", "encaixar", "completar", "fechar", "personalizar", "bilhete_etapa", "entregar", "dia", "lancheira_volta", "lavar", "guardar"][i])
		j.guia = {}
		Salvo.dados.etapa = i + 1
		Salvo.grava()
	print("FASE COMPLETA t=", Time.get_ticks_msec() / 1000.0)
	await fim()
# ---------------------------------------------------------------- ajudas
func poe(nome: String, p: Vector3, ry := 0.0, pai: Node3D = null) -> MeshInstance3D:
	var o := Pecas.criar(nome)
	(pai if pai else j).add_child(o)
	o.position = p; o.rotation.y = ry
	return o
func meio_de(n: Node3D) -> Vector3: return n.global_transform * Pecas.limites(n).get_center()
func espera(s: float) -> void: await j.get_tree().create_timer(s * (0.5 if Salvo.op("reduzir") else 1.0)).timeout
func anda(n: Node3D, p: Vector3, s := 0.35, r: Variant = null) -> Tween:
	var t := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(n, "global_position", p, s)
	if r != null: t.tween_property(n, "rotation", r, s)
	return t
func pula(n: Node3D, p: Vector3, alto := 1.6, s := 0.45) -> Tween:
	var a := n.global_position
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: n.global_position = a.lerp(p, x) + Vector3.UP * alto * 4.0 * x * (1.0 - x), 0.0, 1.0, s)
	return t
func guia(no: Node3D, de: Vector3, para: Variant = null, segura := 0.0) -> void:
	j.guia = {"no": no, "de": de, "segura": segura}
	if para != null: j.guia["para"] = para
	if de.distance_to(meio_de(no)) < 0.01: j.guia["segue"] = true
## espera a mao pegar um destes objetos
func pega(l: Array, folga := 0.15) -> Node3D:
	while true:
		await quadro
		if m.apertou and not j.hud.ocupado():
			var n := j.escolhe(l, folga)
			if n:
				if not j.guia.get("esfrega", false): j.guia = {}
				return n
			j.brinca()
	return null
var _mira := Vector3.ZERO ## para onde a mao quer levar, mesmo com o objeto preso num ima
## leva o objeto com a mao ate soltar; o objeto tem peso
func leva(n: Node3D, alto := 1.0, extra := Callable()) -> void:
	Som.toca("pega", 0.8)
	m.treme(0.15, 0.03)
	var y0 := n.global_position.y
	var c := meio_de(n)
	var dif := n.global_position - m.plano(c.y)
	dif.y = 0.0
	var t := 0.0
	var preso := false
	while m.segura:
		var dt: float = await quadro
		t = minf(1.0, t + dt * 7.0)
		var a := m.plano(maxf(y0, 0.0) + alto) + dif * (1.0 - 0.5 * t)
		a.y = lerpf(y0, maxf(y0, 0.0) + alto, t)
		_mira = a
		if not preso: n.global_position = n.global_position.lerp(a, 1.0 - exp(-dt * 17.0))
		preso = extra.is_valid() and extra.call(dt) == true
func volta(n: Node3D, p: Vector3, som := "nao_cabe") -> void:
	Som.toca(som, 0.7)
	anda(n, p, 0.28)
func perto(n: Node3D, p: Vector3, r: float) -> bool:
	var c := meio_de(n)
	return Vector2(c.x - p.x, c.z - p.z).length() < r
func leva_ate(l: Array, alvo: Vector3, raio: float, chegou: Callable, alto := 1.3) -> void:
	while not l.is_empty():
		guia(l[0], meio_de(l[0]), alvo)
		var n: Node3D = await pega(l)
		var p := n.global_position
		await leva(n, alto)
		var q := m.plano(alvo.y + 0.6) ## vale onde a mao aponta ou onde o objeto esta
		if perto(n, alvo, raio) or Vector2(q.x - alvo.x, q.z - alvo.z).length() < raio:
			l.erase(n)
			await chegou.call(n)
		else: volta(n, p, "pega")
func no_lixo(n: Node3D) -> void:
	var k := j.create_tween().set_parallel()
	k.tween_property(n, "scale", n.scale * 0.62, 0.25)
	var c := n.global_position - meio_de(n)
	pula(n, bowl.global_position + Vector3(randf_range(-0.5, 0.5), 0.35, randf_range(-0.4, 0.4)) + c * 0.62, 0.8, 0.28)
	await espera(0.27)
	Som.toca("lixo", 0.9)
	j.quica(bowl, 0.05)
func migalhas(p: Vector3, n := 7, cor := Color(0.93, 0.80, 0.55)) -> void:
	for i in n:
		var c := Pecas.caixa(Vector3.ONE * randf_range(0.03, 0.08), cor, 0.9)
		j.add_child(c)
		c.global_position = p + Vector3(randf_range(-0.2, 0.2), 0.3, randf_range(-0.2, 0.2))
		c.rotation = Vector3(randf(), randf(), randf()) * 3.0
		var d := p + Vector3(randf_range(-0.9, 0.9), 0.02, randf_range(-0.7, 0.8))
		pula(c, d, 0.5, randf_range(0.2, 0.4))
		var t := j.create_tween()
		t.tween_property(c, "scale", Vector3.ZERO, 0.5).set_delay(2.5)
		t.tween_callback(c.queue_free)
static func tubo(pts: PackedVector3Array, r: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var a := t.cross(Vector3.RIGHT if absf(t.x) < 0.8 else Vector3.UP).normalized()
		var b := t.cross(a)
		for k in 13:
			var f := TAU * k / 12.0
			st.set_uv(Vector2(k / 12.0, i * 0.4))
			st.set_normal(a * cos(f) + b * sin(f))
			st.add_vertex(pts[i] + (a * cos(f) + b * sin(f)) * r)
	for i in pts.size() - 1:
		for k in 12:
			var q := i * 13 + k
			for x: int in [q, q + 13, q + 1, q + 1, q + 13, q + 14]: st.add_index(x)
	return st.commit()
func liquido(cor: Color, corre := 1.0) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/liquido.gdshader")
	s.set_shader_parameter("cor", cor); s.set_shader_parameter("corre", corre)
	return s
# ---------------------------------------------------------------- 1. abrir
func abrir(continua := false) -> void:
	j.vai("abrir", 0.0 if not continua else 1.0)
	if not continua: j.hud.mostra("COMECA")
	await solta_travas()
	j.hud.mostra("TAMPA")
	await levanta_tampa()
	j.hud.mostra("")
	await espera(0.5)
func solta_travas() -> void:
	var aberta := [false, false]
	var t := [0.0, 0.0]
	while not (aberta[0] and aberta[1]):
		var k := 0 if not aberta[0] else 1
		var c := meio_de(j.travas[k])
		guia(j.travas[k], c, c + Vector3(0, 0, 2.6), 0.15)
		var n := await pega(j.travas.filter(func(x: Node3D) -> bool: return not aberta[j.travas.find(x)]), 0.25)
		k = j.travas.find(n)
		Som.liga()
		Som.toca("unha", 0.8)
		var z0 := m.plano(0.6).z
		var tique := 0.0
		var preso := 0.0
		while m.segura and not aberta[k]:
			var dt: float = await quadro
			preso += dt
			var alvo := clampf((m.plano(0.6).z - z0) / 1.7, 0.0, 1.0) + preso * 0.12
			var a: float = t[k]
			t[k] = lerpf(a, minf(alvo, 1.02), 1.0 - exp(-dt * 12.0))
			var x: float = t[k]
			n.rotation.x = 0.20 * x * (2.0 - x)
			n.scale.y = 1.0 - 0.035 * x
			tique += absf(x - a)
			if tique > 0.11: tique = 0.0; Som.toca("rangido", 0.4 + 0.6 * x, 0.9 + 0.35 * x)
			if x > 0.93:
				aberta[k] = true
				Som.toca("clec", 1.0)
				Som.silencio(0.3)
				m.treme(0.8, 0.06)
				n.scale.y = 1.0
				var w := j.create_tween()
				w.tween_property(n, "rotation:x", 2.05, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				w.tween_property(n, "rotation:x", 1.72, 0.09)
				w.tween_property(n, "rotation:x", 1.86, 0.12)
				j.balanca(0.022)
				get_tree().create_timer(0.32).timeout.connect(func() -> void: Som.toca("assenta", 0.9))
		if not aberta[k]:
			t[k] = 0.0
			j.create_tween().tween_property(n, "rotation:x", 0.0, 0.12).set_trans(Tween.TRANS_BACK)
			j.create_tween().tween_property(n, "scale:y", 1.0, 0.1)
	await espera(0.45)
func levanta_tampa() -> void:
	while true:
		var c := meio_de(j.tampa_m)
		guia(j.tampa_m, c + Vector3(0, 0, 1.6), c + Vector3(0, 0, -3.4))
		await pega([j.tampa_m, j.base], 0.1)
		Som.toca("pega", 0.8)
		var y0 := m.pos.y
		var h := j.get_viewport().get_visible_rect().size.y
		var a := 0.0
		var tq := 0.0
		while m.segura:
			var dt: float = await quadro
			var alvo := clampf((y0 - m.pos.y) / (h * 0.42), 0.0, 1.0)
			var b := lerpf(a, alvo, 1.0 - exp(-dt * 9.0))
			tq += absf(b - a); a = b
			j.tampa.rotation.x = -a * 1.92
			if tq > 0.05: tq = 0.0; Som.toca("dobradica", 0.9, 0.9 + a * 0.3)
			if a > 0.97: break
		if a > 0.42:
			var w := j.create_tween()
			w.tween_property(j.tampa, "rotation:x", -1.98, 0.30 * (1.0 - a) + 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			w.tween_property(j.tampa, "rotation:x", -1.90, 0.12)
			await espera(0.30 * (1.0 - a) + 0.1)
			Som.toca("assenta", 1.0); m.treme(0.3, 0.05)
			return
		j.create_tween().tween_property(j.tampa, "rotation:x", 0.0, 0.2)
		await espera(0.18)
		Som.toca("tampa_bate", 0.5)
# ---------------------------------------------------------------- 2. preparar
func nova(tipo: String, no: Node3D, w: int, h: int, alt: int, p: Vector3) -> Dictionary:
	var a: Dictionary = j.alim[tipo]
	var d := {"no": no, "tipo": tipo, "w": w, "h": h, "alt": alt, "fragil": a.fragil, "som": a.som, "espera": p, "id": pecas.size() + randi() % 100000, "posta": false, "rot": 0}
	pecas.append(d)
	return d
func bolachas(ja := false) -> void:
	for i in 5:
		var p := Vector3(-9.9 + i * 1.32, 0, 4.0)
		var o := poe("polvilho%d" % (i % 3), p, i * 1.1)
		nova("polvilho", o, 2, 2, 1, p)
func preparar() -> void:
	j.vai("preparo")
	bolachas()
	await batata()
	await iogurte()
	await coco()
	await banana()
func batata() -> void:
	var fat: Array = []
	for i in 4: fat.append(poe("fatia", Vector3([-8.5, -5.9][i % 2], 0.3, [-0.75, 1.55][i / 2]), i * 1.3))
	var cor := poe("cortador", Vector3(-12.6, 0, 1.7), 0.3)
	var casa := cor.position
	var aparas: Array = []
	var est := 0
	j.hud.mostra("CORTADOR")
	while not fat.is_empty():
		guia(cor, meio_de(cor), meio_de(fat[0]))
		await pega([cor])
		var alvo: Array = [null]
		await leva(cor, 0.9, func(dt: float) -> bool:
			alvo[0] = null
			for f: Node3D in fat:
				if Vector2(_mira.x - f.position.x, _mira.z - f.position.z).length() < 1.0: alvo[0] = f
			if alvo[0]: cor.global_position = cor.global_position.lerp(alvo[0].position + Vector3(0, 0.62, 0), 1.0 - exp(-dt * 16.0)); cor.rotation.y = lerp_angle(cor.rotation.y, 0.0, 1.0 - exp(-dt * 14.0))
			return alvo[0] != null)
		if alvo[0] == null: volta(cor, casa, "pega"); continue
		var f: Node3D = alvo[0]
		Som.toca("amassa", 0.9)
		var w := j.create_tween()
		w.tween_property(cor, "position", f.position + Vector3(0, 0.24, 0), 0.16).set_trans(Tween.TRANS_QUAD)
		w.tween_property(cor, "position", f.position + Vector3(0, 0.02, 0), 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		j.create_tween().tween_property(f, "scale", Vector3(1.03, 0.93, 1.03), 0.3)
		await espera(0.36)
		Som.toca("tabua", 0.55, 1.2); m.treme(0.4, 0.05)
		await espera(0.12)
		fat.erase(f)
		var fu := poe("fatia_furo", f.position, f.rotation.y)
		var es := poe("estrela", f.position)
		f.queue_free()
		aparas.append(fu)
		var w2 := j.create_tween()
		w2.tween_property(cor, "position", f.position + Vector3(0, 1.1, 0), 0.22).set_trans(Tween.TRANS_BACK)
		Som.toca("ploc", 1.0)
		var d := Vector3(-10.6 + est * 1.2, 0, -3.7)
		pula(es, d, 1.8, 0.5)
		nova("estrela", es, 2, 2, 1, d)
		est += 1
		await espera(0.5)
		Som.toca("batata", 0.8); j.quica(es)
		anda(cor, casa, 0.3)
	anda(cor, Vector3(-17, 0, 6), 0.5)
	j.hud.mostra("APARAS")
	await leva_ate(aparas, bowl.position, 2.3, no_lixo)
## segura a fonte sobre o vaso: ela sobe, inclina no ar e so entao desce ate a boca. Nunca encosta.
func derrama(fonte: Node3D, vaso: Node3D, o: Dictionary, nivel: Callable) -> void:
	var casa := fonte.position
	var n := 0.0
	var fio := MeshInstance3D.new()
	fio.material_override = liquido(o.cor, o.corre)
	if o.cor.a >= 1.0: # grosso e opaco, como iogurte
		var g := StandardMaterial3D.new()
		g.albedo_color = o.cor; g.roughness = 0.3; g.cull_mode = BaseMaterial3D.CULL_DISABLED
		fio.material_override = g
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	j.add_child(fio)
	var bico: Vector3 = o.bico
	var v0 := vaso.global_position
	while n < 1.0:
		guia(fonte, meio_de(fonte), v0 + Vector3(-0.8, o.boca + 0.5, 0), 5.5)
		await pega([fonte])
		Som.toca("pega", 0.8)
		var dif := fonte.position - m.plano(o.boca + 0.6)
		dif.y = 0.0
		var perto_ := false
		while m.segura and not perto_: # levar: primeiro sobe
			var dt: float = await quadro
			dif = dif.lerp(Vector3(0, 0, 0), 1.0 - exp(-dt * 3.0))
			var a := m.plano(o.boca + 0.6) + dif
			var alto: bool = fonte.position.y > o.boca + 0.4
			if not alto: a.x = minf(a.x, v0.x - 3.2)
			fonte.position.y = lerpf(fonte.position.y, o.boca + 0.75, 1.0 - exp(-dt * 12.0))
			fonte.position.x = lerpf(fonte.position.x, a.x, 1.0 - exp(-dt * 13.0))
			fonte.position.z = lerpf(fonte.position.z, a.z, 1.0 - exp(-dt * 13.0))
			perto_ = alto and Vector2(a.x + 0.6 - v0.x, a.z - v0.z).length() < 2.3
		if perto_:
			var c: Array = o.cam
			j.olha(v0 + c[0] + c[1], v0 + c[0], c[2], 0.9)
			var ang := 0.0
			var desce := 0.0
			var cai := 0.0
			while true:
				var dt: float = await quadro
				var quer := m.segura and n < 1.0
				if quer:
					ang = minf(1.0, ang + dt * 1.25)
					if ang > 0.85: desce = minf(1.0, desce + dt * 2.2)
				else:
					desce = maxf(0.0, desce - dt * 2.6)
					if desce < 0.25: ang = maxf(0.0, ang - dt * 1.7)
				var g: float = -o.inc * smoothstep(0.0, 1.0, ang)
				var boca := v0 + Vector3(o.dx, o.boca + o.folga + bico.y * 1.15 * (1.0 - smoothstep(0.0, 1.0, desce)), 0)
				var ideal := boca - Basis(Vector3.BACK, g) * bico
				fonte.position = fonte.position.lerp(ideal, 1.0 - exp(-dt * 10.0))
				fonte.rotation.z = g
				var sai := quer and desce > 0.92
				cai = minf(1.0, cai + dt * 6.0) if sai else 0.0
				fio.visible = cai > 0.0
				Som.laco(o.som, 1.0 if sai else 0.0, n)
				if sai:
					if cai >= 1.0: n = minf(1.0, n + dt / float(o.dura))
					nivel.call(n)
					var b := fonte.global_transform * bico
					var fim_ := v0 + Vector3(0, lerpf(o.fundo, o.cheio, n), 0)
					var meio := Vector3(lerpf(b.x, fim_.x, 0.75), b.y - 0.16, v0.z)
					fio.mesh = tubo(PackedVector3Array([b, meio, meio.lerp(fim_, 0.5 * cai), meio.lerp(fim_, cai)]), o.grosso * (1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.013)))
					if n >= 1.0: Som.toca("gota", 0.7, o.tom)
				if not quer and ang <= 0.02: break
			j.vai("preparo", 0.8)
		Som.laco(o.som, 0.0)
		fio.visible = false
		fonte.rotation.z = 0.0
		anda(fonte, casa, 0.5)
		await espera(0.5)
	fio.queue_free()
func disco(r: float, cor: Color, rug := 0.35) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r; c.bottom_radius = r; c.height = 0.04; c.radial_segments = 48
	d.mesh = c
	var s := StandardMaterial3D.new()
	s.albedo_color = cor; s.roughness = rug
	d.material_override = s
	return d
func faz_pote(p: Vector3, cheio := false) -> Node3D:
	var n := Node3D.new()
	j.add_child(n)
	n.position = p
	var c := Pecas.criar("pote")
	n.add_child(c)
	var i := disco(0.97, Color(0.985, 0.965, 0.92))
	i.name = "conteudo"; i.position.y = 0.72 if cheio else 0.12; i.visible = cheio
	n.add_child(i)
	if cheio:
		var t := Pecas.criar("pote_tampa")
		t.name = "tampinha"; t.position.y = 0.98
		n.add_child(t)
	return n
func iogurte() -> void:
	j.hud.mostra("IOGURTE")
	pote = faz_pote(Vector3(-7.2, 0.3, 0.3))
	pote.scale = Vector3.ONE * 0.01
	j.create_tween().tween_property(pote, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	Som.toca("pote", 0.8)
	var ja := poe("jarra", Vector3(-17, 0, 1.8))
	anda(ja, Vector3(-12.6, 0, 1.8), 0.5)
	await espera(0.55)
	var con: Node3D = pote.get_node("conteudo")
	await derrama(ja, pote, {"bico": Vector3(0.75, 2.75, 0), "inc": 1.45, "boca": 1.0, "folga": 0.85, "dx": -0.25, "fundo": 0.12, "cheio": 0.72, "grosso": 0.17, "cor": Color(0.99, 0.97, 0.92, 1.0), "corre": 0.25, "som": "iogurte", "tom": 0.6, "dura": 4.0, "cam": [Vector3(-0.7, 1.5, 0), Vector3(1.5, 9.0, 9.5), 30.0]},
		func(v: float) -> void: con.visible = true; con.position.y = lerpf(0.10, 0.72, v); con.scale = Vector3(lerpf(0.92, 1.0, v), 1, lerpf(0.92, 1.0, v)))
	anda(ja, Vector3(-18, 0, 1.8), 0.5)
	j.hud.mostra("TAMPINHA")
	var t := poe("pote_tampa", Vector3(-12.6, 0.05, 1.9))
	await leva_ate([t], pote.position, 1.3, func(n: Node3D) -> void:
		n.reparent(pote)
		var w := j.create_tween()
		w.tween_property(n, "position", Vector3(0, 1.22, 0), 0.12)
		w.tween_property(n, "position", Vector3(0, 0.95, 0), 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		w.tween_property(n, "position", Vector3(0, 0.98, 0), 0.08)
		n.rotation = Vector3.ZERO; n.name = "tampinha"
		await espera(0.21)
		Som.toca("poc", 1.0); m.treme(0.5, 0.06); j.quica(pote, 0.07), 1.9)
	await espera(0.35)
	var p := Vector3(-5.1, 0, -3.7)
	nova("iogurte", pote, 4, 4, 3, p)
	pula(pote, p, 0.8, 0.45)
	await espera(0.45)
	Som.toca("pote", 0.7)
func faz_garrafa(p: Vector3, cheia := false) -> Node3D:
	var n := Node3D.new()
	j.add_child(n)
	n.position = p
	var a := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.6; c.bottom_radius = 0.6; c.height = 1.0
	a.mesh = c; a.material_override = liquido(Color(0.93, 0.96, 0.90, 0.85), 0.05)
	a.name = "agua"; a.visible = cheia; a.scale.y = 1.55; a.position.y = 0.85
	n.add_child(a)
	n.add_child(Pecas.criar("garrafa"))
	if cheia:
		var t := Pecas.criar("garrafa_tampa")
		t.position.y = 2.02
		n.add_child(t)
	return n
func coco() -> void:
	j.hud.mostra("COCO")
	garrafa = faz_garrafa(Vector3(-7.2, 0.3, 0.3))
	Som.toca("pote", 0.8, 1.3)
	var co := poe("coco", Vector3(-18, 0, 1.6))
	anda(co, Vector3(-12.6, 0, 1.6), 0.5)
	await espera(0.55)
	var ag: Node3D = garrafa.get_node("agua")
	await derrama(co, garrafa, {"bico": Vector3(0.35, 2.95, 0), "inc": 2.1, "boca": 2.45, "folga": 0.85, "dx": -0.12, "fundo": 0.12, "cheio": 1.60, "grosso": 0.085, "cor": Color(0.90, 0.95, 0.90, 0.8), "corre": 1.0, "som": "coco", "tom": 1.0, "dura": 4.2, "cam": [Vector3(-0.6, 2.3, 0), Vector3(1.2, 4.0, 13.5), 31.0]},
		func(v: float) -> void: ag.visible = v > 0.0; ag.scale.y = maxf(0.05, 1.55 * v); ag.position.y = 0.08 + 0.5 * ag.scale.y)
	anda(co, Vector3(-19, 0, 1.6), 0.5)
	j.hud.mostra("ROSCA")
	var t := poe("garrafa_tampa", Vector3(-12.6, 0, 1.6))
	await leva_ate([t], garrafa.position, 1.2, func(n: Node3D) -> void:
		n.reparent(garrafa)
		j.create_tween().tween_property(n, "position", Vector3(0, 2.32, 0), 0.15)
		Som.toca("rosca", 1.0)
		await espera(0.15), 3.1)
	var g := 0.0
	var ac := 0.0
	while g < 1.0:
		var c := meio_de(t)
		guia(t, c + Vector3(-1.0, 0, 0), c + Vector3(1.8, 0, 0))
		await pega([garrafa], 0.5)
		var x := m.pos.x
		while m.segura and g < 1.0:
			await quadro
			var d := absf(m.pos.x - x) / j.get_viewport().get_visible_rect().size.y
			x = m.pos.x
			d = minf(d * 1.7, 0.05)
			g += d; ac += d
			t.rotation.y -= d * 9.0
			t.position.y = lerpf(2.32, 2.02, minf(g, 1.0))
			if ac > 0.075: ac = 0.0; Som.toca("rosca", 0.7 + g * 0.3, 0.9 + g * 0.25)
	Som.toca("clac", 0.5, 1.4); j.quica(garrafa, 0.06)
	await espera(0.35)
	pula(garrafa, Vector3(-2.2, 0, -5.4), 1.0, 0.5)
func banana() -> void:
	j.hud.mostra("DESCASCA")
	var b := Banana.new()
	j.add_child(b)
	b.position = Vector3(-18, 0.3, 0.6)
	anda(b, Vector3(-7.2, 0.3, 0.5), 0.6)
	await espera(0.6)
	Som.toca("banana", 0.8)
	for i: int in [0, 1, 2]:
		j.hud.mostra(["DESCASCA", "DESCASCA2", "DESCASCA3"][i])
		var quer: float = b.tiras[i]
		var v := 0.0
		while b.tiras[i] < Banana.FIM:
			if not m.segura: # pode soltar e pegar de novo, ou seguir puxando sem soltar
				Som.laco("casca", 0.0)
				guia(b, b.na_casca(i), b.na_casca(i) + Vector3(6.2 * (1.0 - b.tiras[i]) + 1.5, 0, 0.2))
				await pega([b, tabua], 0.5)
				Som.toca("unha", 0.6)
			var ant := m.plano(0.8)
			while m.segura and b.tiras[i] < Banana.FIM:
				var dt: float = await quadro
				var p := m.plano(0.8)
				quer = minf(Banana.FIM + 0.03, quer + (maxf(0.0, p.x - ant.x) + 0.4 * absf(p.z - ant.z)) / Banana.L * 1.15)
				ant = p
				var a: float = b.tiras[i]
				var q := minf(lerpf(a, quer, 1.0 - exp(-dt * 10.0)), a + dt * 1.6)
				v = lerpf(v, (q - a) / maxf(dt, 0.0001), 1.0 - exp(-dt * 18.0))
				Som.laco("casca", clampf(v * 1.1, 0.0, 1.0), -1.0, 0.88 + 0.22 * clampf(v, 0.0, 1.0))
				b.puxa(i, minf(q, Banana.FIM))
		Som.laco("casca", 0.0)
		b.puxa(i, Banana.FIM)
		Som.toca("solta_casca", 0.8); m.treme(0.3, 0.04)
		j.quica(b, 0.03)
		await espera(0.2)
	j.hud.mostra("CASCA")
	var c := b.casca
	c.reparent(j)
	await leva_ate([c], bowl.position, 3.0, no_lixo)
	nova("banana", b, 9, 3, 2, b.position)
	pecas[-1]["ini"] = 0; pecas[-1]["fim"] = 9
	pega_faca()
	await espera(0.3)
func pega_faca() -> void:
	faca = Node3D.new()
	j.add_child(faca)
	var f := Pecas.criar("faca")
	faca.add_child(f)
	faca.position = Vector3(-7.0, 0.36, 2.25)
	faca.rotation = Vector3(PI / 2, 0, 0)
	faca.set_meta("casa", [faca.position, faca.rotation])
# ---------------------------------------------------------------- 3. encaixar
func encaixar() -> void:
	j.vai("balcao")
	j.hud.mostra("ENCAIXA")
	anda(bowl, Vector3(-17.5, 0, -2.6), 0.6)
	await arranja()
	j.hud.mostra("")
	await espera(0.4)
func mundo(d: Dictionary) -> Vector3:
	var c: Dictionary = j.fase.compartimentos[d.c]
	return j.cx.global_transform * Vector3(c.x - c.colunas * CEL / 2 + (d.pos.x + d.pw / 2.0) * CEL, 0.22 + d.base * 0.4, c.z - c.linhas * CEL / 2 + (d.pos.y + d.ph / 2.0) * CEL)
func dims(d: Dictionary) -> Vector2i: return Vector2i(d.w, d.h) if d.rot % 2 == 0 else Vector2i(d.h, d.w)
func onde(d: Dictionary) -> Dictionary: ## encaixe mais proximo da mao
	var g: Vector3 = (d.no as Node3D).global_position
	var p: Vector3 = j.cx.global_transform.affine_inverse() * (m.plano(0.4) + (g - m.plano(g.y)).limit_length(1.0)) ## cai onde a mao aponta
	var s := dims(d)
	for c in j.fase.compartimentos.size():
		var k: Dictionary = j.fase.compartimentos[c]
		var x0: float = k.x - k.colunas * CEL / 2
		var z0: float = k.z - k.linhas * CEL / 2
		if p.x < x0 - 0.35 or p.x > x0 + k.colunas * CEL + 0.35 or p.z < z0 - 0.35 or p.z > z0 + k.linhas * CEL + 0.35: continue
		var cen := Vector2((p.x - x0) / CEL - s.x / 2.0, (p.z - z0) / CEL - s.y / 2.0)
		var melhor := {}
		var md := 2.3
		for y in range(floori(cen.y) - 1, floori(cen.y) + 3):
			for x in range(floori(cen.x) - 1, floori(cen.x) + 3):
				var b := grade.testa(d.id, c, Vector2i(x, y), s.x, s.y, d.alt, d.fragil)
				var dist := Vector2(x, y).distance_to(cen) + b * 0.25
				if b >= 0 and dist < md: md = dist; melhor = {"c": c, "pos": Vector2i(x, y), "base": b, "pw": s.x, "ph": s.y, "ok": true}
		if not melhor.is_empty(): return melhor
		return {"c": c, "pos": Vector2i(clampi(roundi(cen.x), 0, maxi(0, int(k.colunas) - s.x)), clampi(roundi(cen.y), 0, maxi(0, int(k.linhas) - s.y))), "base": 0, "pw": s.x, "ph": s.y, "ok": false}
	return {}
func fantasma() -> MeshInstance3D:
	if _fantasma == null:
		_fantasma = MeshInstance3D.new()
		_fantasma.mesh = PlaneMesh.new()
		var s := ShaderMaterial.new()
		s.shader = Shader.new()
		s.shader.code = "shader_type spatial; render_mode unshaded; uniform float ok = 1.0; uniform vec2 t = vec2(1.0); void fragment(){ vec2 p=(UV-0.5)*t; vec2 q=abs(p)-t*0.5+0.22; float d=length(max(q,vec2(0.0)))-0.2; float a=smoothstep(0.03,-0.05,d); float r=step(0.5,fract((p.x+p.y)*3.0)); ALBEDO=mix(vec3(0.75,0.2,0.12),vec3(0.18,0.10,0.05),ok); ALPHA=a*mix(0.16+0.40*r,0.34,ok); }"
		_fantasma.material_override = s
		_fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.add_child(_fantasma)
	return _fantasma
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	for k: String in ["c", "pos", "base", "pw", "ph"]: d[k] = o[k]
	d.base = grade.poe(d.id, d.c, d.pos, d.pw, d.ph, d.alt, d.fragil)
	d.posta = true
	var n: Node3D = d.no
	var p := mundo(d)
	n.reparent(j.cx)
	if ja: n.global_position = p; return
	var w := j.create_tween()
	w.tween_property(n, "global_position", p + Vector3(0, 0.45, 0), 0.07)
	w.tween_property(n, "global_position", p, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.16)
	Som.toca(d.som, 1.0); m.treme(0.35, 0.04)
	j.quica(n, 0.13)
	if d.tipo == "polvilho": migalhas(p, 4)
func sai(d: Dictionary) -> void:
	grade.tira(d.id)
	d.posta = false
	(d.no as Node3D).reparent(j)
func arranja() -> void:
	var falhou := false
	while true:
		var fal := pecas.filter(func(d: Dictionary) -> bool: return not d.posta)
		if fal.is_empty(): break
		j.hud.desfaz.visible = not historico.is_empty()
		_dica_encaixe(fal, falhou)
		var l: Array = []
		for d in pecas:
			if not (d.posta and grade.apoiadas(d.id)): l.append(d.no)
		if faca: l.append(faca)
		var n: Node3D = null
		while n == null:
			await quadro
			if (m.desfaz or pediu_desfazer) and not historico.is_empty(): cola(); break
			if m.apertou and not j.hud.ocupado():
				n = j.escolhe(l, 0.06)
				if n == null: j.brinca()
		j.guia = {}
		pediu_desfazer = false
		if n == null: continue
		if n == faca: await corta(); continue
		var d: Dictionary = pecas.filter(func(x: Dictionary) -> bool: return x.no == n)[0]
		var veio := n.global_position
		if d.posta: sai(d)
		var f := fantasma()
		var o := [{}]
		var ult := [Vector2i(-9, -9)]
		await leva(n, 1.5, func(dt: float) -> void:
			if m.gira != 0: d.rot = (d.rot + m.gira + 4) % 4; Som.toca("pega", 0.9, 1.2)
			n.rotation.y = lerp_angle(n.rotation.y, -d.rot * PI / 2, 1.0 - exp(-dt * 16.0))
			n.rotation.z = lerpf(n.rotation.z, clampf(-m.vel.x * 0.12, -0.2, 0.2), 0.2)
			o[0] = onde(d)
			f.visible = not o[0].is_empty()
			if f.visible:
				var q: Dictionary = o[0].duplicate()
				(f.mesh as PlaneMesh).size = Vector2(q.pw, q.ph) * CEL
				var s := f.material_override as ShaderMaterial
				s.set_shader_parameter("t", Vector2(q.pw, q.ph) * CEL); s.set_shader_parameter("ok", 1.0 if q.ok else 0.0)
				f.global_position = f.global_position.lerp(mundo(q) + Vector3(0, 0.03, 0), 0.45) if ult[0].x > -9 else mundo(q) + Vector3(0, 0.03, 0)
				if q.pos != ult[0]: ult[0] = q.pos; Som.toca("unha", 0.4)
			else: ult[0] = Vector2i(-9, -9))
		f.visible = false
		n.rotation = Vector3(0, -d.rot * PI / 2, 0)
		if not o[0].is_empty() and o[0].ok: await poe_na(d, o[0])
		elif not o[0].is_empty():
			if d.tipo == "banana" and d.fim - d.ini > 8: falhou = true
			volta(n, d.espera)
			await espera(0.15)
		else:
			var c := n.global_position
			if c.x < -4.2 and c.x > -11.5 and absf(c.z) < 5.2:
				d.espera = Vector3(c.x, 0.3 if absf(c.x + 7.2) < 3.0 and absf(c.z - 0.3) < 2.3 else 0.0, c.z)
				anda(n, d.espera, 0.12); await espera(0.12); Som.toca(d.som, 0.6)
			else: volta(n, d.espera if d.espera != Vector3.ZERO else veio, "pega")
	j.hud.desfaz.visible = false
func _dica_encaixe(fal: Array, falhou: bool) -> void:
	var b: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "banana" and d.fim - d.ini == 9)
	if not b.is_empty() and (falhou or fal.size() == 1 or m.robo):
		if falhou: j.hud.mostra("NAO_CABE")
		guia(faca, meio_de(faca), (b[0].no as Banana).marca(5))
		return
	j.hud.mostra("ENCAIXA")
	# resolve o que falta a partir de onde o jogador esta
	var ps: Array = []
	for d: Dictionary in fal: ps.append({"id": d.id, "w": d.w, "h": d.h, "alt": d.alt, "fragil": d.fragil})
	var r := grade.resolve(ps)
	if r.is_empty():
		var mex: Array = pecas.filter(func(x: Dictionary) -> bool: return x.posta and not grade.apoiadas(x.id) and x.tipo != "polvilho")
		if m.robo and not mex.is_empty(): guia(mex[0].no, meio_de(mex[0].no), Vector3(-9.0, 0, 4.2))
		return
	for d: Dictionary in fal:
		if r[d.id].base > 0: continue ## primeiro o fundo
		_guia_peca(d, r[d.id]); return
	_guia_peca(fal[0], r[fal[0].id])
func _guia_peca(d: Dictionary, q: Dictionary) -> void:
	guia(d.no, meio_de(d.no), mundo(q) + Vector3(0, 0.2, 0))
	j.guia["gira"] = (int(q.rot) - d.rot + 4) % 2
func corta() -> void:
	var al := [null, 0]
	var casa: Array = faca.get_meta("casa")
	await leva(faca, 1.4, func(dt: float) -> bool:
		al[0] = null
		var md := 1.5
		var p := m.plano(0.9)
		for d in pecas:
			if d.tipo != "banana" or d.posta: continue
			var b: Banana = d.no
			for k in range(b.ini + 1, b.fim):
				var q := b.marca(k)
				var x := Vector2(q.x - p.x, q.z - p.z).length()
				if x < md: md = x; al[0] = d; al[1] = k
		var r: Vector3 = Vector3(0.12, PI / 2, 0)
		if al[0]:
			var b: Banana = al[0].no
			var v := b.direcao(al[1])
			r.y = atan2(-v.z, v.x) + PI / 2
			faca.global_position = faca.global_position.lerp(b.marca(al[1]) + Vector3(0, 0.35, 0), 1.0 - exp(-dt * 22.0))
		faca.rotation = faca.rotation.lerp(r, 1.0 - exp(-dt * 14.0))
		return al[0] != null)
	if al[0] == null:
		Som.toca("pega", 0.6); anda(faca, casa[0], 0.3, casa[1]); return
	var d: Dictionary = al[0]
	var b: Banana = d.no
	var q := b.marca(al[1])
	Som.toca("faca", 1.0)
	var w := j.create_tween()
	w.tween_property(faca, "global_position", q + Vector3(0, -0.05, 0), 0.07)
	w.tween_property(faca, "global_position", Vector3(q.x, b.global_position.y + 0.03, q.z), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.23)
	Som.toca("tabua", 1.0); m.treme(0.6, 0.05)
	Som.silencio(0.2)
	parte(d, al[1])
	await espera(0.16)
	Som.toca("faca", 0.5, 1.2)
	anda(faca, faca.global_position + Vector3(0, 1.2, 0.4), 0.16)
	await espera(0.16)
	anda(faca, casa[0], 0.35, casa[1])
	Plataforma.conquista("PRIMEIRO_CORTE")
func parte(d: Dictionary, k: int, guarda := true) -> Array:
	var b: Banana = d.no
	var v := b.direcao(k)
	var q := b.marca(k)
	var novas: Array = []
	for x: Array in [[d.ini, k, -1.0], [k, d.fim, 1.0]]:
		var n := Banana.new(x[0], x[1], false)
		j.add_child(n)
		var f := Grade.forma_banana(x[1] - x[0])
		var meio: float = (x[1] - x[0]) * 0.3
		var p := Vector3(q.x, b.global_position.y, q.z) + v * float(x[2]) * (meio + 0.16)
		n.global_position = p
		n.rotation.y = b.rotation.y
		var e := nova("banana", n, f.x, f.y, f.z, p)
		e.ini = x[0]; e.fim = x[1]; e.rot = d.rot
		novas.append(e.id)
	pecas.erase(d)
	b.queue_free()
	if guarda: historico.append([d.ini, d.fim, novas])
	return novas
func cola() -> void: ## desfaz o ultimo corte
	var h: Array = historico.pop_back()
	for id: int in h[2]:
		for d in pecas.filter(func(x: Dictionary) -> bool: return x.id == id):
			if d.posta: sai(d)
			pecas.erase(d); (d.no as Node3D).queue_free()
	var n := Banana.new(h[0], h[1], false)
	j.add_child(n)
	n.position = Vector3(-7.2, 0.3, 0.5)
	var f := Grade.forma_banana(h[1] - h[0])
	var e := nova("banana", n, f.x, f.y, f.z, n.position)
	e.ini = h[0]; e.fim = h[1]
	for x: Array in historico: ## pedacos antigos ganham o id novo
		for i in x[2].size():
			if x[2][i] in h[2]: x[2][i] = e.id
	Som.toca("solta_casca", 0.8); j.quica(n)
# ---------------------------------------------------------------- 4. completar
func completar() -> void:
	j.vai("preparo")
	historico.clear()
	if faca: anda(faca, Vector3(-7, 0.36, -15), 0.6)
	anda(tabua, Vector3(-7.2, 0, -15), 0.6)
	await espera(0.5)
	j.hud.mostra("DOBRA")
	var g := PanoDobra.new()
	j.add_child(g)
	g.position = Vector3(-7.4, 0, 0.4)
	Som.toca("dobra", 0.8)
	await dobra(g, Vector3(0, 0, 0.25), Vector3(0, 0, 1), Vector3(0, 0, 2.2), Vector3(0, 0, -1.9))
	j.hud.mostra("COLHER")
	var co := poe("colher", Vector3(-12.4, 0, 1.0), 0.9)
	await leva_ate([co], g.position + Vector3(0, 0, -0.9), 1.6, func(n: Node3D) -> void:
		n.reparent(g)
		var t := j.create_tween().set_parallel()
		t.tween_property(n, "position", Vector3(0.0, 0.14, -0.95), 0.15)
		t.tween_property(n, "rotation", Vector3.ZERO, 0.15)
		await espera(0.15)
		Som.toca("pano", 1.0); Som.toca("pote", 0.4, 1.5))
	j.hud.mostra("DOBRA")
	await dobra(g, Vector3(0.0, 0, -0.45), Vector3(0, 0, 1), Vector3(0, 0, 0.1), Vector3(0, 0, -1.6))
	await dobra(g, Vector3(0.0, 0, -1.45), Vector3(0, 0, -1), Vector3(0, 0, -1.9), Vector3(0, 0, -0.6))
	var fita := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.50; tm.outer_radius = 0.60
	fita.mesh = tm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.36, 0.66, 0.62)
	fita.material_override = fm
	fita.rotation.z = PI / 2; fita.position = Vector3(0.2, 0.16, -0.95); fita.scale = Vector3(0.45, 1.6, 1.15)
	g.add_child(fita)
	Som.toca("alisa", 1.0)
	trouxa = g
	j.quica(g, 0.08)
	await espera(0.5)
	pula(g, Vector3(-7.4, 0, -3.0), 0.8, 0.45)
	j.hud.mostra("")
	await espera(0.4)
func dobra(g: PanoDobra, o: Vector3, n: Vector3, de: Vector3, para: Vector3) -> void:
	g.dobras.append([o, n, 0.0])
	var d: Array = g.dobras[-1]
	while d[2] < 1.0:
		guia(g, g.global_transform * de, g.global_transform * para)
		await pega([g], 0.3)
		Som.toca("pano", 0.8)
		var z0 := m.plano(0.1)
		var a := 0.0
		var tq := 0.0
		while m.segura:
			var dt: float = await quadro
			var alvo := clampf((m.plano(0.1) - z0).dot(-n) / (de - para).length() * 1.1, 0.0, 1.0)
			var b := lerpf(a, alvo, 1.0 - exp(-dt * 10.0))
			tq += absf(b - a)
			if absf(b - float(d[2])) > 0.002: d[2] = b; g.refaz()
			a = b
			if tq > 0.12: tq = 0.0; Som.toca("pano", 0.6)
		var f := 1.0 if a > 0.5 else 0.0
		var t := j.create_tween()
		t.tween_method(func(x: float) -> void: d[2] = x; g.refaz(), a, f, 0.16)
		await espera(0.18)
		Som.toca("dobra", 1.0 if f > 0 else 0.4)
		d[2] = f
# ---------------------------------------------------------------- 5. fechar
func fechar() -> void:
	j.vai("abrir")
	await espera(0.6)
	while true:
		j.hud.mostra("FECHA")
		await baixa_tampa()
		var alt := grade.altos()
		if alt.is_empty(): break
		j.hud.mostra("ALTO")
		Som.toca("nao_cabe", 1.0)
		var w := j.create_tween()
		for i in 4: w.tween_property(j.tampa, "rotation:x", -0.16 - 0.03 * (i % 2), 0.06)
		w.tween_property(j.tampa, "rotation:x", -1.90, 0.5).set_trans(Tween.TRANS_SINE)
		await espera(0.8)
		for d in pecas:
			if d.id in alt: j.quica(d.no, 0.2); d.espera = Vector3(-7.2, 0, 1.0)
		await espera(0.4)
		# volta para a arrumacao com a peca alta para fora
		j.vai("balcao")
		for d in pecas:
			if d.id in alt: sai(d); pula(d.no, d.espera, 1.5, 0.5)
		await espera(0.5)
		await arranja()
		j.vai("abrir")
		await espera(0.8)
	j.hud.mostra("TRAVA")
	await prende_travas()
	j.hud.mostra("")
func baixa_tampa() -> void:
	while true:
		var c := j.cx.global_position
		guia(j.tampa_m, c + Vector3(0, 2.0, -3.7), c + Vector3(0, 1.2, 1.4))
		await pega([j.tampa_m, j.base], 0.6)
		Som.toca("pega", 0.8)
		var y0 := m.pos.y
		var h := j.get_viewport().get_visible_rect().size.y
		var a := 0.0
		var tq := 0.0
		var trava := 0.12 if not grade.altos().is_empty() else 0.0
		while m.segura:
			var dt: float = await quadro
			var b := lerpf(a, clampf((m.pos.y - y0) / (h * 0.36), 0.0, 1.0 - trava), 1.0 - exp(-dt * 9.0))
			tq += absf(b - a); a = b
			j.tampa.rotation.x = -1.90 * (1.0 - a)
			if tq > 0.05: tq = 0.0; Som.toca("dobradica", 0.9, 1.1 - a * 0.2)
			if a > 0.96 - trava: break
		if a > 0.5:
			if trava > 0: return
			j.create_tween().tween_property(j.tampa, "rotation:x", 0.0, 0.05 + 0.25 * (1.0 - a)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await espera(0.05 + 0.25 * (1.0 - a))
			Som.toca("tampa_bate", 1.0); m.treme(0.5, 0.06); j.balanca(0.015)
			await espera(0.3)
			return
		j.create_tween().tween_property(j.tampa, "rotation:x", -1.90, 0.25)
func prende_travas() -> void:
	var fe := [false, false]
	while not (fe[0] and fe[1]):
		var k := 0 if not fe[0] else 1
		var c := j.travas[k].global_position + Vector3(0, 0, 0.9)
		guia(j.travas[k], c, c + Vector3(0, 0, -2.6), 0.1)
		var n := await pega(j.travas.filter(func(x: Node3D) -> bool: return not fe[j.travas.find(x)]), 0.35)
		k = j.travas.find(n)
		Som.toca("unha", 0.8)
		var z0 := m.plano(0.6).z
		var t := 0.0
		while m.segura and not fe[k]:
			var dt: float = await quadro
			t = lerpf(t, clampf((z0 - m.plano(0.6).z) / 1.8, 0.0, 1.0) + dt * 0.3, 1.0 - exp(-dt * 11.0))
			n.rotation.x = lerpf(1.86, 0.22, minf(t * 1.1, 1.0))
			if t > 0.9:
				fe[k] = true
				Som.toca("rangido", 0.8)
				var w := j.create_tween()
				w.tween_property(n, "rotation:x", -0.05, 0.05)
				w.tween_property(n, "rotation:x", 0.0, 0.06)
				await espera(0.04)
				Som.toca("clac", 1.0); Som.silencio(0.3); m.treme(0.8, 0.06); j.balanca(0.018)
		if not fe[k]: j.create_tween().tween_property(n, "rotation:x", 1.86, 0.15)
	await espera(0.5)
# ---------------------------------------------------------------- 6. personalizar
func personalizar() -> void:
	j.vai("enfeite")
	j.hud.mostra("ENFEITA")
	j.adesivos.reparent(j.tampa)
	var folha := Pecas.caixa(Vector3(6.0, 0.05, 6.2), Color(0.985, 0.965, 0.92), 0.6)
	j.add_child(folha)
	folha.position = Vector3(-14, 0.03, -0.5)
	anda(folha, Vector3(-7.6, 0.03, -0.5), 0.5)
	Som.toca("papel", 0.8)
	await espera(0.5)
	var nomes := ["ad_sol", "ad_flor", "ad_estrela", "ad_coracao", "ad_banana", "ad_caju", "ad_peixe", "ad_concha", "ad_arcoiris", "ad_coqueiro", "bottom_a", "bottom_b", "bottom_c"]
	var cartela: Array = []
	var mostr := func(i: int) -> Node3D:
		var t := 1.3 if i < 10 else 1.05
		var a := Pecas.placa(load("res://arte/%s.png" % nomes[i]), Vector2(t, t))
		j.add_child(a)
		a.position = Vector3(-9.8 + (i % 4) * 1.45, 0.07, -2.7 + (i / 4) * 1.45)
		a.set_meta("i", i)
		return a
	for i in nomes.size(): cartela.append(mostr.call(i))
	var tintas: Array = []
	for i in 5:
		var t := disco(0.52, Jogo.CORES[i], 0.3)
		(t.mesh as CylinderMesh).height = 0.22
		j.add_child(t)
		t.position = Vector3(-10.0 + i * 1.25, 0.11, 3.7)
		t.set_meta("cor", i)
		tintas.append(t)
	j.hud.pronto.text = tr("PRONTO"); j.hud.pronto.visible = true
	var robo_n := 0
	while not j.hud.clicou:
		if robo_n < 2: guia(cartela[[3, 9][robo_n]], meio_de(cartela[[3, 9][robo_n]]), j.cx.global_transform * Vector3([-2.1, 2.2][robo_n], 1.6, [-1.0, 0.9][robo_n]))
		elif robo_n == 2: guia(tintas[0], tintas[0].position)
		else: j.guia = {"botao": true}
		await quadro
		if not m.apertou or j.hud.ocupado(): continue
		var n := j.escolhe(tintas + j.adesivos.get_children() + cartela, 0.03)
		if n == null: j.brinca(); continue
		robo_n += 1
		if n in tintas:
			Som.toca("poc", 0.6, 1.2); j.quica(n, 0.2); j.quica(j.cx, 0.03)
			j.pinta(n.get_meta("cor")); Salvo.dados.cor = n.get_meta("cor")
			continue
		var nova_ := n in cartela
		var nome: String = nomes[n.get_meta("i")] if nova_ else n.get_meta("nome")
		if nova_:
			var i: int = n.get_meta("i")
			cartela[i] = mostr.call(i)
		else: n.reparent(j)
		Som.toca("descola", 1.0)
		var w := j.create_tween()
		w.tween_property(n, "rotation:x", 0.35, 0.10); w.tween_property(n, "rotation:x", 0.0, 0.18)
		await leva(n, 1.9, func(_dt: float) -> void:
			if m.gira != 0: n.rotation.y -= m.gira * 0.26; Som.toca("unha", 0.6))
		var p := j.adesivos.global_transform.affine_inverse() * m.plano(j.adesivos.global_position.y)
		var ry := n.rotation.y
		n.queue_free()
		if absf(p.x) < 3.1 and absf(p.z) < 2.1:
			var a := j.poe_adesivo(nome, Vector2(p.x, p.z), ry)
			a.set_meta("rot", ry)
			j.quica(a, 0.10)
			Som.toca("alisa" if nome.begins_with("ad") else "clac", 1.0 if nome.begins_with("ad") else 0.5, 1.0 if nome.begins_with("ad") else 1.5)
			m.treme(0.2, 0.05)
		else: Som.toca("papel", 0.6)
	j.hud.clicou = false
	j.hud.pronto.visible = false
	var l: Array = []
	for a: Node3D in j.adesivos.get_children(): l.append([a.get_meta("nome"), a.position.x, a.position.z, a.rotation.y])
	Salvo.dados.adesivos = l
	for x: Node3D in cartela + tintas: anda(x, x.position + Vector3(-9, 0, 0), 0.5)
	anda(folha, folha.position + Vector3(-9, 0, 0), 0.5)
	await espera(0.5)
	for x: Node3D in cartela + tintas + [folha]: x.queue_free()
# ---------------------------------------------------------------- 7. bilhete
const PAPEIS := [Color(1.0, 0.88, 0.50), Color(0.98, 0.74, 0.74), Color(0.72, 0.89, 0.84)]
var bilhete: MeshInstance3D
func bilhete_no(im: Image) -> MeshInstance3D:
	var b := Pecas.placa(ImageTexture.create_from_image(im), Vector2(5.2, 5.2), false)
	(b.material_override as StandardMaterial3D).roughness = 0.9
	return b
func bilhete_etapa() -> void:
	j.vai("enfeite")
	j.hud.mostra("BILHETE")
	const T := 384
	var im := Image.create_empty(T, T, false, Image.FORMAT_RGB8)
	im.fill(PAPEIS[0])
	var folha := bilhete_no(im)
	var tex := (folha.material_override as StandardMaterial3D).albedo_texture as ImageTexture
	j.add_child(folha)
	folha.position = Vector3(-15, 0.05, -0.6)
	anda(folha, Vector3(-7.6, 0.05, -0.6), 0.45)
	Som.toca("papel", 1.0)
	var gizes: Array = []
	var cores := [Color(0.83, 0.28, 0.22), Color(0.93, 0.58, 0.18), Color(0.22, 0.52, 0.47), Color(0.27, 0.40, 0.68), Color(0.33, 0.21, 0.14)]
	for i in cores.size():
		var c := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.10; cy.bottom_radius = 0.17; cy.height = 1.5
		c.mesh = cy
		var s := StandardMaterial3D.new()
		s.albedo_color = cores[i]; s.roughness = 0.75
		c.material_override = s
		j.add_child(c)
		c.rotation = Vector3(PI / 2, 0, 0)
		c.position = Vector3(-9.6 + i * 0.62, 0.17, 3.35)
		c.set_meta("cor", cores[i])
		gizes.append(c)
	var blocos: Array = []
	for i in 3:
		var b := Pecas.caixa(Vector3(0.95, 0.22, 0.95), PAPEIS[i], 0.9)
		j.add_child(b); b.position = Vector3(-11.6, 0.11, -2.4 + i * 1.25); b.set_meta("p", i)
		blocos.append(b)
	var carim: Array = []
	for i in 4:
		var n: String = ["ad_coracao", "ad_sol", "ad_banana", "ad_estrela"][i]
		var a := Pecas.placa(load("res://arte/%s.png" % n), Vector2(0.95, 0.95))
		j.add_child(a); a.position = Vector3(-6.2 + i * 1.0, 0.06, 3.35); a.set_meta("nome", n)
		carim.append(a)
	var cor: Color = cores[0]
	var fundo: Color = PAPEIS[0]
	j.quica(gizes[0], 0.1)
	j.hud.pronto.visible = true
	var tracos := 0
	while not j.hud.clicou:
		if tracos < 3: j.guia = {"no": folha, "de": folha.position + Vector3(-1.4 + tracos * 0.9, 0, -0.8), "para": folha.position + Vector3(-0.6 + tracos * 0.9, 0, 0.9)}
		elif tracos == 3: guia(carim[0], carim[0].position, folha.position + Vector3(1.2, 0, 1.4))
		else: j.guia = {"botao": true}
		await quadro
		if not m.apertou or j.hud.ocupado(): continue
		var n := j.escolhe(gizes + blocos + carim, 0.10)
		if n in gizes:
			cor = n.get_meta("cor"); Som.toca("pote", 0.35, 1.7); j.quica(n, 0.15); continue
		if n in blocos:
			fundo = PAPEIS[n.get_meta("p")]
			im.fill(fundo); tex.update(im); Som.toca("papel", 1.0); j.quica(folha, 0.04); continue
		if n in carim:
			var g := n.duplicate() as Node3D
			j.add_child(g)
			await leva(g, 0.6)
			var p := (folha.global_transform.affine_inverse() * m.plano(0.05)) / 5.2 + Vector3(0.5, 0, 0.5)
			g.queue_free()
			if p.x > 0.05 and p.x < 0.95 and p.z > 0.05 and p.z < 0.95:
				var e := (load("res://arte/%s.png" % n.get_meta("nome")) as Texture2D).get_image()
				if e.is_compressed(): e.decompress()
				e.convert(Image.FORMAT_RGBA8); e.resize(84, 84)
				im.convert(Image.FORMAT_RGBA8); im.blend_rect(e, Rect2i(0, 0, 84, 84), Vector2i(int(p.x * T) - 42, int(p.z * T) - 42)); im.convert(Image.FORMAT_RGB8)
				tex.update(im); Som.toca("alisa", 1.0)
			tracos += 1
			continue
		if j.sobre(folha, 0.05) < 0.0: j.brinca(); continue
		var ant := Vector2(-1, -1)
		var ac := 0.0
		while m.segura:
			await quadro
			var l := (folha.global_transform.affine_inverse() * m.plano(0.05)) / 5.2 + Vector3(0.5, 0, 0.5)
			var p := Vector2(l.x, l.z) * T
			if ant.x < 0: ant = p
			var d := ant.distance_to(p)
			if d < 1.0 and ac > 0.0: continue
			for k in range(0, int(d) + 1, 2): _giz(im, ant.lerp(p, k / maxf(d, 1.0)), cor)
			tex.update(im)
			ac += d + 0.01
			if ac > 13.0: ac = 0.01; Som.toca("giz", clampf(0.35 + d * 0.03, 0.3, 1.0))
			ant = p
		tracos += 1
	j.hud.clicou = false; j.hud.pronto.visible = false
	Salvo.imagem("bilhete_01", im); Salvo.dados.bilhete = true
	for x: Node3D in gizes + blocos + carim: anda(x, x.position + Vector3(0, 0, 8), 0.5)
	j.hud.mostra("COLA_BILHETE")
	j.create_tween().tween_property(folha, "scale", Vector3.ONE * 0.36, 0.35).set_trans(Tween.TRANS_BACK)
	Som.toca("papel", 0.9)
	await espera(0.4)
	await leva_ate([folha], j.cx.global_position + Vector3(0, 0, 0), 3.6, func(n: Node3D) -> void:
		n.reparent(j.tampa)
		var p := n.position
		p = Vector3(clampf(p.x, -2.5, 2.5), 0.56, clampf(p.z, 1.6, 4.2))
		anda(n, j.tampa.global_transform * p, 0.12)
		n.rotation.y = randf_range(-0.12, 0.12)
		await espera(0.12)
		Som.toca("alisa", 1.0))
	bilhete = folha
	for x: Node3D in gizes + blocos + carim: x.queue_free()
	await espera(0.4)
func _giz(im: Image, p: Vector2, c: Color) -> void:
	for y in range(int(p.y) - 6, int(p.y) + 7):
		for x in range(int(p.x) - 6, int(p.x) + 7):
			if x < 2 or y < 2 or x >= im.get_width() - 2 or y >= im.get_height() - 2: continue
			var d := Vector2(x, y).distance_to(p)
			if d > 5.6: continue
			var g := fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
			var a := (1.0 - d / 6.2) * (0.62 if g > 0.36 else 0.10)
			im.set_pixel(x, y, im.get_pixel(x, y).lerp(c, a))
# ---------------------------------------------------------------- 8. entregar
func entregar() -> void:
	j.vai("mochila", 1.4)
	j.hud.mostra("LEVA")
	pula(garrafa if garrafa else null, Vector3(9.4, 0, -4.4), 0.5, 1.0)
	pula(trouxa, Vector3(9.0, 0, 5.0), 0.5, 1.0)
	j.mochila.ziper = -1.0; j.mochila.refaz()
	# o jogador empurra a lancheira pelo balcao
	j.olha(Vector3(5.5, 0, 0.6) + Jogo.INCL, Vector3(5.5, 0, 0.6), 34.0, 1.2)
	await espera(1.0)
	var ac := 0.0
	while j.cx.position.x < 9.0:
		guia(j.base, j.cx.position + Vector3(0, 1.4, 0.4), j.cx.position + Vector3(minf(11.0 - j.cx.position.x, 8.0), 1.4, 0.4))
		await pega([j.cx], 0.05)
		Som.toca("pega", 0.8)
		var dif := j.cx.position.x - m.plano(1.4).x
		while m.segura and j.cx.position.x < 9.0:
			var dt: float = await quadro
			var x := lerpf(j.cx.position.x, clampf(m.plano(1.4).x + dif, 0.0, 9.6), 1.0 - exp(-dt * 7.0))
			ac += absf(x - j.cx.position.x)
			var v := absf(x - j.cx.position.x) / maxf(dt, 0.001)
			j.cx.position.x = x
			j.cx.rotation.z = lerpf(j.cx.rotation.z, clampf(-v * 0.002, -0.03, 0.0), 0.2)
			if ac > 0.28: ac = 0.0; Som.toca("arrasta", clampf(v * 0.10, 0.2, 1.0), clampf(0.85 + v * 0.015, 0.85, 1.25))
	j.vai("mochila", 1.0)
	await guarda(j.cx, 0.0)
	j.hud.mostra("RESTO")
	await leva_ate([garrafa, trouxa], j.mochila.position, 3.6, func(n: Node3D) -> void: await guarda(n, 1.0 if n == garrafa else -1.0), 3.0)
	j.hud.mostra("ZIPER")
	await ziper(1.0)
	j.hud.mostra("")
	Som.toca("mochila", 1.0)
	j.quica(j.mochila, 0.05)
	Salvo.dados.enviado = {"pecas": pecas.map(func(d: Dictionary) -> String: return d.tipo)}
	await espera(0.6)
func guarda(n: Node3D, lado: float) -> void:
	var b := j.mochila.position
	if n == j.cx:
		j.create_tween().tween_property(n, "rotation", Vector3(PI / 2, 0, 0), 0.5).set_trans(Tween.TRANS_SINE)
		pula(n, b + Vector3(0, 8.0, -0.6), 1.0, 0.55)
		await espera(0.58)
		j.create_tween().tween_property(n, "position", b + Vector3(0, 0.2 + 2.9, -0.6), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await espera(0.38)
		n.visible = false
	else:
		pula(n, b + Vector3(lado * 2.4, 4.2, 0.4), 2.0, 0.4)
		await espera(0.42)
		j.create_tween().tween_property(n, "global_position:y", 1.0, 0.2)
		await espera(0.18)
	Som.toca("mochila", 1.0); m.treme(0.4, 0.08)
	j.quica(j.mochila, 0.04)
func ziper(alvo: float) -> void:
	var mo := j.mochila
	var ac := 0.0
	while absf(mo.ziper - alvo) > 0.02:
		var c := mo.puxador.global_position
		guia(mo.puxador, c, Vector3(mo.position.x + alvo * 5.4, c.y, c.z))
		await pega([mo.puxador], 0.55)
		Som.toca("unha", 1.0)
		var dif := mo.puxador.global_position.x - m.plano(4.6).x
		while m.segura and absf(mo.ziper - alvo) > 0.02:
			var dt: float = await quadro
			var q := clampf((m.plano(4.6).x + dif - mo.position.x) / (Mochila.MX * 0.95), -1.0, 1.0)
			var z := lerpf(mo.ziper, q, 1.0 - exp(-dt * 13.0))
			var v := absf(z - mo.ziper)
			if v <= 0.0: continue
			ac += v
			mo.ziper = z; mo.refaz()
			while ac > 0.040: ac -= 0.040; Som.toca("zip", clampf(0.45 + v / dt * 0.12, 0.4, 1.0), clampf(0.85 + v / dt * 0.10, 0.85, 1.5))
	mo.ziper = alvo; mo.refaz()
	Som.toca("rosca", 1.0); m.treme(0.4, 0.05)
	await espera(0.35)
# ---------------------------------------------------------------- 9. o dia passa
func dia() -> void:
	j.guia = {}
	j.olha(Vector3(1.6, 9.6, 11.5), Vector3(1.6, 8.3, -8), 39.0, 1.8)
	await espera(1.9)
	var t := j.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(j.hora, 0.10, 0.76, 9.0)
	Som.laco("amb_passaros", 0.9)
	await espera(5.0)
	Som.laco("amb_passaros", 0.25); Som.laco("amb_mar", 1.0)
	await espera(4.6)
# ---------------------------------------------------------------- 10. a volta
func lugar(tipo: String, k := 0) -> Vector3: ## onde aquela comida viajou, dentro da lancheira
	var l := pecas.filter(func(d: Dictionary) -> bool: return d.tipo == tipo)
	if tipo == "banana": l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim > b.fim)
	var p := j.cx.global_transform.affine_inverse() * mundo(l[k % l.size()])
	return Vector3(p.x, 0.22, p.z)
func monta_sobras() -> Array:
	var pb := lugar("banana")
	var pe := lugar("estrela", 1)
	var pi := lugar("iogurte")
	var pp: Array = [lugar("polvilho", 0), lugar("polvilho", 1), lugar("polvilho", 3)]
	for d in pecas: (d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	var pt := Banana.new(8, 9, false)
	j.cx.add_child(pt); pt.position = pb; pt.rotation = Vector3(0.0, 0.8, 0); s.append(pt)
	var em := poe("estrela_mordida", pe, 0.5, j.cx); s.append(em)
	for i in 3:
		var f := Pecas.caixa(Vector3(0.18, 0.12, 0.14), Color(0.95, 0.84, 0.62), 0.9)
		j.cx.add_child(f); f.position = pp[i] + Vector3(0.1 * i, 0.06, 0.1); f.rotation = Vector3(i, i * 2.0, 0.4)
	if pote: pote.queue_free()
	pote = Node3D.new()
	j.cx.add_child(pote)
	pote.position = pi
	pote.add_child(Pecas.lavavel("pote", Vector2(1.2, 1.2)))
	var ma := Mascara.new(pote.get_child(0))
	for i in 26: ma.pincel(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.4, Vector3(0.9, -1, -1), 0.8)
	ma.manda()
	pote.get_child(0).set_meta("masc", ma)
	var mb := Mascara.new(j.base)
	for c: Dictionary in j.fase.compartimentos:
		var w: float = c.colunas * CEL / 2.0
		var h: float = c.linhas * CEL / 2.0
		for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: mb.pincel(Vector3(c.x + q[0] * w * 0.86, 0, c.z + q[1] * h * 0.86), 0.62, Vector3(1.0, -1, -1), 0.9)
		for i in 5: mb.pincel(Vector3(c.x + randf_range(-w, w) * 0.8, 0, c.z + randf_range(-h, h) * 0.8), randf_range(0.3, 0.55), Vector3(0.85, -1, -1), 0.8)
	mb.manda()
	j.base.set_meta("masc", mb)
	var mt := Mascara.new(j.tampa_m)
	for i in 12: mt.pincel(Vector3(randf_range(-3, 3), 0, 2.9 + randf_range(-2.2, 2.2)), randf_range(0.35, 0.6), Vector3(0.85, -1, -1), 0.8)
	mt.manda()
	j.tampa_m.set_meta("masc", mt)
	return s
func lancheira_volta() -> void:
	j.vai("mochila", 1.6)
	j.hud.mostra("ABRE_ZIPER")
	await espera(1.2)
	await ziper(-1.0)
	j.hud.mostra("TIRA")
	var sob := monta_sobras()
	if bilhete: bilhete.visible = false ## ela ficou com o bilhete
	j.cx.visible = true
	var b := j.mochila.position
	j.cx.position = b + Vector3(0, 3.6, -0.6); j.cx.rotation = Vector3(PI / 2, 0, 0)
	guia(j.cx, meio_de(j.cx) + Vector3(0, 1.5, 0), Vector3(8.5, 1, 0))
	await pega([j.cx, j.mochila], 0.3)
	Som.toca("mochila", 1.0)
	j.create_tween().tween_property(j.cx, "rotation", Vector3.ZERO, 0.55).set_trans(Tween.TRANS_SINE)
	pula(j.cx, Vector3(8.6, 0, 0), 5.0, 0.7)
	await espera(0.7)
	Som.toca("assenta", 1.0); j.balanca(0.02)
	while m.segura: await quadro
	await espera(0.2)
	anda(j.cx, Vector3.ZERO, 1.0)
	for i in 7: Som.toca("arrasta", 0.6); await espera(0.11)
	j.vai("abrir", 0.9)
	await espera(0.9)
	await solta_travas()
	var pap := Pecas.placa(load("res://arte/desenho_menina.png"), Vector2(5.0, 3.8), false)
	j.cx.add_child(pap)
	var pm := pap.material_override as StandardMaterial3D
	pm.emission_enabled = true; pm.emission_texture = pm.albedo_texture; pm.emission_energy_multiplier = 0.35; pm.albedo_color = Color(0.7, 0.7, 0.7)
	pap.scale = Vector3.ONE * 0.52; pap.position = Vector3(0.5, 1.30, 0.0); pap.rotation.y = 0.16
	await levanta_tampa()
	j.hud.mostra("OLHA")
	guia(pap, meio_de(pap))
	await pega([pap], 0.1)
	Som.toca("papel", 1.0)
	j.hud.mostra("")
	pap.reparent(j)
	var fr := -j.cam.global_basis.z
	var t := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(pap, "global_position", j.cam.global_position + fr * 12.0, 0.6)
	t.tween_property(pap, "quaternion", (j.cam.global_basis * Basis(Vector3.RIGHT, PI / 2)).get_rotation_quaternion(), 0.6)
	t.tween_property(pap, "scale", Vector3.ONE * 0.86, 0.6)
	while m.segura: await quadro
	await espera(2.2)
	guia(pap, j.cam.global_position + fr * 12.0)
	while not m.apertou: await quadro
	# vai para a geladeira
	Som.toca("papel", 0.8)
	j.olha(Vector3(-13.4, 9.4, 9.0), Vector3(-13.4, 8.7, -8), 40.0, 1.2)
	j.hud.mostra("GELADEIRA")
	var w := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	w.tween_property(pap, "global_position", j.desenho_parede.position, 1.2)
	w.tween_property(pap, "rotation", Vector3(PI / 2, 0, 0), 1.2)
	w.tween_property(pap, "scale", Vector3.ONE * 0.8, 1.2)
	await espera(1.25)
	pap.visible = false; j.desenho_parede.visible = true
	var im := Pecas.placa(load("res://arte/bottom_c.png"), Vector2(0.9, 0.9))
	j.add_child(im)
	im.rotation.x = PI / 2; im.position = Vector3(-16.4, 6.2, -6.6)
	var preso := false
	while not preso:
		guia(im, im.position, j.desenho_parede.position + Vector3(0, 1.3, 0.1))
		await pega([im], 0.3)
		Som.toca("unha", 1.0)
		while m.segura:
			var dt: float = await quadro
			im.position = im.position.lerp(m.plano_z(-6.6), 1.0 - exp(-dt * 16.0))
			im.rotation.y = sin(Time.get_ticks_msec() * 0.01) * 0.1
			j.desenho_parede.rotation.z = lerpf(j.desenho_parede.rotation.z, 0.05 * sin(Time.get_ticks_msec() * 0.003), 0.05)
		var q := im.position - j.desenho_parede.position
		if absf(q.x) < 2.0 and absf(q.y) < 1.6:
			preso = true
			im.position.z = -6.66; im.rotation.y = 0
			Som.toca("iman", 1.0); m.treme(0.4, 0.04); j.quica(im, 0.2)
		else: Som.toca("iman", 0.5)
	Plataforma.conquista("PRIMEIRO_DESENHO")
	j.hud.mostra("")
	await espera(1.0)
	j.vai("sobras", 1.3)
	anda(bowl, Vector3(-7.4, 0, 0.6), 0.8)
	await espera(1.2)
	j.set_meta("sobras", sob)
# ---------------------------------------------------------------- 11. lavar
var esp: Node3D
var agua: MeshInstance3D
var bico: MeshInstance3D
var _pb := Vector3(-36.0, 2.2, -2.6)
func lavar() -> void:
	var sob: Array = j.get_meta("sobras") if j.has_meta("sobras") else []
	if not sob.is_empty():
		j.vai("sobras", 0.6)
		j.hud.mostra("SOBRAS")
		await leva_ate(sob, bowl.position, 2.4, func(n: Node3D) -> void: n.reparent(j); await no_lixo(n))
	for c in j.cx.get_children():
		if c is MeshInstance3D and c.mesh is BoxMesh:
			var t := j.create_tween()
			t.tween_property(c, "position:y", 1.6, 0.2); t.tween_property(c, "scale", Vector3.ZERO, 0.2)
	Plataforma.conquista("RASPOU_O_POTE")
	# leva para a pia
	pote.reparent(j)
	j.tampa.reparent(j)
	j.vai("pia", 1.8)
	anda(j.cx, Vector3(-36.0, -2.05, 0.1), 1.5)
	anda(j.tampa, Vector3(-24.5, 0.6, 3.2), 1.2, Vector3(-PI, 0, 0))
	anda(pote, Vector3(-27.6, 0, 6.0), 1.2)
	esp = Node3D.new(); j.add_child(esp)
	esp.add_child(Pecas.criar("esponja")); esp.position = Vector3(-43.4, 0, 2.0)
	var esb := espuma(46, 0.62)
	esb.name = "sabao"; esb.position.y = 0.66; esb.scale = Vector3.ZERO; esp.add_child(esb)
	var det := poe("detergente", Vector3(-43.6, 0, -2.0))
	var reg := poe("registro", Vector3(-33.8, 0, -5.4))
	var col := poe("registro", Vector3(-36.0, 0, -5.8)); col.scale = Vector3(1.1, 1.0, 1.1); col.visible = false
	bico = MeshInstance3D.new(); j.add_child(bico)
	bico.material_override = Pecas.material("torneira").duplicate()
	var bm := bico.material_override as StandardMaterial3D
	bm.albedo_texture = null; bm.normal_enabled = false; bm.albedo_color = Color(0.82, 0.84, 0.86); bm.metallic_texture = null; bm.metallic = 0.85; bm.roughness_texture = null; bm.roughness = 0.2
	agua = MeshInstance3D.new(); agua.material_override = liquido(Color(0.86, 0.95, 1.0, 0.62)); agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; agua.visible = false
	j.add_child(agua)
	mangueira(_pb)
	await espera(1.7)
	Som.toca("assenta", 0.8)
	j.hud.mostra("DETERGENTE")
	var casa := det.position
	var sab := [0.0]
	while sab[0] < 1.0:
		guia(det, meio_de(det), esp.position + Vector3(-0.2, 1.4, -0.4), 1.6)
		await pega([det])
		var ac := [0.0]
		await leva(det, 1.6, func(dt: float) -> bool:
			var ok: bool = Vector2(_mira.x - esp.position.x, _mira.z - esp.position.z).length() < 2.2 and sab[0] < 1.0
			det.rotation.z = lerpf(det.rotation.z, 2.4 if ok else 0.0, 1.0 - exp(-dt * 7.0))
			if ok: det.position = det.position.lerp(esp.position + Vector3(1.6, 2.9, 0), 1.0 - exp(-dt * 8.0))
			if ok and det.rotation.z > 2.0:
				sab[0] += dt / 1.1; ac[0] += dt
				det.scale = Vector3(1.0 - 0.10 * sin(sab[0] * PI), 1, 1)
				esb.scale = Vector3(1.25, 1.0, 0.85) * minf(1.0, sab[0])
				if ac[0] > 0.24: ac[0] = 0.0; Som.toca("esguicho", 1.0)
			return ok)
		det.scale = Vector3.ONE
		anda(det, casa, 0.35, Vector3.ZERO)
	Som.toca("espuma", 1.0); j.quica(esp, 0.2)
	j.hud.mostra("TORNEIRA")
	guia(reg, meio_de(reg))
	await pega([reg], 0.4)
	Som.toca("registro", 1.0)
	j.create_tween().tween_property(reg, "rotation:y", -1.6, 0.35)
	await espera(0.3)
	agua.visible = true; mangueira(_pb)
	Som.laco("torneira", 0.8)
	await lava(j.cx, j.base, 0)
	anda(j.cx, Vector3(-23.5, 0.62, -1.4) + Vector3(0, 0, 0.6), 0.9)
	await espera(0.4)
	anda(j.tampa, Vector3(-36.0, -0.9, 3.0), 0.8, Vector3(-PI, 0, 0))
	await espera(0.8)
	await lava(j.tampa, j.tampa_m, 2)
	anda(j.tampa, Vector3(-23.5, 1.9, 3.6), 0.9)
	await espera(0.4)
	anda(pote, Vector3(-36.0, -2.1, 0.2), 0.7)
	await espera(0.7)
	await lava(pote, pote.get_child(0), 4)
	for i: int in [0, 2, 4, 7]: Som.nota(i, 0.8); await espera(0.26)
	j.hud.mostra("FECHA_TORNEIRA")
	guia(reg, meio_de(reg))
	await pega([reg], 0.4)
	Som.toca("registro", 1.0); Som.laco("torneira", 0.0); agua.visible = false
	j.create_tween().tween_property(reg, "rotation:y", 0.0, 0.3)
	for i in 3: await espera(0.25 + i * 0.12); Som.toca("gota", 0.9 - i * 0.2)
	anda(pote, Vector3(-18, 0, 5.0), 0.8)
	anda(esp, Vector3(-43.4, 0, 2.0), 0.4)
func espuma(n: int, r: float) -> MultiMeshInstance3D: ## bolhinhas de verdade
	var o := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var e := SphereMesh.new()
	e.radial_segments = 14; e.rings = 7
	mm.mesh = e; mm.instance_count = n
	for i in n:
		var a := i * 2.39996
		var d := r * sqrt(float(i) / n)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.16, 0.42)), Vector3(cos(a) * d, randf_range(0.0, 0.16) * (1.3 - d / r), sin(a) * d)))
	o.multimesh = mm
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.96, 0.99, 1.0); s.roughness = 0.12; s.emission_enabled = true; s.emission = Color(0.9, 0.96, 1.0); s.emission_energy_multiplier = 0.12
	o.material_override = s
	return o
func mangueira(p: Vector3) -> void:
	var a := Vector3(-36.0, 0.0, -5.8)
	var pts := PackedVector3Array()
	for i in 19:
		var t := i / 18.0
		pts.append(a.bezier_interpolate(a + Vector3(0, 6.5, 0), p + Vector3(0, 5.0, 0), p, t))
	bico.mesh = tubo(pts, 0.21)
	if agua.visible:
		var y := -1.9
		agua.mesh = tubo(PackedVector3Array([p, p.lerp(Vector3(p.x, y, p.z), 0.5), Vector3(p.x, y, p.z)]), 0.15)
func lava(no: Node3D, me: MeshInstance3D, nota: int) -> void:
	var ma: Mascara = me.get_meta("masc")
	j.hud.mostra("ESFREGA")
	var topo := me.global_position.y + 0.5
	var total := maxf(ma.soma(0), 1.0)
	var conf := 0.0
	var tq := 0.0
	while true: # esfregar
		var alvo := me.global_transform * ma.maior(0)
		j.guia = {"no": esp, "de": meio_de(esp), "para": Vector3(alvo.x, topo, alvo.z), "esfrega": true}
		await pega([esp], 0.3)
		Som.toca("espuma", 0.8)
		var ok := false
		var dif := esp.global_position - m.plano(topo); dif.y = 0
		while m.segura and not ok:
			var dt: float = await quadro
			dif = dif.lerp(Vector3.ZERO, 0.12)
			var p := m.plano(topo) + dif
			var v := (p - esp.global_position)
			esp.global_position = esp.global_position.lerp(p + Vector3(0, 0.15, 0), 1.0 - exp(-dt * 18.0))
			esp.scale = Vector3(1.05, 0.80, 1.05)
			var l := me.to_local(esp.global_position)
			var dentro := absf(l.x - ma.centro.x) < ma.meio.x + 0.5 and absf(l.z - ma.centro.y) < ma.meio.y + 0.5
			var f := clampf(v.length() * 1.6, 0.0, 1.0) if dentro else 0.0
			Som.laco("esfrega", f * 0.9)
			if f > 0.03:
				ma.pincel(l, 1.05, Vector3(0.0, 0.95, -1), minf(1.0, dt * (4.0 + 13.0 * f)))
				ma.manda()
				tq += dt * f
				if tq > 0.20: tq = 0.0; Som.toca("espuma", 0.6)
			conf += dt
			if conf > 0.2:
				conf = 0.0
				alvo = me.global_transform * ma.maior(0)
				j.guia["para"] = Vector3(alvo.x, topo, alvo.z)
				ok = ma.soma(0) < total * 0.05
		Som.laco("esfrega", 0.0)
		esp.scale = Vector3.ONE
		if ok: break
	ma.tudo(0, 0.0); ma.manda()
	Som.toca("espuma", 1.0)
	anda(esp, Vector3(-43.4, 0, 2.0), 0.4)
	while m.segura: await quadro
	j.hud.mostra("ENXAGUA")
	total = maxf(ma.soma(1), 1.0)
	var feito := false
	while not feito: # enxaguar com a mangueirinha da torneira
		var alvo := me.global_transform * ma.maior(1)
		j.guia = {"no": bico, "de": _pb, "para": Vector3(alvo.x, _pb.y, alvo.z), "esfrega": true}
		await pega([bico, agua], 0.5)
		while m.segura and not feito:
			var dt: float = await quadro
			var p := m.plano(2.2)
			p = Vector3(clampf(p.x, -41.5, -30.5), 2.2, clampf(p.z, -3.8, 3.8))
			_pb = _pb.lerp(p, 1.0 - exp(-dt * 11.0))
			mangueira(_pb)
			var l := me.to_local(Vector3(_pb.x, topo, _pb.z))
			var dentro := absf(l.x - ma.centro.x) < ma.meio.x and absf(l.z - ma.centro.y) < ma.meio.y
			Som.laco("enxague", 0.8 if dentro else 0.0)
			if dentro: ma.pincel(l, 1.45, Vector3(-1, 0.0, 0.95), minf(1.0, dt * 9.0)); ma.manda()
			conf += dt
			if conf > 0.2:
				conf = 0.0
				alvo = me.global_transform * ma.maior(1)
				j.guia["para"] = Vector3(alvo.x, _pb.y, alvo.z)
				feito = ma.soma(1) < total * 0.05
		Som.laco("enxague", 0.0)
	ma.tudo(1, 0.0); ma.tudo(2, 0.9); ma.manda()
	while m.segura: await quadro
	var s := me.material_override as ShaderMaterial
	j.create_tween().tween_method(func(x: float) -> void: s.set_shader_parameter("brilho", x), -1.4, 1.4, 0.7)
	Som.nota(nota, 1.0); m.treme(0.2, 0.1)
	j.create_tween().tween_property(self, "_pb", Vector3(-36.0, 2.2, -2.6), 0.4)
	await espera(0.42)
	mangueira(_pb)
	await espera(0.35)
# ---------------------------------------------------------------- 12. guardar
func enxuga(pn: PanoDobra, me: MeshInstance3D) -> void:
	var ma: Mascara = me.get_meta("masc")
	var topo := me.global_position.y + (1.35 if me == j.base else 0.9)
	var casa := pn.position
	var total := maxf(ma.soma(2), 1.0)
	var ok := false
	var conf := 0.0
	var ac := 0.0
	while not ok:
		var alvo := me.global_transform * ma.maior(2)
		j.guia = {"no": pn, "de": meio_de(pn), "para": Vector3(alvo.x, topo, alvo.z), "esfrega": true}
		await pega([pn], 0.3)
		Som.toca("pano", 1.0)
		while m.segura and not ok:
			var dt: float = await quadro
			var a := pn.global_position
			pn.global_position = a.lerp(m.plano(topo) + Vector3(0, 0.1, 0), 1.0 - exp(-dt * 15.0))
			var d := a.distance_to(pn.global_position)
			pn.rotation.y += d * 0.05
			var l := me.to_local(pn.global_position)
			if absf(l.x - ma.centro.x) < ma.meio.x + 0.4 and absf(l.z - ma.centro.y) < ma.meio.y + 0.4:
				ac += d
				ma.pincel(l, 1.35, Vector3(-1, -1, 0.0), minf(1.0, dt * 11.0)); ma.manda()
				if ac > 0.55: ac = 0.0; Som.toca("pano", clampf(0.4 + d * 3.0, 0.4, 1.0))
			conf += dt
			if conf > 0.2:
				conf = 0.0
				alvo = me.global_transform * ma.maior(2)
				j.guia["para"] = Vector3(alvo.x, topo, alvo.z)
				ok = ma.soma(2) < total * 0.05
	ma.tudo(2, 0.0); ma.manda()
	while m.segura: await quadro
	var s := me.material_override as ShaderMaterial
	j.create_tween().tween_method(func(x: float) -> void: s.set_shader_parameter("brilho", x), -1.4, 1.4, 0.6)
	Som.nota(5, 0.7)
	anda(pn, casa, 0.35)
	await espera(0.4)
func guardar() -> void:
	j.vai("escorre", 1.4)
	j.hud.mostra("SECA")
	var pn := PanoDobra.new()
	j.add_child(pn)
	pn.scale = Vector3.ONE * 0.55
	(pn.material_override as ShaderMaterial).set_shader_parameter("cor2", Color(0.36, 0.64, 0.60))
	pn.position = Vector3(-29.6, 0.05, 3.8)
	# base e tampa molhadas no balcao da frente
	anda(j.cx, Vector3(-23.5, 0.62, 0.6), 0.5)
	j.tampa.visible = false; pote.visible = false
	await espera(1.2)
	await enxuga(pn, j.base)
	anda(j.cx, Vector3(-23.5, 0.0, 14.0), 0.5)
	j.tampa.visible = true
	j.tampa.position = Vector3(-23.5, 0.65, 14.0); j.tampa.rotation = Vector3(PI, 0, 0)
	anda(j.tampa, Vector3(-23.5, 0.75, 3.5), 0.5)
	await espera(0.55)
	await enxuga(pn, j.tampa_m)
	anda(j.tampa, Vector3(-23.5, 0.75, 14.0), 0.4)
	anda(pn, Vector3(-33, 0.05, 9), 0.4)
	await espera(0.45)
	j.hud.mostra("ESCORRE")
	# monta tudo no balcao da esquerda e o jogador coloca no escorredor
	j.cx.position = Vector3(-14.0, 0, 14); j.cx.rotation = Vector3.ZERO
	j.tampa.position = Vector3(-14.5, 0.1, 14); j.tampa.rotation = Vector3.ZERO
	pote.visible = true
	j.olha(Vector3(-19.6, 0, 1.6) + Jogo.INCL * 1.18, Vector3(-19.6, 0, 1.6), 27.0, 0.6)
	anda(j.cx, Vector3(-14.6, 0, 1.0), 0.6)
	await espera(0.7)
	await leva_ate([j.cx], Vector3(-23.5, 0, 0.6), 3.4, func(n: Node3D) -> void:
		anda(n, Vector3(-23.5, 2.0, -1.4), 0.3, Vector3(-1.15, 0, 0))
		await espera(0.3); Som.toca("assenta", 1.0); Som.toca("lixo", 0.35, 1.3))
	anda(j.tampa, Vector3(-14.6, 0.1, -1.0), 0.5)
	await espera(0.55)
	await leva_ate([j.tampa], Vector3(-23.5, 0, 0.6), 3.4, func(n: Node3D) -> void:
		anda(n, Vector3(-23.5, 4.4, -1.0), 0.3, Vector3(0.95, 0, 0))
		await espera(0.3); Som.toca("assenta", 0.9); Som.toca("lixo", 0.35, 1.5))
	anda(pote, Vector3(-14.6, 0, 1.4), 0.4)
	await espera(0.45)
	await leva_ate([pote], Vector3(-23.5, 0, 0.6), 4.4, func(n: Node3D) -> void:
		anda(n, Vector3(-26.1, 1.75, 2.6), 0.3, Vector3(PI, 0, 0))
		await espera(0.3); Som.toca("pote", 1.0))
	pn.queue_free()
	await espera(0.5)
	# noite: apaga a luz
	j.olha(Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0, 1.8)
	var t := j.create_tween()
	t.tween_method(j.hora, 0.76, 0.97, 2.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.48); lamp.light_energy = 0.0; lamp.omni_range = 34; lamp.position = Vector3(1, 13.5, 2.0); lamp.shadow_enabled = false
	j.add_child(lamp)
	j.create_tween().tween_property(lamp, "light_energy", 7.0, 1.6)
	var fio := Node3D.new(); j.add_child(fio)
	fio.position = Vector3(4.2, 11.0, -1.0)
	var cor := MeshInstance3D.new(); cor.mesh = tubo(PackedVector3Array([Vector3(0, 9, 0), Vector3(0, 4, 0), Vector3(0, 0.3, 0)]), 0.035); cor.material_override = (Pecas.caixa(Vector3.ONE, Color(0.95, 0.90, 0.78)).material_override); fio.add_child(cor)
	var bola := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.34; sp.height = 0.68; bola.mesh = sp; bola.material_override = (Pecas.caixa(Vector3.ONE, Color(0.87, 0.33, 0.26), 0.35).material_override); fio.add_child(bola)
	Som.laco("amb_passaros", 0.0)
	await espera(1.9)
	j.hud.mostra("LUZ")
	while true:
		guia(bola, bola.global_position, bola.global_position + Vector3(0, -2.6, 0))
		await pega([bola], 0.4)
		var y0 := m.plano_z(-1.0).y
		var p := 0.0
		while m.segura and p < 0.95:
			var dt: float = await quadro
			p = lerpf(p, clampf((y0 - m.plano_z(-1.0).y) / 1.6, 0.0, 1.0), 1.0 - exp(-dt * 12.0))
			fio.position.y = 11.0 - p * 0.9
		j.create_tween().tween_property(fio, "position:y", 11.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if p >= 0.95: break
	Som.toca("interruptor", 1.0); m.treme(0.4, 0.04)
	j.create_tween().tween_property(lamp, "light_energy", 0.0, 0.12)
	j.hud.escurece(0.34, 0.12)
	j.hud.mostra("")
	await espera(1.6)
	for i: int in [0, 1, 2, 3]: Som.nota(i, 0.55); await espera(0.55)
func fim() -> void:
	Plataforma.conquista("PRIMEIRO_DIA")
	j.hud.mostra("FIM")
	if j.arg.has("robo"):
		print("ROBO TERMINOU A FASE")
		if not OS.has_feature("web"): await espera(3.0); get_tree().quit(0); return
	var qual: String = await j.hud.escolhe_lancheira(j.fase.lancheiras)
	Salvo.zera_fase()
	Salvo.dados.lancheira = qual
	Salvo.grava()
	j.hud.recarrega()
# ---------------------------------------------------------------- retomar de uma etapa salva
func arruma(n: int) -> void:
	Som.ligado = false
	bowl.position = Vector3(-17.5, 0, -2.6) if n >= 3 else bowl.position
	for t in j.travas: t.rotation.x = 1.86
	j.tampa.rotation.x = -1.90
	if n == 1: await toque_inicial(); return
	bolachas()
	for i in 4:
		var p := Vector3(-10.6 + i * 1.2, 0, -3.7)
		nova("estrela", poe("estrela", p), 2, 2, 1, p)
	pote = faz_pote(Vector3(-5.1, 0, -3.7), true)
	nova("iogurte", pote, 4, 4, 3, pote.position)
	garrafa = faz_garrafa(Vector3(-2.2, 0, -5.4), true)
	var b := Banana.new(0, 9, false)
	j.add_child(b); b.position = Vector3(-7.2, 0.3, 0.5)
	var d := nova("banana", b, 9, 3, 2, b.position); d.ini = 0; d.fim = 9
	if n == 2: pega_faca(); await toque_inicial(); return
	parte(d, 5, false)
	var ps: Array = []
	for x in pecas: ps.append({"id": x.id, "w": x.w, "h": x.h, "alt": x.alt, "fragil": x.fragil})
	var r := grade.resolve(ps)
	for x in pecas:
		x.rot = r[x.id].rot
		(x.no as Node3D).rotation.y = -x.rot * PI / 2
	pecas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return r[x.id].base < r[y.id].base)
	for x in pecas: poe_na(x, r[x.id], true)
	tabua.position.z = -15
	if n == 3: tabua.position.z = 0.3; await toque_inicial(); return
	var g := PanoDobra.new()
	g.dobras = [[Vector3(0, 0, 0.25), Vector3(0, 0, 1), 1.0], [Vector3(0, 0, -0.45), Vector3(0, 0, 1), 1.0], [Vector3(0, 0, -1.45), Vector3(0, 0, -1), 1.0]]
	g.refaz(); j.add_child(g); g.position = Vector3(-7.4, 0, -3.0); trouxa = g
	if n >= 5:
		j.tampa.rotation.x = 0
		for t in j.travas: t.rotation.x = 0
	if n >= 7 and Salvo.dados.bilhete:
		var im := Salvo.le_imagem("bilhete_01")
		if im:
			bilhete = bilhete_no(im); j.tampa.add_child(bilhete); bilhete.scale = Vector3.ONE * 0.36; bilhete.position = Vector3(1.6, 0.56, 3.4)
	if n >= 8:
		for x: Node3D in [garrafa, trouxa]: x.position = j.mochila.position + Vector3(0, 1, 0)
		j.cx.visible = false
		j.mochila.ziper = 1.0; j.mochila.refaz()
	if n >= 9: j.hora(0.76)
	if n >= 10:
		j.desenho_parede.visible = true
		j.cx.visible = true
		for t in j.travas: t.rotation.x = 1.86
		j.tampa.rotation.x = -1.90
		if bilhete: bilhete.visible = false
		j.set_meta("sobras", monta_sobras())
		bowl.position = Vector3(-7.4, 0, 0.6)
	if n >= 11:
		for x: Node3D in j.get_meta("sobras"): x.queue_free()
		for x in j.cx.get_children():
			if x is MeshInstance3D and x.mesh is BoxMesh: x.queue_free()
		pote.reparent(j); j.tampa.reparent(j)
		for x: MeshInstance3D in [j.base, j.tampa_m, pote.get_child(0)]:
			var ma: Mascara = x.get_meta("masc")
			ma.tudo(0, 0.0); ma.tudo(2, 0.9); ma.manda()
		j.cx.position = Vector3(-23.5, 0.62, 0.6)
	await toque_inicial()
## no navegador o som so acorda depois de um toque
func toque_inicial() -> void:
	j.vai("abrir", 0.0)
	Som.liga()
