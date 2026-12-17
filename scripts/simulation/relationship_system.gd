extends Node
class_name RelationshipSystem

var npc: NPCEntity

var relationships = {}

const RELATION_ENEMY = -1.0
const RELATION_DISLIKE = -0.5
const RELATION_NEUTRAL = 0.0
const RELATION_LIKE = 0.5
const RELATION_FRIEND = 0.8
const RELATION_FAMILY = 1.0

func _ready() -> void:
	pass

func record_interaction(other_entity_id: int, interaction_type: String) -> void:
	var npc_ref = npc
	if npc_ref == null:
		return

	var key = str(other_entity_id)
	if not relationships.has(key):
		relationships[key] = {
			"value": 0.0,
			"type": "neutral",
			"last_interaction": Time.get_unix_time_from_system()
		}

	var rel = relationships[key]
	rel.last_interaction = Time.get_unix_time_from_system()

	var change = 0.0
	match interaction_type:
		"talk": change = 0.05
		"trade": change = 0.1
		"help": change = 0.15
		"fight": change = -0.3
		"attack": change = -0.4
		"ignore": change = -0.02
		"gift": change = 0.2
		"insult": change = -0.15

	rel.value = clampf(rel.value + change, -1.0, 1.0)
	_update_relation_type(rel)

	print("NPC %s relação com %d: %.2f (%s)" % [npc_ref.npc_name, other_entity_id, rel.value, rel.type])

func modify_relationship(other_entity_id: int, change: float) -> void:
	var npc_ref = npc
	if npc_ref == null:
		return

	var key = str(other_entity_id)
	if not relationships.has(key):
		relationships[key] = {
			"value": 0.0,
			"type": "neutral",
			"last_interaction": Time.get_unix_time_from_system()
		}

	var rel = relationships[key]
	rel.value = clampf(rel.value + change, -1.0, 1.0)
	_update_relation_type(rel)

func get_relationship(other_entity_id: int) -> float:
	var npc_ref = npc
	if npc_ref == null:
		return 0.0

	var rel = relationships.get(str(other_entity_id))
	if rel != null:
		return rel.value
	return 0.0

func get_relation_type(other_entity_id: int) -> String:
	var npc_ref = npc
	if npc_ref == null:
		return "neutral"

	var rel = relationships.get(str(other_entity_id))
	if rel != null:
		return rel.type
	return "neutral"

func _update_relation_type(rel: Dictionary) -> void:
	var value = rel.value
	if value <= -1.0:
		rel.type = "enemy"
	elif value <= -0.5:
		rel.type = "dislike"
	elif value <= 0.0:
		rel.type = "neutral"
	elif value <= 0.5:
		rel.type = "like"
	elif value <= 0.8:
		rel.type = "friend"
	else:
		rel.type = "family"

func is_friend(other_entity_id: int) -> bool:
	var rel = relationships.get(str(other_entity_id))
	return rel != null and rel.value >= 0.8

func is_enemy(other_entity_id: int) -> bool:
	var rel = relationships.get(str(other_entity_id))
	return rel != null and rel.value <= -1.0

func get_all_relationships() -> Dictionary:
	return relationships.duplicate()

func cleanup_old_relationships(max_age_seconds: float = 7776000.0) -> void:
	var now = Time.get_unix_time_from_system()
	var keys_to_remove = []
	for key in relationships.keys():
		if now - relationships[key].last_interaction > max_age_seconds:
			keys_to_remove.append(key)
	for key in keys_to_remove:
		relationships.erase(key)