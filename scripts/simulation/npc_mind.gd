extends Node
class_name NPCMind

var npc: NPCEntity

var recent_thoughts = []
var decision_history = []

var available_goals = [
	"survive",
	"find_food",
	"find_sleep",
	"socialize",
	"work",
	"explore",
	"rest",
	"seek_safety",
	"seek_leisure"
]

func _ready() -> void:
	pass

func make_decision() -> void:
	var npc_ref = npc
	if npc_ref == null or not npc_ref.is_alive:
		return

	var needs = npc_ref.needs
	var personality = npc_ref.personality

	var best_goal = "survive"
	var best_score = -999.0

	for goal in available_goals:
		var score = _evaluate_goal(goal, needs, personality)
		if score > best_score:
			best_score = score
			best_goal = goal

	if best_goal != npc_ref.current_goal:
		npc_ref.current_goal = best_goal
		npc_ref.current_action = _goal_to_action(best_goal)

		decision_history.append({
			"time": Time.get_unix_time_from_system(),
			"goal": best_goal,
			"score": best_score,
			"needs": needs.duplicate()
		})
		if decision_history.size() > 100:
			decision_history.pop_front()

func _evaluate_goal(goal: String, needs: Dictionary, personality: Dictionary) -> float:
	var score = 0.0

	match goal:
		"find_food":
			score = needs.hunger * 10.0
			score *= (1.0 + personality.laziness * 0.5)
		"find_sleep":
			score = needs.sleep * 10.0
			if personality.laziness > 0.7:
				score *= 1.5
		"socialize":
			score = needs.social * 8.0
			score *= personality.sociability
		"work":
			score = (1.0 - needs.hunger) * (1.0 - needs.sleep) * 5.0
			score *= (1.0 - personality.laziness)
		"explore":
			score = personality.curiosity * 6.0
			score *= (1.0 - needs.hunger)
		"rest":
			score = (1.0 - needs.sleep) * 3.0
			score *= personality.laziness
		"seek_leisure":
			score = (1.0 - needs.leisure) * 4.0
			score *= personality.curiosity
		"seek_safety":
			score = needs.safety * 7.0
			score *= (1.0 - personality.bravery)
		"survive":
			score = 1.0

	return score

func _goal_to_action(goal: String) -> String:
	match goal:
		"find_food": return "seeking_food"
		"find_sleep": return "seeking_sleep"
		"socialize": return "seeking_social"
		"work": return "working"
		"explore": return "exploring"
		"rest": return "resting"
		"seek_safety": return "seeking_safety"
		"seek_leisure": return "seeking_leisure"
		"survive": return "idle"
		_: return "idle"

func get_random_thought() -> String:
	var npc_ref = npc
	if npc_ref == null:
		return ""

	var thoughts = []

	if npc_ref.needs.hunger > 0.7:
		thoughts.append("Estou com fome...")
	if npc_ref.needs.sleep > 0.7:
		thoughts.append("Preciso dormir...")
	if npc_ref.needs.social > 0.7:
		thoughts.append("Sinto falta de conversar com alguém.")

	if personality.curiosity > 0.7:
		thoughts.append("O que ha alem daquela montanha?")
	if personality.aggressiveness > 0.7:
		thoughts.append("Devo ser mais cuidadoso com quem confio.")

	if thoughts.size() == 0:
		thoughts.append("Mais um dia neste mundo.")
		thoughts.append("Me pergunto o que vai acontecer hoje.")
		thoughts.append("A vida continua...")

	return thoughts[randi() % thoughts.size()]

func generate_interaction_thought(other_entity_id: int, interaction_type: String) -> String:
	var npc_ref = npc
	if npc_ref == null:
		return ""

	var relationship = 0.0
	if npc_ref.relationship_mgr != null:
		relationship = npc_ref.relationship_mgr.get_relationship(other_entity_id)

	match interaction_type:
		"talk":
			if relationship > 0.5:
				return "Gostei de conversar com %d." % [other_entity_id]
			elif relationship < -0.5:
				return "%d me irrita." % [other_entity_id]
			else:
				return "Conversei com %d." % [other_entity_id]
		"trade":
			return "Fiz um comercio com %d." % [other_entity_id]
		"fight":
			return "%d me atacou! Vou me lembrar disso." % [other_entity_id]
		"help":
			return "%d me ajudou. Obrigado." % [other_entity_id]
		"ignore":
			return "%d me ignorou." % [other_entity_id]
		_: return "Interagi com %d." % [other_entity_id]

func record_interaction(other_entity_id: int, interaction_type: String) -> void:
	var npc_ref = npc
	if npc_ref == null:
		return

	var key = str(other_entity_id)
	if not npc_ref.memory.has(key):
		npc_ref.memory[key] = {
			"relationship": 0.0,
			"last_interaction": Time.get_unix_time_from_system(),
			"events": []
		}

	var mem = npc_ref.memory[key]
	mem.last_interaction = Time.get_unix_time_from_system()
	var events = mem.events
	events.append({
		"type": interaction_type,
		"time": Time.get_unix_time_from_system()
	})
	if events.size() > 50:
		events.pop_front()

func get_last_thought() -> String:
	if recent_thoughts.size() > 0:
		return recent_thoughts[-1]
	return ""