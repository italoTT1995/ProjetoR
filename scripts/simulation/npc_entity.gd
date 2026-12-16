extends CharacterBody3D
class_name NPCEntity

## Entidade base de NPC com simulação de vida autônoma.
## Cada NPC tem personalidade, necessidades, idade, profissão e relacionamentos.

# Sinais
signal npc_thought(npc_id: int, thought: String)
signal npc_needs_changed(npc_id: int, needs: Dictionary)
signal npc_died(npc_id: int)
signal npc_born(npc_id: int, name: String)
signal npc_age_changed(npc_id: int, age: int)

# Identificação
var npc_id: int = -1
var npc_name: String = "NPC"
var npc_type: String = "common"  # common, merchant, guard, noble, leader

# Personalidade (traços que afetam comportamento)
var personality: Dictionary = {
	"aggressiveness": 0.5,  # 0.0 a 1.0
	"curiosity": 0.5,
	"sociability": 0.5,
	"laziness": 0.5,
	"bravery": 0.5,
	"honesty": 0.5
}

# Necessidades (0.0 = satisfeito, 1.0 = crítico)
var needs: Dictionary = {
	"hunger": 0.0,
	"sleep": 0.0,
	"social": 0.0,
	"safety": 0.0,
	"leisure": 0.0
}

# Estado de vida
var age: int = 0  # em dias de simulação
var life_stage: String = "child"  # child, adult, elderly
var is_alive: bool = true
var is_sleeping: bool = false
var current_goal: String = "survive"
var current_action: String = "idle"

# Profissão e status
var profession: String = "commoner"  # commoner, farmer, blacksmith, merchant, guard, noble, leader
var social_class: String = "peasant"  # peasant, citizen, noble, leader
var wealth: int = 0

# Memória e relacionamentos
var memory: Dictionary = {}  # chave: entidade_id -> {last_interaction, relationship_value, events: []}
var home_position: Vector3 = Vector3.ZERO
var work_position: Vector3 = Vector3.ZERO

# Referências
var mind: NPCMind
var needs_mgr: NeedsSystem
var life_cycle: LifeCycle
var relationship_mgr: RelationshipSystem
var simulation: AutonomousSimulation
var profession_system: ProfessionSystem

# Controle de atualização
var update_timer: float = 0.0
const UPDATE_INTERVAL: float = 1.0  # atualizar decisão a cada 1 segundo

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

	# Inicializa necessidades
	needs_mgr.initialize_needs()
	life_cycle.initialize_age()

	# Inicializa profissão baseada na personalidade
	if profession_system != null:
		var suggested := profession_system.suggest_profession_for_npc(personality, needs)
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
	# Atualiza necessidades (fome aumenta, sono aumenta, etc.)
	needs_mgr.update_needs(delta)

	# Verifica se precisa dormir
	if needs.sleep > 0.8 and not is_sleeping and life_cycle.is_night_time():
		_start_sleeping()

	# Verifica se está com fome crítica
	if needs.hunger > 0.9:
		current_goal = "find_food"
		current_action = "seeking_food"
	elif needs.sleep > 0.9:
		current_goal = "find_sleep"
		current_action = "seeking_sleep"
	else:
		# Decisão baseada na mente/personalidade
		mind.make_decision()

	# Atualiza idade
	life_cycle.update_age(delta)

	# Emit sinal de pensamento ocasionalmente
	if randf() < 0.05:  # 5% chance por atualização
		var thought := mind.get_random_thought()
		npc_thought.emit(npc_id, thought)

## Inicia o sono do NPC.
func _start_sleeping() -> void:
	is_sleeping = true
	current_action = "sleeping"
	current_goal = "rest"
	print("NPC %s está dormindo." % [npc_name])

## Acorda o NPC.
func wake_up() -> void:
	is_sleeping = false
	current_action = "idle"
	needs.sleep = 0.0
	print("NPC %s acordou." % [npc_name])

## Alimenta o NPC.
func eat(food_amount: float) -> void:
	needs.hunger = max(0.0, needs.hunger - food_amount)
	current_goal = "survive"
	current_action = "idle"
	print("NPC %s comeu. Fome: %.1f" % [npc_name, needs.hunger])

## Interage com outra entidade (jogador ou NPC).
func interact_with(other_entity_id: int, interaction_type: String) -> void:
	relationship_mgr.record_interaction(other_entity_id, interaction_type)
	mind.record_interaction(other_entity_id, interaction_type)

	# Emit pensamento sobre a interação
	var thought := mind.generate_interaction_thought(other_entity_id, interaction_type)
	npc_thought.emit(npc_id, thought)

## Recebe dano.
func take_damage(amount: int, source_id: int = -1) -> void:
	var old_health := 100  # placeholder - vida poderia ser um atributo
	# Aqui poderia haver um sistema de saúde separado
	print("NPC %s recebeu %d de dano de %d" % [npc_name, amount, source_id])

	# Lembra do agressor
	if source_id >= 0:
		relationship_mgr.modify_relationship(source_id, -0.3)
		personality.aggressiveness = min(1.0, personality.aggressiveness + 0.1)

## Morre permanentemente.
func die() -> void:
	if not is_alive:
		return
	is_alive = false
	npc_died.emit(npc_id)
	print("NPC %s morreu aos %d dias." % [npc_name, age])
	queue_free()

## Retorna dados serializáveis para salvamento.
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

## Aplica dados salvos.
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

	var pos := data.get("position", [0, 24, 0])
	global_position = Vector3(pos[0], pos[1], pos[2])
	var rot := data.get("rotation", [0, 0, 0])
	rotation = Vector3(rot[0], rot[1], rot[2])

	var home := data.get("home_position", [0, 24, 0])
	home_position = Vector3(home[0], home[1], home[2])
	var work := data.get("work_position", [0, 24, 0])
	work_position = Vector3(work[0], work[1], work[2])
