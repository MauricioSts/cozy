class_name Feijao extends Node3D
## O feijao que ela plantou na escola: um chumaco de algodao, o broto e a plaquinha com o nome dele.
## A plaquinha e o bilhete da manha: por cima do que a mao desenhou, a primeira palavra que ela escreve sozinha.
const PAPEL := 0.92 ## lado da plaquinha
const HASTE := 1.50 ## do algodao ate o papel
const MEIA := Vector2(1.20, 0.52) ## metade do que ele ocupa deitado na lancheira; a plaquinha corre para +x
const TRACOS := { ## letra -> riscos, em coordenadas de 0 a 1; o J dela sai virado para o outro lado
	"J": [[[0.04, 0.03], [0.62, 0.0]], [[0.32, 0.0], [0.28, 0.42], [0.30, 0.78], [0.46, 0.97], [0.74, 0.97], [0.96, 0.70]]],
	"O": [[[0.52, 0.03], [0.22, 0.10], [0.04, 0.42], [0.10, 0.80], [0.42, 1.0], [0.78, 0.92], [0.98, 0.56], [0.88, 0.18], [0.60, 0.02], [0.44, 0.05]]],
	"A": [[[0.02, 1.0], [0.26, 0.50], [0.50, 0.0], [0.74, 0.48], [1.0, 0.98]], [[0.18, 0.66], [0.86, 0.60]]],
	"Ã": [[[0.02, 1.0], [0.26, 0.50], [0.50, 0.0], [0.74, 0.48], [1.0, 0.98]], [[0.18, 0.66], [0.86, 0.60]], [[0.12, -0.20], [0.32, -0.32], [0.56, -0.20], [0.86, -0.32]]],
	"C": [[[0.94, 0.20], [0.66, 0.02], [0.28, 0.10], [0.05, 0.46], [0.16, 0.84], [0.52, 1.0], [0.94, 0.84]]],
	"K": [[[0.14, 0.0], [0.10, 1.0]], [[0.90, 0.04], [0.16, 0.54], [0.96, 1.0]]]}
var placa := Node3D.new() ## gira em volta de onde o palito entra no algodao
var _im: Image
var _t: ImageTexture
var _nome := "" ## o que ja esta escrito
func _init(estagio := 1, im: Image = null, escrito := true) -> void:
	for n: String in ["algodao", "broto%d" % clampi(estagio, 1, 3)]:
		var o := Pecas.criar(n)
		o.set_meta("sem_corpo", true)
		add_child(o)
	if im == null: # sem bilhete guardado, papel liso
		im = Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
		im.fill(Etapas.PAPEIS[0])
	im.convert(Image.FORMAT_RGBA8)
	_im = im
	_t = ImageTexture.create_from_image(_im)
	add_child(placa)
	var h := MeshInstance3D.new()
	h.mesh = Etapas.tubo(PackedVector3Array([Vector3(0, -0.12, 0), Vector3(0, HASTE * 0.5, 0), Vector3(0, HASTE + PAPEL * 0.9, 0)]), 0.032)
	h.material_override = Pecas.fosco(Color(0.86, 0.68, 0.44), 0.7)
	placa.add_child(h)
	var f := Papelaria.folha(Vector2(PAPEL, PAPEL), _t, {"raio": 1.3, "onda": 0.02, "pontas": Vector4(0.02, 0.06, 0.04, 0.10)})
	f.rotation.x = PI / 2
	f.position = Vector3(0.0, HASTE + PAPEL * 0.46, 0.045)
	placa.add_child(f)
	if escrito: escreve()
	deita(0.0)
	set_meta("barra", "bola"); set_meta("som", "papel"); set_meta("lembra", "L_FEIJAO")
func _notification(o_que: int) -> void: # trocou a lingua no meio do dia: o nome e outro
	if o_que == NOTIFICATION_TRANSLATION_CHANGED and _nome != "": escreve()
func escreve(pausa := Signal()) -> void: ## com um sinal de quadro, uma letra por vez: todas juntas engasgariam a tela
	var nome := tr("NOME_FEIJAO")
	if nome == _nome: return
	_nome = nome
	var im := _im.duplicate() as Image
	var cor := Color(0.24, 0.15, 0.42)
	var l := 512.0 / (nome.length() + 0.55)
	for i in nome.length():
		if not pausa.is_null(): await pausa
		var o := Vector2(l * (i + 0.36), 190.0 + [6.0, -14.0, 10.0, -4.0][i % 4]) # letra de quem esta aprendendo: cada uma na sua altura
		var t := Vector2(l * 0.74, 190.0 + [0.0, -26.0, 12.0, -14.0][i % 4])
		var g: float = [-0.05, 0.07, -0.03, 0.09][i % 4]
		for r: Array in TRACOS.get(nome[i], []):
			for k in r.size() - 1:
				var a := o + (Vector2(r[k][0], r[k][1]) * t).rotated(g)
				var b := o + (Vector2(r[k + 1][0], r[k + 1][1]) * t).rotated(g)
				for d: Vector2 in [Vector2(-5, -4), Vector2(5, 3), Vector2(0, 5)]: Papelaria.risca(im, a + d, b + d, cor)
	_t.update(im)
## 0 = em pe, atras do broto; 1 = deitada ao lado do algodao, como coube na lancheira fechada
func deita(k: float) -> void:
	placa.position = Vector3(0.10, 0.30, -0.16).lerp(Vector3(0.05, 0.17, 0.0), k)
	placa.basis = Basis((Quaternion(Vector3.UP, 0.0) * Quaternion(Vector3.RIGHT, -0.20)).slerp(Quaternion(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))), k))
func formas() -> Array:
	var c := CylinderShape3D.new()
	c.radius = 0.5; c.height = 0.7
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0))]]
