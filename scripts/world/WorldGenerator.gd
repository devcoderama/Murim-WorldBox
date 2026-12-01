extends Node3D
class_name WorldGenerator
## Fase 0 — Terrain Jungwon procedural (docs/03-map-murim.md, docs/14-physics-math.md)
## SATU SUMBER DATA (Tugas A): grid tile 128x128, tiap tile punya tinggi, biome, air.
## - Tinggi: FastNoiseLite 3 oktaf + punggungan utara + tepi tenggelam ke laut.
## - Danau: 2 cekungan DIUKIR ke heightmap (carve), bukan cakram melayang.
## - Laut: bidang air di SEA_LEVEL mengelilingi pulau; di luar peta = laut yang sama.
## - Warna biome via vertex color dengan transisi halus (smoothstep), bukan blok.
## - Peta Jauh (PixelMap), render 3D, dan scatter props semuanya baca fungsi yang sama:
##   get_height_at(), get_biome_at(), is_water_at(), tile_color().
## Terrain flat-shaded low-poly: normal per-quad (bukan per-vertex).

const TILE_METERS: float = 10.0
const TILES: int = 128
const SEA_LEVEL: float = -2.5
const LAKE_DEPTH: float = 4.0
const NO_SPOT := Vector3(99999.0, 0.0, 99999.0)

enum Biome { WATER, SAND, GRASS, HILL, ROCK, SNOW }

@export var map_size: float = 1280.0
@export var grid_segments: int = 96
@export var height_scale: float = 16.0
@export var height_offset: float = 4.0

var noise: FastNoiseLite
var noise2: FastNoiseLite
var noise3: FastNoiseLite
var color_noise: FastNoiseLite
var terrain: MeshInstance3D
var lakes: Array = [] # Vector4(cx, cz, radius_air, level_air)
var bamboo_positions: Array[Vector3] = []
var rock_positions: Array[Vector3] = []
var _wind_shader_res: Shader
var _water_shader_res: Shader

func _ready() -> void:
	noise = FastNoiseLite.new()
	noise.seed = 20261201
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004 # panjang gelombang ~250 m: ~5 bukit selebar peta
	noise2 = FastNoiseLite.new()
	noise2.seed = 777
	noise2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise2.frequency = 0.012 # oktaf 2: detail bukit ~80 m
	noise3 = FastNoiseLite.new()
	noise3.seed = 31337
	noise3.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise3.frequency = 0.03 # oktaf 3: detail kecil ~30 m
	color_noise = FastNoiseLite.new()
	color_noise.seed = 99
	color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	color_noise.frequency = 0.03
	_find_lakes()
	_generate_terrain()
	_make_water()
	_scatter_props()

# ---------------------------------------------------------------- sumber data --

func _base_height(x: float, z: float) -> float:
	# Tinggi dasar SEBELUM ukiran danau. Frekuensi langsung dari noise
	# (jangan dikali lagi — bug lama: x*0.02 bikin noise hampir datar).
	var n: float = noise.get_noise_2d(x, z) + noise2.get_noise_2d(x, z) * 0.25 + noise3.get_noise_2d(x, z) * 0.10
	var h: float = height_offset + n * height_scale
	h += maxf(0.0, absf(z + map_size * 0.35) / map_size) * 8.0 # punggungan utara
	# Tepi peta tenggelam ke laut — pulau dikelilingi air, bukan tebing kosong.
	var r: float = maxf(absf(x), absf(z))
	h = lerpf(h, -8.0, smoothstep(480.0, 640.0, r))
	return h

func get_height_at(x: float, z: float) -> float:
	# HARUS sama persis dengan rumus di _generate_terrain().
	var h: float = _base_height(x, z)
	for lake in lakes:
		var d: float = Vector2(x, z).distance_to(Vector2(lake.x, lake.y))
		var carve_r: float = lake.z * 1.8
		if d < carve_r:
			h -= LAKE_DEPTH * (1.0 - smoothstep(0.0, carve_r, d))
	return h

func get_water_level_at(x: float, z: float) -> float:
	for lake in lakes:
		if Vector2(x, z).distance_to(Vector2(lake.x, lake.y)) < lake.z * 1.8:
			return lake.w
	return SEA_LEVEL

func is_water_at(x: float, z: float) -> bool:
	var h: float = get_height_at(x, z)
	if h < SEA_LEVEL:
		return true
	for lake in lakes:
		if Vector2(x, z).distance_to(Vector2(lake.x, lake.y)) < lake.z * 1.8 and h < lake.w:
			return true
	return false

func get_biome_at(x: float, z: float) -> int:
	var h: float = get_height_at(x, z)
	if is_water_at(x, z):
		return Biome.WATER
	if h < 0.5:
		return Biome.SAND # pantai / tepi danau
	if h > 12.0:
		return Biome.SNOW
	if h > 7.0:
		return Biome.ROCK
	if h > 2.0:
		return Biome.HILL
	return Biome.GRASS

func tile_color(x: float, z: float) -> Color:
	# Warna 1 piksel Peta Jauh — dari data yang SAMA dengan terrain 3D.
	if is_water_at(x, z):
		var h: float = get_height_at(x, z)
		var level: float = get_water_level_at(x, z)
		var depth: float = clampf((level - h) / 6.0, 0.0, 1.0)
		return Color(0.35, 0.62, 0.85).lerp(Color(0.10, 0.30, 0.62), depth)
	return color_for_height(get_height_at(x, z), x, z)

func color_for_height(y: float, x: float = 0.0, z: float = 0.0) -> Color:
	# Transisi halus antar biome (smoothstep), bukan blok warna.
	var deep := Color(0.25, 0.42, 0.30) # dasar air
	var sand := Color(0.78, 0.72, 0.48)
	var grass := Color(0.42, 0.62, 0.28)
	var grass_hill := Color(0.36, 0.55, 0.26)
	var rock := Color(0.55, 0.52, 0.48)
	var snow := Color(0.92, 0.93, 0.95)
	var col: Color
	if y < SEA_LEVEL:
		col = deep.lerp(sand, clampf((y - (SEA_LEVEL - 6.0)) / 6.0, 0.0, 1.0))
	elif y < 0.5:
		col = sand.lerp(grass, smoothstep(-0.5, 0.5, y))
	elif y < 2.0:
		col = grass
	elif y < 7.0:
		col = grass.lerp(grass_hill, smoothstep(2.0, 7.0, y))
	elif y < 12.0:
		col = grass_hill.lerp(rock, smoothstep(7.0, 12.0, y))
	else:
		col = rock.lerp(snow, smoothstep(12.0, 16.0, y))
	# Bercak tanah & variasi rumput biar tidak rata kayak karpet.
	if y > SEA_LEVEL and y <= 7.0 and color_noise != null:
		var v: float = color_noise.get_noise_2d(x * 0.05, z * 0.05)
		if v > 0.45:
			col = col.lerp(Color(0.55, 0.42, 0.28), 0.7) # bercak tanah
		else:
			var shade: float = 1.0 + v * 0.10
			col = Color(col.r * shade, col.g * shade, col.b * shade)
	return col

# ---------------------------------------------------------------- terrain ----

func _find_lakes() -> void:
	# Cari 2 cekungan terendah di daratan (bukan zona tepi laut), berjauhan.
	var spots: Array = []
	for gz in range(24):
		for gx in range(24):
			var x: float = -420.0 + float(gx) * 36.0
			var z: float = -420.0 + float(gz) * 36.0
			spots.append(Vector3(x, _base_height(x, z), z))
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var first: Vector3 = spots[0]
	var second: Vector3 = spots[0]
	for s in spots:
		if Vector2(s.x, s.z).distance_to(Vector2(first.x, first.z)) > 350.0:
			second = s
			break
	for c in [first, second]:
		var r: float = 42.0 if c == first else 34.0
		var level: float = _base_height(c.x, c.z) - 1.5
		lakes.append(Vector4(c.x, c.z, r, level))

func _generate_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = map_size / float(grid_segments)
	var half: float = map_size * 0.5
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
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		st.set_color(color_for_height(p.y, p.x, p.z))
		st.add_vertex(p)

# ------------------------------------------------------------------- air -----

func _water_shader() -> Shader:
	if _water_shader_res != null:
		return _water_shader_res
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_back;

uniform vec4 deep_color : source_color = vec4(0.05, 0.30, 0.60, 0.85);
uniform vec4 shallow_color : source_color = vec4(0.25, 0.60, 0.85, 0.65);
uniform vec4 sky_tint : source_color = vec4(0.75, 0.85, 0.95, 1.0);
uniform float wave_speed = 0.6;
uniform float wave_scale = 0.08;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float w1 = sin(world_pos.x * wave_scale + TIME * wave_speed) * sin(world_pos.z * wave_scale * 1.3 - TIME * wave_speed * 0.8);
	float w2 = sin((world_pos.x + world_pos.z) * wave_scale * 0.6 + TIME * wave_speed * 0.5);
	float n = 0.5 + 0.5 * (w1 * 0.6 + w2 * 0.4);
	vec4 col = mix(deep_color, shallow_color, n);
	// Fresnel: tepi lebih terang (pantulan langit).
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	col.rgb = mix(col.rgb, sky_tint.rgb, fres * 0.5);
	// Normal bergerak pelan (kilau air).
	vec3 nrm = normalize(NORMAL + vec3(sin(world_pos.x * 0.25 + TIME * 0.7) * 0.08, 0.0, cos(world_pos.z * 0.25 + TIME * 0.6) * 0.08));
	NORMAL = nrm;
	ALBEDO = col.rgb;
	ALPHA = col.a;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
}
"""
	_water_shader_res = sh
	return sh

func _make_water() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader()
	# Laut: bidang besar di SEA_LEVEL, menutup sampai jauh melewati tepi peta.
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000.0, 6000.0)
	sea.mesh = plane
	sea.material_override = mat
	sea.position = Vector3(0.0, SEA_LEVEL, 0.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# Danau: cakram di permukaan air danau (terrain di bawahnya sudah diukir).
	for lake in lakes:
		var disc := MeshInstance3D.new()
		disc.name = "Lake"
		var cyl := CylinderMesh.new()
		cyl.top_radius = lake.z
		cyl.bottom_radius = lake.z
		cyl.height = 0.3
		cyl.radial_segments = 24
		disc.mesh = cyl
		disc.material_override = mat
		disc.position = Vector3(lake.x, lake.w, lake.y)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)

# ----------------------------------------------------------------- shader ----

func _wind_shader() -> Shader:
	if _wind_shader_res != null:
		return _wind_shader_res
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.45, 0.70, 0.25, 1.0);
uniform float sway_strength = 0.12;
uniform float sway_speed = 1.4;
uniform float mesh_height = 1.5;
uniform float y_min = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp((VERTEX.y - y_min) / mesh_height, 0.0, 1.0);
	float ph = TIME * sway_speed + world_pos.x * 0.15 + world_pos.z * 0.13;
	VERTEX.x += sin(ph) * sway_strength * h;
	VERTEX.z += cos(ph * 0.8) * sway_strength * h;
}

void fragment() {
	ALBEDO = albedo.rgb * COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""
	_wind_shader_res = sh
	return sh

func _wind_material(albedo: Color, strength: float, height: float, y_min: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _wind_shader()
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("sway_strength", strength)
	m.set_shader_parameter("sway_speed", 1.4)
	m.set_shader_parameter("mesh_height", height)
	m.set_shader_parameter("y_min", y_min)
	return m

func _plain_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m

func _near_fade(node: GeometryInstance3D, begin: float = 6.0, margin: float = 3.0) -> void:
	# Objek yang terlalu dekat kamera di-fade (lalu hilang) supaya tidak
	# tampil raksasa menutupi layar / tombol HUD.
	node.visibility_range_begin = begin
	node.visibility_range_begin_margin = margin
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

# ----------------------------------------------------------------- scatter ---

func _random_land_spot(rng: RandomNumberGenerator, biomes: Array, max_r: float = 560.0) -> Vector3:
	for t in range(12):
		var x: float = rng.randf_range(-max_r, max_r)
		var z: float = rng.randf_range(-max_r, max_r)
		if biomes.has(get_biome_at(x, z)):
			return Vector3(x, get_height_at(x, z), z)
	return NO_SPOT

func _near_water(x: float, z: float, dist: float) -> bool:
	for a in range(8):
		var ang: float = TAU * float(a) / 8.0
		if is_water_at(x + cos(ang) * dist, z + sin(ang) * dist):
			return true
	return false

func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	# Material bersama — hemat draw call. Variasi warna +-15% via 2 varian.
	# Sway tajuk ala Game-WorldBox (batang diam, tajuk goyang): amplitudo
	# 0.04 m di v0.1.5 tidak kelihatan dari jarak orbit — naik ke 0.18 m.
	var tree_trunk_mat := _plain_material(Color(0.52, 0.34, 0.20))
	var leaf_mat := _wind_material(Color(0.25, 0.55, 0.20), 0.18, 2.2, -1.1)
	var leaf_mat2 := _wind_material(Color(0.32, 0.62, 0.26), 0.18, 2.2, -1.1)
	var leaf_light := _wind_material(Color(0.45, 0.70, 0.30), 0.18, 2.2, -1.1)
	var pine_mat := _wind_material(Color(0.18, 0.45, 0.24), 0.12, 3.2, -1.6)
	var pine_mat2 := _wind_material(Color(0.22, 0.52, 0.28), 0.12, 3.2, -1.6)
	var trunk_brown := _plain_material(Color(0.42, 0.30, 0.20))
	var bush_mat := _plain_material(Color(0.24, 0.50, 0.24))
	var bush_mat2 := _plain_material(Color(0.32, 0.56, 0.26))
	var rock_mats: Array[StandardMaterial3D] = []
	for c in [Color(0.55, 0.52, 0.48), Color(0.45, 0.42, 0.40), Color(0.62, 0.58, 0.50)]:
		rock_mats.append(_plain_material(c))
	var root_mat := _plain_material(Color(0.45, 0.32, 0.20))

	# --- Pohon rindang (broadleaf ala referensi Rams, 2 Des 2026): batang
	# coklat tebal + akar terekspos + 2 dahan + tajuk 6 gumpalan lebar.
	# BUKAN lagi bambu lollipop (batang pucat 7-9,5 m + 1 bola kecil).
	# Proporsi per pohon (tinggi total ~8-9 m, tajuk selebar ~8 m):
	# batang 3,8-4,8 m (45%), tajuk 4-5 m (55%) — payung lebar, bukan jamur.
	# Mesh dipakai bersama semua pohon (hemat memori); posisi/skala per node.
	# 50 pohon, 15 pertama jadi rumpun dekat tengah supaya frame pertama hidup.
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.30
	trunk_mesh.bottom_radius = 0.55
	trunk_mesh.height = 1.0
	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.10
	branch_mesh.bottom_radius = 0.18
	branch_mesh.height = 1.0
	var blob_mesh := SphereMesh.new()
	blob_mesh.radius = 1.0
	blob_mesh.height = 2.0
	blob_mesh.radial_segments = 8
	blob_mesh.rings = 4
	var root_box := BoxMesh.new()
	root_box.size = Vector3(0.45, 0.28, 2.4)
	# Gumpalan tajuk: (cx, cy, cz, rx, ry, material) — cy di atas ujung batang.
	var clusters: Array = [
		[0.0, 2.4, 0.0, 2.4, 1.7, leaf_light],
		[-2.1, 1.3, 0.2, 2.0, 1.4, leaf_mat],
		[2.1, 1.3, -0.2, 2.0, 1.4, leaf_mat2],
		[0.2, 1.1, 1.9, 1.8, 1.3, leaf_mat2],
		[-0.2, 1.1, -1.9, 1.8, 1.3, leaf_mat],
	]
	for k in range(50):
		var spot: Vector3
		if k < 15:
			spot = _random_land_spot(rng, [Biome.GRASS], 120.0)
		else:
			spot = _random_land_spot(rng, [Biome.GRASS, Biome.HILL])
		if spot == NO_SPOT:
			continue
		var x: float = spot.x
		var y: float = spot.y
		var z: float = spot.z
		var h: float = rng.randf_range(3.8, 4.8)
		var cs: float = rng.randf_range(0.9, 1.15)
		var tree := Node3D.new()
		tree.name = "Tree%d" % k
		tree.position = Vector3(x, y, z)
		tree.rotation = Vector3(0.0, rng.randf() * TAU, 0.0)
		add_child(tree)
		bamboo_positions.append(Vector3(x, y, z))
		# Batang: silinder meruncing (pangkal 0,55 -> ujung 0,30), coklat hangat.
		var g: float = rng.randf_range(0.9, 1.15)
		var stalk := MeshInstance3D.new()
		stalk.name = "TreeTrunk%d" % k
		stalk.mesh = trunk_mesh
		stalk.material_override = tree_trunk_mat
		stalk.scale = Vector3(g, h, g)
		stalk.position = Vector3(0.0, h * 0.5, 0.0)
		_near_fade(stalk)
		tree.add_child(stalk)
		# Akar terekspos: 3 akar mencengkeram tanah di sekeliling batang.
		for a in range(3):
			var ang: float = TAU * float(a) / 3.0 + rng.randf() * 0.5
			var r := MeshInstance3D.new()
			r.name = "TreeRoot%d_%d" % [k, a]
			r.mesh = root_box
			r.material_override = root_mat
			r.position = Vector3(cos(ang) * 1.1, 0.08, sin(ang) * 1.1)
			r.rotation = Vector3(0.0, PI / 2.0 - ang, 0.0)
			_near_fade(r, 3.0, 1.5)
			tree.add_child(r)
		# Dahan: 2 cabang miring dari ujung batang ke gumpalan kiri/kanan.
		# Silinder sumbu-Y dimiringkan 0,55 rad ke arah gumpalan:
		# rotation = (lean.y * 0,55, 0, -lean.x * 0,55) — Euler YXZ memetakan
		# sumbu Y ke arah (0,55*lean.x, ~0,86, 0,55*lean.y).
		for b in range(2):
			var c: Array = clusters[1 + b]
			var lean := Vector2(float(c[0]), float(c[2])).normalized()
			var branch := MeshInstance3D.new()
			branch.name = "TreeBranch%d_%d" % [k, b]
			branch.mesh = branch_mesh
			branch.material_override = tree_trunk_mat
			branch.scale = Vector3(1.0, 2.4, 1.0)
			branch.position = Vector3(lean.x * 0.9, h + 0.9, lean.y * 0.9)
			branch.rotation = Vector3(lean.y * 0.55, 0.0, -lean.x * 0.55)
			_near_fade(branch)
			tree.add_child(branch)
		# Tajuk: 5 gumpalan tetap + 1 gumpalan bawah di sisi acak (kiri/kanan).
		var all_clusters: Array = clusters.duplicate()
		var side: float = -2.5 if k % 2 == 0 else 2.5
		var side2: float = -0.9 if k % 2 == 0 else 0.9
		all_clusters.append([side, 0.4, side2, 1.6, 1.1, leaf_light])
		for ci in range(all_clusters.size()):
			var c2: Array = all_clusters[ci]
			var blob := MeshInstance3D.new()
			blob.name = "TreeLeaves%d_%d" % [k, ci]
			blob.mesh = blob_mesh
			blob.material_override = c2[5]
			blob.scale = Vector3(float(c2[3]) * cs, float(c2[4]) * cs, float(c2[3]) * cs)
			blob.position = Vector3(float(c2[0]) * cs, h + float(c2[1]) * cs, float(c2[2]) * cs)
			_near_fade(blob)
			tree.add_child(blob)

	# --- Pinus: batang coklat + 3 tajuk kerucut bertingkat, di HILL/GRASS. 30 pohon.
	for k in range(30):
		var spot: Vector3 = _random_land_spot(rng, [Biome.HILL, Biome.GRASS])
		if spot == NO_SPOT:
			continue
		var x: float = spot.x
		var y: float = spot.y
		var z: float = spot.z
		var sc: float = rng.randf_range(0.85, 1.15)
		var trunk := MeshInstance3D.new()
		trunk.name = "Pine%d" % k
		var tcyl := CylinderMesh.new()
		tcyl.top_radius = 0.25
		tcyl.bottom_radius = 0.4
		tcyl.height = 2.5
		trunk.mesh = tcyl
		trunk.material_override = trunk_brown
		trunk.position = Vector3(x, y + 1.25 * sc, z)
		trunk.scale = Vector3(sc, sc, sc)
		_near_fade(trunk)
		add_child(trunk)
		for layer in range(3):
			var cone := MeshInstance3D.new()
			cone.name = "PineLeaves%d_%d" % [k, layer]
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = (2.9 - float(layer) * 0.85) * sc
			cm.height = 3.0 * sc
			cone.mesh = cm
			cone.material_override = pine_mat if layer % 2 == 0 else pine_mat2
			cone.position = Vector3(x, y + (3.0 + float(layer) * 2.0) * sc, z)
			_near_fade(cone)
			add_child(cone)

	# --- Semak: bola gepeng, di GRASS & SAND (semak kering di pasir). 40 buah.
	for k in range(40):
		var spot: Vector3 = _random_land_spot(rng, [Biome.GRASS, Biome.SAND])
		if spot == NO_SPOT:
			continue
		var bush := MeshInstance3D.new()
		bush.name = "Bush%d" % k
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 7
		s.rings = 4
		bush.mesh = s
		bush.material_override = bush_mat if k % 2 == 0 else bush_mat2
		var bsc: float = rng.randf_range(0.8, 1.8)
		bush.scale = Vector3(bsc, bsc * 0.6, bsc)
		bush.position = Vector3(spot.x, spot.y + bsc * 0.45, spot.z)
		_near_fade(bush)
		add_child(bush)

	# --- Batu: faceted, kebanyakan di ROCK (gunung), sedikit di GRASS. 25 buah.
	for k in range(25):
		var spot: Vector3 = _random_land_spot(rng, [Biome.ROCK, Biome.ROCK, Biome.GRASS])
		if spot == NO_SPOT:
			continue
		var rock := MeshInstance3D.new()
		rock.name = "Rock%d" % k
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 7
		sphere.rings = 4
		rock.mesh = sphere
		rock.material_override = rock_mats[k % rock_mats.size()]
		var rsc: float = rng.randf_range(1.0, 3.0)
		rock.scale = Vector3(rsc, rsc * rng.randf_range(0.5, 0.8), rsc * rng.randf_range(0.7, 1.2))
		rock.rotation = Vector3(0.0, rng.randf() * TAU, 0.0)
		rock.position = Vector3(spot.x, spot.y + rsc * 0.25, spot.z)
		_near_fade(rock)
		add_child(rock)
		rock_positions.append(Vector3(spot.x, spot.y, spot.z))

	_scatter_grass(rng)
	_scatter_reeds(rng)

func _make_blade_mesh() -> ArrayMesh:
	# Gerombolan 3 bilah rumput: 3 quad bersilangan, alas di y=0, ujung runcing.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: float = 0.35
	var h: float = 1.5
	for a in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
		var side := Vector3(-sin(a), 0.0, cos(a))
		var n := Vector3(-cos(a), 0.0, -sin(a))
		var p0: Vector3 = -side * w
		var p1: Vector3 = side * w
		var p2: Vector3 = side * w * 0.15 + Vector3(0.0, h, 0.0)
		var p3: Vector3 = -side * w * 0.15 + Vector3(0.0, h, 0.0)
		for p in [p0, p1, p2, p0, p2, p3]:
			st.set_normal(n)
			st.add_vertex(p)
	return st.commit()

func _scatter_grass(rng: RandomNumberGenerator) -> void:
	# Rumput: 1 MultiMesh 700 rumpun (murah di HP), warna bervariasi +-15%.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _make_blade_mesh()
	var count: int = 700
	mm.instance_count = count
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 6:
		tries += 1
		var spot: Vector3 = _random_land_spot(rng, [Biome.GRASS, Biome.HILL, Biome.SAND])
		if spot == NO_SPOT:
			continue
		var s: float = rng.randf_range(0.7, 1.6)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, spot))
		var v: float = rng.randf_range(0.85, 1.15)
		mm.set_instance_color(placed, Color(v, v, v))
		placed += 1
	mm.instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	mmi.material_override = _wind_material(Color(0.45, 0.70, 0.25), 0.12, 1.5, 0.0)
	_near_fade(mmi, 2.5, 1.5)
	add_child(mmi)

func _scatter_reeds(rng: RandomNumberGenerator) -> void:
	# Alang-alang di tepi air: 200 rumpun lebih tinggi & kekuningan.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _make_blade_mesh()
	var count: int = 200
	mm.instance_count = count
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 8:
		tries += 1
		var x: float = rng.randf_range(-560.0, 560.0)
		var z: float = rng.randf_range(-560.0, 560.0)
		if is_water_at(x, z) or not _near_water(x, z, 15.0):
			continue
		var y: float = get_height_at(x, z)
		var s: float = rng.randf_range(1.3, 2.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y, z)))
		var v: float = rng.randf_range(0.85, 1.15)
		mm.set_instance_color(placed, Color(v, v * 0.95, v * 0.85))
		placed += 1
	mm.instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Reeds"
	mmi.multimesh = mm
	mmi.material_override = _wind_material(Color(0.55, 0.65, 0.25), 0.15, 1.5, 0.0)
	_near_fade(mmi, 2.5, 1.5)
	add_child(mmi)
