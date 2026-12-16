extends Node
class_name WorldGenerator

const CHUNK_SIZE: float = 64.0
const RESOLUTION: int = 32
const WATER_LEVEL: float = 1.5

var world_seed: int = 18427
var height_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var edits: Dictionary = {}

func configure(seed_value: int) -> void:
    world_seed = seed_value
    height_noise.seed = world_seed
    height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    height_noise.frequency = 0.0025
    height_noise.fractal_octaves = 5
    height_noise.fractal_lacunarity = 2.0
    height_noise.fractal_gain = 0.48
    detail_noise.seed = world_seed + 7919
    detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    detail_noise.frequency = 0.018
    detail_noise.fractal_octaves = 3

func height_at(x: float, z: float) -> float:
    var key := _edit_key(x, z)
    if edits.has(key):
        return float(edits[key])
    var broad := height_noise.get_noise_2d(x, z)
    var detail := detail_noise.get_noise_2d(x, z)
    var ridges := 1.0 - absf(height_noise.get_noise_2d(x * 0.55 + 1200.0, z * 0.55 - 900.0))
    return broad * 15.0 + detail * 2.2 + pow(maxf(0.0, ridges), 3.0) * 8.0 - 1.0

func edit_height(world_position: Vector3, delta_height: float, radius: float = 7.0) -> void:
    var center_x := world_position.x
    var center_z := world_position.z
    var step := CHUNK_SIZE / float(RESOLUTION)
    var extent := int(ceil(radius / step))
    for ix in range(-extent, extent + 1):
        for iz in range(-extent, extent + 1):
            var x := snappedf(center_x + ix * step, step)
            var z := snappedf(center_z + iz * step, step)
            var distance := Vector2(x - center_x, z - center_z).length()
            if distance <= radius:
                var falloff := 1.0 - (distance / radius)
                var current := height_at(x, z)
                edits[_edit_key(x, z)] = current + delta_height * falloff

func build_chunk(chunk_x: int, chunk_z: int) -> Array:
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var colors := PackedColorArray()
    var indices := PackedInt32Array()
    var step := CHUNK_SIZE / float(RESOLUTION)
    var origin_x := chunk_x * CHUNK_SIZE
    var origin_z := chunk_z * CHUNK_SIZE

    for z in range(RESOLUTION + 1):
        for x in range(RESOLUTION + 1):
            var wx := origin_x + x * step
            var wz := origin_z + z * step
            var h := height_at(wx, wz)
            vertices.append(Vector3(x * step, h, z * step))
            var slope_x := height_at(wx + 0.5, wz) - height_at(wx - 0.5, wz)
            var slope_z := height_at(wx, wz + 0.5) - height_at(wx, wz - 0.5)
            normals.append(Vector3(-slope_x, 1.0, -slope_z).normalized())
            var color := Color(0.20, 0.40, 0.22)
            if h > 15.0:
                color = Color(0.48, 0.48, 0.45)
            elif h > 8.0:
                color = Color(0.34, 0.42, 0.25)
            elif h < WATER_LEVEL + 0.7:
                color = Color(0.68, 0.62, 0.40)
            colors.append(color)

    for z in range(RESOLUTION):
        for x in range(RESOLUTION):
            var a := z * (RESOLUTION + 1) + x
            var b := a + 1
            var c := a + RESOLUTION + 1
            var d := c + 1
            indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return [mesh, vertices]

func _edit_key(x: float, z: float) -> String:
    return "%d:%d" % [roundi(x * 100.0), roundi(z * 100.0)]
