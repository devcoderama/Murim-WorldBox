extends Node3D
class_name WorldGenerator
## Fase 0 — Terrain Jungwon procedural (docs/03-map-murim.md, docs/14-physics-math.md)
## Grid 128 tile x 10 m = 1280 m per sisi. Tinggi dari FastNoiseLite.
## Warna vertex: rumput / batu / salju. Pohon bambu & batu sebagai placeholder low-poly.

@export var map_size: float = 1280.0
@export var grid_segments: int = 64
@export var height_scale: float = 18.0

var noise: FastNoiseLite
var terrain: MeshInstance3D
var bamboo_positions: Array[Vector3] = []
var rock_positions: Array[Vector3] = []

func _ready() -> void:
	noise = FastNoiseLite.new()
	noise.seed = 20261201
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004
	_generate_terrain()
	_scatter_props()

func get_height_at(x: float, z: float) -> float:
	# Harus sama persis dengan rumus di _generate_terrain().
	var n: float = noise.get_noise_2d(x * 0.02, z * 0.02)
	var ridge: float = maxf(0.0, absf(z + map_size * 0.35) / map_size) * 8.0
	return n * height_scale + ridge

func _generate_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = map_size / float(grid_segments)
	var half: float = map_size * 0.5
	# Simpan tinggi dulu supaya normal & warna konsisten.
	var heights: Array = []
	for j in range(grid_segments + 1):
		var row: Array = []
		for i in range(grid_segments + 1):
			var x: float = -half + float(i) * step
			var z: float = -half + float(j) * step
			row.append(get_height_at(x, z))
		heights.append(row)
	for j in range(grid_segments):
		for i in range(grid_segments):
			var a := Vector3(-half + float(i) * step, heights[j][i], -half + float(j) * step)
			var b := Vector3(-half + float(i + 1) * step, heights[j][i + 1], -half + float(j) * step)
			var c := Vector3(-half + float(i + 1) * step, heights[j + 1][i + 1], -half + float(j + 1) * step)
			var d := Vector3(-half + float(i) * step, heights[j + 1][i], -half + float(j + 1) * step)
			_add_quad(st, a, b, c, d)
	var mesh: ArrayMesh = st.commit()
	terrain = MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	terrain.material_override = mat
	add_child(terrain)

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	# Dua segitiga: a-b-c dan a-c-d. Normal dihitung per quad (flat shading, low-poly).
	for p in [a, b, c, a, c, d]:
		st.set_normal(normal)
		st.set_color(color_for_height(p.y))
		st.add_vertex(p)

func color_for_height(y: float) -> Color:
	if y > 12.0:
		return Color(0.92, 0.93, 0.95) # salju — Kunlun / Changbai
	if y > 7.0:
		return Color(0.55, 0.52, 0.48) # batu gunung
	if y > 2.0:
		return Color(0.35, 0.55, 0.28) # rumput bukit
	if y > -2.0:
		return Color(0.45, 0.65, 0.30) # rumput dataran — Jungwon
	return Color(0.75, 0.70, 0.45) # pasir / tepi sungai

func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.45, 0.65, 0.25)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.55, 0.52, 0.48)
	# 60 pohon bambu placeholder: batang tebal + tajuk daun kerucut, biar
	# kebaca sebagai pohon dari jauh. 15 di antaranya sengaja dikumpul
	# jadi rumpun dekat tengah (±120 m) supaya frame pertama tidak kosong.
	for k in range(60):
		var x: float
		var z: float
		if k < 15:
			x = rng.randf_range(-120.0, 120.0)
			z = rng.randf_range(-120.0, 120.0)
		else:
			x = rng.randf_range(-560.0, 560.0)
			z = rng.randf_range(-560.0, 560.0)
		var y: float = get_height_at(x, z)
		if y > 7.0:
			continue
		var tree := MeshInstance3D.new()
		tree.name = "Bamboo%d" % k
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.45
		trunk.bottom_radius = 0.55
		trunk.height = 8.0
		tree.mesh = trunk
		tree.material_override = trunk_mat
		tree.position = Vector3(x, y + 4.0, z)
		add_child(tree)
		bamboo_positions.append(Vector3(x, y, z))
		var leaves := MeshInstance3D.new()
		leaves.name = "BambooLeaves%d" % k
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 2.4
		cone.height = 3.5
		leaves.mesh = cone
		var leaf_mat := StandardMaterial3D.new()
		leaf_mat.albedo_color = Color(0.25, 0.55, 0.20)
		leaves.material_override = leaf_mat
		leaves.position = Vector3(x, y + 9.0, z)
		add_child(leaves)
	for k in range(20):
		var x: float = rng.randf_range(-560.0, 560.0)
		var z: float = rng.randf_range(-560.0, 560.0)
		var rock := MeshInstance3D.new()
		rock.name = "Rock%d" % k
		var sphere := SphereMesh.new()
		sphere.radius = rng.randf_range(1.0, 3.0)
		sphere.height = sphere.radius * 1.4
		rock.mesh = sphere
		rock.material_override = rock_mat
		rock.position = Vector3(x, get_height_at(x, z) + 0.5, z)
		add_child(rock)
		rock_positions.append(Vector3(x, get_height_at(x, z), z))
