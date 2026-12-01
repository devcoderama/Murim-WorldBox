extends Node3D
class_name WorldGenerator
## Fase 0 — Terrain Jungwon procedural (docs/03-map-murim.md, docs/14-physics-math.md)
## Grid 128 tile x 10 m = 1280 m per sisi. Tinggi dari FastNoiseLite.
## Warna vertex: rumput / batu / salju. Pohon bambu & batu sebagai placeholder low-poly.

@export var map_size: float = 1280.0
@export var grid_segments: int = 64
@export var height_scale: float = 18.0

var noise: FastNoiseLite
var color_noise: FastNoiseLite
var terrain: MeshInstance3D
var bamboo_positions: Array[Vector3] = []
var rock_positions: Array[Vector3] = []
var water_discs: Array = []

func _ready() -> void:
	noise = FastNoiseLite.new()
	noise.seed = 20261201
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004
	# Noise kedua buat bercak warna tanah — beda seed & frekuensi dari noise tinggi.
	color_noise = FastNoiseLite.new()
	color_noise.seed = 99
	color_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	color_noise.frequency = 0.03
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
		st.set_color(color_for_height(p.y, p.x, p.z))
		st.add_vertex(p)

func color_for_height(y: float, x: float = 0.0, z: float = 0.0) -> Color:
	var base: Color
	if y > 12.0:
		base = Color(0.92, 0.93, 0.95) # salju — Kunlun / Changbai
	elif y > 7.0:
		base = Color(0.55, 0.52, 0.48) # batu gunung
	elif y > 2.0:
		base = Color(0.35, 0.55, 0.28) # rumput bukit
	elif y > -2.0:
		base = Color(0.45, 0.65, 0.30) # rumput dataran — Jungwon
	else:
		base = Color(0.75, 0.70, 0.45) # pasir / tepi sungai
	# Bercak tanah & variasi rumput biar tidak rata kayak karpet.
	if y > -2.0 and y <= 7.0 and color_noise != null:
		var v: float = color_noise.get_noise_2d(x * 0.05, z * 0.05)
		if v > 0.45:
			base = base.lerp(Color(0.55, 0.42, 0.28), 0.7) # bercak tanah
		else:
			var shade: float = 1.0 + v * 0.12
			base = Color(base.r * shade, base.g * shade, base.b * shade)
	return base

func _lit_material(color: Color, glow: float = 0.35) -> StandardMaterial3D:
	# Sedikit emission biar sisi yang membelakangi matahari tetap kebaca
	# (di HP kelihatan "hidup", bukan hitam). Bukan glow, cuma angkat bayangan.
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = glow
	return m

func _scatter_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	# Material bersama — 1 material per jenis, hemat draw call di HP.
	var bamboo_mat := _lit_material(Color(0.62, 0.72, 0.30))
	var leaf_mat := _lit_material(Color(0.25, 0.55, 0.20))
	var leaf_mat2 := _lit_material(Color(0.30, 0.62, 0.26))
	var pine_mat := _lit_material(Color(0.20, 0.50, 0.28))
	var trunk_brown := _lit_material(Color(0.42, 0.30, 0.20), 0.25)
	var bush_mat := _lit_material(Color(0.22, 0.48, 0.22))
	var bush_mat2 := _lit_material(Color(0.30, 0.55, 0.24))
	var rock_mats: Array[StandardMaterial3D] = []
	for c in [Color(0.55, 0.52, 0.48), Color(0.45, 0.42, 0.40), Color(0.62, 0.58, 0.50)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		rock_mats.append(m)
	var root_mat := StandardMaterial3D.new()
	root_mat.albedo_color = Color(0.45, 0.32, 0.20)

	# --- Bambu: batang ramping + tajuk daun lonjong (bukan kerucut), 60 pohon.
	# 15 pertama jadi rumpun dekat tengah supaya frame pertama hidup.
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
		var h: float = rng.randf_range(7.0, 9.5)
		var stalk := MeshInstance3D.new()
		stalk.name = "Bamboo%d" % k
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.32
		cyl.bottom_radius = 0.42
		cyl.height = h
		stalk.mesh = cyl
		stalk.material_override = bamboo_mat
		stalk.position = Vector3(x, y + h * 0.5, z)
		add_child(stalk)
		bamboo_positions.append(Vector3(x, y, z))
		# Tajuk: bola lonjong gepeng, daun bambu menggantung.
		var canopy := MeshInstance3D.new()
		canopy.name = "BambooLeaves%d" % k
		var blob := SphereMesh.new()
		blob.radius = 1.0
		blob.height = 2.0
		blob.radial_segments = 8
		blob.rings = 4
		canopy.mesh = blob
		canopy.material_override = leaf_mat if k % 2 == 0 else leaf_mat2
		canopy.scale = Vector3(2.4, 1.1, 2.4)
		canopy.position = Vector3(x, y + h + 0.6, z)
		add_child(canopy)
		# Akar terekspos: 3 akar mencengkeram tanah di sekeliling batang.
		if k < 15:
			for a in range(3):
				var ang: float = TAU * float(a) / 3.0 + rng.randf() * 0.5
				var root := MeshInstance3D.new()
				root.name = "BambooRoot%d_%d" % [k, a]
				var box := BoxMesh.new()
				box.size = Vector3(0.45, 0.28, 2.4)
				root.mesh = box
				root.material_override = root_mat
				root.position = Vector3(x + cos(ang) * 1.1, y + 0.08, z + sin(ang) * 1.1)
				root.rotation = Vector3(0.0, PI / 2.0 - ang, 0.0)
				add_child(root)

	# --- Pinus: batang coklat + 2 tajuk kerucut bertingkat, 30 pohon.
	for k in range(30):
		var x: float = rng.randf_range(-560.0, 560.0)
		var z: float = rng.randf_range(-560.0, 560.0)
		var y: float = get_height_at(x, z)
		if y > 7.0:
			continue
		var trunk := MeshInstance3D.new()
		trunk.name = "Pine%d" % k
		var tcyl := CylinderMesh.new()
		tcyl.top_radius = 0.25
		tcyl.bottom_radius = 0.4
		tcyl.height = 2.5
		trunk.mesh = tcyl
		trunk.material_override = trunk_brown
		trunk.position = Vector3(x, y + 1.25, z)
		add_child(trunk)
		for layer in range(2):
			var cone := MeshInstance3D.new()
			cone.name = "PineLeaves%d_%d" % [k, layer]
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 2.8 - float(layer) * 0.9
			cm.height = 3.2
			cone.mesh = cm
			cone.material_override = pine_mat
			cone.position = Vector3(x, y + 3.2 + float(layer) * 2.2, z)
			add_child(cone)

	# --- Semak: bola gepeng hijau gelap, 40 buah.
	for k in range(40):
		var x: float = rng.randf_range(-560.0, 560.0)
		var z: float = rng.randf_range(-560.0, 560.0)
		var y: float = get_height_at(x, z)
		if y > 7.0:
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
		var sc: float = rng.randf_range(0.8, 1.8)
		bush.scale = Vector3(sc, sc * 0.6, sc)
		bush.position = Vector3(x, y + sc * 0.45, z)
		add_child(bush)

	# --- Batu: segi rendah (faceted), skala & putaran acak, 25 buah.
	for k in range(25):
		var x: float = rng.randf_range(-560.0, 560.0)
		var z: float = rng.randf_range(-560.0, 560.0)
		var y: float = get_height_at(x, z)
		var rock := MeshInstance3D.new()
		rock.name = "Rock%d" % k
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 7
		sphere.rings = 4
		rock.mesh = sphere
		rock.material_override = rock_mats[k % rock_mats.size()]
		var sc: float = rng.randf_range(1.0, 3.0)
		rock.scale = Vector3(sc, sc * rng.randf_range(0.5, 0.8), sc * rng.randf_range(0.7, 1.2))
		rock.rotation = Vector3(0.0, rng.randf() * TAU, 0.0)
		rock.position = Vector3(x, y + sc * 0.25, z)
		add_child(rock)
		rock_positions.append(Vector3(x, y, z))

	_scatter_grass(rng)
	_scatter_water()

func _scatter_grass(rng: RandomNumberGenerator) -> void:
	# Rumput: 1 MultiMesh 700 rumpun (murah di HP), rumpun = kerucut kecil.
	var tuft := CylinderMesh.new()
	tuft.top_radius = 0.0
	tuft.bottom_radius = 0.7
	tuft.height = 1.5
	tuft.radial_segments = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft
	var count: int = 700
	mm.instance_count = count
	var placed: int = 0
	var tries: int = 0
	while placed < count and tries < count * 6:
		tries += 1
		var x: float = rng.randf_range(-560.0, 560.0)
		var z: float = rng.randf_range(-560.0, 560.0)
		var y: float = get_height_at(x, z)
		if y > 7.0:
			continue
		var s: float = rng.randf_range(0.7, 1.6)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y + 0.75 * s, z)))
		placed += 1
	mm.instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	var grass_mat := _lit_material(Color(0.40, 0.68, 0.30))
	mmi.material_override = grass_mat
	add_child(mmi)

func _scatter_water() -> void:
	# Danau: cari 2 cekungan terendah yang berjauhan, taruh cakram air transparan.
	var best: Vector3 = Vector3.ZERO
	var best_y: float = 1e9
	var best2: Vector3 = Vector3.ZERO
	var best2_y: float = 1e9
	for gz in range(32):
		for gx in range(32):
			var x: float = -600.0 + float(gx) * 37.5
			var z: float = -600.0 + float(gz) * 37.5
			var y: float = get_height_at(x, z)
			if y < best_y:
				best2 = best
				best2_y = best_y
				best = Vector3(x, y, z)
				best_y = y
			elif y < best2_y and Vector2(x, z).distance_to(Vector2(best.x, best.z)) > 300.0:
				best2 = Vector3(x, y, z)
				best2_y = y
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.20, 0.50, 0.80, 0.70)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.15
	for spot in [[best, 48.0], [best2, 36.0]]:
		var c: Vector3 = spot[0]
		var r: float = spot[1]
		var disc := MeshInstance3D.new()
		disc.name = "Lake"
		var cyl := CylinderMesh.new()
		cyl.top_radius = r
		cyl.bottom_radius = r
		cyl.height = 0.4
		cyl.radial_segments = 24
		disc.mesh = cyl
		disc.material_override = water_mat
		disc.position = Vector3(c.x, c.y + 0.5, c.z)
		add_child(disc)
		water_discs.append(Vector3(c.x, c.z, r))
