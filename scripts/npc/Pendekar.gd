extends CharacterBody3D
class_name Pendekar
## Fase 0 — Pendekar placeholder low-poly.
## State: IDLE -> WALK (ke target acak) -> CULTIVATE (duduk bersila, aura).
## Gravitasi: g = 9.81 (docs/14-physics-math.md). Realm 1-2: qinggong = 0.
## Realm, stat lengkap & tubuh bawaan ada di docs/05-cultivation-npc.md & docs/06-innate-bodies.md — Fase 1.

enum State { IDLE, WALK, CULTIVATE }

const GRAVITY: float = 9.81
const WALK_SPEED: float = 2.0

@export var pendekar_name: String = "Murid"
@export var realm: int = 1
@export var robe_color: Color = Color(0.85, 0.85, 0.90)

var state: int = State.IDLE
var target_pos: Vector3 = Vector3.ZERO
var state_timer: float = 0.0
var world: WorldGenerator

var body: MeshInstance3D
var head: MeshInstance3D
var aura: MeshInstance3D

func _ready() -> void:
	_build_body()
	_pick_new_state()

func _build_body() -> void:
	var robe_mat := StandardMaterial3D.new()
	robe_mat.albedo_color = robe_color
	body = MeshInstance3D.new()
	body.name = "Body"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.4
	body.mesh = capsule
	body.material_override = robe_mat
	body.position = Vector3(0.0, 0.9, 0.0)
	add_child(body)
	head = MeshInstance3D.new()
	head.name = "Head"
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	head.mesh = sphere
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.95, 0.80, 0.65)
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.85, 0.0)
	add_child(head)
	# Aura Qi — bola transparan, hanya terlihat saat kultivasi.
	aura = MeshInstance3D.new()
	aura.name = "Aura"
	var aura_mesh := SphereMesh.new()
	aura_mesh.radius = 0.9
	aura_mesh.height = 1.8
	aura.mesh = aura_mesh
	var aura_mat := StandardMaterial3D.new()
	aura_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura.material_override = aura_mat
	aura.position = Vector3(0.0, 1.0, 0.0)
	aura.visible = false
	add_child(aura)
	# Collision sederhana untuk CharacterBody3D.
	var shape := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.35
	capsule_shape.height = 1.4
	shape.shape = capsule_shape
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.1
	state_timer -= delta
	if state_timer <= 0.0:
		_pick_new_state()
	match state:
		State.WALK:
			_walk(delta)
		State.CULTIVATE:
			velocity.x = 0.0
			velocity.z = 0.0
			# Duduk bersila: badan turun & aura berdenyut.
			body.position.y = 0.55 + sin(Time.get_ticks_msec() / 500.0) * 0.03
			aura.visible = true
			var s: float = 1.0 + sin(Time.get_ticks_msec() / 400.0) * 0.15
			aura.scale = Vector3(s, s, s)
		_:
			velocity.x = 0.0
			velocity.z = 0.0
			aura.visible = false
			body.position.y = 0.9
	move_and_slide()
	# Tempel ke terrain kalau melayang / tenggelam karena spawn.
	if world != null and is_on_floor():
		var ground_y: float = world.get_height_at(global_position.x, global_position.z)
		if global_position.y < ground_y - 0.5:
			global_position.y = ground_y

func _walk(_delta: float) -> void:
	var to_target: Vector3 = target_pos - global_position
	to_target.y = 0.0
	if to_target.length() < 1.0:
		_pick_new_state()
		return
	var dir: Vector3 = to_target.normalized()
	velocity.x = dir.x * WALK_SPEED
	velocity.z = dir.z * WALK_SPEED
	rotation.y = atan2(dir.x, dir.z)
	# Ayunan jalan sederhana.
	body.position.y = 0.9 + absf(sin(Time.get_ticks_msec() / 200.0)) * 0.05

func _pick_new_state() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var roll: float = rng.randf()
	if roll < 0.45:
		state = State.WALK
		state_timer = rng.randf_range(4.0, 10.0)
		var x: float = rng.randf_range(-400.0, 400.0)
		var z: float = rng.randf_range(-400.0, 400.0)
		var y: float = 0.0
		if world != null:
			y = world.get_height_at(x, z)
		target_pos = Vector3(x, y, z)
		aura.visible = false
	elif roll < 0.75:
		state = State.CULTIVATE
		state_timer = rng.randf_range(5.0, 12.0)
	else:
		state = State.IDLE
		state_timer = rng.randf_range(2.0, 5.0)
		aura.visible = false
