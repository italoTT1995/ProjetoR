extends Node
class_name InventorySystem

## Sistema de inventário e recursos.
## Regras do DESIGN_RULES.md:
## - Construção custa recursos
## - Ao morrer, o jogador perde itens
## - Itens podem ser recuperados se alguém pegar antes

# Sinais
signal inventory_changed(peer_id: int, items: Dictionary)
signal resource_changed(peer_id: int, resource_type: String, amount: int)
signal items_dropped_on_death(peer_id: int, items: Array)

# Configurações de recursos
const RESOURCE_TYPES: Array = ["wood", "stone", "iron", "magic_crystal", "gold"]

# Estado: peer_id -> {resources: {type: amount}, items: Array}
var player_inventories: Dictionary = {}

# Itens dropados no chão (para outros pegarem)
var dropped_items: Array = []  # [{position: Vector3, items: Array, owner_peer: int, timestamp: float}]

# Referências
var network: NetworkManager
var session: SessionManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

## Inicializa o inventário de um jogador.
func init_player(peer_id: int) -> void:
	player_inventories[str(peer_id)] = {
		"resources": {
			"wood": 0,
			"stone": 0,
			"iron": 0,
			"magic_crystal": 0,
			"gold": 0
		},
		"items": []
	}
	print("InventorySystem: jogador %d inicializado" % [peer_id])

## Adiciona recursos ao jogador (apenas host).
func add_resource(peer_id: int, resource_type: String, amount: int) -> bool:
	if not _is_host():
		return false

	var key := str(peer_id)
	if not player_inventories.has(key):
		return false

	if not RESOURCE_TYPES.has(resource_type):
		print("InventorySystem: tipo de recurso inválido: %s" % [resource_type])
		return false

	player_inventories[key].resources[resource_type] += amount
	resource_changed.emit(peer_id, resource_type, player_inventories[key].resources[resource_type])
	return true

## Consome recursos do jogador (para construção).
func consume_resources(peer_id: int, cost: Dictionary) -> bool:
	if not _is_host():
		return false

	var key := str(peer_id)
	if not player_inventories.has(key):
		return false

	# Verifica se tem recursos suficientes
	for resource_type in cost.keys():
		var needed := cost.get(resource_type)
		var has := player_inventories[key].resources.get(resource_type, 0)
		if has < needed:
			print("InventorySystem: recursos insuficientes para %s" % [resource_type])
			return false

	# Consome
	for resource_type in cost.keys():
		player_inventories[key].resources[resource_type] -= cost.get(resource_type)
		resource_changed.emit(peer_id, resource_type, player_inventories[key].resources[resource_type])

	return true

## Verifica se o jogador tem recursos suficientes.
func can_afford(peer_id: int, cost: Dictionary) -> bool:
	var key := str(peer_id)
	if not player_inventories.has(key):
		return false

	for resource_type in cost.keys():
		var needed := cost.get(resource_type)
		var has := player_inventories[key].resources.get(resource_type, 0)
		if has < needed:
			return false
	return true

## Adiciona um item ao inventário.
func add_item(peer_id: int, item: Dictionary) -> void:
	var key := str(peer_id)
	if not player_inventories.has(key):
		return

	player_inventories[key].items.append(item)
	inventory_changed.emit(peer_id, player_inventories[key].items.duplicate())

## Remove um item do inventário.
func remove_item(peer_id: int, item_index: int) -> Dictionary:
	var key := str(peer_id)
	if not player_inventories.has(key):
		return {}

	var items := player_inventories[key].items
	if item_index < 0 or item_index >= items.size():
		return {}

	var item := items[item_index]
	items.remove_at(item_index)
	inventory_changed.emit(peer_id, items.duplicate())
	return item

## Drop all items on death (returns list for world_sync to broadcast).
func drop_all_items(peer_id: int) -> Array:
	var key := str(peer_id)
	if not player_inventories.has(key):
		return []

	var items := player_inventories[key].items.duplicate()
	player_inventories[key].items = []
	inventory_changed.emit(peer_id, [])

	# Registra itens dropados no mundo (para outros pegarem)
	var drop_record := {
		"items": items,
		"owner_peer": peer_id,
		"timestamp": Time.get_unix_time_from_system()
	}
	dropped_items.append(drop_record)

	items_dropped_on_death.emit(peer_id, items)
	return items

## Retorna os recursos de um jogador.
func get_resources(peer_id: int) -> Dictionary:
	var data := player_inventories.get(str(peer_id))
	return data.resources if data else {}

## Retorna os itens de um jogador.
func get_items(peer_id: int) -> Array:
	var data := player_inventories.get(str(peer_id))
	return data.items.duplicate() if data else []

## Limpeza de itens dropados antigos (opcional: depois de X minutos).
func cleanup_dropped_items(max_age_seconds: float = 300.0) -> void:
	var now := Time.get_unix_time_from_system()
	var i := 0
	while i < dropped_items.size():
		if now - dropped_items[i].timestamp > max_age_seconds:
			dropped_items.remove_at(i)
		else:
			i += 1

# --- Internos ---

func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false

func _on_peer_connected(peer_id: int) -> void:
	if _is_host():
		init_player(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	player_inventories.erase(str(peer_id))
