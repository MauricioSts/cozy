@tool
extends EditorScenePostImport
## Roda quando o editor importa uma peca do Blender e guarda junto da malha o que custaria caro com o jogo aberto:
## a casca convexa da fisica (ate 0,2 s por peca) e a sombra de contato.
func _post_import(cena: Node) -> Object:
	var l := cena.find_children("*", "MeshInstance3D", true, false)
	if cena is MeshInstance3D: l.append(cena)
	if l.is_empty(): return cena
	var m := (l[0] as MeshInstance3D).mesh
	cena.set_meta("forma", m.create_convex_shape(true, true))
	cena.set_meta("pegada", Pegada.da_malha(m))
	return cena
