extends Node3D
class_name WorldStreamer

var generator: WorldGenerator
var player: Node3D
var load_radius: int = 2
var refresh_interval: float = 0.6
var elapsed: float = 0.0
var chunks: Dictionary = {}
var terrain_material: StandardMaterial3D

func _ready() -> void:
    terrain_material = StandardMaterial3D.new()
    terrain_material.vertex_color_use_as_albedo = true
    terrain_material.roughness = 1.0
    terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func _process(delta: float) -> void:
    if player == null or generator == null:
        return
    elapsed += delta
    if elapsed >= refresh_interval:
        elapsed = 0.0
        refresh_chunks()

func refresh_chunks() -> void:
    var center_x := floori(player.global_position.x / WorldGenerator.CHUNK_SIZE)
    var center_z := floori(player.global_position.z / WorldGenerator.CHUNK_SIZE)
    var wanted: Dictionary = {}
    for z in range(center_z - load_radius, center_z + load_radius + 1):
        for x in range(center_x - load_radius, center_x + load_radius + 1):
            var key := Vector2i(x, z)
            wanted[key] = true
            if not chunks.has(key):
                _create_chunk(x, z)
    for key in chunks.keys():
        if not wanted.has(key):
            var node: Node = chunks[key]
            node.queue_free()
            chunks.erase(key)

func rebuild_near(position: Vector3) -> void:
    var cx := floori(position.x / WorldGenerator.CHUNK_SIZE)
    var cz := floori(position.z / WorldGenerator.CHUNK_SIZE)
    for z in range(cz - 1, cz + 2):
        for x in range(cx - 1, cx + 2):
            var key := Vector2i(x, z)
            if chunks.has(key):
                chunks[key].queue_free()
                chunks.erase(key)
            _create_chunk(x, z)

func _create_chunk(cx: int, cz: int) -> void:
    var result: Array = generator.build_chunk(cx, cz)
    var mesh: ArrayMesh = result[0]
    var root := StaticBody3D.new()
    root.name = "Chunk_%d_%d" % [cx, cz]
    root.position = Vector3(cx * WorldGenerator.CHUNK_SIZE, 0, cz * WorldGenerator.CHUNK_SIZE)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    visual.material_override = terrain_material
    root.add_child(visual)
    var collision := CollisionShape3D.new()
    collision.shape = mesh.create_trimesh_shape()
    root.add_child(collision)
    add_child(root)
    chunks[Vector2i(cx, cz)] = root
    _scatter_trees(root, cx, cz)

func _scatter_trees(parent: Node3D, cx: int, cz: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = generator.world_seed + cx * 928371 + cz * 689287
    for i in range(12):
        var lx := rng.randf_range(3.0, WorldGenerator.CHUNK_SIZE - 3.0)
        var lz := rng.randf_range(3.0, WorldGenerator.CHUNK_SIZE - 3.0)
        var wx := cx * WorldGenerator.CHUNK_SIZE + lx
        var wz := cz * WorldGenerator.CHUNK_SIZE + lz
        var h := generator.height_at(wx, wz)
        if h < WorldGenerator.WATER_LEVEL + 1.0 or h > 18.0:
            continue
        var tree := Node3D.new()
        tree.position = Vector3(lx, h, lz)
        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.16
        trunk_mesh.bottom_radius = 0.25
        trunk_mesh.height = rng.randf_range(2.0, 3.2)
        trunk.mesh = trunk_mesh
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.28, 0.16, 0.09)
        trunk.material_override = bark
        trunk.position.y = trunk_mesh.height * 0.5
        tree.add_child(trunk)
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = rng.randf_range(0.9, 1.5)
        crown_mesh.height = crown_mesh.radius * 2.0
        crown.mesh = crown_mesh
        var leaves := StandardMaterial3D.new()
        leaves.albedo_color = Color(0.12, rng.randf_range(0.28, 0.43), 0.16)
        crown.material_override = leaves
        crown.position.y = trunk_mesh.height + 0.5
        tree.add_child(crown)
        parent.add_child(tree)
