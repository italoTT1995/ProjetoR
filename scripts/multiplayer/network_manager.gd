extends Node
class_name NetworkManager

## Gerenciador de rede de baixo nível baseada em ENetMultiplayerPeer (Godot 4.x).
## Suporta modo host (anfitrião) e modo cliente (convidado).
## Arquitetura host-authoritative: o host valida e controla o estado compartilhado.

# Sinais
signal connected_to_host(peer_id: int)
signal host_started(port: int)
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)
signal connection_failed(error: String)

# Configurações
const MAX_PLAYERS: int = 10
const DEFAULT_PORT: int = 7000

var peer: ENetMultiplayerPeer
var is_host: bool = false
var is_connected: bool = false
var local_peer_id: int = -1
var host_port: int = DEFAULT_PORT

func _ready() -> void:
	Multiplayer.multiplayer_peer_connected.connect(_on_peer_connected)
	Multiplayer.multiplayer_peer_disconnected.connect(_on_peer_disconnected)
	Multiplayer.connected_to_server.connect(_on_connected_to_server)
	Multiplayer.connection_failed.connect(_on_connection_failed)

func start_host(port: int = DEFAULT_PORT) -> bool:
	if is_connected:
		print("NetworkManager: já conectado. Desconecte antes de hospedar.")
		return false

	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS)
	if error != OK:
		connection_failed.emit("Falha ao criar servidor ENet: %d" % [error])
		return false

	Multiplayer.multiplayer_peer = peer
	is_host = true
	is_connected = true
	local_peer_id = Multiplayer.get_unique_id()
	host_port = port

	print("NetworkManager: host iniciado na porta %d. Peer ID: %d" % [port, local_peer_id])
	host_started.emit(port)
	return true

func connect_to_host(ip: String, port: int = DEFAULT_PORT) -> bool:
	if is_connected:
		print("NetworkManager: já conectado. Desconecte antes de conectar a outro host.")
		return false

	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(ip, port)
	if error != OK:
		connection_failed.emit("Falha ao criar cliente ENet: %d" % [error])
		return false

	Multiplayer.multiplayer_peer = peer
	is_host = false
	is_connected = true

	print("NetworkManager: conectando a %s:%d..." % [ip, port])
	return true

func disconnect() -> void:
	if not is_connected:
		return

	if is_host:
		rpc("notify_host_shutdown")

	Multiplayer.multiplayer_peer = null
	if peer != null:
		peer.close_connection()
		peer = null

	is_host = false
	is_connected = false
	local_peer_id = -1

	print("NetworkManager: desconectado.")

func get_remote_peers() -> Array:
	var ids := []
	for id in Multiplayer.get_peers():
		if id != local_peer_id:
			ids.append(id)
	return ids

func is_peer_host(peer_id: int) -> bool:
	return peer_id == 1

@rpc
func notify_host_shutdown() -> void:
	pass

# --- Callbacks internos da MultiplayerAPI ---

func _on_peer_connected(peer_id: int) -> void:
	print("NetworkManager: peer conectado: %d" % [peer_id])
	peer_connected.emit(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	print("NetworkManager: peer desconectado: %d" % [peer_id])
	peer_disconnected.emit(peer_id)

func _on_connected_to_server() -> void:
	local_peer_id = Multiplayer.get_unique_id()
	print("NetworkManager: conectado ao servidor. Peer ID: %d" % [local_peer_id])
	connected_to_host.emit(local_peer_id)

func _on_connection_failed(error_msg: String) -> void:
	print("NetworkManager: falha de conexão: %s" % [error_msg])
	connection_failed.emit(error_msg)
	is_connected = false