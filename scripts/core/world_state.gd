extends Node
class_name WorldState

## Estado compartilhado e serializável do mundo.
## Mantém a fonte da verdade que o anfitrião simula e replica para os clientes.

# Identificador único da sessão/mundo.
var session_id: String = ""

# Seed usada para geração procedural determinística.
var world_seed: int = 18427

# Configurações de geração repassadas ao WorldGenerator.
var generation_config: Dictionary = {
	"frequency": 0.0025,
	"octaves": 5,
	"lacunarity": 2.0,
	"gain": 0.48,
	"water_level": 1.5,
	"chunk_size": 64.0,
	"resolution": 32
}

# Alterações de terreno aplicadas (chave "x:z" -> altura editada).
# Sincronizadas incrementalmente com os clientes.
var terrain_edits: Dictionary = {}

# Objetos construídos/criados no mundo (chave UUID -> dados).
var built_objects: Dictionary = {}

# Eventos importantes do mundo (ex.: construção, destruição, mudança diplomática).
var world_events: Array = []

# Último ID usado para gerar UUIDs sequenciais simples.
var _next_object_id: int = 0

## Gera um identificador único para um objeto/evento do mundo.
func new_object_id() -> int:
	_next_object_id += 1
	return _next_object_id

## Retorna uma cópia serializável do estado relevante para sincronização.
func get_sync_snapshot() -> Dictionary:
	return {
		"session_id": session_id,
		"world_seed": world_seed,
		"generation_config": generation_config,
		"terrain_edits": terrain_edits.duplicate(),
		"built_objects": built_objects.duplicate(),
		"world_events": world_events.duplicate()
	}

## Aplica um snapshot recebido do anfitrião (usado pelo cliente ao entrar).
func apply_snapshot(snapshot: Dictionary) -> void:
	session_id = snapshot.get("session_id", "")
	world_seed = int(snapshot.get("world_seed", 18427))
	generation_config = snapshot.get("generation_config", generation_config)
	terrain_edits = snapshot.get("terrain_edits", {}).duplicate()
	built_objects = snapshot.get("built_objects", {}).duplicate()
	world_events = snapshot.get("world_events", []).duplicate()

## Registra uma alteração de terreno (chamado apenas pelo anfitrião).
func register_terrain_edit(x: float, z: float, height: float) -> void:
	var key: String = "%d:%d" % [roundi(x * 100.0), roundi(z * 100.0)]
	terrain_edits[key] = height

## Registra um objeto construído (chamado apenas pelo anfitrião após validação).
func register_built_object(obj_id: int, data: Dictionary) -> void:
	built_objects[str(obj_id)] = data

## Registra um evento mundial (chamado apenas pelo anfitrião).
func register_world_event(event_type: String, data: Dictionary) -> void:
	var event := {
		"id": new_object_id(),
		"type": event_type,
		"data": data,
		"timestamp": Time.get_unix_time_from_system()
	}
	world_events.append(event)
	# Mantém a lista limitada para não crescer indefinidamente.
	if world_events.size() > 500:
		world_events.pop_front()
