extends Node
## Joga a fase com os mesmos gestos do jogador, seguindo j.guia. --robo [--fotos=pasta] [--vel=1]
var j: Jogo
var v := 1.0
var _et := -1
var _n := 0
func _init(jogo: Jogo) -> void: j = jogo
func _ready() -> void:
	j.mao.robo = true
	v = float(j.arg.get("vel", "1"))
	if DisplayServer.get_name() == "headless": # sem janela a tela nasce quadrada e esconde defeitos de borda. --tela=1920x1080 testa outra proporcao
		var t := (j.arg.get("tela", "1280x800") as String).split("x")
		get_window().size = Vector2i(int(t[0]), int(t[1]))
	if j.arg.has("placa"): _placa(); return
	if j.arg.has("devolve"): _devolve(); return
	if j.arg.has("menu"): _menu(); return
	if j.arg.has("clique"): _clique(); return
	if j.arg.has("noites"): _noites(); return
	if j.arg.has("peitoril"): _peitoril(); return
	if j.arg.has("trombada"): _trombada(); return
	if j.arg.has("casa"): _casa(); return
	if j.arg.has("recarrega") and _voltas < 2: _recarrega()
	_roda()
	if j.arg.has("fotos"): _fotos()
	if j.arg.has("perf"): _perf() # sem o fiscal: ele custa uns milissegundos a cada 12 quadros, e a medida tem de ser so do jogo
	else: _vigia(); _ve_pisca()
	if j.arg.has("atalho"): _atalho()
	if j.arg.has("ate"): _ate(int(j.arg.ate))
	if j.arg.has("toca"): _toca()
	if j.arg.has("dedo"): _dedo()
	if j.arg.has("teto"): _teto()
	if j.arg.has("visita"): _visita()
	if j.arg.has("lugares"): _lugares()
	if j.arg.has("tigela"): _tigela()
func _tigela() -> void: ## --tigela: o que caiu na composteira, ja parado, fura a parede dela? Confere ponto por ponto da malha, e nao pelo corpo da fisica
	var b := j.etapas.bowl
	var fora := PackedFloat32Array() # raio de fora da tigela a cada decimo da altura
	fora.resize(24)
	var alto := b.mesh.get_aabb().size.y
	for p: Vector3 in b.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var k := clampi(int(p.y / alto * 23.0), 0, 23)
		fora[k] = maxf(fora[k], Vector2(p.x, p.z).length())
	for k in range(1, 23): # ela so se abre para cima. Onde a malha nao tem ponto do lado de fora, vale a reta entre os vizinhos
		if fora[k] >= fora[k - 1]: continue
		var c := range(k + 1, 24).filter(func(x: int) -> bool: return fora[x] >= fora[k - 1])
		fora[k] = lerpf(fora[k - 1], fora[c[0]], 1.0 / (c[0] - k + 1)) if not c.is_empty() else fora[k - 1]
	print("ROBO tigela por fora ", Array(fora).map(func(x: float) -> float: return snappedf(x, 0.01)))
	var pior := {}
	var onde := {}
	while is_inside_tree():
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree() or not is_instance_valid(b): return
		var l: Array = j.fis.c.keys().filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node).has_meta("no_lixo")) + b.get_children()
		for n: Node3D in l:
			var parou: bool = onde.has(n) and (onde[n] as Vector3).distance_to(n.global_position) < 0.01
			onde[n] = n.global_position
			if not parou: continue
			var ms: Array = n.find_children("*", "MeshInstance3D", true, false)
			if n is MeshInstance3D: ms.append(n)
			for m: MeshInstance3D in ms:
				if not m.is_visible_in_tree() or m.mesh == null: continue
				var ps: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var gr: Variant = (m.material_override as ShaderMaterial).get_shader_parameter("grupo") if m.material_override is ShaderMaterial else null
				var t := b.global_transform.affine_inverse() * m.global_transform
				for i in range(0, ps.size(), maxi(1, ps.size() / 900)):
					if gr != null and absf(angle_difference(atan2(ps[i].x, ps[i].y), atan2(Ovo.rumo(gr).x, Ovo.rumo(gr).y))) > PI / 3: continue
					var p := t * ps[i]
					var d := -p.y if p.y < 0.0 else 0.0 if p.y > alto else Vector2(p.x, p.z).length() - fora[clampi(int(p.y / alto * 23.0), 0, 23)]
					var nome := "%s (%s)" % [n.name, n.get_meta("tipo", "")]
					if d > pior.get(nome, 0.02): pior[nome] = d; print("FURA a tigela na etapa ", j.etapa + 1, ": ", nome, " ", snappedf(d, 0.01), " na altura ", snappedf(p.y, 0.01), " ", m.mesh.resource_name)
func _lugares() -> void: ## --lugares: cada coisa da bancada cabe de volta onde estava? Se nao, ao ser solta ela iria parar longe
	for i in 40: await get_tree().physics_frame
	var ruim := 0
	for n: Node3D in j.fis.c.keys():
		if not Etapas.BALCAO.has_point(Vector2(n.global_position.x, n.global_position.z)): continue
		if n.has_meta("chao") or n == j.etapas.mesa.get("faca") or n in j.etapas.mesa.get("fatias", []) or n.has_meta("tipo"): continue # estas nunca passam por aqui
		if n.name in ["peneira", "panela", "panelinha"] and n.global_position.y > 0.1: print("  apoiado ", n.name, ": volta sozinho para cima do que o segura"); continue # no pires e no fogareiro
		var q := j.fis.vaga(n, n.global_position, Etapas.BALCAO)
		var d := Vector2(q.x - n.global_position.x, q.z - n.global_position.z).length()
		print("  lugar ", n.name, " em ", n.global_position.snappedf(0.01), " tamanho ", j.fis.caixa(n).size.snappedf(0.01), " volta a ", snappedf(d, 0.01))
		if d > 0.3: ruim += 1; print("FALHA lugar apertado: ", n.name, " iria para ", q.snappedf(0.1))
	print("ROBO TERMINOU lugares: ", ruim, " apertados"); get_tree().quit(1 if ruim > 0 else 0)
static var _voltas := 0
func _recarrega() -> void: ## --recarrega=segundos: troca lingua e lancheira no meio do jogo, duas vezes, e segue jogando
	_voltas += 1
	await get_tree().create_timer(float(j.arg.recarrega)).timeout
	Salvo.dados.lancheira = ["quatro", "colunas"][_voltas - 1]
	if j.arg.has("troca"): Salvo.zera_fase(); Salvo.dados.fase = int(j.fase.id) % Salvo.FASES + 1 # --troca: alem disso, passa para o dia seguinte, e do ultimo volta ao primeiro
	TranslationServer.set_locale(["en", "pt_BR"][_voltas - 1])
	print("ROBO recarrega com ", Salvo.dados.lancheira, " no dia ", Salvo.dados.fase, ", nos soltos ", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	j.hud.recarrega()
func _casa() -> void: ## --casa: nenhuma coisa da cozinha encosta na outra. So diz tudo com um progresso de verdade guardado: o mel, o barco e o feijao so existem depois dos dias deles
	for i in 40: await get_tree().physics_frame
	var l: Array = j.fis.c.keys().filter(func(n: Variant) -> bool: return is_instance_valid(n) and (j.fis.c[n].corpo as RigidBody3D).mass == 8.0)
	var ruim := 0
	for n: Node3D in l:
		for s in (j.fis.c[n].corpo as Node).get_children():
			if not s is CollisionShape3D: continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = (s as CollisionShape3D).shape; qp.transform = (s as CollisionShape3D).global_transform
			qp.margin = 0.05; qp.exclude = [(j.fis.c[n].corpo as RigidBody3D).get_rid()]
			for x: Dictionary in j.fis.get_world_3d().direct_space_state.intersect_shape(qp, 8):
				if (x.collider as Node).has_meta("no") and x.collider.get_meta("no") in l: ruim += 1; print("FALHA ", n.name, " em ", n.global_position.snappedf(0.01), " encosta em ", x.collider.get_meta("no").name, " em ", (x.collider.get_meta("no") as Node3D).global_position.snappedf(0.01))
	print("ROBO TERMINOU casa: ", l.size(), " coisas (", ", ".join(l.map(func(n: Node3D) -> String: return n.name)), "), ", ruim, " encostadas"); get_tree().quit(1 if ruim > 0 else 0)
func _trombada() -> void: ## --trombada --etapa=2: poe cada alimento no mesmissimo ponto de outro, e face com face, e puxa. Nessas horas o motor as vezes responde um numero invalido, e o objeto sumiria da mao
	for i in 60: await get_tree().physics_frame
	var ps: Array = j.etapas.pecas.map(func(d: Dictionary) -> Node3D: return d.no)
	var casas: Array = ps.map(func(n: Node3D) -> Transform3D: return n.global_transform)
	for n: Node3D in ps: j.fis.modo(n, Fisica.FIXO)
	var ruim := 0
	var vezes := 0
	var normais := 0
	for ia in ps.size(): for ib in ps.size():
		if ia == ib: continue
		var a: Node3D = ps[ia]
		var b: Node3D = ps[ib]
		var ca := j.fis.caixa(a)
		var cb := j.fis.caixa(b)
		var face := Vector3((ca.size.x + cb.size.x) * 0.5, (ca.size.y + cb.size.y) * 0.5, (ca.size.z + cb.size.z) * 0.5)
		for de: Vector3 in [Vector3.ZERO, Vector3(face.x, 0, 0), Vector3(0, 0, face.z), Vector3(0, face.y, 0), Vector3(0.0001, 0, 0)]:
			for solta: bool in [false, true]: # o outro parado, ou solto no balcao
				vezes += 1
				a.global_transform = casas[ib]; b.global_transform = casas[ib]
				a.global_position += de
				await get_tree().physics_frame
				j.fis.modo(a, Fisica.MAO)
				if solta: j.fis.modo(b, Fisica.SOLTO)
				for i in 4:
					j.fis.puxa(a, b.global_position + (Vector3.ZERO if i < 2 else Vector3(-de.x, 0, -de.z) if de != Vector3.ZERO else Vector3(1, 0, 0)))
					var co: RigidBody3D = j.fis.c[a].corpo
					var ba := co.move_and_collide(co.linear_velocity / 120.0, true, 0.02, true, 4)
					if ba: for k in ba.get_collision_count(): if not ba.get_normal(k).is_finite() or not ba.get_travel().is_finite(): normais += 1
					await get_tree().physics_frame
					await q()
					for n: Node3D in [a, b]:
						if n.global_position.is_finite() and (j.fis.c[n].corpo as RigidBody3D).linear_velocity.is_finite(): continue
						ruim += 1; print("FALHA sumiu ", n.name, " na trombada de ", a.name, " com ", b.name, " a ", de, " solto=", solta); break
				j.fis.modo(a, Fisica.FIXO); j.fis.modo(b, Fisica.FIXO)
				a.global_transform = casas[ia]; b.global_transform = casas[ib]
	# em massa e sem esperar a fisica: lugares redondos em volta dos outros, da lancheira e do balcao, e passos que terminam exatamente na face
	seed(7)
	var tentou := 0
	var exemplos := []
	for n: Node3D in ps: j.fis.modo(n, Fisica.FIXO)
	await get_tree().physics_frame
	for a: Node3D in ps:
		j.fis.modo(a, Fisica.MAO)
		var co: RigidBody3D = j.fis.c[a].corpo
		for i in 2500:
			var alvo: Node3D = ([j.base] + ps).pick_random()
			var passo: float = [1.0, 0.5, 0.25, 0.1, 0.01].pick_random()
			var p := alvo.global_position + (Vector3(randf_range(-4, 4), randf_range(-0.2, 1.6), randf_range(-3, 3)) if i % 3 else Vector3.ZERO)
			p = (p / passo).round() * passo
			if i % 4 == 0: p.y = 0.0 # exatamente no balcao
			var v := Vector3([-1.0, 0.0, 1.0].pick_random(), [-1.0, 0.0, 0.0].pick_random(), [-1.0, 0.0, 1.0].pick_random()) * float([0.0, 0.02, 0.1, 0.25, 0.8].pick_random())
			co.global_transform = Transform3D(Basis(Vector3.UP, (randi() % 4) * PI / 2), p)
			var ba := co.move_and_collide(v, true, 0.02, true, 4)
			tentou += 1
			if ba == null: continue
			for k in ba.get_collision_count():
				if ba.get_normal(k).is_finite() and ba.get_travel().is_finite() and ba.get_normal(k).length_squared() > 0.5: continue
				normais += 1
				if exemplos.size() < 6: exemplos.append("%s em %s passo %s contra %s: direcao %s, andou %s" % [a.name, p, v, (ba.get_collider(k) as Node).get_meta("no").name if ba.get_collider(k).has_meta("no") else "balcao", ba.get_normal(k), ba.get_travel()])
		j.fis.modo(a, Fisica.FIXO)
	for x: String in exemplos: print("  invalido: ", x)
	# e se acontecer mesmo assim: a peca com velocidade invalida tem de continuar na mao
	var a0: Node3D = ps[0]
	a0.global_transform = casas[0]
	await get_tree().physics_frame
	j.fis.modo(a0, Fisica.MAO)
	for i in 20:
		j.fis.puxa(a0, casas[0].origin + Vector3(0, 1.5, 0))
		if i == 8: (j.fis.c[a0].corpo as RigidBody3D).linear_velocity = Vector3(NAN, 0, 0)
		if i == 14: j.fis.puxa(a0, Vector3(0, NAN, 0))
		await get_tree().physics_frame
		await q()
		if not a0.global_position.is_finite(): ruim += 1; print("FALHA sumiu com velocidade invalida, passo ", i); break
	if a0.global_position.distance_to(casas[0].origin + Vector3(0, 1.5, 0)) > 0.6: ruim += 1; print("FALHA nao voltou para a mao: ", a0.global_position)
	print("ROBO TERMINOU trombada: ", vezes, " trombadas e ", tentou, " passos exatos, ", normais, " respostas invalidas do motor, ", ruim, " objetos perdidos"); get_tree().quit(1 if ruim > 0 else 0)
func _devolve() -> void: ## --devolve --etapa=2: erra o encaixe de cada alimento em cada vao e confere que ele volta sem atravessar nada
	for i in 90: await get_tree().physics_frame
	var ruim := 0
	var n := 0
	var custo := {} # escolher o caminho acontece num quadro so: nao pode travar
	for d: Dictionary in j.etapas.pecas:
		var no: Node3D = d.no
		for v in (j.fase.compartimentos as Array).size() * 2: # no meio do vao e encostado na tampa aberta
			var k: Dictionary = j.fase.compartimentos[v / 2]
			var casa := no.global_position
			j.fis.modo(no, Fisica.FIXO)
			for i in 14: no.global_position.y += 0.12; await get_tree().physics_frame # sai por cima, como na mao: arrancada de um quadro para o outro, ela arremessaria quem encosta nela
			no.global_position = Vector3(k.x, 1.5, k.z - (0.6 if v % 2 else 0.0))
			while j.fis.toca(no, no.global_position): no.global_position.z += 0.1 # quem esta na mao tambem nao entra na tampa
			for i in 2: await get_tree().physics_frame
			var t0 := Time.get_ticks_usec()
			j.etapas.volta(no, casa)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			custo[d.tipo] = maxf(custo.get(d.tipo, 0.0), ms)
			var viu := {}
			for i in 110:
				await get_tree().physics_frame
				for x: String in j.fis.cruzados(0.14):
					if not viu.has(x.get_slice(" ", 2)): viu[x.get_slice(" ", 2)] = 1; ruim += 1; print("SOBREPOE volta de ", d.tipo, " vao ", snappedf(k.x, 0.1), ",", snappedf(k.z, 0.1), ": ", x, " em ", j.fis.onde.snappedf(0.1))
			n += 1
	print("ROBO TERMINOU devolve: ", n, " voltas, ", ruim, " cruzamentos, pior escolha de caminho em ms ", custo); get_tree().quit(1 if ruim > 0 else 0)
func _clique() -> void: ## --clique: eventos de mouse de verdade. O toque que comeca e acaba no mesmo quadro (touchpad, computador lento) e o que demora parado tambem abrem a trava
	while j.guia.is_empty() or j.camera_anda(): await q()
	j.mao.robo = false
	var ruim := 0
	for k in 2:
		var p := j.na_tela(j.etapas.meio_de(j.travas[k]))
		var e := InputEventMouseMotion.new()
		e.position = p; get_viewport().push_input(e, true)
		await q(); await q()
		for b: bool in [true, false]:
			var c := InputEventMouseButton.new()
			c.button_index = MOUSE_BUTTON_LEFT; c.pressed = b; c.position = p
			get_viewport().push_input(c, true)
			if b and k == 1: await get_tree().create_timer(1.2).timeout
		var t := 0.0
		while t < 1.5 and not j.travas[k].solta: t += await q()
		if not j.travas[k].solta: ruim += 1; print("FALHA a trava ", k, " nao abriu com o toque ", ["rapido", "demorado"][k])
	print("ROBO TERMINOU clique: ", ruim, " perdidos"); get_tree().quit(1 if ruim > 0 else 0)
func _menu() -> void: ## --menu [--fotos=pasta]: vai direto ao fim do dia, abre e fecha a escolha dos dias, e segue para amanha
	if _voltas > 0: # amanheceu
		print("ROBO TERMINOU menu: amanheceu no dia ", int(Salvo.dados.fase), " com a lancheira ", Salvo.dados.lancheira, ", etapa ", int(Salvo.dados.etapa)); get_tree().quit(0)
		return
	await get_tree().create_timer(1.0).timeout
	j.hora(1.0); j.olha(Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0, 0.0)
	j.etapas.fim()
	await get_tree().create_timer(1.5).timeout
	await _retrato("menu")
	var noite := _botoes()
	j.hud.escolhe_dia()
	await get_tree().create_timer(0.5).timeout
	await _retrato("dias")
	var dias := _botoes()
	print("ROBO noite ", noite, " | dias ", dias)
	_toca_botao("VOLTAR")
	await get_tree().create_timer(0.3).timeout
	if _botoes() != noite or dias.size() < 3 + Salvo.FASES + 1: print("FALHA o fim do dia nao voltou como estava: ", _botoes())
	_voltas = 1
	_toca_botao("ATE_AMANHA")
func _botoes() -> Array: return j.hud.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.length() > 3).map(func(b: Button) -> String: return b.text)
func _toca_botao(chave: String) -> void:
	for b: Button in j.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == tr(chave): b.pressed.emit(); return
	print("FALHA sem o botao ", chave)
func _retrato(nome: String) -> void:
	if not j.arg.has("fotos"): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [j.arg.fotos, nome], 0.9)
func _peitoril() -> void: ## --peitoril --fase=2 ou 3 --etapa=11: leva o barco (ou o vidro do feijao) por varios caminhos, com o outro ja no peitoril, e confere que um nao entra no outro
	var sol := int(j.fase.id) == 3
	await get_tree().create_timer(1.0).timeout
	j.olha(Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0, 0.0)
	await get_tree().create_timer(0.3).timeout
	var pontos: PackedVector3Array = Barco._malha().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ruim := 0
	var n := 0
	for x: float in ([-5.8, -4.2, -2.5, -0.6, 1.0, 2.6, 4.2] if sol else [-3.5, -2.5, -1.0, 0.5, 2.0, 3.8]):
		var mora: Node3D = Barco.new(null) if sol else Vidro.new(0.0, Feijao.new(3))
		j.add_child(mora)
		mora.position = Vector3(x, 4.0, -7.08 if sol else -7.28); mora.rotation.y = 0.12
		Salvo.dados.barco = sol; Salvo.dados.feijao = 0 if sol else 3
		Salvo.dados["barco_x" if sol else "feijao_x"] = x
		for c: Array in [[12.0, [-8, 5.2], [8, 5.2], [-8, 5.2], [x, 5.2]], [8.0, [x, 5.2]], [70.0, [-8, 5.2], [8, 5.2], [], [x + 1.0, 5.3]], [10.0, [x - 2.2, 4.6], [x, 3.0], [x + 2.2, 5.0]], [9.0, [x + 1.0, 5.0], [x + 1.0, 1.5], [], [x - 1.0, 5.2]]]:
			var e := j.etapas
			if sol: e.call("_vidro_espera")
			else: e.call("_barco_espera")
			var o: Node3D = e.get("vidro" if sol else "barco")
			var foi := [false]
			var poe := func() -> void: await e.antes_da_luz(); foi[0] = true
			poe.call()
			var pior := [0.0, "", Vector3.ZERO, ""]
			var olha := func() -> void:
				await q()
				var a: Node3D = o if sol else mora # o vidro
				var b: Node3D = mora if sol else o
				for p in pontos:
					var w := b.global_transform * p - a.global_position
					var d := 0.90 - Vector2(w.x, w.z).length()
					if w.y > 0.0 and w.y < 2.0 and d > pior[0]: pior[0] = d; pior[1] = "no outro"; pior[2] = o.global_position; pior[3] = "mao %s seg %s" % [j.mao.plano_z(-6.4).snappedf(0.1), j.mao.segura]
				if o.position.y + (2.6 if sol else 0.95) > 3.6 and o.position.z - (0.93 if sol else 0.34) < -6.45 and 3.96 - o.position.y > pior[0]: pior[0] = 3.96 - o.position.y; pior[1] = "no peitoril"; pior[2] = o.global_position
			await get_tree().create_timer(0.3).timeout
			var m := Vector3(o.position.x, o.position.y + (1.0 if sol else 0.45), o.position.z)
			j.mao.forca(j.na_tela(m), false); await olha.call()
			j.mao.forca(j.mao.pos, true); await olha.call(); await olha.call()
			for p: Array in c.slice(1):
				if p.is_empty(): # larga embaixo do peitoril: ele volta para o balcao, e a mao pega de novo
					if foi[0]: break
					j.mao.forca(j.mao.pos, false)
					for i in int(1.5 / get_process_delta_time()): await olha.call()
					if foi[0]: break
					j.mao.forca(j.na_tela(Vector3(o.position.x, o.position.y + (1.0 if sol else 0.45), o.position.z)), false); await olha.call()
					j.mao.forca(j.mao.pos, true); await olha.call(); await olha.call()
					m = Vector3(o.position.x, 1.0, -6.4)
					continue
				var para := Vector3(p[0], p[1], -6.4)
				while m.distance_to(para) > 0.01:
					m = m.move_toward(para, float(c[0]) * get_process_delta_time())
					j.mao.forca(j.na_tela(m), true); await olha.call()
				for i in 6: await olha.call()
				if float(c[0]) < 20.0: for i in 12: await olha.call()
			j.mao.forca(j.mao.pos, false)
			var t := 0
			while not foi[0] and t < 6.0 / get_process_delta_time(): t += 1; await olha.call()
			n += 1
			var longe := absf(o.position.x - x)
			if pior[0] > 0.02 or not foi[0] or longe < 1.75: ruim += 1; print("SOBREPOE peitoril, outro em ", x, " caminho ", c.slice(1), ": entrou ", snappedf(pior[0], 0.01), " ", pior[1], " em ", (pior[2] as Vector3).snappedf(0.1), " ", pior[3], ", parou a ", snappedf(longe, 0.01), "" if foi[0] else ", nao terminou")
		mora.queue_free()
	print("ROBO TERMINOU peitoril: ", n, " caminhos, ", ruim, " falhas"); get_tree().quit(1 if ruim > 0 else 0)
func _noites() -> void: ## --noites: que dia e que lancheira vem, noite apos noite, para quem so segue o jogo. Nas primeiras voltas ela ganha uma estrela por dia; depois, todas
	var antes: Dictionary = Salvo.dados.duplicate(true)
	Salvo.dados.voltas = {}; Salvo.dados.estrelas = {}; Salvo.dados.fase = 1; Salvo.dados.lancheira = "tres"
	var l: Array[String] = []
	var ruim := 0
	var n9 := Salvo.FASES * 3 # quantas lancheiras existem
	for i in n9 * 2 + 3:
		var f := int(Salvo.dados.fase)
		var k := Salvo.chave(Salvo.dados.lancheira, f)
		if i < n9 and k in l: ruim += 1; print("FALHA repetiu ", k, " antes de mostrar todas")
		l.append(k)
		Salvo.dados.voltas[k] = true
		Salvo.dados.estrelas[k] = (Gostos.DE[k] as Array).slice(0, 1 if i < n9 else 3)
		if i == n9 * 2 - 1 and not range(1, Salvo.FASES + 1).all(func(d: int) -> bool: return Salvo.todas(d)): ruim += 1; print("FALHA sobrou estrela depois de duas voltas")
		var a := Salvo.amanha(f)
		Salvo.dados.lancheira = Salvo.vem(a); Salvo.dados.fase = a
	Salvo.dados = antes
	print("  ", " ".join(l))
	print("ROBO TERMINOU noites: ", ruim, " falhas"); get_tree().quit(1 if ruim > 0 else 0)
func _placa() -> void: ## --placa=vista: quanto custa cada parte da imagem, em ms de placa, com a cena parada
	var e := j.amb.environment
	var vp := get_viewport()
	var ms := func(n: int) -> float: # o menor de todos: outros programas tambem usam a placa e so sabem somar
		var m := 1e9
		for i in n + 5:
			await get_tree().process_frame
			if i > 4: m = minf(m, RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		return m
	for i in 90: await get_tree().process_frame
	j.vai(j.arg.placa if j.EST.has(j.arg.placa) else "balcao", 0.0)
	var todo: float = await ms.call(60)
	print("PLACA tudo %.2f ms (nivel %d)" % [todo, j.nivel])
	var ms0 := vp.msaa_3d
	var oc := e.ssao_enabled
	var testes := {
		"sombra do sol": func(x: bool) -> void: j.sol.shadow_enabled = x,
		"sol macio": func(x: bool) -> void: j.sol.light_angular_distance = 0.0 if x else 3.2,
		"filtro alto": func(x: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if x else RenderingServer.SHADOW_QUALITY_SOFT_LOW),
		"luz da janela": func(x: bool) -> void: j.casa.janela_luz.visible = x,
		"oclusao": func(x: bool) -> void: e.ssao_enabled = oc if x else not oc,
		"contato": func(x: bool) -> void: j.contato.visible = x,
		"sem suavizacao": func(x: bool) -> void: vp.msaa_3d = ms0 if x else Viewport.MSAA_DISABLED,
		"suavizacao 2x": func(x: bool) -> void: vp.msaa_3d = ms0 if x else Viewport.MSAA_2X,
		"casa": func(x: bool) -> void: j.casa.visible = x,
		"lancheira": func(x: bool) -> void: j.cx.visible = x,
		"escala 0.77": func(x: bool) -> void: vp.scaling_3d_scale = 1.0 if x else 0.77,
		"escala 0.77 fsr": func(x: bool) -> void: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if x else Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = 1.0 if x else 0.77,
		"sem material": func(x: bool) -> void: vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED if x else Viewport.DEBUG_DRAW_UNSHADED,
	}
	for k: String in testes:
		var com := 1e9
		var sem := 1e9
		for volta in 3:
			testes[k].call(false); sem = minf(sem, await ms.call(14))
			testes[k].call(true); com = minf(com, await ms.call(14))
		print("PLACA %-16s %.2f ms (com %.2f)" % [k, com - sem, com])
	print("PLACA desenhos ", RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " triangulos ", RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " na sombra ", RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	get_tree().quit(0)
func _atalho() -> void: ## --atalho: ensaboa tudo de uma vez, para chegar logo ao enxague e a secagem
	while true:
		await get_tree().process_frame
		if j.hud._chave != "ESFREGA": continue
		for x: MeshInstance3D in j.etapas.lavadas():
			var ma: Mascara = x.get_meta("masc")
			if x == j.etapas.pia.me and ma.soma(0) > 0.0: ma.tudo(0, 0.0); ma.tudo(3, 0.0); ma.tudo(1, 0.95); ma.manda()
func _visita() -> void: ## --visita: assim que o botao da geladeira aparece, vai ver os cartoes, abre um por um e volta
	while not j.hud.gela.visible: await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	j.hud.quer_geladeira = true; j.guia = {}
	print("ROBO visita a geladeira")
func _toca() -> void: ## --toca: enquanto ela esta na escola, encosta em tudo o que aparece na tela e anota a frase de cada coisa
	while j.etapa != 8: await get_tree().process_frame
	await get_tree().create_timer(2.6).timeout
	var tela := get_viewport().get_visible_rect()
	for n: Node3D in j.brinq.duplicate():
		if not is_instance_valid(n) or not n.is_visible_in_tree(): continue
		var p := j.na_tela(j.etapas.meio_de(n))
		if j.cam.is_position_behind(j.etapas.meio_de(n)) or not tela.has_point(p): print("TOCA fora da tela: ", n.name); continue
		j.hud._lem_x.text = ""
		j.mao.forca(p, false); await j.etapas.quadro
		j.mao.forca(p, true); await j.etapas.quadro; await j.etapas.quadro
		j.mao.forca(p, false); await get_tree().create_timer(0.12).timeout
		print("TOCA ", n.name, " ", n.get_meta("lembra", "-"), " | ", j.hud._lem_x.text)
func _dedo() -> void: ## --dedo --fase=4: risca um coracao no vidro embacado, na abertura (com --abertura) ou enquanto ela esta na escola
	while j.etapa != 8 and not j.arg.has("abertura"): await get_tree().process_frame
	await get_tree().create_timer(1.2 if j.arg.has("abertura") else 2.6).timeout
	var v: Embacado = j.etapas.get("vidro_frio")
	for i in 70:
		var t := i / 69.0 * TAU
		j.mao.forca(j.na_tela(v.position + Vector3(-3.6 + 1.5 * pow(sin(t), 3.0), 0.9 + 0.095 * (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)), 0)), true)
		await j.etapas.quadro
	j.mao.forca(j.mao.pos, false) # solta onde parou: soltar noutro lugar riscaria ate la
	print("ROBO riscou o vidro: ", snappedf(v.riscado, 0.1))
func _teto() -> void: ## --teto --etapa=2: com a tampa ja fechada, quanto sobra entre cada coisa e o forro dela
	while j.etapa < 5: await get_tree().process_frame
	var forro := []
	for m: MeshInstance3D in j.tampa.find_children("*", "MeshInstance3D", true, false): forro.append([m.mesh.generate_triangle_mesh(), m.global_transform.affine_inverse()])
	var ruim := 0
	for d: Dictionary in j.etapas.pecas:
		var no: Node3D = d.no
		var menos := 9.0
		var onde := Vector3.ZERO # em relacao ao meio da lancheira
		var n := 0
		for m: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false) + ([no] if no is MeshInstance3D else []):
			if not m.is_visible_in_tree(): continue
			for k in m.mesh.get_surface_count():
				for v: Vector3 in m.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
					if m.custom_aabb.has_volume(): v = v.clamp(m.custom_aabb.position, m.custom_aabb.end) # o mel e o creme: a malha tem tamanho 1, e o sombreador a encolhe
					var p := m.global_transform * v
					n += 1
					for f: Array in forro:
						var de: Vector3 = f[1] * Vector3(p.x, 0.2, p.z)
						var h: Dictionary = f[0].intersect_ray(de, ((f[1] as Transform3D).basis * Vector3.UP).normalized())
						if h.is_empty(): continue
						var q := ((f[1] as Transform3D).affine_inverse() * (h.position as Vector3)).y - p.y
						if q < menos: menos = q; onde = p - j.cx.global_position
		print("  teto ", d.id, " folga ", snappedf(menos, 0.01), " em ", n, " pontos, base ", snappedf(no.global_position.y, 0.01), " no ponto ", onde.snappedf(0.01))
		if menos < -0.02: ruim += 1; print("FALHA a tampa entra em ", d.id, " ", snappedf(-menos, 0.01))
	if j.arg.teto == "varre": ruim += _varre_teto(forro)
	print("ROBO TERMINOU teto: ", ruim, " esmagados"); get_tree().quit(1 if ruim > 0 else 0)
func _pontos_altos(no: Node3D) -> PackedVector3Array: ## o contorno de cima da peca, em relacao a ela e sem o giro: o ponto mais alto de cada quadradinho
	var alto := {}
	var inv := Transform3D(Basis.IDENTITY, no.global_position).affine_inverse()
	var ve := func(p: Vector3) -> void:
		var k := Vector2i(roundi(p.x / 0.05), roundi(p.z / 0.05))
		if not alto.has(k) or (alto[k] as Vector3).y < p.y: alto[k] = p
	for m: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false) + ([no] if no is MeshInstance3D else []):
		if not m.is_visible_in_tree(): continue
		for k in m.mesh.get_surface_count():
			for v: Vector3 in m.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
				if m.custom_aabb.has_volume(): v = v.clamp(m.custom_aabb.position, m.custom_aabb.end)
				ve.call(inv * m.global_transform * v)
	if no is SacoDePipoca: # cada flor conta. Sem janela o MultiMesh nao guarda nada: o lugar delas vem de quem as arrumou
		var fl := (no as SacoDePipoca).flores
		for i in fl.quantas:
			for v: Vector3 in Pecas.malha("pipoca%d" % (i % 3)).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: ve.call(inv * fl.global_transform * fl._lugar[i] * v)
	return PackedVector3Array(alto.values())
func _varre_teto(forro: Array) -> int: ## --teto=varre: cada comida em cada lugar do fundo em que ela cabe, virada para os quatro lados
	var ruim := 0
	var visto := {}
	for d: Dictionary in j.etapas.pecas:
		var chave := "%s %dx%d" % [d.tipo, mini(d.w, d.h), maxi(d.w, d.h)]
		if visto.has(chave) or not d.posta or d.base > 0: continue
		visto[chave] = true
		var pts := _pontos_altos(d.no)
		var menos := 9.0
		var onde := ""
		for giro in 4:
			var e := {"w": d.w, "h": d.h, "rot": (d.rot + giro) % 4}
			var s := j.etapas.dims(e)
			var b := Basis(Vector3.UP, -giro * PI / 2)
			for c in (j.fase.compartimentos as Array).size():
				var k: Dictionary = j.fase.compartimentos[c]
				for x in int(k.colunas) - s.x + 1:
					for z in int(k.linhas) - s.y + 1:
						var meio := j.etapas.mundo({"c": c, "pos": Vector2i(x, z), "pw": s.x, "ph": s.y, "base": 0})
						for v in pts:
							var p := meio + b * v
							for f: Array in forro:
								var de: Vector3 = f[1] * Vector3(p.x, 0.2, p.z)
								var h: Dictionary = f[0].intersect_ray(de, ((f[1] as Transform3D).basis * Vector3.UP).normalized())
								if h.is_empty(): continue
								var q := ((f[1] as Transform3D).affine_inverse() * (h.position as Vector3)).y - p.y
								if q < menos: menos = q; onde = "vao %d casa %d,%d giro %d" % [c, x, z, giro]
		print("  varre ", chave, " pontos ", pts.size(), " menor folga ", snappedf(menos, 0.01), " em ", onde)
		if menos < -0.02: ruim += 1; print("FALHA a tampa entraria em ", chave, " ", snappedf(-menos, 0.01))
	return ruim
func _ate(n: int) -> void: ## --ate=N para o teste ao fim da etapa N
	while j.etapa < n:
		await get_tree().process_frame
		if not is_inside_tree(): return # a cena recarregou
	print("ROBO TERMINOU ate ", n); get_tree().quit(0)
const CONTA := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
func _perf() -> void: ## --perf: quadros lentos em tempo real (sem --fixed-fps)
	var ant := Time.get_ticks_usec()
	var pant: Array = CONTA.map(func(q: int) -> float: return Performance.get_monitor(q))
	while true:
		await get_tree().process_frame
		_p.gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		var a := Time.get_ticks_usec()
		var ms := (a - ant) / 1000.0
		ant = a
		if _p.et != j.etapa:
			if _p.et < 0: print("PERF memoria de placa: texturas %.0f MB, malhas %.0f MB, tudo %.0f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
			_perf_etapa()
			_p = {"et": j.etapa, "l": [], "soma": 0.0, "gpu": 0.0}
		_p.l.append(ms); _p.soma += ms
		var pc: Array = CONTA.map(func(q: int) -> float: return Performance.get_monitor(q))
		if ms > 40.0:
			var q := ""
			for i in CONTA.size(): q += "%d " % (pc[i] - pant[i])
			print("TRANCO etapa ", int(_p.et) + 1, " ", snappedf(ms, 0.1), " ms dica=", j.hud._chave, " | script ", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " fisica ", snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1), " | pipelines tela/malha/superficie/desenho/especial ", q, "| nos ", j.mochila.ziper, " ", j.guia.keys())
		pant = pc
var _p := {"et": -1, "l": [], "soma": 0.0, "gpu": 0.0}
func _perf_etapa() -> void:
	var l: Array = _p.l
	var n := l.size()
	if n == 0: return
	l.sort()
	print("PERF etapa %d (gpu %.1f ms, nivel %d): media %.1f ms | p99 %.1f | pior %.1f | acima de 25 ms: %d de %d" % [int(_p.et) + 1, float(_p.gpu) / n, j.nivel, float(_p.soma) / n, l[int(n * 0.99)], l[-1], l.filter(func(x: float) -> bool: return x > 25.0).size(), n])
	_p.l = []
func _exit_tree() -> void: ## a ultima etapa nao muda de numero: mostra ao sair
	if j.arg.has("perf"): _perf_etapa()
	else: print("ROBO trava mais funda ", snappedf(_fundo_trava, 0.001), ", louca na pia ", _fundo_louca); _conta_gestos()
	if _orfaos > 0: print("ROBO ORFAOS ", _orfaos, ": objetos criados e esquecidos. A versao exportada quebra ao fechar")
var _orfaos := 0
var _visto := {}
func _vigia() -> void: ## nenhum objeto pode entrar em outro
	if j.arg.has("forca_cruzado"): ## prova que o fiscal enxerga
		for i in 40: await get_tree().physics_frame
		var a: Node3D = j.etapas.pecas[0].no
		var b: Node3D = j.etapas.pecas[1].no
		j.fis.modo(a, Fisica.FIXO); j.fis.modo(b, Fisica.FIXO); b.global_position = a.global_position + Vector3(0.5, 0, 0)
	var cada := int(j.arg.get("fiscal", "24")) # --fiscal=1 olha todos os quadros da fisica: demora mais e pega o toque de um instante so
	while true:
		for i in cada:
			await get_tree().physics_frame
			if not is_inside_tree(): return # a cena recarregou
		_ve_travas(); _ve_louca()
		var sem_corpo: Array = [] if j.etapa != 1 else j.etapas.sem_corpo()
		for x: String in j.fis.cruzados(0.14, sem_corpo):
			var k := "%d %s" % [j.etapa + 1, x.substr(0, x.rfind(" "))]
			if not _visto.has(k): _visto[k] = 1; print("SOBREPOE etapa ", j.etapa + 1, " ", x, " em ", j.fis.onde.snappedf(0.1), " outro=", j.fis.outro.snappedf(0.1), " no=", j.fis.quem.global_position.snappedf(0.1), " rot=", j.fis.quem.global_rotation.snappedf(0.01), " modo=", j.fis.c[j.fis.quem].modo if j.fis.c.has(j.fis.quem) else -1, " dica=", j.hud._chave); if j.arg.has("diz"): _pecas()
## uma peca que alterna entre duas posicoes a cada quadro pisca na tela, e nenhuma foto mostra: cada foto pega so uma das duas
func _ve_pisca() -> void:
	var antes := {} # no -> [como estava dois quadros atras, um quadro atras, quantas trocas seguidas]
	while true:
		await get_tree().process_frame
		if not is_inside_tree(): return
		if antes.size() > 3000: antes.clear()
		for n: Node3D in j.find_children("*", "Node3D", false, false) + (j.cx.find_children("*", "Node3D", false, false) if is_instance_valid(j.cx) else []):
			var g := n.global_transform if n.visible else Transform3D(Basis(), Vector3(0, 999, 0)) # sumir e voltar tambem e piscar
			var l: Array = antes.get(n, [])
			if l.is_empty(): antes[n] = [g, g, 0]; continue
			if _longe(g, l[1]) > 0.35 and _longe(g, l[0]) < 0.12: l[2] += 1
			else: l[2] = 0
			l[0] = l[1]; l[1] = g
			if l[2] < 4: continue
			var k := "pisca %d %s" % [j.etapa + 1, n.name]
			if not _visto.has(k): _visto[k] = 1; print("PISCA etapa ", j.etapa + 1, " ", n.name, " ", n.get_meta("tipo", n.get_class()), " em ", n.global_position.snappedf(0.1), " giro=", n.global_rotation.snappedf(0.01), " dica=", j.hud._chave)
func _longe(a: Transform3D, b: Transform3D) -> float:
	return maxf((a.origin - b.origin).length(), maxf((a.basis.x - b.basis.x).length(), maxf((a.basis.y - b.basis.y).length(), (a.basis.z - b.basis.z).length())))
func _fotos() -> void:
	var so := (j.arg.get("so", "") as String).split(",", false)
	while true:
		await get_tree().create_timer(float(j.arg.get("passo", "2.5"))).timeout
		if not so.is_empty(): ## --so=VIRA,ENXAGUA fotografa so estas dicas (NADA = sem dica na tela), e longe delas nada se desenha: o jogo corre direto ate la
			RenderingServer.render_loop_enabled = (j.hud._chave if j.hud._chave else "NADA") in so
			if not RenderingServer.render_loop_enabled: continue
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/e%02d_%03d.jpg" % [j.arg.fotos, j.etapa + 1, _n], 0.85)
		_n += 1
func q() -> float: return await j.etapas.quadro
func move(p: Callable, s: float, b: bool) -> void:
	var a := j.mao.pos
	var t := 0.0
	while t < 1.0:
		t = minf(1.0, t + await q() * v / s)
		j.mao.forca(a.lerp(p.call(), t * t * (3 - 2 * t)), b)
func _roda() -> void:
	var parado := 0.0
	var tentativas := 0
	var ult := {}
	var tropecos := {}
	if j.arg.has("desajeitado"): seed(int(j.arg.desajeitado))
	elif _pressa: seed(int(j.arg.apressado))
	while true:
		var dt := await q()
		_orfaos = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) # so conta no Godot de desenvolvimento
		var g: Dictionary = j.guia
		if j.hud._chave == "ALTO": _alto = false
		if j.arg.has("diz"): # --diz: conta no terminal cada dica e cada alvo novo
			var z := "%s | %s | %s" % [j.hud._chave, g.get("no", g.keys()), j.vista]
			if z != _dito: _dito = z; print("ROBO ve ", z)
		if g.is_empty(): parado = 0.0; continue
		if (j.arg.has("perfeito") or j.arg.has("alto")) and j.etapa in [2, 4] and j.olhar[0] != Cartoes.VISTA[0] and not j.hud._chave in ["TRAVA", "ALTO"]: g = _perfeita()
		if g.is_empty(): continue
		parado += dt
		if parado < (0.08 if _pressa else 0.25) / v: continue
		parado = 0.0
		if g.has("botao") and j.arg.has("trava") and j.hud._chave == "ARRUMOU": g = {"no": j.travas[1], "de": j.etapas.meio_de(j.travas[1])} # --trava: em vez do botao "Pronto", toca direto na trava
		if g.has("botao"): j.hud.clicou = true; j.guia = {}; continue
		if g.has("desfaz"): j.etapas.pediu_desfazer = true; j.guia = {}; continue
		if str(g.get("no")) + str(j.etapa) + j.hud._chave == str(ult.get("no")) + str(ult.get("e", -1)) + str(ult.get("dica", "")): tentativas += 1 # a mesma panela serve a dois gestos: a dica nova recomeca a conta
		else: tentativas = 0
		ult = {"no": g.get("no"), "e": j.etapa, "dica": j.hud._chave}
		if tentativas > 0 and tentativas % 6 == 0: print("ROBO insistindo etapa ", j.etapa + 1, " em ", g.get("no"), " vez ", tentativas, " dica=", j.hud._chave, " de=", (g.de as Vector3).snappedf(0.1), " tela=", j.na_tela(g.de).round() if g.has("de") else Vector2.ZERO, " de ", get_viewport().get_visible_rect().size, " vista=", j.vista, " anda=", j.camera_anda(), " mao=", j.mao.segura)
		var teima := 30 if g.get("esfrega", false) else 8
		var pressa := _pressa and tentativas < teima
		if _pressa and tentativas == teima: print("PRESSA falhou etapa ", j.etapa + 1, " em ", j.hud._chave, ": ", teima, " puxoes rapidos seguidos nao valeram. Agora vai com calma") # anota e segue, para uma partida so mostrar todos os gestos ruins
		if tentativas > teima + 18 if _pressa else tentativas > 18: print("ROBO TRAVOU etapa ", j.etapa + 1, " guia ", g); _pecas(); get_tree().quit(1); return
		if j.arg.has("desajeitado") and j.hud.desfaz.visible and randf() < 0.12: j.etapas.pediu_desfazer = true; continue # cola a banana de volta
		if j.arg.has("beira") and g.get("no") is Node3D and is_instance_valid(g.no):
			var qual_ := "%s %d %s" % [g.no, j.etapa, j.hud._chave]
			if not _beiras.has(qual_): _beiras[qual_] = true; await _beira(g.no); tentativas = 0; ult = {}; continue
		if j.arg.has("desajeitado") and randf() < 0.35: # agarra qualquer coisa da tela e larga em qualquer lugar
			var tela := get_viewport().get_visible_rect().size
			var la := Vector2(randf_range(0.05, 0.95), randf_range(0.12, 0.95)) * tela
			j.mao.forca(Vector2(randf_range(0.05, 0.95), randf_range(0.12, 0.95)) * tela, false)
			await q(); await q()
			j.mao.forca(j.mao.pos, true)
			await q(); await q()
			await move(func() -> Vector2: return la, randf_range(0.15, 0.6), true)
			j.mao.forca(j.mao.pos, false)
			for i in randi_range(2, 30): await q()
			continue
		await move(func() -> Vector2: return j.na_tela(g.de), 0.08 if pressa else 0.25, false)
		j.mao.forca(j.na_tela(g.de), false)
		await q()
		j.mao.forca(j.na_tela(g.de), true)
		var conta := "%02d %s" % [j.etapa + 1, j.hud._chave]
		_gestos[conta] = _gestos.get(conta, 0) + 1
		await q()
		if not pressa or int(g.get("gira", 0)) > 0: await q() # so gira o que ja esta na mao
		var alvo := "%s %d %s" % [g.get("no"), j.etapa, j.hud._chave]
		if j.arg.has("desajeitado") and tropecos.get(alvo, 0) < 3 and randf() < 0.7: # como gente: solta no meio, larga no lugar errado, tenta de novo
			tropecos[alvo] = tropecos.get(alvo, 0) + 1; tentativas = 0; ult = {}
			var ate := randf_range(0.08, 0.9)
			var torto := Vector2(randf_range(-260, 260), randf_range(-180, 180)) if randf() < 0.5 else Vector2.ZERO
			if g.has("para") and is_instance_valid(g.get("no")): await move(func() -> Vector2: return j.na_tela(g.de).lerp(j.na_tela(g.para), ate) + torto, randf_range(0.1, 0.5), true)
			else: for i in randi_range(1, 8): await q()
			j.mao.forca(j.mao.pos, false)
			for i in randi_range(2, 45): await q()
			continue
		for k in int(g.get("gira", 0)): j.mao.gira = 1; await q()
		if g.get("esfrega", false):
			var t := 0.0
			while t < (0.6 if pressa else 14.0) and j.mao.segura and not j.guia.is_empty() and j.guia.get("esfrega", false) and j.guia.no == g.no:
				t += await q()
				if not j.guia.has("para"): break
				var c: Vector2 = j.na_tela(j.guia.para)
				var roda := Vector2(sin(t * 19.0) * 60.0, cos(t * 14.0) * 34.0) if pressa else Vector2(sin(t * 15.0) * 26.0, cos(t * 11.0) * 14.0) # quem tem pressa esfrega largo
				j.mao.forca(j.mao.pos.lerp(c + roda, 0.22), true)
		elif g.has("para"): await move(func() -> Vector2: return j.na_tela(g.para), randf_range(0.05, 0.15) if pressa else 0.75, true)
		var s := 0.0
		var nq := 0
		var fica: float = g.get("segura", 0.0)
		if pressa and fica < 1.0: fica = -1.0 # so espera onde o gesto e segurar: derramar, ler. No resto, solta assim que chega
		while s < (fica if pressa else maxf(fica, 0.35)) or nq < 7 and not pressa:
			s += await q() * minf(v, 1.0); nq += 1
		j.mao.forca(j.mao.pos, false)
		await q()
@onready var _pressa: bool = j.arg.has("apressado") ## --apressado=N: como quem tem pressa, puxa depressa e solta no mesmo instante, sem esperar o objeto chegar. N muda o sorteio
var _gestos := {} ## etapa e dica -> quantas vezes a mao precisou apertar
func _conta_gestos() -> void:
	var l: Array = _gestos.keys().filter(func(k: String) -> bool: return _gestos[k] > 2)
	l.sort_custom(func(a: String, b: String) -> bool: return _gestos[a] > _gestos[b])
	print("ROBO GESTOS ", _gestos.values().reduce(func(a: int, b: int) -> int: return a + b, 0), " no dia. Os mais repetidos: ", ", ".join(l.map(func(k: String) -> String: return "%s x%d" % [k, _gestos[k]])))
var _beiras := {}
func _beira(n: Node3D) -> void: ## --beira: antes de cada gesto, pega o objeto pela beirada e o larga na borda da tela, varias vezes. Ninguem pode parar onde a mao nao alcanca
	for k in 5:
		if not is_instance_valid(n) or not n.is_inside_tree(): return
		var t := get_viewport().get_visible_rect().size
		var l := Pecas.limites(n)
		var r := Rect2(j.na_tela(n.global_transform * l.get_endpoint(0)), Vector2.ZERO)
		for i in range(1, 8): r = r.expand(j.na_tela(n.global_transform * l.get_endpoint(i)))
		var a := r.intersection(Rect2(Vector2.ZERO, t))
		if a.size.x < 6.0 or a.size.y < 6.0: return
		var c := a.get_center()
		var d := [c.x, t.x - c.x, c.y, t.y - c.y]
		var i: int = d.find(d.min())
		var de: Vector2 = [Vector2(a.end.x - 4, c.y), Vector2(a.position.x + 4, c.y), Vector2(c.x, a.end.y - 4), Vector2(c.x, a.position.y + 4)][i]
		var para: Vector2 = [Vector2(0, de.y), Vector2(t.x, de.y), Vector2(de.x, 0), Vector2(de.x, t.y)][i]
		await move(func() -> Vector2: return de, 0.10, false)
		j.mao.forca(de, false); await q()
		j.mao.forca(de, true); await q(); await q()
		await move(func() -> Vector2: return para, 0.08, true)
		j.mao.forca(para, false)
		for x in 24: await q()
	if is_instance_valid(n) and n.is_inside_tree() and j.arg.has("diz"): print("ROBO beira ", n.name, " em ", j.na_tela(j.etapas.meio_de(n)).round())
func _pecas() -> void: ## onde esta cada alimento, para entender um robo preso
	for d: Dictionary in j.etapas.pecas: print("  peca ", d.tipo, " ", d.id, " posta=", d.posta, " c=", d.get("c", -1), " pos=", d.get("pos"), " rot=", d.rot, " base=", d.get("base"), " fatia=", d.get("ini"), "-", d.get("fim"), " em ", (d.no as Node3D).global_position.snappedf(0.1), " modo=", j.fis.c[d.no].modo if j.fis.tem(d.no) else -1)
var _dito := ""
var _plano: Array = []
@onready var _alto: bool = j.arg.has("alto")
func _perfeita() -> Dictionary: ## --perfeito: arruma do jeito que ela gosta, com os lugares de testes/perfeitas.json. --perfeito --longe: os ovos longe do gelo, para ver o que volta (so na de tres espacos do dia 3)
	var e := j.etapas
	_plano = (JSON.parse_string(FileAccess.get_file_as_string("res://testes/perfeitas.json")) as Dictionary)[j.cartoes.qual() + ("_longe" if j.arg.has("longe") else "")]
	if _alto: # uma estrela em cima do potinho: a tampa tem de bater nela, voltar e deixar arrumar de novo
		var po: Array = _plano.filter(func(x: Array) -> bool: return x[0] == "iogurte")[0]
		var es: Array = _plano.filter(func(x: Array) -> bool: return x[0] == "estrela")[-1]
		_plano.erase(es); _plano.append(["estrela", po[1], po[2] + 1, po[3] + 1, 0])
	for d: Dictionary in e.pecas:
		if not d.has("ini"): continue
		if d.no is Bolo:
			var g := _corte_do_bolo(d)
			if g.is_empty(): continue
			return g if g.has("desfaz") or not j.camera_anda() else {}
		var fins: Array = _plano.filter(func(z: Array) -> bool: return z[0] == d.tipo and int(z[5]) == d.ini).map(func(z: Array) -> int: return int(z[6]))
		if fins.is_empty() or fins[0] > d.fim: return {"desfaz": true} # dividiu no lugar errado
		if fins[0] == d.fim: continue
		if j.camera_anda(): return {}
		return {"no": e.faca, "de": e.meio_de(e.faca), "para": d.no.call("marca", fins[0])} if e.faca else {"no": d.no, "de": d.no.call("marca", fins[0])}
	for d: Dictionary in e.pecas: # pegou a vizinha sem querer e ela foi parar no lugar de outra: primeiro ela sai, e antes dela quem estiver em cima
		if not d.posta or _plano.any(func(z: Array) -> bool: return z[0] == d.tipo and int(z[1]) == d.c and Vector2i(int(z[2]), int(z[3])) == d.pos and (not d.has("ini") or int(z[5]) == d.ini)): continue
		var tira: Dictionary = d
		for y: Dictionary in e.pecas:
			if y.posta and y.base >= d.base + d.alt and not e.grade.apoiadas(y.id) and e.grade._toca(e.grade.pecas[y.id], d.c, d.pos, d.pw, d.ph): tira = y
		return {"no": tira.no, "de": e.meio_de(tira.no), "para": Vector3(-9.0, 0, 1.6)}
	var usadas := {}
	for x: Array in _plano:
		var rot := int(x[4])
		var iguais: Array = e.pecas.filter(func(d: Dictionary) -> bool: return d.tipo == x[0] and not usadas.has(d.id) and (not d.has("ini") or d.ini == int(x[5])))
		var posta: Array = iguais.filter(func(d: Dictionary) -> bool: return d.posta and d.c == int(x[1]) and d.pos == Vector2i(int(x[2]), int(x[3])))
		if posta.is_empty(): # a que falta; ou a que caiu no lugar errado
			posta = iguais.filter(func(y: Dictionary) -> bool: return not y.posta)
			if posta.is_empty(): posta = iguais.filter(func(y: Dictionary) -> bool: return not _plano.any(func(z: Array) -> bool: return z[0] == y.tipo and int(z[1]) == y.c and Vector2i(int(z[2]), int(z[3])) == y.pos))
			if posta.is_empty(): print("ROBO TRAVOU sem peca para ", x); _pecas(); get_tree().quit(1); return {}
			iguais = posta; posta = []
		var d: Dictionary = (posta if not posta.is_empty() else iguais)[0]
		usadas[d.id] = true
		if not posta.is_empty(): continue
		var q := {"c": int(x[1]), "pos": Vector2i(int(x[2]), int(x[3])), "base": 0, "pw": d.w if rot % 2 == 0 else d.h, "ph": d.h if rot % 2 == 0 else d.w}
		q.base = maxi(0, e.grade.testa(d.id, q.c, q.pos, q.pw, q.ph, d.alt, d.fragil)) # em cima de outra, mira mais alto
		return {"no": d.no, "de": e.meio_de(d.no), "para": e.mundo(q) + Vector3(0, 0.2, 0), "gira": posmod(rot - int(d.rot), 4)}
	return {"botao": true}
func _corte_do_bolo(d: Dictionary) -> Dictionary: ## a proxima linha reta que separa os pedacos do plano sem passar por dentro de nenhum; vazio se este ja e um deles
	var e := j.etapas
	var ret := func(a: int, b: int) -> Rect2i: return Rect2i(Grade.canto(a), Grade.canto(b) - Grade.canto(a))
	var este: Rect2i = ret.call(d.ini, d.fim)
	var l: Array = _plano.filter(func(z: Array) -> bool: return z[0] == d.tipo).map(func(z: Array) -> Rect2i: return ret.call(int(z[5]), int(z[6])))
	if l.any(func(r: Rect2i) -> bool: return r.intersects(este) and not este.encloses(r)): return {"desfaz": true} # dividiu no lugar errado
	if este in l: return {}
	l = l.filter(func(r: Rect2i) -> bool: return este.encloses(r))
	var b: Bolo = d.no
	for k: int in b.cortes(false) + b.cortes(true):
		var x := k if Bolo.deitado(k) else k / 10
		if l.any(func(r: Rect2i) -> bool: return (r.position.y < x and r.end.y > x) if Bolo.deitado(k) else (r.position.x < x and r.end.x > x)): continue
		if e.faca == null: return {"no": b, "de": b.marca(k)}
		var v := b.direcao(k)
		return {"no": e.faca, "de": e.meio_de(e.faca), "para": b.marca(k), "gira": 1 if (absf(v.z) > absf(v.x)) != e._deitada else 0}
	return {}
var _tri := {}
func _altura(nome: String, em: Vector3, p: Vector3) -> float: ## altura do desenho nesse ponto, olhando de cima; -99 fora dele
	if not _tri.has(nome): _tri[nome] = Pecas.malha(nome).generate_triangle_mesh()
	var r: Dictionary = (_tri[nome] as TriangleMesh).intersect_ray(Vector3(p.x - em.x, 3.0, p.z - em.z), Vector3.DOWN)
	return (r.position as Vector3).y + em.y if r else -99.0
func _ve_travas() -> void: ## as travas contra a malha desenhada do balcao, da cuba e do escorredor, vertice por vertice
	for t: Node3D in j.travas:
		if not t.is_visible_in_tree(): continue
		for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			var pts := mi.mesh.get_faces()
			var pior := 0.0
			var onde := Vector3.ZERO
			for i in range(0, pts.size(), 5):
				var p: Vector3 = mi.global_transform * pts[i]
				if p.y > 0.7: continue
				var cuba := _altura("cuba", Vector3(Pia.MEIO.x, 0, 0), p)
				var h := maxf(cuba if cuba > -99.0 else 0.0, _altura("escorredor", Jogo.ESC, p))
				if h - p.y > pior: pior = h - p.y; onde = p
			_fundo_trava = maxf(_fundo_trava, pior)
			var k := "%d trava" % (j.etapa + 1)
			if pior > 0.06 and not _visto.has(k): _visto[k] = 1; print("SOBREPOE etapa ", j.etapa + 1, " trava entra ", snappedf(pior, 0.01), " em ", onde.snappedf(0.01), " giro ", snappedf(t.rotation.x, 0.01), " dica=", j.hud._chave)
var _fundo_trava := 0.0
var _fundo_louca := {}
func _ve_louca() -> void: ## parada na pia, a peca inteira, com as abas, contra a malha desenhada da cuba e do balcao
	if j.etapa != 10 or not j.hud._chave in ["ESFREGA", "ENXAGUA", "DETERGENTE"]: return
	for me: MeshInstance3D in j.etapas.lavadas():
		if not is_instance_valid(me) or absf(me.global_position.x - Pia.MEIO.x) > 5.5: continue
		var pts := me.mesh.get_faces()
		var pior := 0.0
		var onde := Vector3.ZERO
		for i in range(0, pts.size(), 7):
			var p: Vector3 = me.global_transform * pts[i]
			var h := _altura("cuba", Vector3(Pia.MEIO.x, 0, 0), p)
			if h < -99.0: h = 0.0
			if h - p.y > pior: pior = h - p.y; onde = p
		var nome := "tampa" if me == j.tampa_m else "base" if me == j.base else "pote"
		if pior > _fundo_louca.get(nome, [-1.0])[0]: _fundo_louca[nome] = [snappedf(pior, 0.001), onde.snappedf(0.01)]
		if pior > 0.06 and not _visto.has("louca" + nome): _visto["louca" + nome] = 1; print("SOBREPOE etapa 11 ", nome, " entra na pia ", snappedf(pior, 0.01), " em ", onde.snappedf(0.01), " dica=", j.hud._chave)
