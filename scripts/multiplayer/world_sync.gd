extends Node
class_name WorldSync

## Sincronização incremental do mundo entre host e clientes.
## Prioriza: seed, configuração, chunks relevantes, alterações de terreno,
## construções e eventos importantes. Não envia tudo a cada frame.

# Sinais
signal world_snapshot_received(Dictionary snapshot)
signal terrain_edit_received(Vector3 position, float height)
signal built_object_received(int obj_id, Dictionary data)
signal world_event_received(Dictionary event)
signal chunk_sync_requested(Array chunk_keys)  # cliente pede chunks ao host
signal chunk_data_received(int cx, int cz, Array vertex_data)

# Referências
var network: NetworkManager
var session: SessionManager
var world_state: WorldState
var generator: WorldGenerator
var streamer: WorldStreamer

# Controle de envio incremental
var last_edit_send_time: float = 0.0
const EDIT_SEND_INTERVAL: float = 0.1  # só envia edições a cada 100ms
var pending_edits: Array = []  # lista de {x, z, height} aguardando envio

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)

## Envia o snapshot completo do mundo para um cliente recém-conectado.
## Chamado pelo host quando um jogador entra.
func send_initial_snapshot(target_peer: int) -> void:
	if world_state == null:
		return
	var snapshot := world_state.get_sync_snapshot()
	rpc_id(target_peer, "receive_world_snapshot", snapshot)

## Envia uma alteração de terreno para todos os clientes (ou um específico).
func broadcast_terrain_edit(x: float, z: float, height: float) -> void:
	# Acumula para envio incremental (não envia a cada frame)
	pending_edits.append({"x": x, "z": z, "height": height})

	var now := Time.get_ticks_msec() / 1000.0
	if now - last_edit_send_time >= EDIT_SEND_INTERVAL and pending_edits.size() > 0:
		_flush_pending_edits()
		last_edit_send_time = now

## Envia todas as edições pendentes de uma vez.
func _flush_pending_edits() -> void:
	if pending_edits.size() == 0:
		return
	var edits_copy := pending_edits.duplicate()
	pending_edits.clear()
	rpc("receive_terrain_edits_batch", edits_copy)

## Registra e propaga uma construção de objeto (apenas o host valida e propaga).
func broadcast_built_object(obj_id: int, data: Dictionary) -> void:
	rpc("receive_built_object", obj_id, data)

## Registra e propaga um evento mundial.
func broadcast_world_event(event_type: String, data: Dictionary) -> void:
	rpc("receive_world_event", event_type, data)

## Solicita chunks ao host (cliente chama ao entrar ou ao se mover para nova região).
func request_chunks(chunk_keys: Array) -> void:
	if network == null or not network.is_host:
		return
	chunk_sync_requested.emit(chunk_keys.duplicate())
	# O host responde enviando dados dos chunks (implementado pelo host via send_chunk_data)

## Envia dados de um chunk para um cliente (host responde a solicitação).
func send_chunk_data(target_peer: int, cx: int, cz: int) -> void:
	if generator == null:
		return
	var result := generator.build_chunk(cx, cz)
	var mesh := result[0]
	var vertices := result[1]

	# Serializa apenas os dados necessários para reconstrução no cliente
	var vertex_array := []
	for v in vertices:
		vertex_array.append([v.x, v.y, v.z])

	rpc_id(target_peer, "receive_chunk_data", cx, cz, vertex_array)

# --- RPCs recebidos pelos clientes ---

## Recebe o snapshot completo do mundo (apenas cliente).
@rpc("any_peer", "call_local", "reliable")
func receive_world_snapshot(snapshot: Dictionary) -> void:
	if network.is_host:
		return  # o host não precisa aplicar seu próprio snapshot
	world_state.apply_snapshot(snapshot)
	# Reconfigura o gerador local com a seed do host
	if generator != null:
		generator.configure(int(snapshot.get("world_seed", 18427)))
	world_snapshot_received.emit(snapshot)

## Recebe um lote de edições de terreno (apenas cliente).
@rpc("any_peer", "call_local", "reliable")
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
			# Define a altura absoluta diretamente no dicionário de edições.
			var key := "%d:%d" % [roundi(x * 100.0), roundi(z * 100.0)]
			generator.edits[key] = height
		terrain_edit_received.emit(Vector3(x, height, z), height)
	# Reconstroi chunks afetados se o streamer estiver disponível
	if streamer != null:
		streamer.refresh_chunks()

## Recebe um objeto construído (apenas cliente).
@rpc("any_peer", "call_local", "reliable")
func receive_built_object(obj_id: int, data: Dictionary) -> void:
	if network.is_host:
		return
	if world_state != null:
		world_state.register_built_object(obj_id, data)
	built_object_received.emit(obj_id, data)

## Recebe um evento mundial (apenas cliente).
@rpc("any_peer", "call_local", "reliable")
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

## Recebe dados de um chunk solicitado (apenas cliente).
@rpc("any_peer", "call_local", "reliable")
func receive_chunk_data(cx: int, cz: int, vertex_array: Array) -> void:
	if network.is_host:
		return
	chunk_data_received.emit(cx, cz, vertex_array)
	# Nota: a reconstrução visual do chunk no cliente fica a cargo do WorldStreamer local,
	# que deve ter um método para injetar dados de chunk remoto sem regenerar localmente.

# --- Callbacks ---

func _on_peer_connected(peer_id: int) -> void:
	if not network.is_host:
		return
	# Envia snapshot do mundo para o novo cliente.
	send_initial_snapshot(peer_id)
