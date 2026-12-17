extends CharacterBody3D
class_name NPCEntity

signal npc_thought(npc_id, thought)
signal npc_needs_changed(npc_id, needs)
signal npc_died(npc_id)
signal npc_born(npc_id, name)
signal npc_age_changed(npc_id, age)

var npc_id = -1
var npc_name = "NPC"
var npc_type = "common"

var personality = {
	"aggressiveness": 0.5,
	"curiosity": 0.5,
	"sociability": 0.5,
	"laziness": 0.5,
	"bravery": 0.5,
	"honesty": 0.5
}

var needs = {
	"hunger": 0.0,
	"sleep": 0.0,
	"social": 0.0,
	"safety": 0.0,
	"leisure": 0.0
}

var age = 0
var life_stage = "child"
var is_alive = true
var is_sleeping = false
var current_goal = "survive"
var current_action = "idle"

var profession = "commoner"
var social_class = "peasant"
var wealth = 0

var memory = {}
var home_position = Vector3.ZERO
var work_position = Vector3.ZERO

var mind
var needs_mgr
var life_cycle
var relationship_mgr
var simulation
var profession_system

var update_timer = 0.0
const UPDATE_INTERVAL = 1.0

func _ready() -> void:
	mind = NPCMind.new()
	mind.npc = self
	add_child(mind)

	needs_mgr = NeedsSystem.new()
	needs_mgr.npc = self
	add_child(needs_mgr)

	life_cycle = LifeCycle.new()
	life_cycle.npc = self
	add_child(life_cycle)

	relationship_mgr = RelationshipSystem.new()
	relationship_mgr.npc = self
	add_child(relationship_mgr)

	needs_mgr.initialize_needs()
	life_cycle.initialize_age()

	if profession_system != null:
		var suggested = profession_system.suggest_profession_for_npc(personality, needs)
		profession_system.init_entity(npc_id, suggested, true)
		print("NPC %s escolheu profissão: %s" % [npc_name, suggested])

func _process(delta: float) -> void:
	if not is_alive:
		return

	update_timer += delta
	if update_timer >= UPDATE_INTERVAL:
		update_timer = 0.0
		_update_simulation(delta)

func _update_simulation(delta: float) -> void:
	needs_mgr.update_needs(delta)

	if needs.sleep > 0.8 and not is_sleeping and life_cycle.is_night_time():
		_start_sleeping()

	if needs.hunger > 0.9:
		current_goal = "find_food"
		current_action = "seeking_food"
	elif needs.sleep > 0.9:
		current_goal = "find_sleep"
		current_action = "seeking_sleep"
	else:
		mind.make_decision()

	life_cycle.update_age(delta)

	if randf() < 0.05:
		var thought = mind.get_random_thought()
		npc_thought.emit(npc_id, thought)

func _start_sleeping() -> void:
	is_sleeping = true
	current_action = "sleeping"
	current_goal = "rest"
	print("NPC %s está dormindo." % [npc_name])

func wake_up() -> void:
	is_sleeping = false
	current_action = "idle"
	needs.sleep = 0.0
	print("NPC %s acordou." % [npc_name])

func eat(food_amount: float) -> void:
	needs.hunger = max(0.0, needs.hunger - food_amount)
	current_goal = "survive"
	current_action = "idle"
	print("NPC %s comeu. Fome: %.1f" % [npc_name, needs.hunger])

func interact_with(other_entity_id: int, interaction_type: String) -> void:
	relationship_mgr.record_interaction(other_entity_id, interaction_type)
	mind.record_interaction(other_entity_id, interaction_type)

	var thought = mind.generate_interaction_thought(other_entity_id, interaction_type)
	npc_thought.emit(npc_id, thought)

func take_damage(amount: int, source_id: int = -1) -> void:
	print("NPC %s recebeu %d de dano de %d" % [npc_name, amount, source_id])

	if source_id >= 0:
		relationship_mgr.modify_relationship(source_id, -0.3)
		personality.aggressiveness = min(1.0, personality.aggressiveness + 0.1)

func die() -> void:
	if not is_alive:
		return
	is_alive = false
	npc_died.emit(npc_id)
	print("NPC %s morreu aos %d dias." % [npc_name, age])
	queue_free()

func get_save_data() -> Dictionary:
	return {
		"id": npc_id,
		"name": npc_name,
		"type": npc_type,
		"position": [global_position.x, global_position.y, global_position.z],
		"rotation": [rotation.x, rotation.y, rotation.z],
		"personality": personality,
		"needs": needs,
		"age": age,
		"life_stage": life_stage,
		"is_alive": is_alive,
		"is_sleeping": is_sleeping,
		"current_goal": current_goal,
		"current_action": current_action,
		"profession": profession,
		"social_class": social_class,
		"wealth": wealth,
		"home_position": [home_position.x, home_position.y, home_position.z],
		"work_position": [work_position.x, work_position.y, work_position.z],
		"memory": memory
	}

func load_save_data(data: Dictionary) -> void:
	npc_id = data.get("id", -1)
	npc_name = data.get("name", "NPC")
	npc_type = data.get("type", "common")
	personality = data.get("personality", personality)
	needs = data.get("needs", needs)
	age = data.get("age", 0)
	life_stage = data.get("life_stage", "adult")
	is_alive = data.get("is_alive", true)
	is_sleeping = data.get("is_sleeping", false)
	current_goal = data.get("current_goal", "survive")
	current_action = data.get("current_action", "idle")
	profession = data.get("profession", "commoner")
	social_class = data.get("social_class", "peasant")
	wealth = data.get("wealth", 0)
	memory = data.get("memory", {})

	var pos = data.get("position", [0, 24, 0])
	global_position = Vector3(pos[0], pos[1], pos[2])
	var rot = data.get("rotation", [0, 0, 0])
	rotation = Vector3(rot[0], rot[1], rot[2])

	var home = data.get("home_position", [0, 24, 0])
	home_position = Vector3(home[0], home[1], home[2])
	var work = data.get("work_position", [0, 24, 0])
	work_position = Vector3(work[0], work[1], work[2])