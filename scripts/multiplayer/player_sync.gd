extends Node3D
class_name PlayerSync

## Sincroniza jogadores remotos na cena local.
## Cada instância representa um jogador remoto (não o jogador local).
## Usa interpolação para suavizar movimento e rotação recebidos pela rede.

# Sinais
signal remote_player_added(peer_id: int, node: Node3D)
signal remote_player_removed(peer_id: int)

# Configurações de interpolação
const INTERP_SPEED: float = 10.0  # velocidade de interpolação (suavização)
const POSITION_SEND_THRESHOLD: float = 0.05  # só envia se movedor mais que isso
const ROTATION_SEND_THRESHOLD: float = 0.01  # só envia se rotacionou mais que isso

# Dados de estado remoto para interpolação
var target_position: Vector3 = Vector3.ZERO
var target_rotation: Vector3 = Vector3.ZERO
var current_position: Vector3 = Vector3.ZERO
var current_rotation: Vector3 = Vector3.ZERO
var last_received_position: Vector3 = Vector3.ZERO
var last_received_rotation: Vector3 = Vector3.ZERO

# Identificação
var peer_id: int = -1
var player_name: String = ""
var is_host: bool = false
var is_initialized: bool = false

# Referência ao mesh visual (criado em _setup_visual)
var visual_mesh: MeshInstance3D
var name_label: Label

# Controle de envio (para o host sincronizar o jogador local se desejado)
var last_sent_position: Vector3 = Vector3.ZERO
var last_sent_rotation: Vector3 = Vector3.ZERO
var send_accumulator: float = 0.0
const SEND_INTERVAL: float = 0.05  # envia a cada 50ms (20 fps de rede)

func _ready() -> void:
	_setup_visual()
	is_initialized = true
	remote_player_added.emit(peer_id, self)

func _process(delta: float) -> void:
	if not is_initialized:
		return
	_interpolate(delta)

## Interpola suavemente a posição e rotação para o alvo recebido pela rede.
func _interpolate(delta: float) -> void:
	if global_position.is_equal_approx(target_position) and rotation.is_equal_approx(target_rotation):
		return

	current_position = global_position.linear_interpolate(target_position, INTERP_SPEED * delta)
	current_rotation = rotation.linear_interpolate(target_rotation, INTERP_SPEED * delta)

	global_position = current_position
	rotation = current_rotation

	if name_label != null:
		name_label.position = get_viewport().size * 0.5  # placeholder, não usado diretamente

## Configura a representação visual do jogador remoto (capsula azul esmaecida).
func _setup_visual() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	add_child(collision)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.8
	body.mesh = body_mesh
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.7, 0.7, 0.7, 0.8)
	body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	body.material_override = body_mat
	add_child(body)
	visual_mesh = body

	# Nome flutuante (simplificado: Label no canvas não é filho 3D, usamos apenas o nome do nó)
	name = "Remote_%d" % [peer_id]

## Atualiza o alvo de interpolação com dados recebidos da rede.
## Chamado via RPC pelo host.
func set_transform(position: Vector3, rotation: Vector3) -> void:
	if not is_initialized:
		return
	target_position = position
	target_rotation = rotation

## Define os dados iniciais do jogador remoto.
func setup(peer_id_value: int, name_value: String, is_host_value: bool, start_position: Vector3) -> void:
	peer_id = peer_id_value
	player_name = name_value
	is_host = is_host_value
	target_position = start_position
	current_position = start_position
	global_position = start_position
	name = player_name

## Envia o transform atual para a rede (usado pelo host para sincronizar o jogador local).
## Retorna true se enviou algo.
func maybe_send_transform(current_pos: Vector3, current_rot: Vector3, delta: float) -> bool:
	send_accumulator += delta
	if send_accumulator < SEND_INTERVAL:
		return false

	var pos_diff := (current_pos - last_sent_position).length()
	var rot_diff := (current_rot - last_sent_rotation).length()

	if pos_diff < POSITION_SEND_THRESHOLD and rot_diff < ROTATION_SEND_THRESHOLD:
		send_accumulator = 0.0
		return false

	last_sent_position = current_pos
	last_sent_rotation = current_rot
	send_accumulator = 0.0

	# Envia para todos os clientes via RPC (executado no nó do jogador local pelo host)
	rpc("receive_remote_transform", peer_id, current_pos, current_rot)
	return true

## Recebe transform de um jogador remoto (RPC).
@rpc("any_peer", "call_local", "reliable")
func receive_remote_transform(sender_peer: int, position: Vector3, rotation: Vector3) -> void:
	if peer_id != sender_peer:
		return
	set_transform(position, rotation)

## Limpa o nó quando o jogador remoto sai.
func cleanup() -> void:
	remote_player_removed.emit(peer_id)
	queue_free()
