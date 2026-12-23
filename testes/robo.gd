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
	_roda()
	if j.arg.has("fotos"): _fotos()
func _fotos() -> void:
	while true:
		await get_tree().create_timer(float(j.arg.get("passo", "2.5"))).timeout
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
	while true:
		var dt := await q()
		var g: Dictionary = j.guia
		if g.is_empty(): parado = 0.0; continue
		parado += dt
		if parado < 0.25 / v: continue
		parado = 0.0
		if g.has("botao"): j.hud.clicou = true; j.guia = {}; continue
		if str(g.get("no")) + str(j.etapa) == str(ult.get("no")) + str(ult.get("e", -1)): tentativas += 1
		else: tentativas = 0
		ult = {"no": g.get("no"), "e": j.etapa}
		if tentativas > 0 and tentativas % 6 == 0: print("ROBO insistindo etapa ", j.etapa + 1, " em ", g.get("no"), " vez ", tentativas)
		if tentativas > 18: print("ROBO TRAVOU etapa ", j.etapa + 1); get_tree().quit(1); return
		await move(func() -> Vector2: return j.na_tela(g.de), 0.25, false)
		j.mao.forca(j.na_tela(g.de), false)
		await q()
		j.mao.forca(j.na_tela(g.de), true)
		await q(); await q()
		for k in int(g.get("gira", 0)): j.mao.gira = 1; await q()
		if g.get("esfrega", false):
			var t := 0.0
			while t < 14.0 and j.mao.segura and not j.guia.is_empty() and j.guia.get("esfrega", false) and j.guia.no == g.no:
				t += await q()
				if not j.guia.has("para"): break
				var c: Vector2 = j.na_tela(j.guia.para)
				j.mao.forca(j.mao.pos.lerp(c + Vector2(sin(t * 15.0) * 26.0, cos(t * 11.0) * 14.0), 0.22), true)
		elif g.has("para"): await move(func() -> Vector2: return j.na_tela(g.para), 0.75, true)
		var s := 0.0
		var nq := 0
		while s < maxf(g.get("segura", 0.0), 0.35) or nq < 7:
			s += await q() * minf(v, 1.0); nq += 1
		j.mao.forca(j.mao.pos, false)
		await q()
