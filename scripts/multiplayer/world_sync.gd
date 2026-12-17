extends Node
class_name WorldSync

## Sincronizacao incremental do mundo entre host e clientes.
## Prioriza: seed, configuracao, chunks relevantes, alteracoes de terreno,
## construcoes e eventos importantes. Nao envia tudo a cada frame.

# Sinais
signal world_snapshot_received(snapshot: Dictionary)
signal terrain_edit_received(position: Vector3, height: float)
signal built_object_received(obj_id: int, data: Dictionary)
signal world_event_received(event: Dictionary)
signal chunk_sync_requested(chunk_keys: Array)
signal chunk_data_received(cx: int, cz: int, vertex_data: Array)

# Referencias
var network: NetworkManager
var session: SessionManager
var world_state: WorldState
var generator: WorldGenerator
var streamer: WorldStreamer

# Controle de envio incremental
var last_edit_send_time: float = 0.0
const EDIT_SEND_INTERVAL: float = 0.1
var pending_edits: Array = []

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)

func send_initial_snapshot(target_peer: int) -> void:
	if world_state == null:
		return
	var snapshot := world_state.get_sync_snapshot()
	rpc_id(target_peer, "receive_world_snapshot", snapshot)

func broadcast_terrain_edit(x: float, z: float, height: float) -> void:
	pending_edits.append({"x": x, "z": z, "height": height})

	var now := Time.get_ticks_msec() / 1000.0
	if now - last_edit_send_time >= EDIT_SEND_INTERVAL and pending_edits.size() > 0:
		_flush_pending_edits()
		last_edit_send_time = now

func _flush_pending_edits() -> void:
	if pending_edits.size() == 0:
		return
	var edits_copy := pending_edits.duplicate()
	pending_edits.clear()
	rpc("receive_terrain_edits_batch", edits_copy)

func broadcast_built_object(obj_id: int, data: Dictionary) -> void:
	rpc("receive_built_object", obj_id, data)

func broadcast_world_event(event_type: String, data: Dictionary) -> void:
	rpc("receive_world_event", event_type, data)

func request_chunks(chunk_keys: Array) -> void:
	if network == null or not network.is_host:
		return
	chunk_sync_requested.emit(chunk_keys.duplicate())

func send_chunk_data(target_peer: int, cx: int, cz: int) -> void:
	if generator == null:
		return
	var result := generator.build_chunk(cx, cz)
	var mesh := result[0]
	var vertices := result[1]

	var vertex_array := []
	for v in vertices:
		vertex_array.append([v.x, v.y, v.z])

	rpc_id(target_peer, "receive_chunk_data", cx, cz, vertex_array)

# --- RPCs recebidos pelos clientes ---

@rpc
func receive_world_snapshot(snapshot: Dictionary) -> void:
	if network.is_host:
		return
	world_state.apply_snapshot(snapshot)
	if generator != null:
		generator.configure(int(snapshot.get("world_seed", 18427)))
	world_snapshot_received.emit(snapshot)

@rpc
func receive_terrain_edits_batch(edits: Array) -> void:
	if network.is_host:
		return
	for edit in edits:
		var x := edit.get("x", 0.0)
		var z := edit.get("z", 0.0)
		var height := edit.get("height", 0.0)
		if world_state != null:
			world_state.register_terrain_edit(x, z, height)
		if generator != null:
			var key := "%d:%d" % [roundi(x * 100.0), roundi(z * 100.0)]
			generator.edits[key] = height
		terrain_edit_received.emit(Vector3(x, height, z), height)
	if streamer != null:
		streamer.refresh_chunks()

@rpc
func receive_built_object(obj_id: int, data: Dictionary) -> void:
	if network.is_host:
		return
	if world_state != null:
		world_state.register_built_object(obj_id, data)
	built_object_received.emit(obj_id, data)

@rpc
func receive_world_event(event_type: String, data: Dictionary) -> void:
	if network.is_host:
		return
	var event := {
		"id": world_state.new_object_id() if world_state != null else 0,
		"type": event_type,
		"data": data,
		"timestamp": Time.get_unix_time_from_system()
	}
	if world_state != null:
		world_state.world_events.append(event)
	world_event_received.emit(event)

@rpc
func receive_chunk_data(cx: int, cz: int, vertex_array: Array) -> void:
	if network.is_host:
		return
	chunk_data_received.emit(cx, cz, vertex_array)

func _on_peer_connected(peer_id: int) -> void:
	if not network.is_host:
		return
	send_initial_snapshot(peer_id)