class_name EtapasCalor extends Etapas
## O terceiro dia: calor desde cedo. Panqueca com geleia vira rolinho, o ovo se descasca, a manga vira ourico e a laranja, suco.
## O pinguim de gelo viaja junto, e o ovo quer ir encostado nele.
const TRAV := Vector3(-8.85, 0, -4.25) ## meio da travessa
const POSTOS := {"espremedor": [Vector3(-16.5, 0, -2.9), 0.0, "plastico"], "garrafa_tampa": [Vector3(-13.95, 0, -0.62), 0.0, "plastico"], "elasticos": [Vector3(-15.2, 0.14, 4.6), 0.4, "mole"]}
const DIZ := {"espremedor": "L_ESPREMEDOR", "elasticos": "L_ELASTICOS"}
const PANQUECA := Vector3(-7.2, 0.3, 0.3)
const VIDRO := Vector3(-12.65, 0, 3.95)
const OVO := Vector3(-13.4, 0, 1.25)
const MANGA := Vector3(-9.85, 0.08, -4.25)
const METADES := [Vector3(-7.7, 0.08, -5.10), Vector3(-7.7, 0.08, -3.40)] ## o ovo cortado espera na travessa
const PINGUIM := Vector3(-5.2, 0, -3.9)
const LARANJAS := [Vector3(-17.4, 0, 0.1), Vector3(-17.3, 0, 1.95)]
const GARRAFINHA := Vector3(-15.4, 0, -0.35)
const BICO := Vector3(1.36, 0.80, 0) ## por onde o espremedor despeja
var vidro: Vidro
func _init(jogo: Jogo) -> void:
	super(jogo)
	casa_tira = Vector3(-7.2, 0.3, 0.5)
# ---------------------------------------------------------------- a bancada posta
func poe_mesa(n: int) -> void:
	vidro = Vidro.new(1.0 if n < 2 else 0.0)
	j.add_child(vidro)
	vidro.name = "vidro_geleia"; vidro.position = VIDRO
	vidro.set_meta("som", "toque_plastico"); vidro.set_meta("lembra", "L_VIDRO" if n < 9 else "L_VIDRO_LIMPO")
	j.fis.poe(vidro, "plastico", 2.0); j.brinq.append(vidro)
	if n >= 9: _vidro_limpo(); return
	for k: String in (["espremedor"] if n < 4 else []) + (["garrafa_tampa"] if n < 2 else []): poe_coisa(k, POSTOS[k], DIZ.get(k, ""))
	if n >= 4: return
	var t := poe("travessa", TRAV)
	t.name = "travessa"; t.set_meta("som", "toque_plastico"); t.set_meta("chao", true)
	j.fis.poe(t, "plastico", 3.0, false, [[Jogo._cx(4.3, 0.08, 3.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))]])
	j.brinq.append(t); mesa["travessa"] = t
	poe_faca(Vector3(-11.25, 0.16, 0.1))
	poe_guardanapo(Vector3(-15.2, 0, 4.6)) # com os elasticos em cima
	poe_coisa("elasticos", POSTOS.elasticos, DIZ.elasticos)
	if n >= 2: return
	var su := Liquido.superficie(SUCO, 0.6)
	su.name = "suco"; su.set_meta("sem_corpo", true); su.visible = false
	(mesa.espremedor as Node3D).add_child(su)
	mesa["colher"] = _colher()
	mesa["panqueca"] = Rolinho.new(0, Rolinho.N, true)
	mesa["ovo"] = Ovo.new()
	mesa["manga"] = Manga.new()
	for q: Array in [["panqueca", PANQUECA], ["ovo", OVO], ["manga", MANGA]]:
		var o: Node3D = mesa[q[0]]
		j.add_child(o)
		o.name = q[0]; o.position = q[1]
		o.set_meta("lembra", "L_" + (q[0] as String).to_upper()); o.set_meta("som", "toque_mole")
		j.fis.poe(o, "mole", 0.8)
	for i in 2:
		var l := poe("laranja_meia", LARANJAS[i], [0.3, 2.0][i])
		l.name = "laranja%d" % i; l.set_meta("casa", l.position); l.set_meta("lembra", "L_LARANJA")
		j.fis.poe(l, "mole", 0.6)
		mesa["laranja%d" % i] = l
	garrafa = faz_garrafa(GARRAFINHA)
	_cor_do_suco(garrafa)
	j.fis.poe(garrafa, "plastico", 1.0)
	do_gelo()
const SUCO := Color(1.0, 0.47, 0.03, 0.96)
func _cor_do_suco(g: Node3D) -> Node3D:
	((g.get_node("agua") as Agua).material_override as ShaderMaterial).set_shader_parameter("cor", SUCO)
	return g
func _colher() -> Node3D: ## enfiada no vidro, encostada na boca
	var c := poe("colher", Vector3.ZERO)
	c.name = "colher"; c.set_meta("sem_corpo", true)
	c.transform = _no_vidro()
	return c
func _no_vidro() -> Transform3D: return Transform3D(Basis(Vector3.UP, 2.5) * Basis(Vector3.BACK, -1.20), VIDRO + Vector3(0.30, 1.88, 0.20))
func do_gelo() -> void: ## o que ja esta pronto: morangos lavados e o pinguim, que passou a noite no congelador
	for i in 6:
		var p := Vector3(-10.3 + i * 1.24, 0, 3.8)
		var o := poe("morango%d" % (i % 3), p, i * 1.1)
		nova("morango", o, 2, 2, 2, p)
		j.fis.larga(o)
	var g := poe("pinguim", PINGUIM)
	g.set_meta("lembra", "L_PINGUIM")
	nova("pinguim", g, 3, 4, 2, PINGUIM)
	j.fis.larga(g)
# ---------------------------------------------------------------- 2. preparar
func a_preparar() -> Dictionary:
	return {"rolinho": [mesa.panqueca, mesa.colher, vidro], "ovo": [mesa.ovo], "manga": [mesa.manga], "suco": [mesa.laranja0, mesa.laranja1, mesa.espremedor, garrafa, mesa.garrafa_tampa]}
func antes_de(_q: String) -> void: pass
func preparou() -> void: faca = mesa.faca
## a colher espalha a geleia, e a mao enrola a panqueca de baixo para cima
func rolinho() -> void:
	j.vai("preparo", 0.9)
	var p: Rolinho = mesa.panqueca
	var c: Node3D = mesa.colher
	j.hud.mostra("GELEIA")
	var topo := p.position.y + Rolinho.MASSA
	var tem := 0.0 # geleia na colher
	while p.coberta() < 0.93:
		guia(c, meio_de(c), p.position + p.falta(Vector3.ZERO) + Vector3(0, 0.2, 0))
		j.guia["esfrega"] = true
		await pega([c, vidro], 0.10, [[p]])
		Som.toca("pote", 0.5, 1.3); Som.toca("geleia", 0.7)
		var ant := m.plano(topo)
		while m.segura and p.coberta() < 0.93:
			var dt: float = await quadro
			var q := m.plano(topo)
			var l := q - p.position
			var em := Rolinho.dentro(l, 0.45)
			tem = lerpf(tem, 1.0, 1.0 - exp(-dt * 6.0))
			var v := q.distance_to(ant) / maxf(dt, 0.0001)
			var de := Transform3D(Basis(Vector3.UP, 2.6) * Basis(Vector3.BACK, -0.46 if em else -0.66), Vector3(q.x, topo + (0.05 if em else 0.9), q.z))
			de.origin -= de.basis * Vector3(1.35, 0, 0) # quem segue a mao e a concha, nao o cabo
			c.transform = c.transform.interpolate_with(de, 1.0 - exp(-dt * 20.0))
			if em:
				var n := maxi(1, ceili(q.distance_to(ant) / 0.14))
				for i in n: p.passa(ant.lerp(q, (i + 1.0) / n) - p.position, 0.52, minf(1.0, 0.35 + v * 0.05))
				p.manda()
				vidro.nivel = 1.0 - 0.86 * p.coberta()
				j.guia["para"] = p.position + p.falta(l) + Vector3(0, 0.15, 0)
			Som.laco("espalha", clampf(v * 0.07, 0.0, 0.9) if em else 0.0, -1.0, clampf(0.85 + v * 0.02, 0.85, 1.2))
			ant = q
		Som.laco("espalha", 0.0)
		_volta_colher(c)
		await espera(0.2)
	j.guia = {}
	j.create_tween().tween_method(p.completa, 0.0, 1.0, 0.4)
	Som.nota(2, 0.5)
	await espera(0.45)
	vidro.nivel = 0.10
	await _enrola(p)
func _volta_colher(c: Node3D) -> void:
	var a := c.transform
	var b := _no_vidro()
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: c.transform = a.interpolate_with(b, smoothstep(0.0, 1.0, x)); c.position.y += 1.5 * sin(PI * x), 0.0, 1.0, 0.42)
	t.tween_callback(func() -> void: Som.toca_em("pote", j.lado(VIDRO), 0.5, 1.5))
	c.set_meta("tw", t)
func _enrola(p: Rolinho) -> void:
	j.hud.mostra("ENROLA")
	var r := 0.0
	var tic := 0.0
	while r < Rolinho.COMP - 0.01:
		var e := p.eixo()
		guia(p, e + Vector3(0, 0.2, 0.1), e + Vector3(0, 0.2, -1.4 - (Rolinho.COMP - r)))
		await pega([p], 0.25)
		Som.toca("pega", 0.6)
		var z0 := m.plano(0.8).z
		var r0 := r
		while m.segura and r < Rolinho.COMP - 0.01:
			var dt: float = await quadro
			var a := r
			r = lerpf(a, clampf(r0 + (z0 - m.plano(0.8).z) * 1.15, 0.0, Rolinho.COMP + 0.05), 1.0 - exp(-dt * 9.0))
			r = minf(a + dt * 6.5, r)
			p.enrola(r)
			tic += absf(r - a)
			if tic > 0.34: tic = 0.0; Som.toca("rolinho", 0.5, 0.92 + 0.10 * r / Rolinho.COMP); m.treme(0.10, 0.03)
		if r < Rolinho.COMP - 0.01: # solta antes do fim: a massa e macia e volta um pouco
			var de := r
			r = maxf(0.0, r - 0.30 * (1.0 - r / Rolinho.COMP) - 0.05)
			j.create_tween().tween_method(p.enrola, de, r, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await espera(0.22)
	j.guia = {}
	var f := Rolinho.new()
	j.add_child(f)
	f.position = p.position + Vector3(0, 0, -Rolinho.COMP * 0.5)
	mesa.erase("panqueca"); j.fis.tira(p); p.queue_free()
	var a := f.position
	var gi := (casa_tira.z - a.z) / Rolinho.FORA
	j.create_tween().tween_method(func(x: float) -> void: f.position = a.lerp(casa_tira, x); f.gira(gi * (x - 1.0)), 0.0, 1.0, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Som.toca("rolinho", 0.9)
	await espera(0.64)
	Som.toca("alisa", 0.5)
	var d := nova("rolinho", f, Rolinho.N, 2, 3, casa_tira)
	d.ini = 0; d.fim = Rolinho.N
	j.quica(f, 0.06)
	j.fis.larga(f)
	await espera(0.3)
## o ovo bate no balcao, rola sob a palma, sai da casca em placas, e um corte mostra a gema
func ovo() -> void:
	j.vai("ovo", 0.9)
	var o: Ovo = mesa.ovo
	j.fis.tira(o)
	j.hud.mostra("BATE_OVO")
	while true:
		guia(o, meio_de(o), null, 0.45)
		await pega([o], 0.25)
		Som.toca("pega", 0.6)
		while m.segura:
			var dt: float = await quadro
			var q := m.plano(1.2)
			var al := Vector3(clampf(q.x, OVO.x - 1.0, OVO.x + 1.0), 1.15, clampf(q.z, OVO.z - 0.7, OVO.z + 0.6))
			o.position = o.position.lerp(al, 1.0 - exp(-dt * 11.0))
		var y := o.position.y
		var t := j.create_tween()
		t.tween_property(o, "position:y", 0.0, 0.05 + 0.10 * y).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await t.finished
		if y > 0.35: break
		Som.toca("toque_mole", 0.4)
	Som.toca("bate_ovo", 1.0); m.treme(0.6, 0.05)
	o.bate()
	j.quica(o, 0.05)
	await espera(0.16)
	await _rola_ate(o, o.gira - PI * 0.72, 0.5) # mostra o estrago
	j.hud.mostra("ROLA_OVO")
	var novo := 0.0
	var lado := 1.0
	while o.trincado() < 0.93:
		guia(o, meio_de(o), OVO + Vector3(1.25 * lado, 0.7, 0))
		j.guia["esfrega"] = true
		await pega([o], 0.45)
		var ant := m.plano(0.9).x
		var v := 0.0
		while m.segura and o.trincado() < 0.93:
			var dt: float = await quadro
			var x := m.plano(0.9).x
			var d := clampf(x - ant, -9.0 * dt, 9.0 * dt)
			ant = x
			d = clampf(o.position.x + d, OVO.x - 1.25, OVO.x + 1.25) - o.position.x
			o.position.x += d
			novo += o.rola(d)
			if novo > 0.018: novo = 0.0; Som.toca("trinca", randf_range(0.5, 0.9), randf_range(0.9, 1.15)); m.treme(0.16, 0.03)
			v = lerpf(v, absf(d) / maxf(dt, 0.0001), 1.0 - exp(-dt * 14.0))
			Som.laco("arrasto", clampf(v * 0.03, 0.0, 0.3), -1.0, 1.3)
			if absf(o.position.x - OVO.x) > 1.1: lado = -signf(o.position.x - OVO.x)
			j.guia["para"] = OVO + Vector3(1.6 * lado, 0.7, 0)
		Som.laco("arrasto", 0.0)
	j.guia = {}
	o.acaba_de_trincar(); o.em_placas()
	Som.nota(2, 0.5)
	j.create_tween().tween_property(o, "position", OVO, 0.35).set_trans(Tween.TRANS_SINE)
	j.hud.mostra("DESCASCA_OVO")
	for i in 3:
		await _rola_ate(o, o.vira_para(i), 0.34)
		await _placa(o, i)
	await espera(0.15)
	await _abre_ovo(o)
func _rola_ate(o: Ovo, ang: float, s: float) -> void: ## vira na mao, sem trincar mais
	var d := angle_difference(o.gira, ang)
	var a := o.gira
	j.create_tween().tween_method(func(x: float) -> void: o.gira = a + d * x; o._corpo.rotation.z = o.gira, 0.0, 1.0, s).set_trans(Tween.TRANS_SINE)
	await espera(s + 0.02)
func _placa(o: Ovo, i: int) -> void:
	var p := o.placas[i]
	var ru := Ovo.rumo(i)
	var s := 0.0
	var tic := 0.0
	while s < 1.0:
		var c := o._corpo.global_transform * (ru * Ovo.RAIO)
		guia(p, c, c + Vector3(1.9, 0.2, -0.4))
		await pega([p, o], 0.35)
		Som.toca("unha", 0.7)
		var p0 := m.plano(1.0)
		var s0 := s
		while m.segura and s < 1.0:
			var dt: float = await quadro
			var a := s
			s = maxf(a, lerpf(a, clampf(s0 + m.plano(1.0).distance_to(p0) / 1.15, 0.0, 1.03), 1.0 - exp(-dt * 12.0)))
			tic += s - a
			if tic > 0.16: tic = 0.0; Som.toca("trinca", 0.7, 0.8 + 0.25 * s); m.treme(0.12, 0.03)
			p.position = ru * 0.42 * s * s
			p.rotation.x = 0.30 * s * s
	Som.toca("solta_casca", 0.8, 1.25); m.treme(0.3, 0.04)
	var b := p.global_transform
	p.reparent(j); p.global_transform = b
	no_lixo(p) # nao espera: a mao ja esta na proxima
func _abre_ovo(o: Ovo) -> void:
	await _rola_ate(o, PI * roundf(o.gira / PI), 0.25)
	mesa.erase("ovo")
	j.vai("travessa", 0.9)
	await traz(o, Vector3(-7.7, 0.08, -4.25), 1.4, "ovo")
	j.hud.mostra("CORTA_OVO")
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	var topo := o.position.y + 1.13
	while true:
		guia(f, meio_de(f), o.position + Vector3(0, 1.3, 0))
		await pega([f])
		j.fis.tira(f)
		var em := [false]
		await leva(f, 1.7, func(dt: float) -> bool:
			var q := m.plano(topo)
			em[0] = absf(q.x - o.position.x) < 1.2 and absf(q.z - o.position.z) < 1.5
			f.rotation = f.rotation.lerp(Vector3(0.10, PI / 2, 0), 1.0 - exp(-dt * 16.0))
			if em[0]: ima(f, Vector3(o.position.x, topo + 0.18, o.position.z + 0.2), 1.0 - exp(-dt * 20.0))
			return em[0])
		if em[0]: break
		anda(f, casa[0], 0.35, casa[1]); await espera(0.36); j.fis.poe(f, "metal", 1.0)
	Som.toca("corta_ovo", 1.0)
	j.create_tween().tween_property(f, "global_position:y", o.position.y + 0.06, 0.26).set_trans(Tween.TRANS_SINE)
	await espera(0.27)
	Som.toca("tabua", 0.6, 1.2); m.treme(0.4, 0.05); Som.silencio(0.15)
	o.parte()
	anda(f, f.global_position + Vector3(0, 1.5, 0.3), 0.18)
	await espera(0.14)
	anda(f, casa[0], 0.4, casa[1]).chain().tween_callback(func() -> void: j.fis.poe(f, "metal", 1.0))
	Plataforma.conquista("PRIMEIRO_CORTE")
	var l := o.metades
	for i in 2: # caem abertas, uma para cada lado, com a gema para cima
		var g := l[i].global_transform
		l[i].reparent(j); l[i].global_transform = g
		var a := l[i].quaternion
		var de := l[i].position
		j.create_tween().tween_method(func(x: float) -> void:
			var k := smoothstep(0.0, 1.0, x)
			l[i].quaternion = a.slerp(Quaternion.from_euler(Vector3.ZERO), k)
			l[i].position = de.lerp(Vector3(o.position.x + [-0.62, 0.62][i], 0.08, o.position.z), k), 0.0, 1.0, 0.34)
	await espera(0.36)
	Som.toca("ovo", 0.9)
	o.queue_free()
	await espera(0.45)
	for i in 2: arco(l[i], METADES[i], 0.5, Vector3(0, -PI / 2, 0), 0.5 + 0.4 * i)
	await espera(0.54)
	Som.toca("ovo", 0.7, 1.1)
	for i in 2:
		j.quica(l[i], 0.05)
		nova("ovo", l[i], 2, 3, 2, METADES[i]).rot = 1
		j.fis.larga(l[i])
	await espera(0.4)
## a faca risca a manga em xadrez; empurrada por baixo, ela vira do avesso
func manga() -> void:
	j.vai("travessa", 0.9)
	var g: Manga = mesa.manga
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	j.hud.mostra("RISCA_MANGA")
	var vez := [0, -1, 0.0, 0.0, 0.0] # eixo, risco, onde a faca esta nele, caminho desde o ultimo som, quanto ja encostou
	var fim := func(e: int, i: int) -> Vector3: return g.global_transform * Manga.linha(e, i, g.falta(e, i, 0.0 if vez[1] < 0 else vez[2]))
	while not g.riscada():
		var e := g.eixo()
		var i := maxi(0, range(3).filter(func(k: int) -> bool: return not g.feito(e, k))[0])
		guia(f, meio_de(f), fim.call(e, i))
		j.guia["esfrega"] = true
		await pega([f])
		j.fis.tira(f)
		vez[1] = -1
		await leva(f, 1.5, func(dt: float) -> bool:
			var q := g.to_local(m.plano(g.position.y + Manga.FUNDO))
			var k := 1.0 - exp(-dt * 18.0)
			var x := g.eixo()
			if g.riscada() or absf(q.x) > Manga.AX + 0.75 or absf(q.z) > Manga.AZ + 0.75:
				vez[1] = -1
				f.rotation = f.rotation.lerp(Vector3(0.10, PI / 2, 0), k)
				return false
			var ao: float = q.x if x == 0 else q.z
			var passo := Manga.PX if x == 0 else Manga.PZ
			if x != vez[0] or vez[1] < 0 or g.feito(x, vez[1]) or absf(ao - (vez[1] - 1) * passo) > passo * 0.95: # qual risco a mao quer: o mais perto que ainda falta
				vez[0] = x; vez[1] = -1
				var md := 9.0
				for r in 3:
					if g.feito(x, r): continue
					var d := absf(ao - (r - 1) * passo)
					if d < md: md = d; vez[1] = r
				vez[2] = Manga.onde(x, vez[1], q); vez[4] = 0.0
			var t: float = Manga.onde(x, vez[1], q)
			vez[4] = minf(1.0, vez[4] + dt * 7.0) # encosta antes de cortar
			var a: float = vez[2]
			if vez[4] >= 1.0: vez[2] = move_toward(a, t, dt * 5.0)
			f.rotation = Vector3(lerp_angle(f.rotation.x, 0.16, k), lerp_angle(f.rotation.y, PI / 2 if x == 0 else PI, k), lerp_angle(f.rotation.z, 0.0, k))
			var ponta := g.global_transform * Manga.linha(x, vez[1], vez[2]) + Vector3(0, 0.5 * (1.0 - vez[4]) - 0.10, 0)
			f.global_position = f.global_position.lerp(ponta - f.global_basis * PONTA, 1.0 - exp(-dt * 26.0))
			if vez[4] >= 1.0:
				vez[3] += absf(vez[2] - a)
				if vez[3] > 0.22: vez[3] = 0.0; Som.toca("risca_manga", 0.7, randf_range(0.92, 1.08))
				if g.risca(x, vez[1], vez[2]):
					Som.toca("unha", 0.6, 1.2); m.treme(0.25, 0.04)
					if g.riscada(): m.larga()
			if not g.riscada():
				var y := g.eixo()
				var r2: int = vez[1] if y == x and not g.feito(x, vez[1]) else range(3).filter(func(w: int) -> bool: return not g.feito(y, w))[0]
				j.guia["para"] = fim.call(y, r2)
			return true)
		anda(f, f.global_position + Vector3(0, 1.0, 0.3), 0.14)
		await espera(0.15)
		anda(f, casa[0], 0.35, casa[1]).chain().tween_callback(func() -> void: j.fis.poe(f, "metal", 1.0))
	j.guia = {}
	Som.nota(2, 0.5)
	await _vira_manga(g)
const PONTA := Vector3(-3.0, 0.30, 0) ## a ponta da lamina, no eixo da faca
func _vira_manga(g: Manga) -> void:
	j.hud.mostra("VIRA_MANGA")
	var k := 0.0
	var h := j.get_viewport().get_visible_rect().size.y
	var tic := 0.0
	while k < 0.5:
		var c := meio_de(g)
		guia(g, c, c + Vector3(0, 0, -2.6))
		await pega([g], 0.35)
		Som.toca("pega", 0.6)
		var y0 := m.pos.y
		var k0 := k
		while m.segura and k < 0.5:
			var dt: float = await quadro
			var a := k
			k = lerpf(a, clampf(k0 + (y0 - m.pos.y) / (h * 0.30), 0.0, 0.54), 1.0 - exp(-dt * 8.0)) # a pele resiste
			g.vira(k)
			tic += absf(k - a)
			if tic > 0.09: tic = 0.0; Som.toca("manga", 0.4 + k * 0.6, 0.9 + k * 0.3); m.treme(0.15, 0.03)
		if k < 0.5: # ainda nao passou do ponto: volta
			j.create_tween().tween_method(g.vira, k, 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			k = 0.0
			await espera(0.26)
	j.create_tween().tween_method(g.vira, k, 1.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.toca("vira_manga", 1.0); m.treme(0.6, 0.06)
	await espera(0.26)
	g.vira(1.0)
	mesa.erase("manga")
	j.fis.tira(g)
	nova("manga", g, 3, 4, 3, MANGA)
	j.quica(g, 0.08)
	j.fis.larga(g)
	await espera(0.45)
## cada metade da laranja gira no espremedor ate ficar so a casca
func suco() -> void:
	j.vai("suco", 0.9)
	var es: Node3D = mesa.espremedor
	var su: MeshInstance3D = es.get_node("suco")
	var tem := 0.0
	for vez in 2:
		var l: Array = [mesa.get("laranja0"), mesa.get("laranja1")].filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Node).has_meta("gasta"))
		j.hud.mostra("ESPREME")
		var n: Node3D = null
		while n == null:
			guia(l[0], meio_de(l[0]), es.position + Vector3(0, 1.2, 0))
			var x := await pega(l)
			j.fis.tira(x)
			var em := [false, 0.0]
			await leva(x, 1.7, func(dt: float) -> bool:
				var q := m.plano(1.0)
				em[0] = Vector2(q.x - es.position.x, q.z - es.position.z).length() < 1.7
				em[1] = lerpf(em[1], 1.0 if em[0] else 0.0, 1.0 - exp(-dt * 11.0))
				x.rotation.x = PI * em[1] # vira a face para baixo
				if em[0]: ima(x, es.position + Vector3(0, 2.35, 0), 1.0 - exp(-dt * 18.0))
				return em[0])
			if em[0]: n = x
			else:
				anda_giro(x, Vector3(0, x.rotation.y, 0), 0.2)
				arco(x, x.get_meta("casa"), 0.4, null, 0.5)
				await espera(0.42); j.fis.poe(x, "mole", 0.6)
		var pt := es.position + Vector3(0, ESPETADA, 0)
		j.create_tween().tween_property(n, "position", pt, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		n.rotation = Vector3(PI, n.rotation.y, 0)
		await espera(0.15)
		Som.toca("ploc", 0.7, 0.85); m.treme(0.3, 0.05)
		j.hud.mostra("GIRA_LARANJA")
		var g := 0.0
		var lado := 1.0
		var gi := n.rotation.y
		while g < 1.0:
			guia(n, meio_de(n), es.position + Vector3(1.1 * lado, 1.4, 0))
			j.guia["esfrega"] = true
			await pega([n, es], 0.35)
			var ant := m.plano(1.4)
			var v := 0.0
			while m.segura and g < 1.0:
				var dt: float = await quadro
				var q := m.plano(1.4)
				var d := q - ant
				ant = q
				var r := Vector2(q.x - es.position.x, q.z - es.position.z)
				var roda := d.x if r.length() < 0.5 else (r.x * d.z - r.y * d.x) / r.length() * -1.0 if absf(r.x * d.z - r.y * d.x) > absf(d.x) * 0.6 else d.x
				var quanto := minf(d.length(), dt * 16.0)
				gi += clampf(roda, -dt * 16.0, dt * 16.0) * 1.1
				n.rotation = Vector3(PI, -gi, 0)
				g = minf(1.0, g + quanto * 0.052)
				tem = maxf(tem, (vez + g) * 0.5)
				v = lerpf(v, quanto / maxf(dt, 0.0001), 1.0 - exp(-dt * 10.0))
				Som.laco("espreme", clampf(v * 0.09, 0.0, 1.0), -1.0, 0.86 + 0.22 * clampf(v * 0.07, 0.0, 1.0))
				n.position.y = pt.y - 0.16 * g + 0.02 * sin(gi * 3.0)
				_no_espremedor(su, tem, clampf(v * 0.10, 0.0, 1.0))
				if q.x - es.position.x > 0.9: lado = -1.0
				elif q.x - es.position.x < -0.9: lado = 1.0
				j.guia["para"] = es.position + Vector3(1.4 * lado, 1.4, 0)
			Som.laco("espreme", 0.0)
		j.guia = {}
		n.set_meta("gasta", true)
		var va := poe("laranja_vazia", n.position)
		va.rotation = n.rotation; va.name = "casca_laranja"
		mesa.erase("laranja%d" % (0 if n == mesa.get("laranja0") else 1))
		n.queue_free()
		Som.toca("solta_casca", 0.7)
		arco(va, bowl.position + Vector3(0, 2.6, 0), 0.5, Vector3(0.4, 0.3, 0), 1.0)
		await espera(0.45)
		await no_lixo(va)
	Som.nota(2, 0.5)
	j.hud.mostra("DESPEJA_SUCO")
	await enche(es, {"bico": BICO, "inc": 1.05, "boca": 2.45, "folga": 0.45, "dx": -0.05, "fundo": 0.10, "cheio": 1.62, "raio": 0.11, "grosso": 0.35, "cor": SUCO, "som": "coco", "tom": 0.9, "dura": 4.0, "vista": "suco", "cam": [Vector3(-0.8, 2.3, 0), Vector3(1.2, 4.6, 13.5), 32.0],
		"vaza": func(v: float) -> void: _no_espremedor(su, 1.0 - v, 0.0, es.rotation.z)})
const ESPETADA := 1.32 ## altura em que a metade assenta no cone
func _no_espremedor(s: MeshInstance3D, v: float, agita: float, inc := 0.0) -> void: ## o suco sobe no prato em volta do cone, e corre para o bico quando ele inclina
	s.visible = v > 0.015
	var cai := absf(sin(inc)) # inclinado, o suco se junta do lado do bico: a poca encolhe e anda para la, sem furar a parede
	s.position = Vector3(0.42 * cai, lerpf(0.20, 0.62, v) + 0.10 * cai, 0)
	s.rotation.z = -inc * 0.42
	s.scale = Vector3(lerpf(0.88, 1.10, v) * (1.0 - 0.42 * cai), 1.0, lerpf(0.88, 1.10, v) * (1.0 - 0.16 * cai))
	(s.material_override as ShaderMaterial).set_shader_parameter("cai", agita)
# ---------------------------------------------------------------- 3. encaixar
func forma(tipo: String, ini := 0, fim := 0) -> Vector3i: return Grade.forma_rolo(fim - ini) if tipo == "rolinho" else super(tipo, ini, fim)
func pedaco(_tipo: String, ini: int, fim: int) -> Node3D: return Rolinho.new(ini, fim)
func farelo_de(tipo: String) -> Color: return {"morango": Color(0.86, 0.20, 0.18), "manga": Color(0.98, 0.70, 0.16), "pinguim": Color(0.90, 0.96, 1.0)}.get(tipo, Color(0.97, 0.95, 0.90))
func parte(d: Dictionary, k: int, guarda := true) -> Array:
	j.fis.tira(d.no) # o rolo inteiro ja nao ocupa lugar
	var r := super(d, k, guarda)
	for x in pecas:
		if not x.id in r or x.fim - x.ini != 1: continue
		var n: Rolinho = x.no
		var de := n.global_position
		j.fis.modo(n, Fisica.FIXO) # solto, quem manda no lugar e o corpo
		n.global_position = j.fis.vaga(n, de + n.global_basis.x.normalized() * Rolinho.TOMBO * (-1.0 if x.ini == d.ini else 1.0), AREA) + Vector3.UP * 0.02
		n.tomba(n.global_basis.inverse() * (de - n.global_position))
		j.fis.larga(n)
	return r
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	await super(d, o, ja)
	ve_frio(ja)
func sai(d: Dictionary) -> void:
	super(d)
	ve_frio()
var _suou := false
func ve_frio(ja := false) -> void: ## o ovo encostado no gelo fica fresquinho na hora; com tudo arrumado, o que ficou longe comeca a suar
	var postas := pecas.filter(func(d: Dictionary) -> bool: return d.posta)
	var longe: Array = Grade.quentes(postas).map(func(d: Dictionary) -> int: return d.id)
	var tudo := postas.size() == pecas.size()
	var gelou := false
	var suou := false
	for d in pecas:
		if d.tipo != "ovo": continue
		var fr: bool = d.posta and not d.id in longe
		var su: bool = d.posta and tudo and not fr
		for q: Array in [["frio", fr], ["suor", su]]:
			if d.get(q[0], false) == q[1]: continue
			d[q[0]] = q[1]
			if q[1]:
				if q[0] == "frio": gelou = true
				else: suou = true
			var s := (d.no as MeshInstance3D).material_override as ShaderMaterial
			if s == null: continue
			if ja: s.set_shader_parameter(q[0], 1.0 if q[1] else 0.0)
			else: (d.no as Node3D).create_tween().tween_property(s, "shader_parameter/" + q[0], 1.0 if q[1] else 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	if ja: return
	if gelou: Som.toca("gelinho", 0.9)
	if suou:
		Som.toca("murcha", 0.6, 1.2)
		if not _suou: _suou = true; j.hud.lembra("SUOU")
func resolve_tudo() -> Dictionary: return _resolve(pecas.map(medidas))
func _resolve(ps: Array) -> Dictionary: ## de preferencia com os ovos junto do gelo
	var r := grade.resolve(ps, 6000, true)
	return r if not r.is_empty() else grade.resolve(ps)
func _dica_encaixe(fal: Array, falhou: bool) -> void:
	j.hud.mostra("ENCAIXA")
	var ps: Array = fal.map(medidas)
	var r := _resolve(ps)
	var inteiro: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "rolinho" and d.fim - d.ini == Rolinho.N)
	if not r.is_empty() and not (falhou and not inteiro.is_empty()):
		_guia_peca(fal[0], r[fal[0].id]); return
	var rolos: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "rolinho" and d.fim - d.ini > 1)
	rolos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim - a.ini > b.fim - b.ini)
	for d: Dictionary in rolos: # onde passar a faca
		var resto: Array = ps.filter(func(x: Dictionary) -> bool: return x.id != d.id)
		var meio: int = (d.ini + d.fim) / 2
		for k: int in [meio, meio - 1, meio + 1, meio - 2, meio + 2]:
			if k <= d.ini or k >= d.fim: continue
			var duas: Array = [[d.ini, k], [k, d.fim]].map(func(x: Array) -> Dictionary: var f := Grade.forma_rolo(x[1] - x[0]); return {"id": -1 - x[0], "w": f.x, "h": f.y, "alt": f.z, "fragil": false, "classe": Grade.SECO, "tipo": "rolinho"})
			if grade.resolve(resto + duas, 2500).is_empty(): continue
			j.hud.mostra("NAO_CABE" if d in inteiro else "CORTA_MAIS")
			guia(faca, meio_de(faca), (d.no as Rolinho).marca(k))
			return
	if not historico.is_empty() and Grade.new(j.fase).resolve(pecas.map(medidas)).is_empty(): # nem comecando de novo caberia: picou demais
		j.hud.mostra("COLA"); j.hud.chama(j.hud.desfaz)
		j.guia = {"desfaz": true}
		return
	var mex: Array = pecas.filter(func(x: Dictionary) -> bool: return x.posta)
	mex.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h > b.w * b.h)
	if mex.is_empty(): return
	var id: Variant = grade.culpada(ps, mex)
	var esta: Dictionary = mex[0]
	for x: Dictionary in mex:
		if x.id == id: esta = x
	j.hud.mostra("TROCA")
	guia(esta.no, meio_de(esta.no), Vector3(-9.0, 0, 1.6))
# ---------------------------------------------------------------- 4 a 7
func miolo() -> Dictionary: return {"no": "elasticos", "dica": "ELASTICOS", "y": 0.10, "som": "pano", "tom": 1.3, "fora": Vector3(-10.4, 0, 3.7), "arco": 2.3, "saem": ["travessa", "espremedor"] + (["colher"] if mesa.has("colher") else [])}
func cartela_de() -> Array: return ["ad_picole", "ad_oculos", "ad_pinguim", "ad_caracol", "ad_sol", "ad_caju", "ad_peixe", "ad_coracao", "ad_estrela", "ad_flor", "bottom_a", "bottom_b", "bottom_c"]
func carimbos() -> Array: return ["ad_coracao", "ad_sol", "ad_picole", "ad_caracol"]
# ---------------------------------------------------------------- 9. o dia passa
func ambiente(q: int) -> void:
	if q == 0: Som.laco("amb_passaros", 0.25); Som.laco("cigarra", 0.9)
	elif q == 1: Som.laco("amb_passaros", 0.1); Som.laco("cigarra", 0.5); Som.laco("amb_mar", 1.0)
	else: Som.laco("cigarra", 0.12); Som.laco("noite", 0.18)
const ESPERA := Vector3(-6.1, 0, -1.6) ## o vidro lavado espera a tarde ao lado da lancheira
const JANELA := Vector3(-2.0, 0, -6.0) ## e, com o feijao, espera a noite embaixo da janela
const PEITORIL := Vector3(-2.5, 4.0, -7.28)
const PONTAS := Vector2(-3.5, 3.8) ## ate onde o vidro vai no peitoril: mais para la, a plaquinha entraria na cortina ou o vidro, na planta
func ela_foi() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = false # o chapeu e o chinelo foram com ela
	_vidro_limpo()
func _vidro_limpo() -> void:
	j.fis.tira(vidro)
	vidro.nivel = 0.0
	vidro.position = ESPERA; vidro.set_meta("lembra", "L_VIDRO_LIMPO")
	j.fis.poe(vidro, "plastico", 2.0)
func ela_volta() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = true
func volta_bilhete() -> void: # nao veio grudado na mochila: virou a plaquinha do feijao
	bilhete.queue_free(); bilhete = null
# ---------------------------------------------------------------- 10. a volta
var feijao: Feijao
var pinguim: Node3D
func achou() -> void:
	j.vai("abrir", 1.1)
	if is_instance_valid(feijao): await _acha_feijao()
	if is_instance_valid(pinguim): await _guarda_pinguim()
func _acha_feijao() -> void:
	j.hud.mostra("OLHA_FEIJAO")
	await espera(1.1)
	guia(feijao, meio_de(feijao))
	await clica([feijao], 0.25)
	j.hud.mostra("")
	Som.toca("papel", 1.0); Som.toca("toque_mole", 0.5)
	feijao.reparent(j)
	# chega perto da camera; a plaquinha, que veio deitada, fica em pe
	var a := feijao.global_transform
	var b := j.cam.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.UP, -0.18), Vector3(-0.05, -1.45, -2.5 / tan(deg_to_rad(j.cam.fov) / 2.0)))
	j.hud.lembra("FEIJAO")
	var t := 0.0
	while t < 8.0 and not (t > 1.2 and m.apertou and not j.hud.ocupado()):
		t += await quadro
		var o := b
		o.basis = b.basis * Basis(Vector3.UP, 0.16 * sin(t * 0.9))
		o.origin += j.cam.global_basis.y * 0.05 * sin(t * 1.4)
		feijao.global_transform = a.interpolate_with(o, smoothstep(0.0, 0.9, t))
		feijao.deita(1.0 - smoothstep(0.25, 1.0, t))
	m.larga()
	var pe := Vector3(5.6, 0, 1.2) # pousa ao lado da lancheira, e a mao leva
	arco(feijao, pe, 0.7, Vector3.ZERO, 0.6)
	await espera(0.72)
	Som.toca_em("toque_mole", j.lado(pe), 0.5)
	j.fis.poe(feijao, "mole", 0.2)
	j.hud.mostra("FEIJAO_VIDRO")
	await leva_ate([feijao], ESPERA + Vector3(0, 0, -0.4), 1.7, func(n: Node3D) -> void:
		j.fis.tira(n)
		anda(n, ESPERA + Vector3(0, 2.4, 0), 0.22, Vector3.ZERO)
		await espera(0.23)
		anda(n, ESPERA + Vector3(0, Vidro.FUNDO, 0), 0.26)
		await espera(0.27)
		Som.toca("toque_mole", 0.9); Som.toca("toque_plastico", 0.35, 1.4))
	vidro.planta(feijao)
	j.quica(vidro, 0.05); Som.nota(3, 0.5)
	await espera(0.6)
	j.fis.tira(vidro)
	arco(vidro, JANELA, 0.9, Vector3(0, 0.15, 0), 1.6)
	await espera(0.9)
	Som.toca_em("toque_madeira", j.lado(JANELA), 0.5, 1.2)
	_vidro_espera()
func _vidro_espera() -> void: ## no balcao, embaixo da janela, ate a noite
	vidro.position = JANELA; vidro.rotation = Vector3(0, 0.15, 0)
	j.fis.poe(vidro, "plastico", 2.0)
func _guarda_pinguim() -> void: ## mole, de cachecol: ele volta para o congelador e amanha esta pronto de novo
	j.hud.mostra("PINGUIM_VOLTA")
	while true:
		guia(pinguim, meio_de(pinguim), Vector3(-6.4, 0.4, -2.6))
		await pega([pinguim], 0.15)
		Som.toca("gelatina", 0.8)
		var de := pinguim.global_transform
		pinguim.reparent(j)
		var v := Vector3.ZERO
		var ant := pinguim.position
		while m.segura: # balanca como um saquinho de agua
			var dt: float = await quadro
			var q := m.plano(2.2)
			pinguim.position = pinguim.position.lerp(Vector3(q.x, 2.2, q.z), 1.0 - exp(-dt * 12.0))
			v = v.lerp((pinguim.position - ant) / maxf(dt, 0.0001), 1.0 - exp(-dt * 7.0)); ant = pinguim.position
			pinguim.rotation.x = clampf(v.z * 0.04, -0.4, 0.4); pinguim.rotation.z = clampf(-v.x * 0.04, -0.4, 0.4)
			pinguim.scale = Vector3(1.0 + clampf(absf(v.x) * 0.012, 0.0, 0.14), 1.0, 1.0 + clampf(absf(v.z) * 0.012, 0.0, 0.14))
		if Vector2(pinguim.position.x, pinguim.position.z).distance_to(Vector2(de.origin.x, de.origin.z)) > 1.6 or absf(pinguim.position.x) > 4.2: break
		pinguim.reparent(j.cx); anda(pinguim, j.cx.to_local(de.origin), 0.3, Vector3(0, pinguim.rotation.y, 0)); pinguim.scale = Vector3.ONE
		await espera(0.32)
	j.guia = {}
	arco(pinguim, Vector3(-13.5, 6.0, -9.0), 0.8, Vector3(-0.8, 0.4, 0.3), 2.2) # a geladeira fica logo ali atras
	await espera(0.8)
	Som.toca_em("geladeira", j.lado(Vector3(-13.6, 0, -6)), 0.8)
	pinguim.queue_free(); pinguim = null
	j.hud.mostra("")
	await espera(0.4)
## a ultima coisa do dia: o vidro ganha um lugar no peitoril, onde a mao quiser, sem empurrar o barco
func antes_da_luz() -> void:
	j.fis.tira(vidro)
	j.hud.mostra("FEIJAO_JANELA")
	var meia := 0.93
	var bx := float(Salvo.dados.get("barco_x", -2.5)) if Salvo.dados.get("barco", false) else 99.0
	var alvo := PEITORIL.x if absf(PEITORIL.x - bx) > 2.0 else bx + 2.1 if bx < 1.0 else bx - 2.1
	while true:
		guia(vidro, vidro.position + Vector3(0, 1.0, 0), Vector3(alvo, PEITORIL.y + 1.9, PEITORIL.z))
		await pega([vidro], 0.4)
		Som.toca("toque_plastico", 0.6)
		m.treme(0.12, 0.03)
		while m.segura:
			var dt: float = await quadro
			var q := m.plano_z(-6.4)
			var sobe := smoothstep(PEITORIL.y - 0.1, PEITORIL.y + 0.35, vidro.position.y) # sobe pela frente do peitoril e so entao passa por cima
			var x := clampf(q.x, PONTAS.x, PONTAS.y)
			if sobe > 0.0 and absf(x - bx) < 2.0: # ao lado do barco, no lado em que ha lugar
				var direita := bx + 2.0 <= PONTAS.y and (vidro.position.x > bx or bx - 2.0 < PONTAS.x)
				x = bx + (2.0 if direita else -2.0)
			var al := Vector3(x, clampf(q.y - 1.0, 0.0, 9.0), lerpf(-5.40, PEITORIL.z, sobe))
			var p := vidro.position.lerp(al, 1.0 - exp(-dt * 13.0))
			if p.z - meia < -6.35: p.y = maxf(p.y, PEITORIL.y)
			vidro.rotation.z = lerpf(vidro.rotation.z, clampf((al.x - vidro.position.x) * -0.12, -0.2, 0.2), 1.0 - exp(-dt * 8.0))
			vidro.position = p
		if vidro.position.y > PEITORIL.y - 0.4 and m.plano_z(-6.4).y > PEITORIL.y: break
		arco(vidro, JANELA, 0.5, Vector3(0, 0.15, 0), 0.3)
		await espera(0.5)
		Som.toca_em("toque_madeira", j.lado(JANELA), 0.5)
	j.guia = {}
	var fim_ := Vector3(vidro.position.x, PEITORIL.y, PEITORIL.z)
	if vidro.position.y < PEITORIL.y + 0.4: anda(vidro, Vector3(fim_.x, PEITORIL.y + 0.45, -5.40), 0.16); await espera(0.16)
	arco(vidro, fim_, 0.36, Vector3(0, 0.12, 0), 0.25)
	await espera(0.36)
	Som.toca_em("toque_madeira", j.lado(fim_), 0.6, 1.1); Som.toca_em("toque_plastico", j.lado(fim_), 0.4, 1.3)
	j.hud.mostra("")
	Salvo.dados.feijao = maxi(1, int(Salvo.dados.feijao)); Salvo.dados.feijao_x = fim_.x; Salvo.grava()
	await espera(0.9)
func suja_lancheira(calma: bool) -> void: # hoje a sujeira e calda de manga
	for n: MeshInstance3D in [j.base, j.tampa_m]:
		var s := n.material_override as ShaderMaterial
		for k: Array in [["mancha_a", Vector3(1.0, 0.83, 0.36)], ["mancha_b", Vector3(0.98, 0.66, 0.16)], ["crosta_a", Vector3(0.96, 0.72, 0.24)], ["crosta_b", Vector3(0.86, 0.52, 0.12)], ["crosta_c", Vector3(0.62, 0.33, 0.08)]]: s.set_shader_parameter(k[0], k[1])
	await super(calma)
func restos(calma: bool) -> Array: ## ovo que ficou perto do gelo ela comeu; o que passou calor voltou inteiro, suando
	var dentro := j.cx.global_transform.affine_inverse()
	var quentes: Array = Grade.quentes(pecas).map(func(d: Dictionary) -> int: return d.id)
	var onde_foi := func(d: Dictionary) -> Vector3: var p: Vector3 = dentro * mundo(d); return Vector3(p.x, 0.22, p.z)
	var de := {}
	for d in pecas:
		if not de.has(d.tipo): de[d.tipo] = []
		de[d.tipo].append({"p": onde_foi.call(d), "rot": d.rot, "quente": d.id in quentes, "tam": d.fim - d.ini if d.has("ini") else 0})
		(d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	var g := Manga.new([2, 7, 12], true) # a casca, com os cubinhos que a boca nao alcancou
	j.cx.add_child(g); g.position = de.manga[0].p; g.rotation.y = -de.manga[0].rot * PI / 2; s.append(g); g.set_meta("lembra", "L_SOBRA_MANGA")
	pinguim = poe("pinguim", de.pinguim[0].p, -de.pinguim[0].rot * PI / 2, j.cx)
	pinguim.set_meta("lembra", "L_SOBRA_PINGUIM")
	var ca := poe("elastico", Vector3(0, 0.36, -0.30), 0.0, pinguim) # o cachecol e um dos elasticos do cabelo dela
	ca.rotation.x = PI / 2; ca.scale = Vector3(1.25, 1.25, 1.06)
	for o: Dictionary in de.ovo:
		if not o.quente: continue
		var e := Ovo.meia()
		j.cx.add_child(e); e.position = o.p; e.rotation.y = -o.rot * PI / 2; s.append(e); e.set_meta("lembra", "L_SOBRA_OVO")
		if e.material_override is ShaderMaterial: (e.material_override as ShaderMaterial).set_shader_parameter("suor", 1.0)
	var ro: Array = de.rolinho.duplicate()
	ro.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tam > b.tam)
	if calma: await quadro
	var po := Rolinho.new(6, 7, false, true) # a ultima fatia, com uma mordida
	j.cx.add_child(po); po.position = ro[0].p + Vector3(0.05, 0, 0.1); po.rotation.y = 0.7; s.append(po); po.set_meta("lembra", "L_SOBRA_ROLINHO")
	if calma: await quadro
	feijao = Feijao.new(1, Salvo.le_imagem(nome_bilhete()), not calma)
	j.cx.add_child(feijao)
	if calma: await feijao.escreve(quadro)
	var duros: Array = [pinguim] + s
	var c := canto_livre(duros, Feijao.MEIA, pinguim.position)
	if c.folga < 0.0: s.erase(po); duros.erase(po); po.queue_free(); c = canto_livre(duros, Feijao.MEIA, pinguim.position) # nao sobrou canto: ela comeu a fatia toda
	feijao.deita(1.0)
	feijao.rotation.y = c.giro; feijao.position = c.p - Basis(Vector3.UP, c.giro) * Vector3(Feijao.MEIA.x - 0.55, 0, 0) # o algodao fica numa ponta; a plaquinha, na outra
	var livre := func(p: Vector3, r: float) -> bool: return ([feijao] + duros).all(func(n: Node3D) -> bool: return not (n.transform * Pecas.limites(n)).grow(r).has_point(p + Vector3(0, 0.1, 0)))
	var i := 0
	for o: Dictionary in de.morango: # das frutas voltaram so os cabinhos
		i += 1
		if not livre.call(o.p, 0.25): continue
		var k := poe("cabinho", o.p + Vector3(0.1 * sin(i * 2.4), 0, 0.1 * cos(i * 1.7)), i * 1.9, j.cx); s.append(k); k.set_meta("lembra", "L_SOBRA_MORANGO")
	for o: Dictionary in de.ovo: # migalha de gema onde ela comeu
		if o.quente: continue
		for q in 5:
			var t := randf_range(0.06, 0.15)
			var p: Vector3 = o.p + Vector3(randf_range(-0.45, 0.45), t * 0.3, randf_range(-0.6, 0.6))
			if not livre.call(p, 0.12): continue
			var f := Pecas.migalha(t, Color(0.98, 0.76, 0.24))
			j.cx.add_child(f); f.position = p; f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	return s
func dedo(mt: Mascara, calma: bool) -> void: ## um caracol, com o dedo sujo de calda
	for i in 96:
		if calma and i % 30 == 0: await quadro
		var x := i / 96.0
		var p: Vector2
		if x < 0.62: var a := x / 0.62 * TAU * 2.1; p = Vector2(0.25, 0.25) + Vector2(cos(a), sin(a)) * (0.10 + 0.105 * a / PI * 0.62) # a concha, de dentro para fora
		elif x < 0.86: var y := (x - 0.62) / 0.24; p = Vector2(0.75 - 2.2 * y, -0.52 + 0.05 * sin(y * PI)) # o corpo
		else: var y := (x - 0.86) / 0.14; p = Vector2(-1.42 - 0.16 * y + (0.30 if i % 2 else 0.0), -0.45 + 0.62 * y) # o pescoco e as antenas
		mt.pincel(Vector3(p.x, 0, 2.55 - p.y), 0.12 + 0.02 * sin(x * 40.0), Vector4(1.0, -1, -1, -1), 1.0)
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void:
	do_gelo()
	for i in 2:
		var o := Ovo.meia()
		j.add_child(o); o.position = METADES[i]; o.rotation.y = -PI / 2
		nova("ovo", o, 2, 3, 2, METADES[i]).rot = 1
	var g := Manga.new([], true)
	j.add_child(g); g.position = MANGA
	nova("manga", g, 3, 4, 3, MANGA)
	garrafa = _cor_do_suco(faz_garrafa(GARRAFA, true))
	var r := Rolinho.new()
	j.add_child(r); r.position = casa_tira
	var d := nova("rolinho", r, Rolinho.N, 2, 3, casa_tira); d.ini = 0; d.fim = Rolinho.N
	faca = mesa.get("faca")
func arruma(n: int) -> void:
	await super(n)
	if n >= 10: # a tarde ja comecou: o feijao esta no vidro e o pinguim, no congelador
		j.fis.tira(vidro)
		vidro.planta(feijao)
		_vidro_espera()
		pinguim.queue_free(); pinguim = null
func sem_corpo() -> Array: return []
func relevos() -> void: ## contas feitas ainda na tela de abertura
	super()
	var o := Ovo.meia() # o corpo da metade leva setenta milissegundos para calcular: feito so no corte, ele engasgava a tela
	Fisica._formas(o); o.free()
func aquece() -> Array[Callable]: return [func() -> Node3D: return Rolinho.new(0, Rolinho.N, true), func() -> Node3D: return Rolinho.new(), func() -> Node3D: var o := Ovo.new(); o.em_placas(); return o, func() -> Node3D: return Manga.new([], true), func() -> Node3D: return Vidro.new(1.0, Feijao.new()), Carga._com.bind("encaixe", "travessa"), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta())]
