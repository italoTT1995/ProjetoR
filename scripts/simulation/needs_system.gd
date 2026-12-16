extends Node
class_name NeedsSystem

## Sistema de necessidades dos NPCs (fome, sono, social, segurança, lazer).
## As necessidades aumentam com o tempo e afetam a tomada de decisão.

var npc: NPCEntity

# Taxas de aumento por segundo (valor entre 0.0 e 1.0)
var decay_rates: Dictionary = {
	"hunger": 0.0002,      # fica com fome lentamente
	"sleep": 0.00015,      # fica com sono lentamente
	"social": 0.0001,      # fica solitário lentamente
	"safety": 0.00005,     # sente perigo raramente
	"leisure": 0.00008     # precisa de lazer ocasionalmente
}

# Limiares
const CRITICAL_THRESHOLD: float = 0.9
const HIGH_THRESHOLD: float = 0.7

func _ready() -> void:
	pass

## Inicializa as necessidades com valores aleatórios.
func initialize_needs() -> void:
	var npc_ref := npc
	if npc_ref == null:
		return

	npc_ref.needs = {
		"hunger": randf_range(0.1, 0.4),
		"sleep": randf_range(0.1, 0.4),
		"social": randf_range(0.1, 0.4),
		"safety": randf_range(0.0, 0.2),
		"leisure": randf_range(0.2, 0.5)
	}

## Atualiza todas as necessidades baseado no tempo passado.
func update_needs(delta: float) -> void:
	var npc_ref := npc
	if npc_ref == null or not npc_ref.is_alive:
		return

	# Se estiver dormindo, sono diminui mais rápido
	var sleep_multiplier := 1.0
	if npc_ref.is_sleeping:
		sleep_multiplier = 3.0  # recupera sono 3x mais rápido dormindo

	# Se estiver comendo, fome diminui (isso seria chamado externamente)
	# Se estiver socializando, social diminui

	for need_type in npc_ref.needs.keys():
		var rate := decay_rates.get(need_type, 0.0001)

		if need_type == "sleep" and npc_ref.is_sleeping:
			rate = -sleep_multiplier * 0.001  # sono diminui (melhora)
		elif need_type == "sleep":
			rate *= 0.5  # sono aumenta mais devagar quando acordado

		npc_ref.needs[need_type] = clampf(npc_ref.needs[need_type] + rate * delta, 0.0, 1.0)

	# Emit sinal se alguma necessidade ficou crítica
	for need_type in npc_ref.needs.keys():
		if npc_ref.needs[need_type] >= CRITICAL_THRESHOLD:
			npc_ref.npc_needs_changed.emit(npc_ref.npc_id, npc_ref.needs.duplicate())
			break

## Satisfaz uma necessidade (chamado quando o NPC come, dorme, socializa, etc.).
func satisfy_need(need_type: String, amount: float) -> void:
	var npc_ref := npc
	if npc_ref == null or not npc_ref.needs.has(need_type):
		return

	npc_ref.needs[need_type] = max(0.0, npc_ref.needs[need_type] - amount)
	print("NPC %s satisfaz %s: %.1f -> %.1f" % [npc_ref.npc_name, need_type, 0.0, npc_ref.needs[need_type]])

## Retorna a necessidade mais crítica.
func get_most_critical_need() -> Dictionary:
	var npc_ref := npc
	if npc_ref == null:
		return {}

	var most_critical := ""
	var highest_value := -1.0

	for need_type in npc_ref.needs.keys():
		var value := npc_ref.needs[need_type]
		if value > highest_value:
			highest_value = value
			most_critical = need_type

	return {"type": most_critical, "value": highest_value}

## Retorna true se alguma necessidade está crítica.
func has_critical_need() -> bool:
	var npc_ref := npc
	if npc_ref == null:
		return false

	for need_type in npc_ref.needs.keys():
		if npc_ref.needs[need_type] >= CRITICAL_THRESHOLD:
			return true
	return false
