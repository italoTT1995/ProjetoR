extends Node
class_name NPCMind

## Sistema de mente/IA do NPC.
## Responsável por pensamentos, tomada de decisão e memória de interações.

var npc: NPCEntity

# Memória de interações recentes
var recent_thoughts: Array = []  # último pensamento gerado
var decision_history: Array = []  # histórico de decisões tomadas

# Objetivos possíveis
var available_goals: Array = [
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

## Toma uma decisão baseada nas necessidades e personalidade do NPC.
func make_decision() -> void:
	var npc_ref := npc
	if npc_ref == null or not npc_ref.is_alive:
		return

	var needs := npc_ref.needs
	var personality := npc_ref.personality

	# Prioriza necessidades críticas
	var best_goal := "survive"
	var best_score := -999.0

	for goal in available_goals:
		var score := _evaluate_goal(goal, needs, personality)
		if score > best_score:
			best_score = score
			best_goal = goal

	# Só muda se o objetivo for diferente
	if best_goal != npc_ref.current_goal:
		npc_ref.current_goal = best_goal
		npc_ref.current_action = _goal_to_action(best_goal)

		# Registra decisão
		decision_history.append({
			"time": Time.get_unix_time_from_system(),
			"goal": best_goal,
			"score": best_score,
			"needs": needs.duplicate()
		})
		if decision_history.size() > 100:
			decision_history.pop_front()

## Avalia a prioridade de um objetivo.
func _evaluate_goal(goal: String, needs: Dictionary, personality: Dictionary) -> float:
	var score := 0.0

	match goal:
		"find_food":
			score = needs.hunger * 10.0
			score *= (1.0 + personality.laziness * 0.5)  # preguiçoso adia comida
		"find_sleep":
			score = needs.sleep * 10.0
			if personality.laziness > 0.7:
				score *= 1.5  # preguiçoso dorme mais
		"socialize":
			score = needs.social * 8.0
			score *= personality.sociability  # sociável busca mais interação
		"work":
			score = (1.0 - needs.hunger) * (1.0 - needs.sleep) * 5.0
			score *= (1.0 - personality.laziness)  # não preguiçoso trabalha mais
		"explore":
			score = personality.curiosity * 6.0
			score *= (1.0 - needs.hunger)  # não explora se está com fome
		"rest":
			score = (1.0 - needs.sleep) * 3.0
			score *= personality.laziness
		"seek_leisure":
			score = (1.0 - needs.leisure) * 4.0
			score *= personality.curiosity
		"seek_safety":
			score = needs.safety * 7.0
			score *= (1.0 - personality.bravery)  # corajoso ignora perigo
		"survive":
			score = 1.0  # baseline

	return score

## Converte objetivo em ação atual.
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

## Gera um pensamento aleatório baseado na personalidade.
func get_random_thought() -> String:
	var npc_ref := npc
	if npc_ref == null:
		return ""

	var thoughts := []

	if npc_ref.needs.hunger > 0.7:
		thoughts.append("Estou com fome...")
	if npc_ref.needs.sleep > 0.7:
		thoughts.append("Preciso dormir...")
	if npc_ref.needs.social > 0.7:
		thoughts.append("Sinto falta de conversar com alguém.")

	if personality.curiosity > 0.7:
		thoughts.append("O que há além daquela montanha?")
	if personality.aggressiveness > 0.7:
		thoughts.append("Devo ser mais cuidadoso com quem confio.")

	if thoughts.size() == 0:
		thoughts.append("Mais um dia neste mundo.")
		thoughts.append("Me pergunto o que vai acontecer hoje.")
		thoughts.append("A vida continua...")

	return thoughts[randi() % thoughts.size()]

## Gera pensamento sobre uma interação.
func generate_interaction_thought(other_entity_id: int, interaction_type: String) -> String:
	var npc_ref := npc
	if npc_ref == null:
		return ""

	var relationship := npc_ref.relationship_mgr.get_relationship(other_entity_id) if npc_ref.relationship_mgr != null else 0.0

	match interaction_type:
		"talk":
			if relationship > 0.5:
				return "Gostei de conversar com %d." % [other_entity_id]
			elif relationship < -0.5:
				return "%d me irrita." % [other_entity_id]
			else:
				return "Conversei com %d." % [other_entity_id]
		"trade":
			return "Fiz um comércio com %d." % [other_entity_id]
		"fight":
			return "%d me atacou! Vou me lembrar disso." % [other_entity_id]
		"help":
			return "%d me ajudou. Obrigado." % [other_entity_id]
		"ignore":
			return "%d me ignorou." % [other_entity_id]
		_: return "Interagi com %d." % [other_entity_id]

## Registra uma interação na memória da mente.
func record_interaction(other_entity_id: int, interaction_type: String) -> void:
	var npc_ref := npc
	if npc_ref == null:
		return

	var key := str(other_entity_id)
	if not npc_ref.memory.has(key):
		npc_ref.memory[key] = {
			"relationship": 0.0,
			"last_interaction": Time.get_unix_time_from_system(),
			"events": []
		}

	var mem := npc_ref.memory[key]
	mem.last_interaction = Time.get_unix_time_from_system()
	var events := mem.events
	events.append({
		"type": interaction_type,
		"time": Time.get_unix_time_from_system()
	})
	if events.size() > 50:
		events.pop_front()

## Retorna o último pensamento.
func get_last_thought() -> String:
	if recent_thoughts.size() > 0:
		return recent_thoughts[-1]
	return ""
