extends Node
class_name HealthSystem

## Sistema de vida, dano, morte e respawn.
## Regras do DESIGN_RULES.md:
## - Jogadores podem morrer (dano PvP, queda, etc.)
## - Ao morrer: reaparece em ponto seguro, perde itens
## - Host valida todo dano (host-authoritative)

# Sinais
signal health_changed(peer_id: int, current: int, maximum: int)
signal player_died(peer_id: int, killer_peer_id: int)
signal player_respawned(peer_id: int, position: Vector3)
signal items_dropped(peer_id: int, items: Array)

# Configurações
const MAX_HEALTH: int = 100
const RESPAWN_POSITION: Vector3 = Vector3(0, 24, 0)

# Estado: peer_id -> {health: int, max_health: int, is_alive: bool}
var player_health: Dictionary = {}

# Referências
var network: NetworkManager
var session: SessionManager
var inventory: InventorySystem

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

## Inicializa a vida de um jogador quando ele entra na sessão.
func init_player(peer_id: int) -> void:
	player_health[str(peer_id)] = {
		"health": MAX_HEALTH,
		"max_health": MAX_HEALTH,
		"is_alive": true
	}
	health_changed.emit(peer_id, MAX_HEALTH, MAX_HEALTH)
	print("HealthSystem: jogador %d iniciado com %d HP" % [peer_id, MAX_HEALTH])

## Aplica dano a um jogador (apenas o host deve chamar).
func apply_damage(peer_id: int, amount: int, killer_peer_id: int = -1) -> bool:
	if not _is_host():
		print("HealthSystem: apenas o host pode aplicar dano.")
		return false

	var key := str(peer_id)
	if not player_health.has(key) or not player_health[key].is_alive:
		return false

	var data := player_health[key]
	data.health = max(0, data.health - amount)
	health_changed.emit(peer_id, data.health, data.max_health)

	if data.health <= 0:
		_kill_player(peer_id, killer_peer_id)
		return true

	return true

## Cura um jogador.
func heal(peer_id: int, amount: int) -> void:
	var key := str(peer_id)
	if not player_health.has(key) or not player_health[key].is_alive:
		return

	var data := player_health[key]
	data.health = min(data.max_health, data.health + amount)
	health_changed.emit(peer_id, data.health, data.max_health)

## Retorna a vida atual de um jogador.
func get_health(peer_id: int) -> int:
	var data := player_health.get(str(peer_id))
	return data.health if data else 0

## Retorna true se o jogador está vivo.
func is_alive(peer_id: int) -> bool:
	var data := player_health.get(str(peer_id))
	return data.is_alive if data else false

## Respawn do jogador após a morte.
func respawn(peer_id: int, position: Vector3 = null) -> void:
	var key := str(peer_id)
	if not player_health.has(key):
		return

	var spawn_pos := position if position != null else RESPAWN_POSITION
	player_health[key].health = MAX_HEALTH
	player_health[key].is_alive = true
	health_changed.emit(peer_id, MAX_HEALTH, MAX_HEALTH)
	player_respawned.emit(peer_id, spawn_pos)
	print("HealthSystem: jogador %d respawnou em %s" % [peer_id, spawn_pos])

# --- Internos ---

func _kill_player(peer_id: int, killer_peer_id: int) -> void:
	var key := str(peer_id)
	if not player_health.has(key):
		return

	player_health[key].is_alive = false
	player_died.emit(peer_id, killer_peer_id)

	# Drop itens (se houver inventário)
	if inventory != null:
		var items := inventory.drop_all_items(peer_id)
		items_dropped.emit(peer_id, items)

	print("HealthSystem: jogador %d morreu (killer: %d)" % [peer_id, killer_peer_id])

func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false

func _on_peer_connected(peer_id: int) -> void:
	if _is_host():
		init_player(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	player_health.erase(str(peer_id))
