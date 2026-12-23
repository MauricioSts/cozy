extends Node
## Tudo que e da Steam passa por aqui. Sem o GodotSteam instalado, o jogo roda igual.
func conquista(id: String) -> void:
	if id in Salvo.dados.conquistas: return
	Salvo.dados.conquistas.append(id)
	Salvo.grava()
	if Engine.has_singleton("Steam"):
		var s := Engine.get_singleton("Steam")
		s.call("setAchievement", id)
		s.call("storeStats")
