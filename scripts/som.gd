extends Node
## Efeitos com variacao, lacos que seguem a mao, ambiente e musica esparsa.
signal legenda(nome: String)
var _var := {}
var _ult := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _lacos := {}
var _alvo := {}
var _onde := {}
var _mus: AudioStreamPlayer
var _prox := 6.0
var _abafa := 0.0
var _silencio := 0.0
var ligado := false
var radio := true
func _ready() -> void:
	for b: String in ["Efeitos", "Musica", "Ambiente"]:
		AudioServer.add_bus()
		var n := AudioServer.bus_count - 1
		AudioServer.set_bus_name(n, b)
		AudioServer.set_bus_send(n, "Master")
	for a in ResourceLoader.list_directory("res://audio"):
		if not a.ends_with(".wav") or not "_" in a: continue
		var n := a.get_basename()
		var base := n.substr(0, n.rfind("_"))
		if not _var.has(base): _var[base] = []
		_var[base].append(load("res://audio/" + a))
	for k in 28:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_pool.append(p)
	for n: String in ["esfrega", "torneira", "enxague", "iogurte", "coco", "casca", "amb_passaros", "amb_mar", "amb_geladeira"]:
		var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
		s.loop = n != "coco"
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Ambiente" if n.begins_with("amb") else "Efeitos"
		p.volume_db = -60
		add_child(p)
		_lacos[n] = p
		_alvo[n] = 0.0
	_mus = AudioStreamPlayer.new()
	_mus.bus = "Musica"
	add_child(_mus)
	volumes()
func volumes() -> void:
	for x: Array in [["Efeitos", Salvo.op("efeitos")], ["Musica", 0.0 if Salvo.op("asmr") else Salvo.op("musica")], ["Ambiente", Salvo.op("ambiente")]]:
		var i := AudioServer.get_bus_index(x[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(x[1], 0.0001)))
		AudioServer.set_bus_mute(i, x[1] <= 0.001)
func toca(nome: String, vol := 1.0, tom := 1.0) -> void:
	if not ligado or not _var.has(nome) or (_silencio > 0.0 and vol < 0.9): return
	var l: Array = _var[nome]
	var k := randi() % l.size()
	if l.size() > 1 and k == _ult.get(nome, -1): k = (k + 1) % l.size()
	_ult[nome] = k
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = l[k]
	p.volume_db = linear_to_db(maxf(vol * randf_range(0.88, 1.0), 0.001))
	p.pitch_scale = tom * randf_range(0.965, 1.035)
	p.play()
	_abafa = maxf(_abafa, 1.2)
	if vol >= 0.7: legenda.emit(nome)
func nota(i: int, vol := 0.9) -> void:
	if not ligado: return
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = _var["nota"][i % 8]
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = 1.0
	p.play()
## v = volume; onde (0..1) = de que ponto tocar quando recomeca (o copo enchendo); tom = altura
func laco(nome: String, v: float, onde := -1.0, tom := 1.0) -> void:
	_alvo[nome] = v
	if onde >= 0.0: _onde[nome] = onde
	(_lacos[nome] as AudioStreamPlayer).pitch_scale = tom
func silencio(s: float) -> void: _silencio = s
func liga() -> void:
	if ligado: return
	ligado = true
	laco("amb_passaros", 0.7); laco("amb_mar", 0.6); laco("amb_geladeira", 0.5)
func _process(dt: float) -> void:
	_silencio = maxf(0.0, _silencio - dt)
	_abafa = maxf(0.0, _abafa - dt)
	for n: String in _lacos:
		var p: AudioStreamPlayer = _lacos[n]
		var a := db_to_linear(p.volume_db)
		var amb := n.begins_with("amb")
		a = lerpf(a, _alvo[n] if ligado else 0.0, 1.0 - exp(-dt * (1.2 if amb else 14.0)))
		p.volume_db = linear_to_db(maxf(a, 0.001))
		if a > 0.004 and not p.playing and _alvo[n] > 0.0: p.play(_onde.get(n, 0.0) * p.stream.get_length() * 0.96)
		elif a <= 0.003 and p.playing and _alvo[n] == 0.0: p.stop()
	if ligado and radio:
		if not _mus.playing:
			_prox -= dt
			if _prox <= 0.0:
				_prox = randf_range(9.0, 24.0)
				_mus.stream = load("res://audio/musica_%d.ogg" % (randi() % 6))
				_mus.volume_db = -14
				_mus.play()
		else: _mus.volume_db = lerpf(_mus.volume_db, -21.0 if _abafa > 0.0 else -13.0, 1.0 - exp(-dt * 3.0))
