extends Node
class_name DayNightCycle

## Sistema de ciclo dia/noite.
## Regras do DESIGN_RULES.md:
## - Ciclo dia/noite afeta iluminação do mundo
## - Host controla o estado do ciclo

# Sinais
signal time_changed(hour: float, is_day: bool)
signal cycle_phase_changed(phase: String)

# Configurações
const DAY_LENGTH_SECONDS: float = 600.0
const DAY_START_HOUR: float = 6.0
const NIGHT_START_HOUR: float = 18.0

# Estado
var time_of_day: float = 12.0
var is_day: bool = true
var cycle_paused: bool = false
var elapsed: float = 0.0

# Referências
var directional_light: DirectionalLight3D
var environment: Environment
var network: NetworkManager
var session: SessionManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)

func _process(delta: float) -> void:
	if cycle_paused:
		return

	elapsed += delta
	if elapsed >= 1.0:
		elapsed = 0.0
		_advance_time(1.0 / DAY_LENGTH_SECONDS * 24.0)

func _advance_time(hours: float) -> void:
	time_of_day += hours
	if time_of_day >= 24.0:
		time_of_day -= 24.0

	var new_is_day := time_of_day >= DAY_START_HOUR and time_of_day < NIGHT_START_HOUR
	if new_is_day != is_day:
		is_day = new_is_day
		time_changed.emit(time_of_day, is_day)

	var phase := _get_phase()
	_cycle_phase_changed.emit(phase)

	_update_lighting()

func _get_phase() -> String:
	if time_of_day >= 5.0 and time_of_day < 7.0:
		return "dawn"
	elif time_of_day >= 7.0 and time_of_day < 18.0:
		return "day"
	elif time_of_day >= 18.0 and time_of_day < 20.0:
		return "dusk"
	else:
		return "night"

func _update_lighting() -> void:
	if directional_light == null or environment == null:
		return

	var phase := _get_phase()

	match phase:
		"day":
			directional_light.light_energy = 1.2
			environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			directional_light.color = Color(1.0, 0.95, 0.8)
		"dawn":
			directional_light.light_energy = 0.6
			environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			directional_light.color = Color(1.0, 0.7, 0.4)
		"dusk":
			directional_light.light_energy = 0.4
			environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			directional_light.color = Color(0.8, 0.5, 0.3)
		"night":
			directional_light.light_energy = 0.15
			environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			directional_light.color = Color(0.3, 0.3, 0.5)

@rpc
func sync_time(server_time: float) -> void:
	if _is_host():
		return
	time_of_day = server_time
	is_day = time_of_day >= DAY_START_HOUR and time_of_day < NIGHT_START_HOUR
	time_changed.emit(time_of_day, is_day)
	_update_lighting()

func set_time(hour: float) -> void:
	if not _is_host():
		return
	time_of_day = fmod(hour, 24.0)
	is_day = time_of_day >= DAY_START_HOUR and time_of_day < NIGHT_START_HOUR
	time_changed.emit(time_of_day, is_day)
	_update_lighting()

func set_paused(paused: bool) -> void:
	cycle_paused = paused

func get_time() -> float:
	return time_of_day

func is_daytime() -> bool:
	return is_day

signal _cycle_phase_changed(phase: String)

func _on_peer_connected(peer_id: int) -> void:
	if _is_host():
		rpc_id(peer_id, "sync_time", time_of_day)

@rpc
func sync_time_rpc(server_time: float) -> void:
	if _is_host():
		return
	time_of_day = server_time
	is_day = time_of_day >= DAY_START_HOUR and time_of_day < NIGHT_START_HOUR
	time_changed.emit(time_of_day, is_day)
	_update_lighting()

func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false