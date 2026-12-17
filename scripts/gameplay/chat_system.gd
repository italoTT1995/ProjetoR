extends Node
class_name ChatSystem

## Sistema de chat de texto entre jogadores.
## Regras do DESIGN_RULES.md:
## - Chat entre jogadores na mesma sessão
## - Mensagens exibidas para todos os participantes

# Sinais
signal message_received(sender_peer: int, sender_name: String, message: String)
signal message_to_client(peer_id: int, sender_name: String, message: String)

# Configurações
const MAX_MESSAGE_LENGTH: int = 128
const MAX_CHAT_HISTORY: int = 50

# Histórico do chat (apenas no host)
var chat_history: Array = []  # [{sender_peer, sender_name, message, timestamp}]

# Referências
var network: NetworkManager
var session: SessionManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

## Envia uma mensagem de chat (cliente chama, host broadcasta).
func send_message(sender_peer: int, sender_name: String, message: String) -> bool:
	if not _is_host():
		print("ChatSystem: apenas o host pode processar mensagens.")
		return false

	if message.length() == 0 or message.length() > MAX_MESSAGE_LENGTH:
		return false

	# Verifica se o remetente está na sessão
	if not _is_participant(sender_peer):
		return false

	# Adiciona ao histórico
	var chat_entry := {
		"sender_peer": sender_peer,
		"sender_name": sender_name,
		"message": message,
		"timestamp": Time.get_unix_time_from_system()
	}
	chat_history.append(chat_entry)
	if chat_history.size() > MAX_CHAT_HISTORY:
		chat_history.pop_front()

	# Broadcast para todos os clientes
	rpc("receive_chat_message", sender_peer, sender_name, message)
	message_received.emit(sender_peer, sender_name, message)

	print("ChatSystem: %s: %s" % [sender_name, message])
	return true

## Envia o histórico do chat para um jogador recém-conectado.
func send_history_to(peer_id: int) -> void:
	for entry in chat_history:
		rpc_id(peer_id, "receive_chat_message", entry.sender_peer, entry.sender_name, entry.message)

## Retorna o histórico do chat.
func get_history() -> Array:
	return chat_history.duplicate()

# --- RPCs ---

## Recebe uma mensagem de chat (apenas clientes).
@rpc("any_peer", "call_local", "reliable")
func receive_chat_message(sender_peer: int, sender_name: String, message: String) -> void:
	if _is_host():
		return
	message_to_client.emit(sender_peer, sender_name, message)

# --- Internos ---

func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false

func _is_participant(peer_id: int) -> bool:
	if session != null:
		for p in session.participants:
			if p.peer_id == peer_id:
				return true
	return false

func _on_peer_connected(peer_id: int) -> void:
	if _is_host():
		# Envia histórico para o novo jogador
		send_history_to(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	pass
