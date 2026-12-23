extends Node
## Progresso local. Nunca quebra o jogo se o armazenamento estiver bloqueado.
const ARQ := "user://salvo.json"
var dados := {"versao": 1, "etapa": 0, "enviado": {}, "adesivos": [], "cor": 0, "bilhete": false, "conquistas": [], "moedas": 0,
	"pedidos": [], "voltas": {}, "estrelas": {}, "tudo": false, # os cartoes da geladeira: ficam de um dia para o outro
	"gostos": [], "arrumo": [], # a lancheira de hoje: os gostos que ela atendeu e onde ficou cada coisa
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
	if dados.op.lingua != "": TranslationServer.set_locale(dados.op.lingua)
	elif not OS.get_locale().begins_with("pt"): TranslationServer.set_locale("en")
	else: TranslationServer.set_locale("pt_BR")
func grava() -> void:
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(dados))
func estrelas(l: String) -> Array: return (dados.estrelas as Dictionary).get(l, [])
func todas() -> bool: return Gostos.DE.keys().all(func(l: String) -> bool: return estrelas(l).size() >= 3)
func op(k: String) -> Variant: return dados.op[k]
func muda(k: String, v: Variant) -> void:
	dados.op[k] = v
	grava()
	Som.volumes()
func zera_fase() -> void:
	dados.etapa = 0; dados.enviado = {}; dados.adesivos = []; dados.cor = 0; dados.bilhete = false; dados.gostos = []; dados.arrumo = []
	grava()
func imagem(nome: String, im: Image) -> void: im.save_png("user://%s.png" % nome)
func le_imagem(nome: String) -> Image:
	var c := "user://%s.png" % nome
	if not FileAccess.file_exists(c): return null
	return Image.load_from_file(c)
