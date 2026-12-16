extends Node
class_name PermissionsManager

## Gerenciador de permissões para modo Deus compartilhado.
## Cargos:
##   - Administrador: controle total (apenas o anfitrião por padrão).
##   - Construtor: pode construir quando autorizado.
##   - Aventureiro: pode explorar e interagir.
##   - Convidado: permissões limitadas (apenas observar).

# Sinais
signal permission_changed(peer_id: int, role: String)
action_authorized(action: String, peer_id: int)
action_denied(action: String, peer_id: int, reason: String)

# Mapeamento peer_id -> cargo
var roles: Dictionary = {}

# Cargos válidos
const ROLE_ADMIN: String = "Administrador"
const ROLE_BUILDER: String = "Construtor"
const ROLE_ADVENTURER: String = "Aventureiro"
const ROLE_GUEST: String = "Convidado"

var network: NetworkManager
var session: SessionManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

## Define o cargo de um participante (apenas o host pode alterar).
func set_role(peer_id: int, role: String) -> void:
	if not _is_host():
		print("PermissionsManager: apenas o host pode alterar cargos.")
		return

	if not _is_valid_role(role):
		print("PermissionsManager: cargo inválido: %s" % [role])
		return

	roles[str(peer_id)] = role
	permission_changed.emit(peer_id, role)
	print("PermissionsManager: peer %d agora é %s" % [peer_id, role])

## Retorna o cargo de um peer (padrão: Convidado).
func get_role(peer_id: int) -> String:
	return roles.get(str(peer_id), ROLE_GUEST)

## Valida se um peer pode executar uma ação no mundo.
## Ações: "build", "edit_terrain", "destroy_object", "interact", "explore", "admin_command"
func can_execute(peer_id: int, action: String) -> bool:
	var role := get_role(peer_id)

	match action:
		"explore":
			return true  # todos podem explorar
		"interact":
			return role != ROLE_GUEST  # convidados não interagem
		"build":
			return role == ROLE_ADMIN or role == ROLE_BUILDER
		"edit_terrain":
			return role == ROLE_ADMIN  # apenas admin edita terreno
		"destroy_object":
			return role == ROLE_ADMIN or role == ROLE_BUILDER
		"admin_command":
			return role == ROLE_ADMIN
		_:
			return false

## Valida e emite sinal de autorização ou negação.
func validate_action(peer_id: int, action: String) -> bool:
	if can_execute(peer_id, action):
		action_authorized.emit(action, peer_id)
		return true
	else:
		var role := get_role(peer_id)
		var reason := "Cargo '%s' não tem permissão para '%s'." % [role, action]
		action_denied.emit(action, peer_id, reason)
		print("PermissionsManager: ação negada para peer %d: %s" % [peer_id, reason])
		return false

## Retorna true se o peer especificado é o host (Administrador por definição).
func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false

## Verifica se o cargo é válido.
func _is_valid_role(role: String) -> bool:
	return role in [ROLE_ADMIN, ROLE_BUILDER, ROLE_ADVENTURER, ROLE_GUEST]

## Quando um peer conecta, define seu cargo inicial.
func _on_peer_connected(peer_id: int) -> void:
	if _is_host():
		if peer_id == 1:
			roles[str(peer_id)] = ROLE_ADMIN  # host é admin
		else:
			roles[str(peer_id)] = ROLE_GUEST  # novos conectam como convidados por padrão

## Quando um peer desconecta, remove seu cargo.
func _on_peer_disconnected(peer_id: int) -> void:
	roles.erase(str(peer_id))
