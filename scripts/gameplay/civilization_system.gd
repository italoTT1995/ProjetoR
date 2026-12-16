extends Node
class_name CivilizationSystem

## Sistema de civilizações e nações.
## Regras do DESIGN_RULES.md:
## - Jogadores podem formar civilizações/nações
## - Reis, cidades, guerras, alianças entre nações
## - Gerenciado pelo host (autoridade final)

# Sinais
signal civilization_created(civ_id: int, name: String, leader_peer: int)
signal player_joined_civilization(peer_id: int, civ_id: int)
signal player_left_civilization(peer_id: int)
signal alliance_declared(civ_id_1: int, civ_id_2: int)
signal war_declared(civ_id_1: int, civ_id_2: int)

# Configurações
const MAX_CIVILIZATIONS: int = 10
const MAX_MEMBERS_PER_CIV: int = 10

# Estado
var civilizations: Dictionary = {}  # civ_id -> {name, leader_peer, members: [peer_ids], allies: [civ_ids], wars: [civ_ids]}
var player_civilization: Dictionary = {}  # peer_id -> civ_id
var _next_civ_id: int = 1

# Referências
var network: NetworkManager
var session: SessionManager
var permissions: PermissionsManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

## Cria uma nova civilização (apenas host valida).
func create_civilization(name: String, leader_peer: int) -> int:
	if not _is_host():
		print("CivilizationSystem: apenas o host pode criar civilizações.")
		return -1

	if civilizations.size() >= MAX_CIVILIZATIONS:
		print("CivilizationSystem: limite de civilizações alcançado.")
		return -1

	# Verifica se o líder já está em uma civilização
	if player_civilization.has(str(leader_peer)):
		print("CivilizationSystem: jogador já está em uma civilização.")
		return -1

	var civ_id := _next_civ_id
	_next_civ_id += 1

	civilizations[str(civ_id)] = {
		"name": name,
		"leader_peer": leader_peer,
		"members": [leader_peer],
		"allies": [],
		"wars": []
	}
	player_civilization[str(leader_peer)] = civ_id

	civilization_created.emit(civ_id, name, leader_peer)
	print("CivilizationSystem: civilização '%s' criada (ID: %d, líder: %d)" % [name, civ_id, leader_peer])
	return civ_id

## Um jogador entra em uma civilização.
func join_civilization(peer_id: int, civ_id: int) -> bool:
	if not _is_host():
		return false

	var civ_key := str(civ_id)
	if not civilizations.has(civ_key):
		return false

	var civ := civilizations[civ_key]
	if civ.members.size() >= MAX_MEMBERS_PER_CIV:
		return false

	# Remove de civilização anterior se houver
	if player_civilization.has(str(peer_id)):
		_leave_civilization_internal(peer_id)

	civ.members.append(peer_id)
	player_civilization[str(peer_id)] = civ_id

	player_joined_civilization.emit(peer_id, civ_id)
	print("CivilizationSystem: jogador %d entrou na civilização %d" % [peer_id, civ_id])
	return true

## Um jogador sai da civilização.
func leave_civilization(peer_id: int) -> bool:
	if not _is_host():
		return false

	if not player_civilization.has(str(peer_id)):
		return false

	_leave_civilization_internal(peer_id)
	player_left_civilization.emit(peer_id)
	print("CivilizationSystem: jogador %d saiu da civilização" % [peer_id])
	return true

## Declara aliança entre duas civilizações.
func declare_alliance(civ_id_1: int, civ_id_2: int) -> bool:
	if not _is_host():
		return false

	var key_1 := str(civ_id_1)
	var key_2 := str(civ_id_2)
	if not civilizations.has(key_1) or not civilizations.has(key_2):
		return false

	var civ_1 := civilizations[key_1]
	var civ_2 := civilizations[key_2]

	if not civ_1.allies.has(civ_id_2):
		civ_1.allies.append(civ_id_2)
	if not civ_2.allies.has(civ_id_1):
		civ_2.allies.append(civ_id_1)

	# Remove de guerra se estarem em guerra
	if civ_1.wars.has(civ_id_2):
		civ_1.wars.erase(civ_id_2)
	if civ_2.wars.has(civ_id_1):
		civ_2.wars.erase(civ_id_1)

	alliance_declared.emit(civ_id_1, civ_id_2)
	print("CivilizationSystem: aliança entre civilizações %d e %d" % [civ_id_1, civ_id_2])
	return true

## Declara guerra entre duas civilizações.
func declare_war(civ_id_1: int, civ_id_2: int) -> bool:
	if not _is_host():
		return false

	var key_1 := str(civ_id_1)
	var key_2 := str(civ_id_2)
	if not civilizations.has(key_1) or not civilizations.has(key_2):
		return false

	var civ_1 := civilizations[key_1]
	var civ_2 := civilizations[key_2]

	if not civ_1.wars.has(civ_id_2):
		civ_1.wars.append(civ_id_2)
	if not civ_2.wars.has(civ_id_1):
		civ_2.wars.append(civ_id_1)

	# Remove de aliança se estarem aliados
	if civ_1.allies.has(civ_id_2):
		civ_1.allies.erase(civ_id_2)
	if civ_2.allies.has(civ_id_1):
		civ_2.allies.erase(civ_id_1)

	war_declared.emit(civ_id_1, civ_id_2)
	print("CivilizationSystem: guerra entre civilizações %d e %d" % [civ_id_1, civ_id_2])
	return true

## Retorna o ID da civilização de um jogador (ou -1).
func get_player_civilization(peer_id: int) -> int:
	return player_civilization.get(str(peer_id), -1)

## Retorna dados de uma civilização.
func get_civilization(civ_id: int) -> Dictionary:
	return civilizations.get(str(civ_id), {})

## Retorna true se duas civilizações estão em guerra.
func are_at_war(civ_id_1: int, civ_id_2: int) -> bool:
	var key_1 := str(civ_id_1)
	var key_2 := str(civ_id_2)
	if not civilizations.has(key_1) or not civilizations.has(key_2):
		return false
	return civilizations[key_1].wars.has(civ_id_2)

## Retorna true se duas civilizações são aliadas.
func are_allies(civ_id_1: int, civ_id_2: int) -> bool:
	var key_1 := str(civ_id_1)
	var key_2 := str(civ_id_2)
	if not civilizations.has(key_1) or not civilizations.has(key_2):
		return false
	return civilizations[key_1].allies.has(civ_id_2)

## Lista todas as civilizações.
func list_civilizations() -> Array:
	var result := []
	for key in civilizations.keys():
		var civ := civilizations[key]
		result.append({
			"id": key.to_int(),
			"name": civ.name,
			"leader_peer": civ.leader_peer,
			"member_count": civ.members.size()
		})
	return result

# --- Internos ---

func _leave_civilization_internal(peer_id: int) -> void:
	var civ_id := player_civilization.get(str(peer_id), -1)
	if civ_id < 0:
		return

	var civ_key := str(civ_id)
	if civilizations.has(civ_key):
		var civ := civilizations[civ_key]
		civ.members.erase(peer_id)

		# Se o líder saiu, transfere liderança para o próximo membro ou remove
		if civ.leader_peer == peer_id:
			if civ.members.size() > 0:
				civ.leader_peer = civ.members[0]
			else:
				civilizations.erase(civ_key)

	player_civilization.erase(str(peer_id))

func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false

func _on_peer_connected(peer_id: int) -> void:
	pass

func _on_peer_disconnected(peer_id: int) -> void:
	if player_civilization.has(str(peer_id)):
		_leave_civilization_internal(peer_id)
