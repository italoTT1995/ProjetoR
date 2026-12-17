extends CharacterBody3D
class_name PlayerController

@export var walk_speed = 7.0
@export var run_speed = 12.0
@export var jump_velocity = 5.0
@export var mouse_sensitivity = 0.0025
@export var attack_range = 3.0
@export var attack_damage = 20

var gravity
var camera_pivot
var camera
var pitch = -0.22

var health_system
var profession_system
var peer_id = -1
var player_name = "Jogador"

signal attack_requested(target_peer, position)

var last_attack_time = 0.0
const ATTACK_COOLDOWN = 1.0

func _ready() -> void:
	gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.55, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.0, 6.0)
	camera.rotation.x = -0.20
	camera.current = true
	camera_pivot.add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -0.9, 0.35)
		camera_pivot.rotation.x = pitch
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_request_attack()

func _physics_process(delta) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed = run_speed if Input.is_action_pressed("run") else walk_speed
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 3.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 3.0 * delta)
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	move_and_slide()

	if is_on_floor() and velocity.y < -20.0:
		var fall_damage = int(abs(velocity.y) / 2.0)
		if fall_damage > 0 and health_system != null:
			health_system.apply_damage(peer_id, fall_damage, -1)

func _request_attack() -> void:
	var now = Time.get_ticks_msec() / 1000.0
	if now - last_attack_time < ATTACK_COOLDOWN:
		return
	last_attack_time = now

	var from = global_position + Vector3(0, 1.0, 0)
	var to = from + -global_transform.basis.z * attack_range
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	var result = space_state.intersect_ray(query)

	if not result.is_empty():
		var collider = result.collider
		if collider is PlayerController and collider.peer_id != peer_id:
			attack_requested.emit(collider.peer_id, collider.global_position)
		elif collider is Node3D:
			var remote = collider.get_node_or_null("../")
			pass

func take_damage(amount: int, killer_peer_id: int) -> void:
	if health_system != null:
		health_system.apply_damage(peer_id, amount, killer_peer_id)

func is_alive() -> bool:
	if health_system != null:
		return health_system.is_alive(peer_id)
	return true