extends Node3D

## WORLD FORGE — Orquestrador principal (Milestone 04: Shared Living World)
## Mantém todas as funcionalidades do Milestone 02 e integra multiplayer host-authoritative.

# --- Referências aos sistemas existentes (Milestone 02) ---
var generator: WorldGenerator
var streamer: WorldStreamer
var player: PlayerController
var creator: CreatorController
var saver: SaveManager
var hud: Label
var water: MeshInstance3D

# --- Novos sistemas (Milestone 04) ---
var network: NetworkManager
var session: SessionManager
var permissions: PermissionsManager
var world_state: WorldState
var world_sync: WorldSync
var game_manager: GameManager

# --- Sistemas de Gameplay (Design Rules: Final Fantasy estilo) ---
var health: HealthSystem
var inventory: InventorySystem
var combat: CombatSystem
var chat: ChatSystem
var civilization: CivilizationSystem
var day_night: DayNightCycle
var profession: ProfessionSystem

# --- Sistemas de Simulação Autônoma (NPCs com vida própria) ---
var simulation: AutonomousSimulation

# --- UI de sessão ---
var ui_layer: CanvasLayer
var ui_panel: PanelContainer
var ui_vbox: VBoxContainer
var ui_status_label: Label
var ui_player_list_label: Label
var ui_input_ip: LineEdit
var ui_input_name: LineEdit
var ui_input_port: LineEdit
var ui_btn_create_private: Button
var ui_btn_create_public: Button
var ui_btn_join: Button
var ui_btn_leave: Button
var ui_btn_close: Button
var ui_visible: bool = false

# --- Sincronização de jogadores remotos ---
var remote_players: Dictionary = {}  # peer_id -> PlayerSync

func _ready() -> void:
	# --- 1. Sistemas base (Milestone 02) ---
	generator = WorldGenerator.new()
	generator.configure(18427)
	add_child(generator)

	saver = SaveManager.new()
	add_child(saver)

	# --- 2. Sistemas multiplayer/gameplay PRIMEIRO (criam network, session, health, inventory, profession, etc.) ---
	_setup_multiplayer_systems()

	# --- 3. Ambiente (precisa de day_night que é criado no setup) ---
	_create_environment()

	# --- 4. Jogador (precisa de network, session, health, inventory, profession, combat) ---
	_create_player()

	# --- 5. Streamer (precisa de player) ---
	_create_streamer()

	# --- 6. HUD ---
	_create_hud()

	# --- 7. Creator (precisa de player, streamer, generator, hud, permissions, world_sync, network, session) ---
	creator = CreatorController.new()
	creator.camera = player.camera
	creator.streamer = streamer
	creator.generator = generator
	creator.hud_label = hud
	creator.permissions = permissions
	creator.world_sync = world_sync
	creator.local_peer_id = network.local_peer_id
	creator.is_host = network.is_host
	add_child(creator)

	streamer.refresh_chunks()

	# --- 8. UI de sessão ---
	_create_session_ui()

	print("WORLD FORGE MASSIVE ready. Explore with WASD and mouse.")
	print("Pressione M para abrir o menu de sessão multijogador.")

func _process(_delta: float) -> void:
	# --- Inputs existentes (Milestone 02) ---
	if Input.is_action_just_pressed("creator_mode"):
		creator.toggle()
	if Input.is_action_just_pressed("save_game"):
		_saving_world()
	if Input.is_action_just_pressed("load_game"):
		_loading_world()

	# --- Novo: alternar UI de sessão (M) ---
	if Input.is_key_just_pressed(Key.M):
		toggle_session_ui()

	# --- Atualiza HUD com status de rede ---
	_update_hud_network_status()

	# --- Se host, sincroniza transform do jogador local para remotos ---
	if network != null and network.is_host and player != null:
		_sync_local_player_transform(_delta)

	# O streamer tem seu próprio _process chamado automaticamente pelo Godot.

# =====================================================================
# MULTIPLAYER — Setup dos sistemas
# =====================================================================

func _setup_multiplayer_systems() -> void:
	# WorldState (estado compartilhado)
	world_state = WorldState.new()
	world_state.session_id = "world_forge_offline"
	add_child(world_state)

	# NetworkManager (ENet)
	network = NetworkManager.new()
	add_child(network)

	# SessionManager
	session = SessionManager.new()
	session.network = network
	session.world_state = world_state
	add_child(session)

	# PermissionsManager
	permissions = PermissionsManager.new()
	permissions.network = network
	permissions.session = session
	add_child(permissions)

	# Ajusta referência circular: session.permissions = permissions
	session.permissions = permissions

	# WorldSync (sincronização de mundo)
	world_sync = WorldSync.new()
	world_sync.network = network
	world_sync.session = session
	world_sync.world_state = world_state
	world_sync.generator = generator
	world_sync.streamer = streamer
	add_child(world_sync)

	# --- Sistemas de Gameplay ---
	# HealthSystem (vida, morte, respawn)
	health = HealthSystem.new()
	health.network = network
	health.session = session
	health.inventory = inventory  # será configurado abaixo
	add_child(health)

	# InventorySystem (inventário, recursos, drop itens)
	inventory = InventorySystem.new()
	inventory.network = network
	inventory.session = session
	add_child(inventory)

	# Ajusta referência: health.inventory = inventory
	health.inventory = inventory

	# CombatSystem (PvP)
	combat = CombatSystem.new()
	combat.network = network
	combat.session = session
	combat.health = health
	combat.permissions = permissions
	add_child(combat)

	# ChatSystem (chat de texto)
	chat = ChatSystem.new()
	chat.network = network
	chat.session = session
	add_child(chat)

	# CivilizationSystem (civilizações/nações)
	civilization = CivilizationSystem.new()
	civilization.network = network
	civilization.session = session
	civilization.permissions = permissions
	add_child(civilization)

	# DayNightCycle (ciclo dia/noite)
	day_night = DayNightCycle.new()
	day_night.network = network
	day_night.session = session
	day_night.directional_light = sun
	day_night.environment = environment
	add_child(day_night)

	# ProfessionSystem (Profissões + Maestrias Livres - Estilo Flyff)
	profession = ProfessionSystem.new()
	profession.network = network
	profession.session = session
	add_child(profession)

	# AutonomousSimulation (NPCs com vida própria)
	simulation = AutonomousSimulation.new()
	simulation.network = network
	simulation.session = session
	simulation.world_streamer = streamer
	simulation.profession_system = profession
	add_child(simulation)

	# GameManager (orquestrador de ciclo de vida)
	game_manager = GameManager.new()
	game_manager.network = network
	game_manager.session = session
	game_manager.permissions = permissions
	game_manager.world_state = world_state
	game_manager.save_mgr = saver
	game_manager.streamer = streamer
	game_manager.generator = generator
	game_manager.local_player = player
	game_manager.local_peer_id = network.local_peer_id
	add_child(game_manager)

	# Conecta sinais de rede/sessão
	network.peer_connected.connect(_on_network_peer_connected)
	network.peer_connected.connect(_on_host_peer_connected_spawn_remote)
	network.peer_disconnected.connect(_on_network_peer_disconnected)
	network.connected_to_host.connect(_on_network_connected_to_host)
	network.connection_failed.connect(_on_network_connection_failed)
	session.session_created.connect(_on_session_created)
	session.session_joined.connect(_on_session_joined)
	session.session_left.connect(_on_session_left)
	session.session_ended_by_host.connect(_on_session_ended_by_host)
	session.player_list_updated.connect(_on_player_list_updated)
	session.max_players_reached.connect(_on_max_players_reached)
	permissions.action_denied.connect(_on_action_denied)
	world_sync.world_snapshot_received.connect(_on_world_snapshot_received)
	world_sync.terrain_edit_received.connect(_on_terrain_edit_received)
	world_sync.built_object_received.connect(_on_built_object_received)
	world_sync.world_event_received.connect(_on_world_event_received)

	# Conecta sinais de gameplay
	health.player_died.connect(_on_player_died)
	health.player_respawned.connect(_on_player_respawned)
	combat.damage_dealt.connect(_on_damage_dealt)
	combat.player_killed.connect(_on_player_killed)
	combat.combat_denied.connect(_on_combat_denied)
	chat.message_to_client.connect(_on_chat_message)
	civilization.civilization_created.connect(_on_civilization_created)
	civilization.player_joined_civilization.connect(_on_player_joined_civilization)
	civilization.player_left_civilization.connect(_on_player_left_civilization)
	civilization.alliance_declared.connect(_on_alliance_declared)
	civilization.war_declared.connect(_on_war_declared)
	day_night.time_changed.connect(_on_time_changed)

	# Conecta sinais de simulação autônoma
	simulation.npc_spawned.connect(_on_npc_spawned)
	simulation.npc_despawned.connect(_on_npc_despawned)
	simulation.npc_died.connect(_on_npc_died)
	simulation.simulation_tick.connect(_on_simulation_tick)

# =====================================================================
# MULTIPLAYER — Criação/entrada/sair de sessão
# =====================================================================

func _create_private_session() -> void:
	var name := ui_input_name.text
	if name == "":
		name = "Anfitrião"
	var port_str := ui_input_port.text
	var port := port_str.to_int()
	if port <= 0:
		port = 7000

	if session.create_private_session(name, port):
		ui_status_label.text = "Sessão privada criada na porta %d." % [port]
		ui_btn_create_private.disabled = true
		ui_btn_create_public.disabled = true
		ui_btn_join.disabled = true
		ui_btn_leave.disabled = false
		ui_input_ip.editable = false
		ui_input_name.editable = false
		ui_input_port.editable = false
		# Jogador local já existe (criado em _create_player)
		# Define host como administrador
		permissions.set_role(network.local_peer_id, permissions.ROLE_ADMIN)
		creator.is_host = true
		creator.local_peer_id = network.local_peer_id

func _create_public_session() -> void:
	var name := ui_input_name.text
	if name == "":
		name = "Anfitrião"
	var port_str := ui_input_port.text
	var port := port_str.to_int()
	if port <= 0:
		port = 7000

	if session.create_public_session(name, port):
		ui_status_label.text = "Sessão pública criada na porta %d." % [port]
		ui_btn_create_private.disabled = true
		ui_btn_create_public.disabled = true
		ui_btn_join.disabled = true
		ui_btn_leave.disabled = false
		ui_input_ip.editable = false
		ui_input_name.editable = false
		ui_input_port.editable = false
		permissions.set_role(network.local_peer_id, permissions.ROLE_ADMIN)
		creator.is_host = true
		creator.local_peer_id = network.local_peer_id

func _join_session() -> void:
	var ip := ui_input_ip.text
	if ip == "":
		ip = "127.0.0.1"
	var name := ui_input_name.text
	if name == "":
		name = "Convidado"
	var port_str := ui_input_port.text
	var port := port_str.to_int()
	if port <= 0:
		port = 7000

	if session.join_session(ip, name, port):
		ui_status_label.text = "Conectando a %s:%d..." % [ip, port]

func _leave_session() -> void:
	session.leave_session()
	ui_status_label.text = "Saindo da sessão..."
	_ui_reset_to_disconnected()

func _close_ui() -> void:
	toggle_session_ui()

func toggle_session_ui() -> void:
	ui_visible = not ui_visible
	ui_panel.visible = ui_visible

func _ui_reset_to_disconnected() -> void:
	ui_btn_create_private.disabled = false
	ui_btn_create_public.disabled = false
	ui_btn_join.disabled = false
	ui_btn_leave.disabled = true
	ui_input_ip.editable = true
	ui_input_name.editable = true
	ui_input_port.editable = true
	ui_status_label.text = "Desconectado."
	ui_player_list_label.text = "Jogadores: 0"
	remote_players.clear()

# =====================================================================
# MULTIPLAYER — Sinais de rede e sessão
# =====================================================================

func _on_network_peer_connected(peer_id: int) -> void:
	ui_status_label.text = "Peer conectado: %d" % [peer_id]

func _on_network_peer_disconnected(peer_id: int) -> void:
	# Remove jogador remoto da cena
	var remote := remote_players.get(str(peer_id))
	if remote != null:
		remote.cleanup()
		remote_players.erase(str(peer_id))
	ui_status_label.text = "Peer desconectado: %d" % [peer_id]
	_on_player_list_updated(session.participants.duplicate())

func _on_network_connected_to_host(peer_id: int) -> void:
	ui_status_label.text = "Conectado ao host. Peer ID: %d" % [peer_id]
	# O cliente cria um PlayerSync para o host (peer_id 1) para visualizá-lo.
	if not network.is_host and peer_id > 0:
		if not remote_players.has(str(1)):
			var host_remote := PlayerSync.new()
			host_remote.peer_id = 1
			host_remote.setup(1, "Host", true, Vector3(0, 24, 0))
			add_child(host_remote)
			remote_players[str(1)] = host_remote
		# O cliente não cria PlayerSync para si mesmo.

## Quando o host aceita um novo peer, cria o PlayerSync correspondente na cena.
func _on_host_peer_connected_spawn_remote(peer_id: int) -> void:
	if not network.is_host:
		return
	if remote_players.has(str(peer_id)):
		return
	var remote := PlayerSync.new()
	remote.peer_id = peer_id
	remote.setup(peer_id, "Jogador_%d" % [peer_id], false, Vector3(0, 24, 0))
	add_child(remote)
	remote_players[str(peer_id)] = remote
	print("Main: PlayerSync criado para peer %d" % [peer_id])

func _on_network_connection_failed(error: String) -> void:
	ui_status_label.text = "Falha de conexão: %s" % [error]
	_ui_reset_to_disconnected()

func _on_session_created(is_host: bool) -> void:
	ui_status_label.text = "Sessão criada. Você é o %s." % (if is_host, "anfitrião", "participante")

func _on_session_joined(peer_id: int, is_host: bool) -> void:
	ui_status_label.text = "Entrou na sessão."
	ui_btn_create_private.disabled = true
	ui_btn_create_public.disabled = true
	ui_btn_join.disabled = true
	ui_btn_leave.disabled = false
	ui_input_ip.editable = false
	ui_input_name.editable = false
	ui_input_port.editable = false
	game_manager.local_peer_id = peer_id
	creator.is_host = false
	creator.local_peer_id = peer_id

func _on_session_left() -> void:
	_ui_reset_to_disconnected()
	# Remove todos os jogadores remotos da cena
	for key in remote_players.keys():
		var remote := remote_players[key]
		remote.queue_free()
	remote_players.clear()
	if player != null:
		# Reposiciona o jogador local
		player.global_position = Vector3(0, 24, 0)

func _on_session_ended_by_host() -> void:
	ui_status_label.text = "O anfitrião encerrou a sessão."
	_ui_reset_to_disconnected()
	for key in remote_players.keys():
		var remote := remote_players[key]
		remote.queue_free()
	remote_players.clear()

func _on_player_list_updated(players: Array) -> void:
	var count := players.size()
	ui_player_list_label.text = "Jogadores: %d / 10" % [count]
	var names := []
	for p in players:
		var role_tag := ""
		if p.is_host:
			role_tag = " [Host]"
		names.append("%s%s" % [p.name, role_tag])
	ui_player_list_label.text = "Jogadores: %d / 10\n%s" % [count, names.join(", ")]
	if count >= 10:
		ui_status_label.text = "Limite de jogadores alcançado (10)."

func _on_max_players_reached() -> void:
	ui_status_label.text = "Sessão cheia: limite de 10 jogadores."

func _on_action_denied(action: String, peer_id: int, reason: String) -> void:
	if peer_id == network.local_peer_id:
		ui_status_label.text = "Ação negada: %s" % [reason]

# =====================================================================
# GAMEPLAY — Sinais de vida, combate, chat, civilizações, ciclo dia/noite
# =====================================================================

func _on_player_died(peer_id: int, killer_peer_id: int) -> void:
	var killer_name := session.get_participant_name(killer_peer_id) if killer_peer_id >= 0 else "desconhecido"
	var victim_name := session.get_participant_name(peer_id)
	ui_status_label.text = "%s foi morto por %s!" % [victim_name, killer_name]
	chat.send_message(1, "Sistema", "%s foi morto por %s." % [victim_name, killer_name])

func _on_player_respawned(peer_id: int, position: Vector3) -> void:
	var name := session.get_participant_name(peer_id)
	ui_status_label.text = "%s respawnou." % [name]

func _on_damage_dealt(attacker_peer: int, target_peer: int, amount: int) -> void:
	var attacker_name := session.get_participant_name(attacker_peer)
	var target_name := session.get_participant_name(target_peer)
	ui_status_label.text = "%s causou %d de dano em %s." % [attacker_name, amount, target_name]

func _on_player_killed(killer_peer: int, victim_peer: int) -> void:
	var killer_name := session.get_participant_name(killer_peer)
	var victim_name := session.get_participant_name(victim_peer)
	ui_status_label.text = "%s matou %s!" % [killer_name, victim_name]

func _on_combat_denied(attacker_peer: int, reason: String) -> void:
	if attacker_peer == network.local_peer_id:
		ui_status_label.text = "Combate negado: %s" % [reason]

func _on_chat_message(sender_peer: int, sender_name: String, message: String) -> void:
	ui_status_label.text = "[Chat] %s: %s" % [sender_name, message]

func _on_civilization_created(civ_id: int, name: String, leader_peer: int) -> void:
	var leader_name := session.get_participant_name(leader_peer)
	ui_status_label.text = "Civilização '%s' criada por %s!" % [name, leader_name]

func _on_player_joined_civilization(peer_id: int, civ_id: int) -> void:
	var civ := civilization.get_civilization(civ_id)
	var name := session.get_participant_name(peer_id)
	ui_status_label.text = "%s se juntou à civilização '%s'." % [name, civ.name]

func _on_player_left_civilization(peer_id: int) -> void:
	var name := session.get_participant_name(peer_id)
	ui_status_label.text = "%s saiu de sua civilização." % [name]

func _on_alliance_declared(civ_id_1: int, civ_id_2: int) -> void:
	var civ_1 := civilization.get_civilization(civ_id_1)
	var civ_2 := civilization.get_civilization(civ_id_2)
	ui_status_label.text = "Aliança entre '%s' e '%s'!" % [civ_1.name, civ_2.name]

func _on_war_declared(civ_id_1: int, civ_id_2: int) -> void:
	var civ_1 := civilization.get_civilization(civ_id_1)
	var civ_2 := civilization.get_civilization(civ_id_2)
	ui_status_label.text = "Guerra declarada entre '%s' e '%s'!" % [civ_1.name, civ_2.name]

func _on_time_changed(hour: float, is_day: bool) -> void:
	var phase := "Dia" if is_day else "Noite"
	ui_status_label.text = "%s (%.1f horas)" % [phase, hour]

# =====================================================================
# SIMULAÇÃO AUTÔNOMA — Sinais de NPCs
# =====================================================================

func _on_npc_spawned(npc: NPCEntity) -> void:
	ui_status_label.text = "NPC spawnado: %s (ID: %d)" % [npc.npc_name, npc.npc_id]
	print("Simulação: NPC %s nasceu." % [npc.npc_name])

func _on_npc_despawned(npc_id: int) -> void:
	ui_status_label.text = "NPC removido: %d" % [npc_id]

func _on_npc_died(npc_id: int) -> void:
	var npc_ref := simulation.get_npc(npc_id)
	var name := npc_ref.npc_name if npc_ref != null else "Desconhecido"
	ui_status_label.text = "NPC %s morreu." % [name]
	print("Simulação: NPC %s (ID: %d) morreu." % [name, npc_id])

func _on_simulation_tick(elapsed: float) -> void:
	# Atualiza HUD com contagem de NPCs
	var count := simulation.get_npc_count()
	if count > 0:
		ui_player_list_label.text = "Jogadores: %d / 10 | NPCs vivos: %d" % [session.get_player_count(), count]

# =====================================================================
# MULTIPLAYER — Sincronização de mundo recebida
# =====================================================================

func _on_world_snapshot_received(snapshot: Dictionary) -> void:
	ui_status_label.text = "Mundo sincronizado com o host."
	# Aplica seed ao gerador local para gerar os mesmos chunks
	if generator != null:
		generator.configure(int(snapshot.get("world_seed", 18427)))
	# Reconstrói chunks visíveis com a seed do host
	if streamer != null:
		for key in streamer.chunks.keys():
			var node := streamer.chunks[key]
			node.queue_free()
		streamer.chunks.clear()
		streamer.refresh_chunks()

func _on_terrain_edit_received(position: Vector3, height: float) -> void:
	# Aplica edição de terreno recebida do host (altura absoluta).
	if generator != null:
		var key := "%d:%d" % [roundi(position.x * 100.0), roundi(position.z * 100.0)]
		generator.edits[key] = height
	# Força reconstrução dos chunks próximos
	if streamer != null:
		streamer.rebuild_near(position)

func _on_built_object_received(obj_id: int, data: Dictionary) -> void:
	# Placeholder: objetos construídos seriam instanciados aqui no cliente.
	print("Objeto construído recebido: %d" % [obj_id])

func _on_world_event_received(event: Dictionary) -> void:
	print("Evento mundial: %s" % [event.get("type", "desconhecido")])

# =====================================================================
# MULTIPLAYER — Sincronização de jogadores (host)
# =====================================================================

func _spawn_remote_player(peer_id: int, name: String, position: Vector3, is_host_player: bool) -> void:
	if remote_players.has(str(peer_id)):
		return
	var remote := PlayerSync.new()
	remote.peer_id = peer_id
	remote.setup(peer_id, name, is_host_player, position)
	add_child(remote)
	remote_players[str(peer_id)] = remote

# Sincroniza o transform do jogador local (host envia para clientes)
var _transform_send_timer: float = 0.0

func _sync_local_player_transform(delta: float) -> void:
	if player == null or network == null:
		return
	_transform_send_timer += delta
	if _transform_send_timer < 0.05:  # 20 vezes por segundo
		return
	_transform_send_timer = 0.0
	# Envia o transform do jogador local para todos os clientes via RPC.
	# Cada PlayerSync nos clientes aplica apenas se o peer_id bater com o seu.
	Multiplayer.rpc("receive_remote_transform", network.local_peer_id, player.global_position, player.rotation)

[remote]
func receive_remote_transform(sender_peer: int, position: Vector3, rotation: Vector3) -> void:
	# Se somos o host, não precisamos aplicar nossa própria posição.
	if network != null and network.is_host:
		if sender_peer == network.local_peer_id:
			return
	var remote := remote_players.get(str(sender_peer))
	if remote != null:
		remote.set_transform(position, rotation)
	elif not network.is_host:
		# Se não temos PlayerSync para este peer, cria um placeholder.
		_spawn_remote_player(sender_peer, "Jogador_%d" % [sender_peer], position, false)

# =====================================================================
# SISTEMAS EXISTENTES (Milestone 02) — mantidos inalterados
# =====================================================================

func _create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)
	day_night.environment = environment
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)
	day_night.directional_light = sun
	var water_body := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100000, 100000)
	water_body.mesh = plane
	water_body.position.y = WorldGenerator.WATER_LEVEL
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.08, 0.30, 0.48, 0.78)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.25
	water_body.material_override = water_mat
	add_child(water_body)
	water = water_body

func _create_player() -> void:
	player = PlayerController.new()
	player.name = "Player"
	player.position = Vector3(0, 24, 0)
	player.peer_id = network.local_peer_id if network != null else -1
	player.player_name = session.local_player_name if session != null else "Jogador"
	player.health_system = health
	player.attack_requested.connect(combat.attempt_attack)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	player.add_child(collision)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.8
	body.mesh = body_mesh
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.25, 0.42, 0.78)
	body.material_override = body_mat
	player.add_child(body)
	add_child(player)

	# Inicializa vida do jogador local
	if health != null:
		health.init_player(player.peer_id)
	if inventory != null:
		inventory.init_player(player.peer_id)
	if profession != null:
		profession.init_entity(player.peer_id)  # Profissão aleatória ou pode escolher
		player.profession_system = profession

func _create_streamer() -> void:
	streamer = WorldStreamer.new()
	streamer.name = "WorldStreamer"
	streamer.generator = generator
	streamer.player = player
	add_child(streamer)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(18, 16)
	hud.size = Vector2(1000, 42)
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hud)

func _create_session_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	ui_panel = PanelContainer.new()
	ui_panel.position = Vector2(18, 60)
	ui_panel.size = Vector2(420, 340)
	ui_panel.visible = false
	ui_layer.add_child(ui_panel)

	ui_vbox = VBoxContainer.new()
	ui_vbox.position = Vector2(10, 10)
	ui_vbox.size = Vector2(400, 320)
	ui_panel.add_child(ui_vbox)

	var title := Label.new()
	title.text = "WORLD FORGE — Sessão Multijogador"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	ui_vbox.add_child(title)

	ui_status_label = Label.new()
	ui_status_label.text = "Desconectado."
	ui_status_label.add_theme_font_size_override("font_size", 14)
	ui_status_label.add_theme_color_override("font_color", Color.YELLOW)
	ui_vbox.add_child(ui_status_label)

	var separator := Label.new()
	separator.text = "---"
	ui_vbox.add_child(separator)

	var lb_name := Label.new()
	lb_name.text = "Seu nome:"
	lb_name.add_theme_font_size_override("font_size", 13)
	ui_vbox.add_child(lb_name)
	ui_input_name = LineEdit.new()
	ui_input_name.text = "Jogador"
	ui_vbox.add_child(ui_input_name)

	var lb_ip := Label.new()
	lb_ip.text = "IP do host:"
	lb_ip.add_theme_font_size_override("font_size", 13)
	ui_vbox.add_child(lb_ip)
	ui_input_ip = LineEdit.new()
	ui_input_ip.text = "127.0.0.1"
	ui_vbox.add_child(ui_input_ip)

	var lb_port := Label.new()
	lb_port.text = "Porta:"
	lb_port.add_theme_font_size_override("font_size", 13)
	ui_vbox.add_child(lb_port)
	ui_input_port = LineEdit.new()
	ui_input_port.text = "7000"
	ui_vbox.add_child(ui_input_port)

	ui_btn_create_private = Button.new()
	ui_btn_create_private.text = "Criar sessão privada"
	ui_btn_create_private.pressed.connect(_create_private_session)
	ui_vbox.add_child(ui_btn_create_private)

	ui_btn_create_public = Button.new()
	ui_btn_create_public.text = "Criar sessão pública"
	ui_btn_create_public.pressed.connect(_create_public_session)
	ui_vbox.add_child(ui_btn_create_public)

	ui_btn_join = Button.new()
	ui_btn_join.text = "Entrar na sessão"
	ui_btn_join.pressed.connect(_join_session)
	ui_vbox.add_child(ui_btn_join)

	ui_btn_leave = Button.new()
	ui_btn_leave.text = "Sair da sessão"
	ui_btn_leave.disabled = true
	ui_btn_leave.pressed.connect(_leave_session)
	ui_vbox.add_child(ui_btn_leave)

	ui_player_list_label = Label.new()
	ui_player_list_label.text = "Jogadores: 0 / 10"
	ui_player_list_label.add_theme_font_size_override("font_size", 14)
	ui_player_list_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	ui_vbox.add_child(ui_player_list_label)

	ui_btn_close = Button.new()
	ui_btn_close.text = "Fechar menu (M)"
	ui_btn_close.pressed.connect(_close_ui)
	ui_vbox.add_child(ui_btn_close)

func _update_hud_network_status() -> void:
	var base := "WORLD FORGE | WASD mover | Mouse olhar | TAB criador | F5 salvar | F9 carregar | M sessão"
	if network != null and network.is_connected:
		var mode := if network.is_host, "HOST", "CLIENTE"
		var peer := network.local_peer_id
		base += " | Rede: %s (peer %d)" % [mode, peer]
	if creator.active:
		hud.text = "WORLD FORGE | MODO CRIADOR: ATIVO | Clique esquerdo: elevar | direito: abaixar"
	else:
		hud.text = base

func _saving_world() -> void:
	saver.save_world(generator, world_state, health, inventory, civilization, day_night, simulation, profession)
	hud.text = "WORLD FORGE | Mundo salvo localmente."

func _loading_world() -> void:
	if saver.load_world(generator, world_state, health, inventory, civilization, day_night, simulation, profession):
		for key in streamer.chunks.keys():
			streamer.chunks[key].queue_free()
		streamer.chunks.clear()
		streamer.refresh_chunks()
		hud.text = "WORLD FORGE | Mundo carregado."
