extends Node
class_name SessionManager

## Gerenciador de sessões multijogador.
## Controla criar/entrar/sair/encerrar sessões, lista de participantes e limite de 10 jogadores.

# Sinais
signal session_created(is_host: bool)
signal session_joined(peer_id: int, is_host: bool)
signal session_left()
signal session_ended_by_host()
signal player_list_updated(Array players)  # Array de {peer_id, name, is_host}
signal max_players_reached()
signal connection_failed(error: String)

# Configuração
const MAX_PLAYERS: int = 10

# Estado da sessão
var is_host: bool = false
var session_id: String = ""
var session_port: int = 7000
var session_ip: String = "127.0.0.1"
var session_public: bool = false
var local_player_name: String = "Jogador"

# Lista de participantes: {peer_id: int, name: String, is_host: bool}
var participants: Array = []

# Referências
var network: NetworkManager
var permissions: PermissionsManager
var world_state: WorldState

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_network_peer_connected)
		network.peer_disconnected.connect(_on_network_peer_disconnected)
		network.connected_to_host.connect(_on_network_connected_to_host)
		network.host_started.connect(_on_network_host_started)
		network.connection_failed.connect(_on_network_connection_failed)

## Cria uma sessão privada (apenas convite/IP direto).
func create_private_session(player_name: String, port: int = 7000) -> bool:
	local_player_name = player_name
	session_public = false
	session_port = port
	session_id = "private_%d" % [Time.get_unix_time_from_system()]

	if network == null:
		print("SessionManager: NetworkManager não disponível.")
		return false

	var success := network.start_host(port)
	if success:
		is_host = true
		_add_participant(network.local_peer_id, player_name, true)
		_session_active()
		session_created.emit(true)
		print("SessionManager: sessão privada criada. Porta: %d" % [port])
		return true
	return false

## Cria uma sessão pública (aparece no diretório futuro, acessível por IP).
func create_public_session(player_name: String, port: int = 7000) -> bool:
	local_player_name = player_name
	session_public = true
	session_port = port
	session_id = "public_%d" % [Time.get_unix_time_from_system()]

	if network == null:
		return false

	var success := network.start_host(port)
	if success:
		is_host = true
		_add_participant(network.local_peer_id, player_name, true)
		_session_active()
		session_created.emit(true)
		print("SessionManager: sessão pública criada. Porta: %d" % [port])
		return true
	return false

## Entra em uma sessão existente por IP e porta.
func join_session(ip: String, player_name: String, port: int = 7000) -> bool:
	local_player_name = player_name
	session_ip = ip
	session_port = port
	session_public = false

	if network == null:
		print("SessionManager: NetworkManager não disponível.")
		return false

	var success := network.connect_to_host(ip, port)
	if success:
		is_host = false
		# O peer local será adicionado quando o host confirmar a conexão.
		print("SessionManager: conectando a %s:%d..." % [ip, port])
		return true
	return false

## Sai da sessão atual.
func leave_session() -> void:
	if network == null:
		return

	if is_host:
		# Anfitrião saindo encerra a sessão para todos.
		network.disconnect()
		_session_ended()
		session_ended_by_host.emit()
	else:
		network.disconnect()
		_session_left()
		session_left.emit()

	_participants_clear()
	is_host = false
	session_id = ""

## Verifica se há vaga para um novo jogador.
func can_accept_player() -> bool:
	return participants.size() < MAX_PLAYERS

## Adiciona um participante à lista (chamado pelo host quando um peer conecta).
func _add_participant(peer_id: int, name: String, is_host_player: bool) -> void:
	# Evita duplicatas.
	for p in participants:
		if p.peer_id == peer_id:
			return
	var participant := {
		"peer_id": peer_id,
		"name": name,
		"is_host": is_host_player
	}
	participants.append(participant)
	player_list_updated.emit(participants.duplicate())

	if not is_host_player and participants.size() >= MAX_PLAYERS:
		max_players_reached.emit()

## Remove um participante da lista.
func _remove_participant(peer_id: int) -> void:
	var index := -1
	for i in range(participants.size()):
		if participants[i].peer_id == peer_id:
			index = i
			break
	if index >= 0:
		participants.remove_at(index)
		player_list_updated.emit(participants.duplicate())

## Limpa a lista de participantes.
func _participants_clear() -> void:
	participants.clear()
	player_list_updated.emit([])

## Retorna o nome do participante por peer_id (ou vazio se não encontrado).
func get_participant_name(peer_id: int) -> String:
	for p in participants:
		if p.peer_id == peer_id:
			return p.name
	return ""

## Retorna true se o peer é o anfitrião da sessão.
func is_peer_session_host(peer_id: int) -> bool:
	for p in participants:
		if p.peer_id == peer_id:
			return p.is_host
	return false

## Retorna a quantidade de jogadores conectados.
func get_player_count() -> int:
	return participants.size()

# --- Callbacks de rede ---

func _on_network_peer_connected(peer_id: int) -> void:
	if not is_host:
		return

	if not can_accept_player():
		# Recusa o 11º participante: notifica o cliente via RPC.
		print("SessionManager: limite de %d jogadores alcançado. Recusando peer %d." % [MAX_PLAYERS, peer_id])
		rpc_id(peer_id, "session_full")
		return

	# Solicita o nome do jogador recém-conectado via RPC.
	rpc_id(peer_id, "request_player_name")

func _on_network_peer_disconnected(peer_id: int) -> void:
	_remove_participant(peer_id)
	print("SessionManager: peer %d desconectado. Jogadores: %d" % [peer_id, participants.size()])

func _on_network_connected_to_host(peer_id: int) -> void:
	# Adiciona o próprio jogador local como participante (cliente).
	if not is_host:
		_add_participant(peer_id, local_player_name, false)
		session_joined.emit(peer_id, false)

func _on_network_host_started(port: int) -> void:
	# O host já foi adicionado em _add_participant no create_*_session.
	pass

func _on_network_connection_failed(error: String) -> void:
	connection_failed.emit(error)

# --- RPCs expostos para clientes ---

## Solicitado pelo host para que o cliente envie seu nome.
@rpc("any_peer", "call_local", "reliable")
func request_player_name() -> void:
	if network != null and not is_host:
		rpc_id(1, "receive_player_name", local_player_name)

## Recebe o nome de um cliente e adiciona à lista (executado pelo host).
@rpc("any_peer", "call_local", "reliable")
func receive_player_name(peer_id: int, name: String) -> void:
	if not is_host:
		return
	# Atualiza o nome do participante recém-conectado.
	for p in participants:
		if p.peer_id == peer_id:
			p.name = name
			break
	player_list_updated.emit(participants.duplicate())

## Notifica os clientes que o host está encerrando a sessão.
@rpc("any_peer", "call_local", "reliable")
func notify_host_shutdown() -> void:
	_session_ended()
	session_ended_by_host.emit()

## Informa o cliente que a sessão está cheia (máximo 10).
@rpc("any_peer", "call_local", "reliable")
func session_full() -> void:
	connection_failed.emit("Sessão cheia: limite de %d jogadores alcançado." % [MAX_PLAYERS])
	if network != null:
		network.disconnect()
	session_left.emit()
