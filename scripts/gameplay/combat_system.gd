extends Node
class_name CombatSystem

## Sistema de combate PvP entre jogadores.
## Regras do DESIGN_RULES.md:
## - Jogadores podem causar dano uns aos outros
## - Host valida todo dano aplicado (host-authoritative)

# Sinais
signal damage_dealt(attacker_peer: int, target_peer: int, amount: int)
signal player_killed(killer_peer: int, victim_peer: int)
signal combat_denied(attacker_peer: int, reason: String)

# Configurações
const ATTACK_COOLDOWN: float = 1.0  # segundos entre ataques
const ATTACK_RANGE: float = 3.0  # distância máxima para ataque

# Estado: peer_id -> last_attack_time
var last_attack_time: Dictionary = {}

# Referências
var network: NetworkManager
var session: SessionManager
var health: HealthSystem
var permissions: PermissionsManager

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_peer_connected)
		network.peer_disconnected.connect(_on_peer_disconnected)

## Tenta atacar outro jogador (chamado pelo cliente, validado pelo host).
func attempt_attack(attacker_peer: int, target_peer: int, attack_position: Vector3) -> bool:
	if not _is_host():
		print("CombatSystem: apenas o host pode validar ataques.")
		return false

	# Verifica se ambos estão vivos
	if not health.is_alive(attacker_peer) or not health.is_alive(target_peer):
		combat_denied.emit(attacker_peer, "Alvo ou atacante não está vivo.")
		return false

	# Verifica cooldown
	var now := Time.get_ticks_msec() / 1000.0
	var last := last_attack_time.get(str(attacker_peer), 0.0)
	if now - last < ATTACK_COOLDOWN:
		combat_denied.emit(attacker_peer, "Ataque em cooldown.")
		return false

	# Verifica permissão (não convidados atacando)
	var attacker_role := permissions.get_role(attacker_peer) if permissions != null else "Aventureiro"
	if attacker_role == "Convidado":
		combat_denied.emit(attacker_peer, "Convidados não podem atacar.")
		return false

	# Verifica distância (simplificada - seria verificado com posição real)
	# O host deve ter as posições dos jogadores para verificar distância real

	last_attack_time[str(attacker_peer)] = now

	# Aplica dano (valor fixo por enquanto, pode ser variável com armas)
	var damage := 20
	health.apply_damage(target_peer, damage, attacker_peer)
	damage_dealt.emit(attacker_peer, target_peer, damage)

	if not health.is_alive(target_peer):
		player_killed.emit(attacker_peer, target_peer)

	print("CombatSystem: %d atacou %d com %d de dano" % [attacker_peer, target_peer, damage])
	return true

## Retorna true se o jogador pode atacar (cooldown expirado).
func can_attack(peer_id: int) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var last := last_attack_time.get(str(peer_id), 0.0)
	return now - last >= ATTACK_COOLDOWN

# --- Internos ---

func _is_host() -> bool:
	if session != null:
		return session.is_host
	return false

func _on_peer_connected(peer_id: int) -> void:
	last_attack_time[str(peer_id)] = 0.0

func _on_peer_disconnected(peer_id: int) -> void:
	last_attack_time.erase(str(peer_id))
