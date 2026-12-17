extends Node
class_name CreatorController

var active = false
var camera
var streamer
var generator
var hud_label

var permissions = null
var world_sync = null
var local_peer_id = -1
var is_host = false

func toggle() -> void:
	active = not active
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if active else Input.MOUSE_MODE_CAPTURED
	_update_hud()

func _process(delta: float) -> void:
	if not active or camera == null:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_edit_from_cursor(1.0)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_edit_from_cursor(-1.0)

func _edit_from_cursor(amount: float) -> void:
	if not _can_edit_terrain():
		return

	var mouse = get_viewport().get_mouse_position()
	var origin = camera.project_ray_origin(mouse)
	var end = origin + camera.project_ray_normal(mouse) * 300.0
	var query = PhysicsRayQueryParameters3D.create(origin, end)
	var hit = camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var point = hit.position
	generator.edit_height(point, amount * 0.12, 7.0)
	streamer.rebuild_near(point)
	_update_hud()

	if is_host and world_sync != null:
		var new_height = generator.height_at(point.x, point.z)
		world_sync.broadcast_terrain_edit(point.x, point.z, new_height)

func _can_edit_terrain() -> bool:
	if permissions == null:
		return true
	if is_host:
		return true
	return permissions.can_execute(local_peer_id, "edit_terrain")

func _update_hud() -> void:
	if hud_label:
		var mode = "ATIVO" if active else "INATIVO"
		var perm = ""
		if permissions != null and not is_host:
			var role = permissions.get_role(local_peer_id)
			perm = " | Cargo: %s" % [role]
		hud_label.text = "WORLD FORGE | MODO CRIADOR: %s | Clique esquerdo: elevar | direito: abaixar%s" % [mode, perm]