extends Node
class_name ProfessionSystem

## Sistema de Profissoes e Maestrias (Estilo Flyff + Livre)

# Sinais
signal profession_changed(entity_id: int, new_profession: String)
signal mastery_unlocked(entity_id: int, mastery_id: String)
signal mastery_leveled_up(entity_id: int, mastery_id: String, new_level: int)
signal mastery_xp_gained(entity_id: int, mastery_id: String, amount: float)

# Constantes de profissoes
const PROF_GUERREIRO: String = "guerreiro"
const PROF_MAGO: String = "mago"
const PROF_ARTESAO: String = "artesao"
const PROF_EXPLORADOR: String = "explorador"
const PROF_COMERCIANTE: String = "comerciante"
const PROF_LIDER: String = "lider"

# Lista de profissoes disponiveis
var profession_list: Array = [
	PROF_GUERREIRO,
	PROF_MAGO,
	PROF_ARTESAO,
	PROF_EXPLORADOR,
	PROF_COMERCIANTE,
	PROF_LIDER
]

# Estado: entity_id -> {profession: String, masteries: Dictionary, unlocked_perks: Array, profession_xp: float, profession_level: int}
var entity_professions: Dictionary = {}

# Referencias
var network: NetworkManager
var session: SessionManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_entity_connected)
		network.peer_disconnected.connect(_on_entity_disconnected)

## Inicializa profissao para uma entidade.
func init_entity(entity_id: int, profession: String = "", is_npc: bool = false) -> void:
	var key := str(entity_id)
	if entity_professions.has(key):
		return

	var chosen_profession := profession
	if chosen_profession == "":
		chosen_profession := profession_list[randi() % profession_list.size()]

	if not _is_valid_profession(chosen_profession):
		chosen_profession = PROF_GUERREIRO

	var masteries := {}
	var starting := _get_starting_masteries(chosen_profession)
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
	if not entity_professions.has(key) or not _is_valid_profession(new_profession):
		return false

	var data := entity_professions[key]
	var old_prof := data.profession

	data.profession = new_profession
	data.masteries = {}
	data.unlocked_perks = []

	var starting := _get_starting_masteries(new_profession)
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
	new_level = clamp(new_level, 1, 100)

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
	var prof_info := {}
	prof_info["profession"] = data.profession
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

## Sugere profissao baseada em personalidade do NPC.
func suggest_profession_for_npc(personality: Dictionary, needs: Dictionary) -> String:
	var scores := {}

	scores[PROF_GUERREIRO] = personality.aggressiveness * 0.6 + personality.bravery * 0.4
	scores[PROF_MAGO] = personality.curiosity * 0.7 + (1.0 - personality.laziness) * 0.3
	scores[PROF_ARTESAO] = (1.0 - personality.laziness) * 0.5 + personality.curiosity * 0.5
	scores[PROF_EXPLORADOR] = personality.curiosity * 0.6 + personality.sociability * 0.4
	scores[PROF_COMERCIANTE] = personality.sociability * 0.6 + personality.honesty * 0.4
	scores[PROF_LIDER] = personality.sociability * 0.4 + personality.bravery * 0.3 + (1.0 - personality.aggressiveness) * 0.3

	var best := PROF_GUERREIRO
	var best_score := -1.0
	for prof in profession_list:
		if scores.has(prof) and scores[prof] > best_score:
			best_score = scores[prof]
			best = prof

	return best

## Interna: converte xp para level
func _xp_to_level(xp: float) -> int:
	return int(sqrt(xp / 100.0)) + 1

## Interna: retorna maestrias iniciais de uma profissao
func _get_starting_masteries(profession: String) -> Array:
	match profession:
		PROF_GUERREIRO: return ["espada_escudo", "duas_maos", "tanque"]
		PROF_MAGO: return ["fogo", "gelo", "arcano"]
		PROF_ARTESAO: return ["ferreiro", "encantador", "engenheiro"]
		PROF_EXPLORADOR: return ["voo", "coleta", "sobrevivencia"]
		PROF_COMERCIANTE: return ["negociacao", "caravana", "economia"]
		PROF_LIDER: return ["comando", "diplomacia", "inspiracao"]
		_: return ["comum"]

## Interna: verifica se profissao eh valida
func _is_valid_profession(profession: String) -> bool:
	return profession in profession_list

## Interna: verifica desbloqueio de perks
func _check_perk_unlocks(entity_id: int, mastery_id: String, old_level: int, new_level: int) -> void:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return