extends Node
class_name RelationshipSystem

## Sistema de relacionamentos entre NPCs e jogadores.
## Cada entidade mantém um valor de relacionamento com outras entidades.

var npc: NPCEntity

# Relacionamentos: entity_id -> {value: -1.0 a 1.0, type: String, last_interaction: float}
var relationships: Dictionary = {}

# Tipos de relacionamento
const RELATION_ENEMY: float = -1.0
const RELATION_DISLIKE: float = -0.5
const RELATION_NEUTRAL: float = 0.0
const RELATION_LIKE: float = 0.5
const RELATION_FRIEND: float = 0.8
const RELATION_FAMILY: float = 1.0

func _ready() -> void:
	pass

## Registra uma interação com outra entidade.
func record_interaction(other_entity_id: int, interaction_type: String) -> void:
	var npc_ref := npc
	if npc_ref == null:
		return

	var key := str(other_entity_id)
	if not relationships.has(key):
		relationships[key] = {
			"value": RELATION_NEUTRAL,
			"type": "neutral",
			"last_interaction": Time.get_unix_time_from_system()
		}

	var rel := relationships[key]
	rel.last_interaction = Time.get_unix_time_from_system()

	# Modifica o valor baseado no tipo de interação
	var change := 0.0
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

## Modifica diretamente o valor do relacionamento.
func modify_relationship(other_entity_id: int, change: float) -> void:
	var npc_ref := npc
	if npc_ref == null:
		return

	var key := str(other_entity_id)
	if not relationships.has(key):
		relationships[key] = {
			"value": RELATION_NEUTRAL,
			"type": "neutral",
			"last_interaction": Time.get_unix_time_from_system()
		}

	var rel := relationships[key]
	rel.value = clampf(rel.value + change, -1.0, 1.0)
	_update_relation_type(rel)

## Retorna o valor do relacionamento com outra entidade (-1.0 a 1.0).
func get_relationship(other_entity_id: int) -> Float:
	var rel := relationships.get(str(other_entity_id))
	return rel.value if rel else RELATION_NEUTRAL

## Retorna o tipo de relacionamento.
func get_relation_type(other_entity_id: int) -> String:
	var rel := relationships.get(str(other_entity_id))
	return rel.type if rel else "neutral"

## Atualiza o tipo baseado no valor.
func _update_relation_type(rel: Dictionary) -> void:
	var value := rel.value
	if value <= RELATION_ENEMY:
		rel.type = "enemy"
	elif value <= RELATION_DISLIKE:
		rel.type = "dislike"
	elif value <= RELATION_NEUTRAL:
		rel.type = "neutral"
	elif value <= RELATION_LIKE:
		rel.type = "like"
	elif value <= RELATION_FAMILY:
		rel.type = "friend"
	else:
		rel.type = "family"

## Retorna true se a outra entidade é considerada amiga.
func is_friend(other_entity_id: int) -> bool:
	var rel := relationships.get(str(other_entity_id))
	return rel != null and rel.value >= RELATION_FRIEND

## Retorna true se a outra entidade é considerada inimiga.
func is_enemy(other_entity_id: int) -> bool:
	var rel := relationships.get(str(other_entity_id))
	return rel != null and rel.value <= RELATION_ENEMY

## Retorna todos os relacionamentos.
func get_all_relationships() -> Dictionary:
	return relationships.duplicate()

## Limpa relacionamentos antigos (opcional).
func cleanup_old_relationships(max_age_seconds: float = 7776000.0) -> void:  # 90 dias
	var now := Time.get_unix_time_from_system()
	var keys_to_remove := []
	for key in relationships.keys():
		if now - relationships[key].last_interaction > max_age_seconds:
			keys_to_remove.append(key)
	for key in keys_to_remove:
		relationships.erase(key)
