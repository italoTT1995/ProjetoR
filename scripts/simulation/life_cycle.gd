extends Node
class_name LifeCycle

## Sistema de ciclo de vida dos NPCs (idade, estágio de vida, nascimento, morte natural).

var npc: NPCEntity

# Configurações de idade (em dias de simulação)
const DAYS_PER_YEAR: int = 360
const CHILD_MAX_AGE: int = 15  # anos
const ADULT_MAX_AGE: int = 60  # anos
const ELDERLY_MAX_AGE: int = 90  # anos

# Taxa de envelhecimento (1 dia de simulação = 1 dia real por padrão, ajustável)
var aging_speed: float = 1.0

func _ready() -> void:
	pass

## Inicializa a idade do NPC com valor aleatório.
func initialize_age() -> void:
	var npc_ref := npc
	if npc_ref == null:
		return

	# Idade inicial entre 5 e 40 anos
	var initial_years := randi_range(5, 40)
	npc_ref.age = initial_years * DAYS_PER_YEAR
	_update_life_stage(npc_ref.age)

## Atualiza a idade baseado no tempo passado.
func update_age(delta: float) -> void:
	var npc_ref := npc
	if npc_ref == null or not npc_ref.is_alive:
		return

	# Avança a idade (delta em segundos, convertemos para dias de simulação)
	var days_passed := delta * aging_speed / 86400.0  # segundos -> dias
	npc_ref.age += int(days_passed)

	# Verifica mudança de estágio
	var old_stage := npc_ref.life_stage
	_update_life_stage(npc_ref.age)

	if old_stage != npc_ref.life_stage:
		npc_ref.npc_age_changed.emit(npc_ref.npc_id, npc_ref.age)
		print("NPC %s tornou-se %s aos %d dias." % [npc_ref.npc_name, npc_ref.life_stage, npc_ref.age])

	# Verifica morte por idade avançada
	if npc_ref.age >= ELDERLY_MAX_AGE * DAYS_PER_YEAR:
		var death_chance := 0.001 * delta  # chance pequena por frame
		if randf() < death_chance:
			_die_of_old_age()

## Atualiza o estágio de vida baseado na idade.
func _update_life_stage(age_days: int) -> void:
	var npc_ref := npc
	if npc_ref == null:
		return

	var age_years := age_days / DAYS_PER_YEAR

	if age_years < CHILD_MAX_AGE:
		npc_ref.life_stage = "child"
	elif age_years < ADULT_MAX_AGE:
		npc_ref.life_stage = "adult"
	else:
		npc_ref.life_stage = "elderly"

## Verifica se é noite no mundo.
func is_night_time() -> bool:
	# Pode ser integrado com DayNightCycle posteriormente
	# Por padrão, retorna baseado em um ciclo simples
	var hour := Time.get_unix_time_from_system() % 86400 / 3600.0
	return hour >= 18.0 or hour < 6.0

## Morre de idade avançada.
func _die_of_old_age() -> void:
	var npc_ref := npc
	if npc_ref == null or not npc_ref.is_alive:
		return

	npc_ref.is_alive = false
	npc_ref.npc_died.emit(npc_ref.npc_id)
	print("NPC %s morreu de velhice aos %d dias (%d anos)." % [
		npc_ref.npc_name,
		npc_ref.age,
		npc_ref.age / DAYS_PER_YEAR
	])
	npc_ref.queue_free()

## Retorna a idade em anos.
func get_age_years() -> int:
	var npc_ref := npc
	if npc_ref == null:
		return 0
	return npc_ref.age / DAYS_PER_YEAR

## Retorna true se o NPC é um idoso.
func is_elderly() -> bool:
	var npc_ref := npc
	if npc_ref == null:
		return false
	return npc_ref.life_stage == "elderly"

## Retorna true se o NPC é uma criança.
func is_child() -> bool:
	var npc_ref := npc
	if npc_ref == null:
		return false
	return npc_ref.life_stage == "child"
