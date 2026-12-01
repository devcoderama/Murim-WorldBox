extends Node3D
class_name GameManager
## Fase 0 — GameManager: spawn 20 NPC awal, Spawn Manusia lewat tap, HUD & waktu.
## Docs: roadmap/phase-0-prototype.md, docs/12-tech-godot.md

const PendekarScene := preload("res://scenes/npc/pendekar.tscn")
const MAP_DISTANCE_THRESHOLD: float = 150.0

@export var initial_npc_count: int = 20

var world: WorldGenerator
var camera_orbit: CameraOrbit
var time_manager: TimeManager
var god_powers: GodPowers
var hud: HUD
var npc_count: int = 0
var npcs: Array = []
var spawn_mode: bool = false
var map_mode: bool = false

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	world = $World as WorldGenerator
	camera_orbit = $CameraOrbit as CameraOrbit
	time_manager = $TimeManager as TimeManager
	god_powers = $GodPowers as GodPowers
	god_powers.game_manager = self
	hud = $HUD as HUD
	if hud != null and hud.has_method("bind"):
		hud.bind(self)
	camera_orbit.world = world
	# NPC awal dikumpul di dekat tengah (±150 m) supaya langsung kelihatan
	# di frame pertama — jalan-jalannya tetap bisa sampai ±400 m.
	for i in range(initial_npc_count):
		var x: float = _rng.randf_range(-150.0, 150.0)
		var z: float = _rng.randf_range(-150.0, 150.0)
		var y: float = world.get_height_at(x, z)
		spawn_pendekar(Vector3(x, y, z))
	print("Murim-WorldBox Fase 0 jalan: %d NPC awal" % npc_count)

func spawn_pendekar(at: Vector3) -> void:
	var npc := PendekarScene.instantiate() as Pendekar
	npc.world = world
	npc.pendekar_name = "Murid %d" % (npc_count + 1)
	# Jubah warna-warni biar NPC kelihatan dari jauh — placeholder, warna sekte di Fase 2.
	var colors: Array[Color] = [Color(0.75, 0.20, 0.20), Color(0.20, 0.35, 0.80), Color(0.20, 0.60, 0.30), Color(0.85, 0.65, 0.20), Color(0.50, 0.30, 0.70), Color(0.85, 0.85, 0.90)]
	npc.robe_color = colors[_rng.randi_range(0, colors.size() - 1)]
	add_child(npc)
	npc.global_position = at
	npcs.append(npc)
	npc_count += 1
	if hud != null and hud.has_method("refresh"):
		hud.refresh()

func _process(_delta: float) -> void:
	# Zoom out melewati batas = masuk Peta Jauh pixel (ala WorldBox).
	# TIDAK ADA lagi auto-exit dari mode peta di sini (Hotfix v0.1.7):
	# dulu `distance < 150` saat map_mode memanggil exit_map_mode() TANPA
	# fokus (= tengah layar, tanda X). Jarak tidak bisa berubah selama di
	# mode peta (input 3D diblokir), jadi cabang itu cuma bisa kepicu oleh
	# pinch 3D di background — bug yang sama. Keluar peta HANYA lewat
	# jalur eksplisit: pinch/wheel mentok di PixelMap (bawa fokus) atau
	# tombol "Lihat 3D" (sengaja ke tengah).
	if camera_orbit == null or hud == null or hud.pixel_map == null:
		return
	if not map_mode and camera_orbit.distance >= MAP_DISTANCE_THRESHOLD:
		enter_map_mode()

func enter_map_mode() -> void:
	if map_mode:
		return
	map_mode = true
	if spawn_mode:
		set_spawn_mode(false)
		if hud != null:
			hud.set_spawn_mode(false)
	if camera_orbit != null:
		# Bekukan anchor & matikan input 3D selama di mode peta — PixelMap
		# yang pegang semua gesture (lihat firewall di PixelMap._gui_input
		# + CameraOrbit.input_blocked).
		camera_orbit.target_distance = camera_orbit.distance
		camera_orbit.zoom_anchor_valid = false
		camera_orbit.input_blocked = true
		camera_orbit.reset_touch_state()
	if hud != null and hud.pixel_map != null:
		hud.pixel_map.reset_touch_state()
		# Peta dibuka di TITIK yang sedang dilihat kamera 3D (zoom fit),
		# bukan peta utuh di tengah — zoom-out tidak boleh menghilangkan
		# titik yang sedang dilihat (Hotfix v0.1.7).
		var vp: Vector2 = hud.pixel_map.get_viewport_rect().size
		hud.pixel_map.center_on_world(camera_orbit.target, vp.x / 128.0) # 128 = PixelMap.TILES
		hud.pixel_map.visible = true
	# Sembunyikan mesh 3D biar mode peta ringan di HP.
	if world != null:
		world.visible = false
	for npc in npcs:
		(npc as Node3D).visible = false

func exit_map_mode(focus_screen: Vector2 = Vector2.INF) -> void:
	if not map_mode:
		return
	map_mode = false
	if hud != null and hud.pixel_map != null:
		hud.pixel_map.visible = false
	if world != null:
		world.visible = true
	for npc in npcs:
		(npc as Node3D).visible = true
	if camera_orbit != null:
		# Kamera 3D pindah ke titik yang dicubit/diklik di peta (zoom-to-cursor),
		# bukan ke tengah layar — default (INF) = tengah layar.
		if hud != null and hud.pixel_map != null:
			var focus: Vector2 = focus_screen
			if focus == Vector2.INF:
				focus = hud.pixel_map.get_viewport_rect().size * 0.5
			camera_orbit.target = hud.pixel_map.screen_point_to_world(focus)
		camera_orbit.distance = MAP_DISTANCE_THRESHOLD - 10.0
		camera_orbit.target_distance = camera_orbit.distance
		camera_orbit.zoom_anchor_valid = false
		camera_orbit.input_blocked = false
		camera_orbit.reset_touch_state()
		camera_orbit._update_camera()
	if hud != null and hud.pixel_map != null:
		hud.pixel_map.reset_touch_state()

func _unhandled_input(event: InputEvent) -> void:
	# Tap di terrain saat mode Spawn aktif = spawn manusia di titik itu.
	# Klik kiri mouse juga didukung untuk test di editor.
	if not spawn_mode:
		return
	var screen_pos := Vector2.ZERO
	var is_tap := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			screen_pos = mb.position
			is_tap = true
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			screen_pos = st.position
			is_tap = true
	if not is_tap:
		return
	var cam: Camera3D = camera_orbit.camera
	if cam == null:
		return
	var from: Vector3 = cam.project_ray_origin(screen_pos)
	var to: Vector3 = from + cam.project_ray_normal(screen_pos) * 1000.0
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return
	var point: Vector3 = hit["position"]
	if god_powers.spawn_manusia(point):
		spawn_mode = false
		if hud != null and hud.has_method("set_spawn_mode"):
			hud.set_spawn_mode(false)

func set_spawn_mode(enabled: bool) -> void:
	spawn_mode = enabled
	# Double-tap zoom dimatikan saat mode Spawn aktif (tap = spawn, bukan zoom).
	if camera_orbit != null:
		camera_orbit.select_mode = enabled
