extends Node
class_name AutonomousSimulation

signal npc_spawned(npc: NPCEntity)
signal npc_despawned(npc_id: int)
signal npc_died(npc_id: int)
signal simulation_tick(elapsed: float)

const MAX_NPCS = 50
const SPAWN_INTERVAL = 300.0
const SIMULATION_TICK = 1.0

var npcs = {}
var _next_npc_id = 1
var _spawn_timer = 0.0
var _tick_timer = 0.0
var simulation_paused = false

var npc_names = [
	"Elyra", "Kael", "Mira", "Thorne", "Lyra", "Darius", "Seraphina", "Cassian",
	"Aria", "Valen", "Nyx", "Orion", "Freya", "Luca", "Iris", "Silas",
	"Nova", "Juno", "Rook", "Sage", "Elara", "Kiran", "Maeve", "Oren"
]

var network
var session
var world_streamer
var profession_system

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

func _process(delta: float) -> void:
	if simulation_paused:
		return

	_tick_timer += delta
	if _tick_timer >= SIMULATION_TICK:
		_tick_timer = 0.0
		_tick_simulation()

	_spawn_timer += delta
	if _spawn_timer >= SPAWN_INTERVAL:
		_spawn_timer = 0.0
		_consider_spawn_npc()

	simulation_tick.emit(delta)

func _tick_simulation() -> void:
	var ids_to_remove = []
	for key in npcs.keys():
		var npc_ref = npcs[key]
		if npc_ref == null or not npc_ref.is_alive:
			ids_to_remove.append(key)
			continue

	for id in ids_to_remove:
		_remove_npc(id.to_int())

func _consider_spawn_npc() -> void:
	if npcs.size() >= MAX_NPCS:
		return
	_spawn_random_npc()

func _spawn_random_npc() -> void:
	var npc_ref = NPCEntity.new()
	npc_ref.npc_id = _next_npc_id
	_next_npc_id += 1

	var name = npc_names[randi() % npc_names.size()]
	if randf() < 0.3:
		var surnames = ["Stonewind", "Fireheart", "Silverleaf", "Ironforge", "Stormwind", "Dawnbringer"]
		name += " " + surnames[randi() % surnames.size()]
	npc_ref.npc_name = name

	npc_ref.global_position = Vector3(
		randf_range(-100.0, 100.0),
		24.0,
		randf_range(-100.0, 100.0)
	)

	npc_ref.profession_system = profession_system

	add_child(npc_ref)
	npcs[str(npc_ref.npc_id)] = npc_ref

	npc_spawned.emit(npc_ref)
	print("NPC spawnado: %s (ID: %d)" % [name, npc_ref.npc_id])

func _remove_npc(npc_id: int) -> void:
	var key = str(npc_id)
	if npcs.has(key):
		var npc_ref = npcs[key]
		if npc_ref != null:
			npc_ref.queue_free()
		npcs.erase(key)
		npc_despawned.emit(npc_id)
		print("NPC %d removido da simulacao." % [npc_id])

func spawn_npc_from_data(data: Dictionary) -> void:
	var npc_ref = NPCEntity.new()
	npc_ref.profession_system = profession_system
	npc_ref.load_save_data(data)
	npc_ref.npc_id = data.get("id", _next_npc_id)
	_next_npc_id = max(_next_npc_id, npc_ref.npc_id + 1)

	add_child(npc_ref)
	npcs[str(npc_ref.npc_id)] = npc_ref

	if not data.get("is_alive", true):
		npc_ref.die()

	npc_spawned.emit(npc_ref)

func get_all_npcs() -> Array:
	var result = []
	for key in npcs.keys():
		var npc_ref = npcs[key]
		if npc_ref != null and npc_ref.is_alive:
			result.append(npc_ref)
	return result

func get_npc(npc_id: int) -> NPCEntity:
	return npcs.get(str(npc_id), null)

func get_npcs_near(position: Vector3, radius: float) -> Array:
	var result = []
	for key in npcs.keys():
		var npc_ref = npcs[key]
		if npc_ref != null and npc_ref.is_alive:
			if npc_ref.global_position.distance_to(position) <= radius:
				result.append(npc_ref)
	return result

func set_paused(paused: bool) -> void:
	simulation_paused = paused

func get_npc_count() -> int:
	var count = 0
	for key in npcs.keys():
		if npcs[key] != null and npcs[key].is_alive:
			count += 1
	return count

func _on_peer_connected(peer_id: int) -> void:
	pass

func _on_peer_disconnected(peer_id: int) -> void:
	pass