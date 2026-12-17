extends Node
class_name NeedsSystem

var npc: NPCEntity

const CRITICAL_THRESHOLD = 0.9
const HIGH_THRESHOLD = 0.7

var decay_rates = {
	"hunger": 0.0002,
	"sleep": 0.00015,
	"social": 0.0001,
	"safety": 0.00005,
	"leisure": 0.00008
}

func _ready() -> void:
	pass

func initialize_needs() -> void:
	var npc_ref = npc
	if npc_ref == null:
		return

	npc_ref.needs = {
		"hunger": randf_range(0.1, 0.4),
		"sleep": randf_range(0.1, 0.4),
		"social": randf_range(0.1, 0.4),
		"safety": randf_range(0.0, 0.2),
		"leisure": randf_range(0.2, 0.5)
	}

func update_needs(delta: float) -> void:
	var npc_ref = npc
	if npc_ref == null or not npc_ref.is_alive:
		return

	var sleep_multiplier = 1.0
	if npc_ref.is_sleeping:
		sleep_multiplier = 3.0

	for need_type in npc_ref.needs.keys():
		var rate = decay_rates.get(need_type, 0.0001)

		if need_type == "sleep" and npc_ref.is_sleeping:
			rate = -sleep_multiplier * 0.001
		elif need_type == "sleep":
			rate *= 0.5

		npc_ref.needs[need_type] = clampf(npc_ref.needs[need_type] + rate * delta, 0.0, 1.0)

	for need_type in npc_ref.needs.keys():
		if npc_ref.needs[need_type] >= CRITICAL_THRESHOLD:
			npc_ref.npc_needs_changed.emit(npc_ref.npc_id, npc_ref.needs.duplicate())
			break

func satisfy_need(need_type: String, amount: float) -> void:
	var npc_ref = npc
	if npc_ref == null or not npc_ref.needs.has(need_type):
		return

	npc_ref.needs[need_type] = max(0.0, npc_ref.needs[need_type] - amount)
	print("NPC %s satisfaz %s: %.1f -> %.1f" % [npc_ref.npc_name, need_type, 0.0, npc_ref.needs[need_type]])

func get_most_critical_need() -> Dictionary:
	var npc_ref = npc
	if npc_ref == null:
		return {}

	var most_critical = ""
	var highest_value = -1.0

	for need_type in npc_ref.needs.keys():
		var value = npc_ref.needs[need_type]
		if value > highest_value:
			highest_value = value
			most_critical = need_type

	return {"type": most_critical, "value": highest_value}

func has_critical_need() -> bool:
	var npc_ref = npc
	if npc_ref == null:
		return false

	for need_type in npc_ref.needs.keys():
		if npc_ref.needs[need_type] >= CRITICAL_THRESHOLD:
			return true
	return false