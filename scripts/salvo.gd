extends Node
## Progresso local. Nunca quebra o jogo se o armazenamento estiver bloqueado.
const ARQ := "user://salvo.json"
const FASES := 7 ## quantos dias o jogo tem
var dados := {"versao": 1, "fase": 1, "etapa": 0, "enviado": {}, "adesivos": [], "cor": 0, "bilhete": false, "conquistas": [], "moedas": 0,
	"pedidos": [], "voltas": {}, "estrelas": {}, "tudo": false, "barco": false, "feijao": 0, "fada": false, "mel": false, "varal": [], "mao": 0, "mensageiro": [], # os cartoes da geladeira: ficam de um dia para o outro
	"gostos": [], "arrumo": [], "feito": {}, # a lancheira de hoje: os gostos que ela atendeu, onde ficou cada coisa e como cada uma foi preparada
	"op": {"efeitos": 1.0, "musica": 0.7, "ambiente": 0.8, "asmr": false, "clicar": false, "reduzir": false, "legendas": false, "leve": false, "nivel": 2, "texto": 1.0, "lingua": ""}}
func _ready() -> void:
	if FileAccess.file_exists(ARQ):
		var f := FileAccess.open(ARQ, FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				for k: String in d:
					if k == "op": (dados.op as Dictionary).merge(d.op, true)
					else: dados[k] = d[k]
				if not d.has("fase") and int(dados.etapa) == 0 and "PRIMEIRO_DIA" in dados.conquistas: amanhece(2) # salvo de quando so havia o primeiro dia, ja terminado: acorda no segundo
				elif int(dados.etapa) >= 12: amanhece(amanha(int(dados.fase))) # fechou o jogo no fim do dia: acorda no seguinte
	if dados.op.lingua != "": TranslationServer.set_locale(dados.op.lingua)
	elif not OS.get_locale().begins_with("pt"): TranslationServer.set_locale("en")
	else: TranslationServer.set_locale("pt_BR")
func grava() -> void:
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(dados))
func estrelas(l: String) -> Array: return (dados.estrelas as Dictionary).get(l, [])
func ja_viveu(f: int) -> bool: return Gostos.da_fase(f).any(func(l: String) -> bool: return (dados.voltas as Dictionary).has(l)) ## algum dia destes ja chegou ao fim?
func todas(f: int) -> bool: return Gostos.da_fase(f).all(func(l: String) -> bool: return estrelas(l).size() >= 3)
## que dia vem depois de f: primeiro o que ainda nao aconteceu; depois o que guarda uma lancheira nova, ou uma estrela; tudo achado, o seguinte
func amanha(f: int) -> int:
	var l := range(1, FASES + 1).map(func(i: int) -> int: return (f - 1 + i) % FASES + 1) # do dia seguinte ate este mesmo
	for falta: Callable in [func(d: int) -> bool: return not ja_viveu(d), func(d: int) -> bool: return not Gostos.da_fase(d).all(func(k: String) -> bool: return (dados.voltas as Dictionary).has(k)), func(d: int) -> bool: return not todas(d)]:
		for d: int in l:
			if falta.call(d): return d
	return l[0]
## a lancheira vem sozinha: cada dia comeca com uma, a que melhor apresenta o gesto dele, e as outras chegam quando ele volta.
## Vistas todas, vem a que tem menos estrelas, sem repetir a ultima
func vem(f: int) -> String:
	var l := lancheiras(f)
	for x: String in l:
		if not (dados.voltas as Dictionary).has(chave(x, f)): return x
	var i := l.find(dados.get("lancheira", "")) + 1
	var r: String = l[i % l.size()]
	for k in l.size():
		var x: String = l[(i + k) % l.size()]
		if estrelas(chave(x, f)).size() < estrelas(chave(r, f)).size(): r = x
	return r
static var _caixas := {}
static func lancheiras(f: int) -> Array: ## as daquele dia, na ordem em que chegam: ate os nove anos sao tres, e aos dez a lancheira e outra
	if not _caixas.has(f): _caixas[f] = (JSON.parse_string(FileAccess.get_file_as_string("res://data/fases/fase_%02d.json" % f)) as Dictionary).lancheiras
	return _caixas[f]
func caixa(f: int, pede := "") -> String: ## a de hoje. Um salvo antigo, ou --lancheira, pode pedir uma que este dia nao tem: vale a primeira dele
	var q: String = pede if pede != "" else str(dados.get("lancheira", ""))
	return q if q in lancheiras(f) else str(lancheiras(f)[0])
func amanhece(f: int, l := "") -> void: ## comeca o dia f do zero
	zera_fase()
	dados.lancheira = l if l != "" else vem(f)
	dados.fase = f
	grava()
## o nome de uma lancheira num dia, para os cartoes e as estrelas: "tres" no primeiro, "2_tres" no segundo
static func chave(l: String, f: int) -> String: return l if f == 1 else "%d_%s" % [f, l]
func op(k: String) -> Variant: return dados.op[k]
func muda(k: String, v: Variant) -> void:
	dados.op[k] = v
	grava()
	Som.volumes()
func zera_fase() -> void:
	dados.etapa = 0; dados.enviado = {}; dados.adesivos = []; dados.cor = 0; dados.bilhete = false; dados.gostos = []; dados.arrumo = []; dados.feito = {}
	grava()
func imagem(nome: String, im: Image) -> void: im.save_png("user://%s.png" % nome)
func le_imagem(nome: String) -> Image:
	var c := "user://%s.png" % nome
	if not FileAccess.file_exists(c): return null
	return Image.load_from_file(c)
