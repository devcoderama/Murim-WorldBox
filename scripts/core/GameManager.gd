extends Node3D
class_name GameManager
## Fase 0 — GameManager: spawn 20 NPC awal, Spawn Manusia lewat tap, HUD & waktu.
## Docs: roadmap/phase-0-prototype.md, docs/12-tech-godot.md

const PendekarScene := preload("res://scenes/npc/pendekar.tscn")

@export var initial_npc_count: int = 20

var world: WorldGenerator
var camera_orbit: CameraOrbit
var time_manager: TimeManager
var god_powers: GodPowers
var hud: CanvasLayer
var npc_count: int = 0
var spawn_mode: bool = false

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	world = $World as WorldGenerator
	camera_orbit = $CameraOrbit as CameraOrbit
	time_manager = $TimeManager as TimeManager
	god_powers = $GodPowers as GodPowers
	god_powers.game_manager = self
	hud = $HUD as CanvasLayer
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
	npc_count += 1
	if hud != null and hud.has_method("refresh"):
		hud.refresh()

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
