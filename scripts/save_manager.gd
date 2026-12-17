extends Node
class_name SaveManager

## Gerenciador de salvamento e carregamento do mundo.
## Persiste localmente em user://: seed, configuracao, edicoes de terreno,
## objetos construidos, eventos, inventario, vida, civilizacoes e tempo.
## Separa dados do mundo de dados temporarios de sessao.

const SAVE_PATH := "user://world_forge_shared.json"
const SESSION_PATH := "user://world_forge_session.json"

## Salva o estado completo do mundo (chamado pelo host ou em modo offline).
func save_world(generator: WorldGenerator, world_state: WorldState = null,
                health: HealthSystem = null, inventory: InventorySystem = null,
                civilization: CivilizationSystem = null, day_night: DayNightCycle = null,
                simulation: AutonomousSimulation = null, profession: ProfessionSystem = null) -> void:
	var payload := {
		"seed": generator.world_seed,
		"edits": generator.edits,
		"generation_config": {
			"frequency": 0.0025,
			"octaves": 5,
			"lacunarity": 2.0,
			"gain": 0.48,
			"water_level": 1.5,
			"chunk_size": 64.0,
			"resolution": 32
		}
	}

	# Estado do mundo (multiplayer)
	if world_state != null:
		payload["world_state"] = world_state.get_sync_snapshot()

	# Dados de gameplay (Design Rules)
	if health != null:
		var health_data := {}
		for key in health.player_health.keys():
			health_data[key] = health.player_health[key]
		payload["player_health"] = health_data

	if inventory != null:
		payload["player_inventories"] = inventory.player_inventories

	if civilization != null:
		payload["civilizations"] = civilization.civilizations
		payload["player_civilization"] = civilization.player_civilization
		payload["next_civ_id"] = civilization._next_civ_id

	if day_night != null:
		payload["time_of_day"] = day_night.time_of_day
		payload["is_day"] = day_night.is_day

	# Dados de simulacao autonoma (NPCs)
	if simulation != null:
		var npcs_data := []
		for key in simulation.npcs.keys():
			var npc_ref := simulation.npcs[key]
			if npc_ref != null and npc_ref.is_alive:
				npcs_data.append(npc_ref.get_save_data())
		payload["npcs"] = npcs_data
		payload["next_npc_id"] = simulation._next_npc_id

	# Dados de profissoes e maestrias
	if profession != null:
		payload["professions"] = profession.get_save_data()

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
		file.close()
		print("Mundo salvo: ", SAVE_PATH)
	else:
		push_error("Falha ao salvar o mundo em %s" % [SAVE_PATH])

## Salva apenas dados temporarios da sessao (ex.: lista de jogadores, porta).
func save_session_data(session_data: Dictionary) -> void:
	var file := FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(session_data))
		file.close()
		print("Sessao salva: ", SESSION_PATH)

## Carrega o estado do mundo. Retorna true se sucesso.
func load_world(generator: WorldGenerator, world_state: WorldState = null,
                health: HealthSystem = null, inventory: InventorySystem = null,
                civilization: CivilizationSystem = null, day_night: DayNightCycle = null,
                simulation: AutonomousSimulation = null, profession: ProfessionSystem = null) -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false

	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) != TYPE_DICTIONARY:
		return false

	generator.configure(int(data.get("seed", generator.world_seed)))
	generator.edits = data.get("edits", {})

	# Restaura estado do mundo (multiplayer)
	if world_state != null and data.has("world_state"):
		world_state.apply_snapshot(data.get("world_state"))

	# Restaura dados de gameplay
	if health != null and data.has("player_health"):
		health.player_health = data.get("player_health")

	if inventory != null and data.has("player_inventories"):
		inventory.player_inventories = data.get("player_inventories")

	if civilization != null and data.has("civilizations"):
		civilization.civilizations = data.get("civilizations")
		civilization.player_civilization = data.get("player_civilization", {})
		civilization._next_civ_id = data.get("next_civ_id", 1)

	if day_night != null and data.has("time_of_day"):
		day_night.time_of_day = float(data.get("time_of_day", 12.0))
		day_night.is_day = bool(data.get("is_day", true))
		day_night._update_lighting()

	# Restaura dados de simulacao autonoma (NPCs)
	if simulation != null and data.has("npcs"):
		simulation._next_npc_id = data.get("next_npc_id", 1)
		for npc_data in data.get("npcs"):
			simulation.spawn_npc_from_data(npc_data)

	# Restaura dados de profissoes
	if profession != null and data.has("professions"):
		profession.load_save_data(data.get("professions"))

	return true

## Carrega dados temporarios da sessao. Retorna dicionario vazio se nao existir.
func load_session_data() -> Dictionary:
	if not FileAccess.file_exists(SESSION_PATH):
		return {}
	var file := FileAccess.open(SESSION_PATH, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return data

## Verifica se existe um save de mundo.
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

## Remove o save do mundo.
func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var dir := DirAccess.open(SAVE_PATH.get_base_dir())
		if dir != null:
			dir.remove(SAVE_PATH.get_file())