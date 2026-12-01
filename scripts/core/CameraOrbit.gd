extends Node3D
class_name CameraOrbit
## Fase 0 — Kamera orbit 3D untuk HP & editor.
## Geser 1 jari / drag mouse = putar, pinch / wheel = zoom, geser 2 jari = geser target.
## Tugas B — zoom-to-cursor: pinch = titik tengah 2 jari, wheel = posisi kursor,
## double-tap = posisi tap. Anchor world di-raycast ke terrain saat gesture mulai,
## lalu target digeser tiap frame supaya anchor tetap di bawah jari (drift < 10 px).
## Docs: docs/10-graphics-animation.md, docs/11-ui-ux-audio.md

@export var target: Vector3 = Vector3.ZERO
@export var distance: float = 70.0
@export var min_distance: float = 15.0
@export var max_distance: float = 220.0
@export var yaw: float = 0.6
@export var pitch: float = 0.9

var camera: Camera3D
var world: WorldGenerator
var target_distance: float = 70.0
var zoom_anchor: Vector3 = Vector3.ZERO
var zoom_anchor_screen: Vector2 = Vector2.ZERO
var zoom_anchor_valid: bool = false
var select_mode: bool = false # true saat mode Spawn aktif — double-tap zoom dimatikan

var _dragging: bool = false
var _last_touch_distance: float = 0.0
var _pinch_mid_last: Vector2 = Vector2.ZERO
var _pinch_active: bool = false
var _touches: Dictionary = {}
var _last_tap_msec: int = 0
var _last_tap_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 55.0
	camera.near = 0.5
	camera.far = 3000.0 # laut sampai 3000 m + fog, biar horizon bukan void
	add_child(camera)
	_update_camera()

func _process(delta: float) -> void:
	# Zoom halus (smoothing): distance mengejar target_distance, ~0.25 detik.
	# Selama bergerak, anchor dijaga supaya titik di bawah jari tidak geser.
	if absf(distance - target_distance) > 0.02:
		distance = lerpf(distance, target_distance, 1.0 - exp(-12.0 * delta))
		if absf(distance - target_distance) <= 0.05:
			distance = target_distance
		_update_camera()
		if zoom_anchor_valid:
			_apply_anchor()
	else:
		zoom_anchor_valid = false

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

func _clamp_target() -> void:
	target.x = clampf(target.x, -600.0, 600.0)
	target.z = clampf(target.z, -600.0, 600.0)

# ------------------------------------------------------------ zoom-to-cursor --

func _ray_to_terrain(screen_pos: Vector2) -> Vector3:
	# Ray-march dari kamera lewat titik layar ke terrain (fungsi tinggi).
	# Fallback: bidang datar setinggi target kamera (kalau ray ke langit).
	if camera == null or world == null:
		return target
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var step: float = 6.0
	var t: float = 0.0
	var prev_p: Vector3 = origin
	var prev_above: float = origin.y - world.get_height_at(origin.x, origin.z)
	while t < 1200.0:
		t += step
		var p: Vector3 = origin + dir * t
		var above: float = p.y - world.get_height_at(p.x, p.z)
		if above <= 0.0:
			# Biseksi 6x antara prev_p (di atas) dan p (di bawah).
			var lo: Vector3 = prev_p
			var hi: Vector3 = p
			for i in range(6):
				var mid: Vector3 = (lo + hi) * 0.5
				if mid.y - world.get_height_at(mid.x, mid.z) > 0.0:
					lo = mid
				else:
					hi = mid
			return (lo + hi) * 0.5
		prev_p = p
		prev_above = above
	var plane := Plane(Vector3.UP, world.get_height_at(target.x, target.z))
	var hit = plane.intersects_ray(origin, dir)
	if hit != null:
		return hit
	return target

func _plane_point(screen_pos: Vector2) -> Vector3:
	# Titik di bidang datar setinggi target — stabil buat pan.
	if camera == null or world == null:
		return target
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var plane := Plane(Vector3.UP, world.get_height_at(target.x, target.z))
	var hit = plane.intersects_ray(origin, dir)
	if hit != null:
		return hit
	return target

func _begin_anchor(screen_pos: Vector2) -> void:
	zoom_anchor = _ray_to_terrain(screen_pos)
	zoom_anchor_screen = screen_pos
	zoom_anchor_valid = true

func _apply_anchor() -> void:
	# Anchor harus tetap di bawah jari: geser target sebesar selisih
	# titik terrain yang sekarang ada di bawah titik layar yang sama.
	if not zoom_anchor_valid:
		return
	var now: Vector3 = _ray_to_terrain(zoom_anchor_screen)
	target += zoom_anchor - now
	_clamp_target()
	_update_camera()

func _zoom_toward(screen_pos: Vector2, factor: float) -> void:
	# factor < 1 = zoom in, > 1 = zoom out. Anchor di titik layar itu.
	_begin_anchor(screen_pos)
	target_distance = clampf(target_distance * factor, min_distance, max_distance)

# ------------------------------------------------------------------- input ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Event mouse hasil emulasi touch diabaikan — touch ditangani jalurnya sendiri.
		if not _touches.is_empty():
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_toward(mb.position, 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_toward(mb.position, 1.0 / 0.9)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed and mb.double_click and not select_mode:
				_zoom_toward(mb.position, 0.5)
	elif event is InputEventMouseMotion and _dragging:
		if not _touches.is_empty():
			return
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.005
		pitch = clampf(pitch + mm.relative.y * 0.003, 0.35, 1.35)
		zoom_anchor_valid = false
		_update_camera()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
			# Double-tap = zoom in ke titik tap (kecuali mode Spawn aktif).
			var now_msec: int = Time.get_ticks_msec()
			if not select_mode and now_msec - _last_tap_msec < 350 and st.position.distance_to(_last_tap_pos) < 50.0:
				_zoom_toward(st.position, 0.5)
				_last_tap_msec = 0
			else:
				_last_tap_msec = now_msec
				_last_tap_pos = st.position
			_pinch_active = false
		else:
			_touches.erase(st.index)
			if _touches.size() < 2:
				_pinch_active = false
				_last_touch_distance = 0.0
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			yaw -= sd.relative.x * 0.006
			pitch = clampf(pitch + sd.relative.y * 0.004, 0.35, 1.35)
			zoom_anchor_valid = false
			_update_camera()
		elif _touches.size() == 2:
			var points: Array = _touches.values()
			var mid: Vector2 = ((points[0] as Vector2) + (points[1] as Vector2)) * 0.5
			var d: float = (points[0] as Vector2).distance_to(points[1] as Vector2)
			if not _pinch_active:
				# Gesture pinch baru: anchor di titik tengah 2 jari.
				_pinch_active = true
				_pinch_mid_last = mid
				_last_touch_distance = d
				_begin_anchor(mid)
			else:
				# Midpoint bergeser = pan sambil zoom.
				if d > 0.0 and _last_touch_distance > 0.0:
					var w_last: Vector3 = _plane_point(_pinch_mid_last)
					var w_now: Vector3 = _plane_point(mid)
					target += w_last - w_now
					_clamp_target()
					target_distance = clampf(target_distance * (_last_touch_distance / d), min_distance, max_distance)
					_pinch_mid_last = mid
					_last_touch_distance = d
					_update_camera()
					_apply_anchor()
	elif event is InputEventMagnifyGesture:
		# Diabaikan saat pinch 2 jari aktif — pinch sudah ditangani lewat
		# ScreenDrag (kalau tidak, zoom jadi dobel).
		if _pinch_active or _touches.size() >= 2:
			return
		var mg := event as InputEventMagnifyGesture
		_zoom_toward(mg.position, 1.0 / mg.factor)

func focus_on(pos: Vector3) -> void:
	target = pos
	_clamp_target()
	_update_camera()
