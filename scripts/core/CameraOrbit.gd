extends Node3D
class_name CameraOrbit
## Fase 0 — Kamera orbit 3D untuk HP & editor.
## Geser 1 jari / drag mouse = putar, pinch / wheel = zoom, geser 2 jari = geser target.
## Docs: docs/10-graphics-animation.md, docs/11-ui-ux-audio.md

@export var target: Vector3 = Vector3.ZERO
@export var distance: float = 70.0
@export var min_distance: float = 15.0
@export var max_distance: float = 220.0
@export var yaw: float = 0.6
@export var pitch: float = 0.9

var camera: Camera3D
var world: WorldGenerator
var _dragging: bool = false
var _last_touch_distance: float = 0.0
var _touches: Dictionary = {}

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 55.0
	camera.near = 0.5
	camera.far = 3000.0 # laut sampai 3000 m + fog, biar horizon bukan void
	add_child(camera)
	_update_camera()

func _update_camera() -> void:
	# Pivot nempel di permukaan terrain supaya kamera tidak tenggelam.
	var pivot_y: float = 0.0
	if world != null:
		pivot_y = world.get_height_at(target.x, target.z)
	position = Vector3(target.x, pivot_y, target.z)
	rotation = Vector3(0.0, yaw, 0.0)
	# Orbit beneran: posisi kamera naik mengikuti pitch, bukan cuma menunduk.
	# pitch 0.9 rad (~51 derajat) = kamera ~55 m di atas target pada jarak 70 m.
	camera.position = Vector3(0.0, sin(pitch) * distance, cos(pitch) * distance)
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	# Jangan sampai kamera masuk ke dalam bukit.
	if world != null:
		var cam_global: Vector3 = camera.global_position
		var ground: float = world.get_height_at(cam_global.x, cam_global.z) + 3.0
		if cam_global.y < ground:
			camera.position.y += ground - cam_global.y

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance = clampf(distance * 0.9, min_distance, max_distance)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance = clampf(distance * 1.1, min_distance, max_distance)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.005
		pitch = clampf(pitch + mm.relative.y * 0.003, 0.35, 1.35)
		_update_camera()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		_last_touch_distance = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			yaw -= sd.relative.x * 0.006
			pitch = clampf(pitch + sd.relative.y * 0.004, 0.35, 1.35)
			_update_camera()
		elif _touches.size() == 2:
			var points: Array = _touches.values()
			var d: float = (points[0] as Vector2).distance_to(points[1] as Vector2)
			if _last_touch_distance > 0.0 and d > 0.0:
				distance = clampf(distance * (_last_touch_distance / d), min_distance, max_distance)
				_update_camera()
			_last_touch_distance = d
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		distance = clampf(distance / mg.factor, min_distance, max_distance)
		_update_camera()

func focus_on(pos: Vector3) -> void:
	target = pos
	_update_camera()
