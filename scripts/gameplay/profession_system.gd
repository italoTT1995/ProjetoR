extends Node
class_name ProfessionSystem

## Sistema de Profissoes e Maestrias Livres (Estilo Flyff + Livre)
## 6 Profissoes Base -> Arvores de Maestria -> Perks Ativos/Passivos
## Funciona para Jogadores E NPCs

# Sinais
signal profession_changed(entity_id: int, new_profession: String)
signal mastery_unlocked(entity_id: int, mastery_id: String)
signal mastery_leveled_up(entity_id: int, mastery_id: String, new_level: int)
signal mastery_xp_gained(entity_id: int, mastery_id: String, amount: float)

# Definicao das profissoes base
const BASE_PROFESSIONS: Dictionary = {
	"guerreiro": {
		"name": "Guerreiro",
		"description": "Mestre do combate corpo a corpo, resistencia e lideranca tatica.",
		"primary_stats": ["strength", "vitality", "leadership"],
		"starting_masteries": ["espada_escudo", "duas_maos", "tanque"],
		"mastery_branches": {
			"espada_escudo": {
				"name": "Espada & Escudo",
				"max_level": 100,
				"perks": []
			},
			"duas_maos": {
				"name": "Armas de Duas Mao",
				"max_level": 100,
				"perks": []
			},
			"tanque": {
				"name": "Tanque / Guardiao",
				"max_level": 100,
				"perks": []
			}
		}
	},
	"mago": {
		"name": "Mago",
		"description": "Manipulador de mana, elementos e tecnologia arcana.",
		"primary_stats": ["intelligence", "willpower", "mana"],
		"starting_masteries": ["fogo", "gelo", "arcano"],
		"mastery_branches": {
			"fogo": {
				"name": "Piromancia",
				"max_level": 100,
				"perks": []
			},
			"gelo": {
				"name": "Criomancia",
				"max_level": 100,
				"perks": []
			},
			"arcano": {
				"name": "Arcano / Tecnomagia",
				"max_level": 100,
				"perks": []
			}
		}
	},
	"artesao": {
		"name": "Artesao",
		"description": "Criador de itens, aprimorador, engenheiro de magitech.",
		"primary_stats": ["dexterity", "intelligence", "craftsmanship"],
		"starting_masteries": ["ferreiro", "encantador", "engenheiro"],
		"mastery_branches": {
			"ferreiro": {
				"name": "Ferreiro / Armoraria",
				"max_level": 100,
				"perks": []
			},
			"encantador": {
				"name": "Encantador / Runas",
				"max_level": 100,
				"perks": []
			},
			"engenheiro": {
				"name": "Engenheiro Magitech",
				"max_level": 100,
				"perks": []
			}
		}
	},
	"explorador": {
		"name": "Explorador",
		"description": "Viajante, coletor, sobrevivente, mestre do voo e montarias.",
		"primary_stats": ["agility", "perception", "survival"],
		"starting_masteries": ["voo", "coleta", "sobrevivencia"],
		"mastery_branches": {
			"voo": {
				"name": "Mestre do Voo",
				"max_level": 100,
				"perks": []
			},
			"coleta": {
				"name": "Coletor Supremo",
				"max_level": 100,
				"perks": []
			},
			"sobrevivencia": {
				"name": "Sobrevivente",
				"max_level": 100,
				"perks": []
			}
		}
	},
	"comerciante": {
		"name": "Comerciante",
		"description": "Negociador, economista, mestre de mercado, caravanas.",
		"primary_stats": ["charisma", "intelligence", "luck"],
		"starting_masteries": ["negociacao", "caravana", "economia"],
		"mastery_branches": {
			"negociacao": {
				"name": "Negociacao",
				"max_level": 100,
				"perks": []
			},
			"caravana": {
				"name": "Mestre de Caravanas",
				"max_level": 100,
				"perks": []
			},
			"economia": {
				"name": "Economista",
				"max_level": 100,
				"perks": []
			}
		}
	},
	"lider": {
		"name": "Lider",
		"description": "Comandante, diplomata, fundador de civilizacoes, inspirador.",
		"primary_stats": ["leadership", "charisma", "wisdom"],
		"starting_masteries": ["comando", "diplomacia", "inspiracao"],
		"mastery_branches": {
			"comando": {
				"name": "Comando Tatico",
				"max_level": 100,
				"perks": []
			},
			"diplomacia": {
				"name": "Diplomacia",
				"max_level": 100,
				"perks": []
			},
			"inspiracao": {
				"name": "Inspiracao / Carisma",
				"max_level": 100,
				"perks": []
			}
		}
	}
}

# Estado do sistema
var entity_professions: Dictionary = {}
var network: NetworkManager
var session: SessionManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_entity_connected)
		network.peer_disconnected.connect(_on_entity_disconnected)

## Inicializa profissao para uma entidade (jogador ou NPC).
func init_entity(entity_id: int, profession: String = "", is_npc: bool = false) -> void:
	var key := str(entity_id)
	if entity_professions.has(key):
		return

	var chosen_profession := profession
	if chosen_profession == "":
		var profs := BASE_PROFESSIONS.keys()
		chosen_profession := profs[randi() % profs.size()]

	if not BASE_PROFESSIONS.has(chosen_profession):
		chosen_profession = "guerreiro"

	var masteries := {}
	var starting := BASE_PROFESSIONS[chosen_profession].starting_masteries
	for m_id in starting:
		masteries[m_id] = {"level": 1, "xp": 0.0}

	entity_professions[key] = {
		"profession": chosen_profession,
		"masteries": masteries,
		"unlocked_perks": [],
		"profession_xp": 0.0,
		"profession_level": 1
	}

	profession_changed.emit(entity_id, chosen_profession)
	print("ProfessionSystem: Entidade %d iniciou como %s" % [entity_id, chosen_profession])

## Muda a profissao base.
func change_profession(entity_id: int, new_profession: String) -> bool:
	var key := str(entity_id)
	if not entity_professions.has(key) or not BASE_PROFESSIONS.has(new_profession):
		return false

	var data := entity_professions[key]
	var old_prof := data.profession

	data.profession = new_profession
	data.masteries = {}
	data.unlocked_perks = []

	var starting := BASE_PROFESSIONS[new_profession].starting_masteries
	for m_id in starting:
		data.masteries[m_id] = {"level": 1, "xp": 0.0}

	profession_changed.emit(entity_id, new_profession)
	print("ProfessionSystem: Entidade %d mudou de %s para %s" % [entity_id, old_prof, new_profession])
	return true

## Retorna a profissao atual da entidade.
func get_profession(entity_id: int) -> String:
	var data := entity_professions.get(str(entity_id))
	if data != null:
		return data.profession
	return ""

## Ganha XP em uma maestria especifica.
func gain_mastery_xp(entity_id: int, mastery_id: String, amount: float) -> void:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return

	var data := entity_professions[key]
	if not data.masteries.has(mastery_id):
		if _can_unlock_mastery(entity_id, mastery_id):
			data.masteries[mastery_id] = {"level": 1, "xp": 0.0}
			mastery_unlocked.emit(entity_id, mastery_id)
		else:
			return

	var mastery := data.masteries[mastery_id]
	var old_level := mastery.level
	mastery.xp += amount

	var new_level := _xp_to_level(mastery.xp)
	new_level = clamp(new_level, 1, _get_max_level(mastery_id))

	if new_level > old_level:
		mastery.level = new_level
		mastery_leveled_up.emit(entity_id, mastery_id, new_level)
		_check_perk_unlocks(entity_id, mastery_id, old_level, new_level)

	mastery_xp_gained.emit(entity_id, mastery_id, amount)

	data.profession_xp += amount * 0.1
	data.profession_level = _xp_to_level(data.profession_xp)

## Verifica se pode desbloquear uma maestria (cross-profession).
func _can_unlock_mastery(entity_id: int, mastery_id: String) -> bool:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return false

	var data := entity_professions[key]
	var prof_data := BASE_PROFESSIONS[data.profession]

	if prof_data.mastery_branches.has(mastery_id):
		return true

	return data.profession_level >= 50

## Retorna level atual de uma maestria.
func get_mastery_level(entity_id: int, mastery_id: String) -> int:
	var data := entity_professions.get(str(entity_id))
	if data != null and data.masteries.has(mastery_id):
		return data.masteries[mastery_id].level
	return 0

## Retorna todas as maestrias da entidade.
func get_all_masteries(entity_id: int) -> Dictionary:
	var data := entity_professions.get(str(entity_id))
	if data != null:
		return data.masteries.duplicate()
	return {}

## Retorna perks desbloqueados.
func get_unlocked_perks(entity_id: int) -> Array:
	var data := entity_professions.get(str(entity_id))
	if data != null:
		return data.unlocked_perks.duplicate()
	return []

## Verifica se tem um perk especificado.
func has_perk(entity_id: int, perk_id: String) -> bool:
	var perks := get_unlocked_perks(entity_id)
	return perk_id in perks

## Retorna dados completos da profissao para UI.
func get_profession_data(entity_id: int) -> Dictionary:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return {}

	var data := entity_professions[key]
	var prof_info := BASE_PROFESSIONS[data.profession].duplicate()

	prof_info["current_level"] = data.profession_level
	prof_info["current_xp"] = data.profession_xp
	prof_info["masteries_progress"] = data.masteries.duplicate()
	prof_info["unlocked_perks"] = data.unlocked_perks.duplicate()

	return prof_info

## Serializacao para save
func get_save_data() -> Dictionary:
	var save := {}
	for key in entity_professions.keys():
		save[key] = entity_professions[key].duplicate()
	return save

## Carrega dados salvos
func load_save_data(data: Dictionary) -> void:
	entity_professions = data.duplicate()

# Callbacks
func _on_entity_connected(peer_id: int) -> void:
	pass

func _on_entity_disconnected(peer_id: int) -> void:
	pass

## Sugere profissao baseada em personalidade/necessidades do NPC.
func suggest_profession_for_npc(personality: Dictionary, needs: Dictionary) -> String:
	var scores := {}

	scores["guerreiro"] = personality.aggressiveness * 0.6 + personality.bravery * 0.4
	scores["mago"] = personality.curiosity * 0.7 + (1.0 - personality.laziness) * 0.3
	scores["artesao"] = (1.0 - personality.laziness) * 0.5 + personality.curiosity * 0.5
	scores["explorador"] = personality.curiosity * 0.6 + personality.sociability * 0.4
	scores["comerciante"] = personality.sociability * 0.6 + personality.honesty * 0.4
	scores["lider"] = personality.sociability * 0.4 + personality.bravery * 0.3 + (1.0 - personality.aggressiveness) * 0.3
	scores["alquimista"] = personality.curiosity * 0.5 + (1.0 - personality.laziness) * 0.3 + 0.2
	scores["cacador"] = personality.aggressiveness * 0.4 + personality.curiosity * 0.4 + personality.bravery * 0.2
	scores["sacerdote"] = personality.honesty * 0.5 + personality.sociability * 0.3 + (1.0 - personality.aggressiveness) * 0.2

	var best := "guerreiro"
	var best_score := -1.0
	for prof in scores.keys():
		if scores[prof] > best_score:
			best_score = scores[prof]
			best = prof

	return best

## Interna: converte xp para level
func _xp_to_level(xp: float) -> int:
	return int(sqrt(xp / 100.0)) + 1

## Interna: retorna nivel maximo de uma maestria
func _get_max_level(mastery_id: String) -> int:
	for prof in BASE_PROFESSIONS.values():
		for branch in prof.mastery_branches.values():
			if branch.has(mastery_id):
				return branch.max_level
	return 100

## Interna: verifica desbloqueio de perks
func _check_perk_unlocks(entity_id: int, mastery_id: String, old_level: int, new_level: int) -> void:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return