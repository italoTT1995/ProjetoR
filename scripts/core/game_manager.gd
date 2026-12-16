extends Node3D
class_name GameManager

## Orquestrador de alto nível do WORLD FORGE.
## Coordena mundo, rede, sessão, jogador local e persistência.
## Não contém lógica de rede direta: delega para NetworkManager e SessionManager.

# Sinais
signal session_created(host: bool, peer_id: int)
signal session_joined(peer_id: int)
signal session_left()
signal host_disconnected()
signal player_connected(peer_id: int, player_name: String)
signal player_disconnected(peer_id: int)
signal save_completed(path: String)
signal load_completed()

# Referências aos sistemas (injetadas em _ready ou via main).
var network: NetworkManager
var session: SessionManager
var permissions: PermissionsManager
var world_state: WorldState
var save_mgr: SaveManager
var streamer: WorldStreamer
var generator: WorldGenerator
var local_player: PlayerController

# Estado local
var is_host: bool = false
var local_player_name: String = "Jogador"
var local_peer_id: int = -1

func _ready() -> void:
	# Se estiver rodando sozinho (modo offline), inicializa sem rede.
	if network == null:
		print("GameManager: modo offline (sem rede).")
		return

func _process(_delta: float) -> void:
	pass

## Inicializa o mundo para um novo jogador local (offline ou host).
func spawn_local_player(position: Vector3 = Vector3(0, 24, 0)) -> void:
	if local_player != null:
		return
	var player := PlayerController.new()
	player.name = "LocalPlayer_%d" % [local_peer_id]
	player.position = position
	add_child(player)
	local_player = player

## Remove o jogador local da cena.
func despawn_local_player() -> void:
	if local_player != null:
		local_player.queue_free()
		local_player = null

## Notifica que o anfitrião encerrou a sessão.
func _on_host_disconnected() -> void:
	host_disconnected.emit()
	despawn_local_player()
	if session != null:
		session.leave_session()
