extends Node
class_name CreatorController

## Modo Criador / Deus.
## Permite editar a altura do terreno via raio do mouse.
## Em multijogador, apenas o cargo Administrador pode editar o terreno (validação via PermissionsManager).

var active: bool = false
var camera: Camera3D
var streamer: WorldStreamer
var generator: WorldGenerator
var hud_label: Label

# Referência opcional ao gerenciador de permissões (multijogador).
var permissions: PermissionsManager = nil
# Referência opcional ao sincronizador de mundo (multijogador).
var world_sync: WorldSync = nil
# ID do peer local (para validação de permissão).
var local_peer_id: int = -1
# Indica se este cliente é o anfitrião.
var is_host: bool = false

func toggle() -> void:
	active = not active
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if active else Input.MOUSE_MODE_CAPTURED
	_update_hud()

func _process(_delta: float) -> void:
	if not active or camera == null:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_edit_from_cursor(1.0)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_edit_from_cursor(-1.0)

func _edit_from_cursor(amount: float) -> void:
	# Validação de permissão: apenas Administrador pode editar terreno.
	if not _can_edit_terrain():
		return

	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var end := origin + camera.project_ray_normal(mouse) * 300.0
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var point: Vector3 = hit.position
	generator.edit_height(point, amount * 0.12, 7.0)
	streamer.rebuild_near(point)
	_update_hud()

	# Propaga a edição para os clientes se for o host em sessão ativa.
	if is_host and world_sync != null:
		var new_height := generator.height_at(point.x, point.z)
		world_sync.broadcast_terrain_edit(point.x, point.z, new_height)

func _can_edit_terrain() -> bool:
	# Sem rede (single player): sempre permite.
	if permissions == null:
		return true
	# Host é sempre administrador.
	if is_host:
		return true
	# Cliente verifica seu cargo.
	return permissions.can_execute(local_peer_id, "edit_terrain")

func _update_hud() -> void:
	if hud_label:
		var mode := "ATIVO" if active else "INATIVO"
		var perm := ""
		if permissions != null and not is_host:
			var role := permissions.get_role(local_peer_id)
			perm = " | Cargo: %s" % [role]
		hud_label.text = "WORLD FORGE | MODO CRIADOR: %s | Clique esquerdo: elevar | direito: abaixar%s" % [mode, perm]
