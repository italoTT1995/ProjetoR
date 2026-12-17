extends Node
class_name ProfessionSystem

# Sinais
signal profession_changed(entity_id, new_profession)
signal mastery_unlocked(entity_id, mastery_id)
signal mastery_leveled_up(entity_id, mastery_id, new_level)
signal mastery_xp_gained(entity_id, mastery_id, amount)

# Constantes de profissoes
const PROF_GUERREIRO = "guerreiro"
const PROF_MAGO = "mago"
const PROF_ARTESAO = "artesao"
const PROF_EXPLORADOR = "explorador"
const PROF_COMERCIANTE = "comerciante"
const PROF_LIDER = "lider"

# Lista de profissoes disponiveis
var profession_list = [
	PROF_GUERREIRO,
	PROF_MAGO,
	PROF_ARTESAO,
	PROF_EXPLORADOR,
	PROF_COMERCIANTE,
	PROF_LIDER
]

# Estado: entity_id -> {profession, masteries, unlocked_perks, profession_xp, profession_level}
var entity_professions = {}

var network
var session

func _ready():
	if network != null:
		network.peer_connected.connect(_on_entity_connected)
		network.peer_disconnected.connect(_on_entity_disconnected)

func init_entity(entity_id, profession = "", is_npc = false):
	var key = str(entity_id)
	if entity_professions.has(key):
		return

	var chosen_profession = profession
	if chosen_profession == "":
		chosen_profession = profession_list[randi() % profession_list.size()]

	if not _is_valid_profession(chosen_profession):
		chosen_profession = PROF_GUERREIRO

	var masteries = {}
	var starting = _get_starting_masteries(chosen_profession)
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

func change_profession(entity_id, new_profession):
	var key = str(entity_id)
	if not entity_professions.has(key) or not _is_valid_profession(new_profession):
		return false

	var data = entity_professions[key]
	var old_prof = data.profession

	data.profession = new_profession
	data.masteries = {}
	data.unlocked_perks = []

	var starting = _get_starting_masteries(new_profession)
	for m_id in starting:
		data.masteries[m_id] = {"level": 1, "xp": 0.0}

	profession_changed.emit(entity_id, new_profession)
	print("ProfessionSystem: Entidade %d mudou de %s para %s" % [entity_id, old_prof, new_profession])
	return true

func get_profession(entity_id):
	var data = entity_professions.get(str(entity_id))
	if data != null:
		return data.profession
	return ""

func gain_mastery_xp(entity_id, mastery_id, amount):
	var key = str(entity_id)
	if not entity_professions.has(key):
		return

	var data = entity_professions[key]
	if not data.masteries.has(mastery_id):
		if _can_unlock_mastery(entity_id, mastery_id):
			data.masteries[mastery_id] = {"level": 1, "xp": 0.0}
			mastery_unlocked.emit(entity_id, mastery_id)
		else:
			return

	var mastery = data.masteries[mastery_id]
	var old_level = mastery.level
	mastery.xp += amount

	var new_level = _xp_to_level(mastery.xp)
	new_level = clamp(new_level, 1, 100)

	if new_level > old_level:
		mastery.level = new_level
		mastery_leveled_up.emit(entity_id, mastery_id, new_level)
		_check_perk_unlocks(entity_id, mastery_id, old_level, new_level)

	mastery_xp_gained.emit(entity_id, mastery_id, amount)

	data.profession_xp += amount * 0.1
	data.profession_level = _xp_to_level(data.profession_xp)

func _can_unlock_mastery(entity_id, mastery_id):
	var key = str(entity_id)
	if not entity_professions.has(key):
		return false

	var data = entity_professions[key]
	return data.profession_level >= 50

func get_mastery_level(entity_id, mastery_id):
	var data = entity_professions.get(str(entity_id))
	if data != null and data.masteries.has(mastery_id):
		return data.masteries[mastery_id].level
	return 0

func get_all_masteries(entity_id):
	var data = entity_professions.get(str(entity_id))
	if data != null:
		return data.masteries.duplicate()
	return {}

func get_unlocked_perks(entity_id):
	var data = entity_professions.get(str(entity_id))
	if data != null:
		return data.unlocked_perks.duplicate()
	return []

func has_perk(entity_id, perk_id):
	var perks = get_unlocked_perks(entity_id)
	return perk_id in perks

func get_profession_data(entity_id):
	var key = str(entity_id)
	if not entity_professions.has(key):
		return {}

	var data = entity_professions[key]
	var prof_info = {}
	prof_info.profession = data.profession
	prof_info.current_level = data.profession_level
	prof_info.current_xp = data.profession_xp
	prof_info.masteries_progress = data.masteries.duplicate()
	prof_info.unlocked_perks = data.unlocked_perks.duplicate()

	return prof_info

func get_save_data():
	var save = {}
	for key in entity_professions.keys():
		save[key] = entity_professions[key].duplicate()
	return save

func load_save_data(data):
	entity_professions = data.duplicate()

func _on_entity_connected(peer_id):
	pass

func _on_entity_disconnected(peer_id):
	pass

func suggest_profession_for_npc(personality, needs):
	var scores = {}

	scores[PROF_GUERREIRO] = personality.aggressiveness * 0.6 + personality.bravery * 0.4
	scores[PROF_MAGO] = personality.curiosity * 0.7 + (1.0 - personality.laziness) * 0.3
	scores[PROF_ARTESAO] = (1.0 - personality.laziness) * 0.5 + personality.curiosity * 0.5
	scores[PROF_EXPLORADOR] = personality.curiosity * 0.6 + personality.sociability * 0.4
	scores[PROF_COMERCIANTE] = personality.sociability * 0.6 + personality.honesty * 0.4
	scores[PROF_LIDER] = personality.sociability * 0.4 + personality.bravery * 0.3 + (1.0 - personality.aggressiveness) * 0.3

	var best = PROF_GUERREIRO
	var best_score = -1.0
	for prof in profession_list:
		if scores.has(prof) and scores[prof] > best_score:
			best_score = scores[prof]
			best = prof

	return best

func _xp_to_level(xp):
	return int(sqrt(xp / 100.0)) + 1

func _get_starting_masteries(profession):
	match profession:
		PROF_GUERREIRO: return ["espada_escudo", "duas_maos", "tanque"]
		PROF_MAGO: return ["fogo", "gelo", "arcano"]
		PROF_ARTESAO: return ["ferreiro", "encantador", "engenheiro"]
		PROF_EXPLORADOR: return ["voo", "coleta", "sobrevivencia"]
		PROF_COMERCIANTE: return ["negociacao", "caravana", "economia"]
		PROF_LIDER: return ["comando", "diplomacia", "inspiracao"]
		_: return ["comum"]

func _is_valid_profession(profession):
	return profession in profession_list

func _check_perk_unlocks(entity_id, mastery_id, old_level, new_level):
	var key = str(entity_id)
	if not entity_professions.has(key):
		return