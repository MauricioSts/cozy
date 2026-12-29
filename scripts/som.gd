extends Node
## Efeitos com variacao, lacos que seguem a mao, ambiente, frases esparsas e temas.
## No navegador tudo toca como amostra e os efeitos de barramento nao existem: a sala ja vem gravada nos arquivos, aqui e so acabamento.
signal legenda(nome: String)
const LACOS: Array[String] = ["esfrega", "torneira", "enxague", "iogurte", "coco", "casca", "encher", "arrasto", "agua_cuba", "pano_seco", "pano_umido", "amb_passaros", "amb_mar", "amb_geladeira", "noite", "chuva", "espalha", "espreme", "cigarra", "ventilador", "massinha", "forno", "tique", "dedo_vidro", "vento", "mel", "palma", "descascador", "peneira", "abelhas", "mexe", "milho", "sanfona", "fogueira", "manivela", "bate_vitamina", "ventania"]
const TEMAS: Array[String] = ["tema_dia", "tema_desenho", "tema_fim", "tema_festa", "tema_vento"]
const MANHA := {"amb_passaros": 0.7, "amb_mar": 0.6, "amb_geladeira": 0.5, "noite": 0.0, "chuva": 0.0, "cigarra": 0.0, "ventilador": 0.0, "vento": 0.0, "abelhas": 0.0, "sanfona": 0.0, "fogueira": 0.0, "ventania": 0.0}
const VENTO := 0.55 ## o ventilador fica no fundo, atras de tudo o que a mao faz
const LADOS: Array[float] = [-0.35, -0.18, 0.0, 0.18, 0.35]
const COCO := 4.2 ## segundos do coco.ogg em que a garrafa enche (ver gera_audio2.py)
const CAUDA := 2.4 ## depois disso, garrafa cheia, em laco
const JUNTA := 0.025 ## o mesmo som dentro deste tempo vira um so
var _var := {}
var _ult := {}
var _quando := {} ## nome -> [instante, voz]
var _pool: Array[AudioStreamPlayer] = []
var _ini: Array[float] = []
var _forca: Array[float] = []
var _i := 0
var _lacos := {}
var _alvo := {}
var _nivel := {}
var _onde := {}
var _tom := {}
var _pc := 0.0 ## onde o coco esta. Contado aqui: no navegador, com amostras, nao da para confiar em get_playback_position()
var _mus: AudioStreamPlayer
var _frases: Array[AudioStream] = []
var _frase := -1
var _mv := 0.0
var _temas := {}
var _tem: Array[AudioStreamPlayer] = [] ## dois tocadores, para um tema sair enquanto o outro entra
var _tv: Array[float] = [0.0, 0.0]
var _ta: Array[float] = [0.0, 0.0]
var _it := 0
var _prox := 6.0
var _abafa := 0.0
var _com_tema := false ## duas musicas ao mesmo tempo, nunca: a sanfona da rua espera o tema acabar
var _duck := 1.0
var _silencio := 0.0
var _cena := 0
var ligado := false
var chove := 0.0: ## o som da chuva acompanha a janela, tambem ao retomar um dia salvo
	set(v):
		chove = v
		if ligado: _alvo["chuva"] = 0.9 * v
var vento := 0.0: ## 1 com o ventilador ligado, no dia de calor
	set(v):
		vento = v
		if ligado: _alvo["ventilador"] = VENTO * v
var radio := true:
	set(v):
		if v and not radio: _prox = 0.5
		radio = v
func _ready() -> void:
	_barramentos()
	var web := OS.has_feature("web")
	for a in ResourceLoader.list_directory("res://audio"):
		if not a.ends_with(".wav") or not "_" in a: continue
		var n := a.get_basename()
		var base := n.substr(0, n.rfind("_"))
		if not _var.has(base): _var[base] = {}
		_var[base][int(n.substr(n.rfind("_") + 1))] = load("res://audio/" + a)
	for n: String in _var: # em ordem: a nota i precisa ser mesmo a nota i
		var ks: Array = _var[n].keys()
		ks.sort()
		_var[n] = ks.map(func(k: int) -> AudioStream: return _var[n][k])
		if web:
			for s: AudioStream in _var[n]: AudioServer.register_stream_as_sample(s)
	for k in 32:
		_pool.append(_toca_disco("Efeitos")); _ini.append(-1.0); _forca.append(0.0)
	for n in LACOS:
		var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
		s.loop = true
		if n == "coco": s.loop_offset = COCO
		var p := _toca_disco("Musica" if n == "sanfona" else "Ambiente" if MANHA.has(n) else "Efeitos") # a sanfona e musica: cala com ela
		p.stream = s
		_lacos[n] = p; _alvo[n] = 0.0; _nivel[n] = 0.0; _tom[n] = 1.0
		if web: AudioServer.register_stream_as_sample(s)
	for i in 4 if web else 8: _frases.append(load("res://audio/musica_%d.ogg" % i)) # tudo na abertura: carregar no meio do jogo engasga
	for n in TEMAS: _temas[n] = load("res://audio/%s.ogg" % n)
	if web:
		for s: AudioStream in Array(_frases) + _temas.values(): AudioServer.register_stream_as_sample(s)
	_mus = _toca_disco("Musica")
	for i in 2: _tem.append(_toca_disco("Musica"))
	volumes()
func _toca_disco(barra: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = barra
	p.volume_db = -60.0
	add_child(p)
	return p
func _barra(nome: String, destino: String, ef: Array = []) -> void:
	if AudioServer.get_bus_index(nome) < 0:
		AudioServer.add_bus()
		var n := AudioServer.bus_count - 1
		AudioServer.set_bus_name(n, nome)
		AudioServer.set_bus_send(n, destino)
	if OS.has_feature("web"): return
	for e: AudioEffect in ef: AudioServer.add_bus_effect(AudioServer.get_bus_index(nome), e)
func _barramentos() -> void:
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0; lim.release = 0.15
	_barra("Master", "", [lim])
	var eq := AudioEffectEQ6.new()
	for x: Array in [[0, -5.0], [2, 0.5], [4, -1.5], [5, -1.5]]: eq.set_band_gain_db(x[0], x[1])
	var sala := AudioEffectReverb.new()
	sala.room_size = 0.22; sala.damping = 0.8; sala.spread = 0.7; sala.hipass = 0.2; sala.predelay_msec = 20.0; sala.predelay_feedback = 0.0
	sala.dry = 1.0; sala.wet = 0.06
	_barra("Efeitos", "Master", [eq, sala])
	_barra("Musica", "Master"); _barra("Ambiente", "Master")
	for i in LADOS.size():
		if i == 2: continue
		var pan := AudioEffectPanner.new()
		pan.pan = LADOS[i]
		_barra("Efeitos%d" % i, "Efeitos", [pan])
func volumes() -> void:
	for x: Array in [["Efeitos", Salvo.op("efeitos")], ["Musica", 0.0 if Salvo.op("asmr") else Salvo.op("musica")], ["Ambiente", Salvo.op("ambiente")]]:
		var i := AudioServer.get_bus_index(x[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(x[1], 0.0001)))
		AudioServer.set_bus_mute(i, x[1] <= 0.001)
func toca(nome: String, vol := 1.0, tom := 1.0) -> void: _efeito(nome, vol, tom, "Efeitos")
## tela = -1 (esquerda) a 1 (direita): panorama discreto, no maximo 35%
func toca_em(nome: String, tela: float, vol := 1.0, tom := 1.0) -> void:
	var k := clampi(roundi((tela + 1.0) * 2.0), 0, 4)
	_efeito(nome, vol, tom, "Efeitos" if k == 2 else "Efeitos%d" % k)
var troca := {} ## no dia da lata, a trava estala como metal: nome de sempre -> nome de hoje
func puro(nome: String, vol := 1.0, tom := 1.0) -> void: ## o som de sempre, mesmo no dia da lata: a garrafa e a jarra continuam as mesmas
	var t := troca
	troca = {}; toca(nome, vol, tom); troca = t
func _efeito(nome: String, vol: float, tom: float, barra: String) -> void:
	if _var.has(troca.get(nome, "")): nome = troca[nome]
	if not ligado or not _var.has(nome) or (_silencio > 0.0 and vol < 0.9): return
	var l: Array = _var[nome]
	var k := randi() % l.size()
	if l.size() > 1 and k == _ult.get(nome, -1): k = (k + 1) % l.size()
	if not _dispara(nome, l[k], vol * randf_range(0.88, 1.0), tom * randf_range(0.965, 1.035), barra): return
	_ult[nome] = k
	_abafa = maxf(_abafa, 0.9)
	if vol >= 0.7: legenda.emit(nome)
func nota(i: int, vol := 0.9) -> void:
	if not ligado: return
	var k := posmod(i, _var["nota"].size())
	_dispara("nota%d" % k, _var["nota"][k], vol, 1.0, "Efeitos")
func tubo(i: int, vol := 0.6) -> void: ## o mensageiro dos ventos: afinado, sem sorteio
	if ligado: _dispara("tubo%d" % i, _var["tubo"][i], vol, 1.0, "Efeitos")
func _dispara(chave: String, s: AudioStream, vol: float, tom: float, barra: String) -> bool:
	var t := Time.get_ticks_usec() * 1e-6
	var u: Array = _quando.get(chave, [-1.0, 0])
	if t - u[0] < JUNTA:
		if vol > _forca[u[1]]: _forca[u[1]] = vol; _pool[u[1]].volume_db = linear_to_db(vol)
		return false
	var v := _voz(t, vol)
	if v < 0: return false
	var p := _pool[v]
	p.stop()
	p.stream = s; p.bus = barra; p.pitch_scale = maxf(tom, 0.05)
	p.volume_db = linear_to_db(maxf(vol, 0.001))
	p.play()
	_ini[v] = t; _forca[v] = vol; _quando[chave] = [t, v]
	return true
## voz livre; se nao houver, a mais fraca e antiga. Nunca corta o ataque de um som, nem um mais forte que o novo
func _voz(t: float, vol: float) -> int:
	var r := -1
	var menor := vol * 1.2
	for k in _pool.size():
		var i := (_i + k) % _pool.size()
		if not _pool[i].playing: r = i; break
		var idade := t - _ini[i]
		var f := _forca[i] * exp(-idade * 7.0)
		if idade > 0.09 and f < menor: menor = f; r = i
	if r >= 0: _i = (r + 1) % _pool.size()
	return r
## v = volume; onde (0..1) = nivel do copo, para o coco; tom = altura
func laco(nome: String, v: float, onde := -1.0, tom := 1.0) -> void:
	if not _lacos.has(nome): return
	_alvo[nome] = v
	if onde >= 0.0: _onde[nome] = onde
	if v > 0.0: _tom[nome] = tom # ao soltar, o som some na altura em que estava
func silencio(s: float) -> void: _silencio = maxf(_silencio, s)
func liga() -> void:
	if ligado: return
	ligado = true
	_amanhece()
func _amanhece() -> void: # Som sobrevive a troca de cena: sem isto o dia seguinte nascia sem passaros e com lacos presos
	for n: String in _lacos: _alvo[n] = MANHA.get(n, 0.0)
	_alvo["chuva"] = 0.9 * chove; _alvo["amb_passaros"] *= 1.0 - chove; _alvo["ventilador"] = VENTO * vento
	_onde.clear()
	_ta = [0.0, 0.0]
## tema por cima de tudo: as frases esparsas calam e so voltam depois. tema("") encerra. O arquivo ja nasce do silencio, entao entra inteiro
func tema(nome: String, vol := 1.0) -> void:
	var novo: AudioStream = _temas.get(nome)
	if novo and _tem[_it].playing and _tem[_it].stream == novo and _ta[_it] > 0.0: _ta[_it] = vol; return
	_ta = [0.0, 0.0]
	if novo == null or not ligado or Salvo.op("asmr"): return
	_it = 1 - _it
	_ta[_it] = vol; _tv[_it] = vol
	_tem[_it].stream = novo
	_tem[_it].volume_db = linear_to_db(maxf(vol, 0.001)) - 5.0
	_tem[_it].play()
	legenda.emit("musica")
func _process(dt: float) -> void:
	var c := get_tree().current_scene
	if c and c.get_instance_id() != _cena: # zera quando a cena velha sai, nunca depois: a nova pode ja ter pedido noite ou tema no _ready
		_cena = c.get_instance_id()
		c.tree_exiting.connect(_amanhece, CONNECT_ONE_SHOT)
	_silencio = maxf(0.0, _silencio - dt)
	_abafa = maxf(0.0, _abafa - dt)
	for n: String in _lacos: _anda_laco(n, dt)
	_anda_musica(dt)
func _anda_laco(n: String, dt: float) -> void:
	var p: AudioStreamPlayer = _lacos[n]
	var quer: float = _alvo[n] if ligado and not (_com_tema and n == "sanfona") else 0.0
	var a: float = lerpf(_nivel[n], quer, 1.0 - exp(-dt * (1.2 if MANHA.has(n) else 13.0 if quer > _nivel[n] else 9.0)))
	_nivel[n] = a
	p.volume_db = linear_to_db(maxf(a, 0.001))
	var tom: float = _tom[n]
	var nivel: float = _onde.get(n, 0.0) * COCO
	if quer > 0.0 and a > 0.004 and not p.playing:
		p.pitch_scale = tom
		if n == "coco": _pc = nivel
		p.play(nivel if n == "coco" else randf() * p.stream.get_length() * 0.95)
		if not n.begins_with("amb_"): legenda.emit(n)
	elif a <= 0.003 and quer <= 0.0 and p.playing: p.stop()
	elif n == "coco" and p.playing: # acompanha o nivel do copo, encha ele depressa ou devagar
		_pc += dt * p.pitch_scale
		if _pc > COCO + CAUDA: _pc -= CAUDA
		var falta := nivel - minf(_pc, COCO)
		if quer > 0.0 and absf(falta) > 1.2: _pc = nivel; p.play(nivel)
		elif quer > 0.0: tom *= clampf(1.0 + falta * 1.1, 0.7, 1.4)
	p.pitch_scale = maxf(0.05, lerpf(p.pitch_scale, tom, 1.0 - exp(-dt * 10.0)))
func _anda_musica(dt: float) -> void:
	_duck = lerpf(_duck, 0.45 if _abafa > 0.0 else 1.0, 1.0 - exp(-dt * (4.0 if _abafa > 0.0 else 0.8)))
	var tema_ativo := false
	for i in 2:
		if not _tem[i].playing: continue
		var q := _ta[i] if ligado else 0.0
		_tv[i] = lerpf(_tv[i], q, 1.0 - exp(-dt * 2.5))
		_tem[i].volume_db = linear_to_db(maxf(_tv[i] * lerpf(1.0, _duck, 0.6), 0.001)) - 5.0
		if q > 0.0: tema_ativo = true
		elif _tv[i] < 0.004: _tem[i].stop()
	_com_tema = tema_ativo
	if tema_ativo: _prox = maxf(_prox, 7.0)
	var pode: bool = ligado and radio and not tema_ativo and _alvo["sanfona"] <= 0.0
	if _mus.playing:
		_mv = lerpf(_mv, 1.0 if pode else 0.0, 1.0 - exp(-dt * 2.5))
		_mus.volume_db = linear_to_db(maxf(_mv * _duck, 0.001)) - 13.0
		if not pode and _mv < 0.004: _mus.stop()
	elif pode:
		_prox -= dt
		if _prox > 0.0: return
		_prox = randf_range(9.0, 24.0)
		_frase = (_frase + 1 + randi() % (_frases.size() - 1)) % _frases.size()
		_mus.stream = _frases[_frase]
		_mv = 1.0
		_mus.volume_db = linear_to_db(maxf(_duck, 0.001)) - 13.0
		_mus.play()
