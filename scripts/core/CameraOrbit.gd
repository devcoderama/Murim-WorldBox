extends Node3D
class_name CameraOrbit
## Fase 0 — Kamera orbit 3D untuk HP & editor.
## Geser 1 jari / drag mouse = putar, pinch / wheel = zoom, geser 2 jari = geser target.
##
## Model zoom (diambil dari Game-WorldBox, repo devcoderama/Game-WorldBox):
## kamera = titik tengah (target) + jarak. Zoom-to-cursor dihitung ATOMIK
## ala zoomStep Game-WorldBox: titik dunia di bawah kursor dihitung SEBELUM
## zoom, jarak diubah, target digeser SEKALI supaya titik itu tetap di bawah
## kursor. Tanpa smoothing per-frame (Hotfix v0.1.7): smoothing + koreksi
## anchor tiap frame = feedback loop — ray-march terkuantisasi + clamp-Y
## kamera saling kejar, hasilnya loncat. Pinch: referensi tunggal saat
## gesture mulai (titik dunia di bawah midpoint + jarak jari + jarak kamera),
## tiap frame dihitung ulang dari referensi itu, tanpa akumulasi.
## Ray-march langkah adaptif (kecil dekat, besar jauh) + TIDAK ADA fallback
## bidang buat anchor: ray yang miss (langit / grazing) = tahan target,
## jangan pernah teleport ke tengah.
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
var input_blocked: bool = false # true saat mode Peta Jauh — input 3D dimatikan total

var _dragging: bool = false
var _touches: Dictionary = {}
var _touch_started: Dictionary = {} # jari yang tekan-nya terlihat di 3D
var _pinch_active: bool = false
var _pinch_anchor: Vector3 = Vector3.ZERO # titik dunia di bawah midpoint saat pinch mulai
var _pinch_dist: float = 0.0 # jarak antar jari saat pinch mulai
var _pinch_distance: float = 70.0 # jarak kamera saat pinch mulai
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

func reset_touch_state() -> void:
	# Dipanggil saat pindah mode peta <-> 3D: jari yang masih menekan adalah
	# milik gesture lama — drag lanjutannya tidak boleh memutar kamera atau
	# memakai anchor pinch yang sudah basi.
	_touches.clear()
	_touch_started.clear()
	_pinch_active = false
	_pinch_dist = 0.0

# ------------------------------------------------------------ zoom-to-cursor --

func _try_ray_to_terrain(screen_pos: Vector2) -> Vector3:
	# Ray-march dari kamera lewat titik layar ke terrain (fungsi tinggi).
	# Langkah ADAPTIF: 1 m di dekat kamera, membesar sampai 6 m jauh-jauh —
	# langkah tetap 6 m bisa melompati punggungan saat ray grazing (titik
	# layar atas / jarak jauh), lalu jatuh ke fallback dan anchor mendarat
	# di tengah peta (bug lingkaran -> X).
	# Return Vector3.INF kalau ray tidak kena terrain (langit): pemanggil
	# WAJIB menangani miss — JANGAN PERNAH pakai fallback bidang/tengah
	# buat anchor.
	if camera == null or world == null:
		return Vector3.INF
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var t: float = 0.0
	var prev_p: Vector3 = origin
	while t < 2000.0:
		var step: float = clampf(1.0 + t * 0.01, 1.0, 6.0)
		t += step
		var p: Vector3 = origin + dir * t
		var above: float = p.y - world.get_height_at(p.x, p.z)
		if above <= 0.0:
			# Biseksi 8x antara prev_p (di atas) dan p (di bawah).
			var lo: Vector3 = prev_p
			var hi: Vector3 = p
			for i in range(8):
				var mid: Vector3 = (lo + hi) * 0.5
				if mid.y - world.get_height_at(mid.x, mid.z) > 0.0:
					lo = mid
				else:
					hi = mid
			return (lo + hi) * 0.5
		prev_p = p
	return Vector3.INF

func _begin_anchor(screen_pos: Vector2) -> bool:
	# Simpan titik dunia di bawah kursor sebagai anchor zoom.
	# Return false kalau ray miss (langit) — zoom tetap jalan tapi tanpa
	# koreksi anchor (zoom ke target sekarang, bukan teleport ke tengah).
	var p: Vector3 = _try_ray_to_terrain(screen_pos)
	if p == Vector3.INF:
		zoom_anchor_valid = false
		return false
	zoom_anchor = p
	zoom_anchor_screen = screen_pos
	zoom_anchor_valid = true
	return true

func _apply_anchor() -> void:
	# Anchor harus tetap di bawah jari: geser target sebesar selisih
	# titik terrain yang sekarang ada di bawah titik layar yang sama.
	# Dipanggil SEKALI per event zoom — kalau ray miss, target TIDAK
	# digeser (bukan teleport ke tengah).
	if not zoom_anchor_valid:
		return
	var now: Vector3 = _try_ray_to_terrain(zoom_anchor_screen)
	if now == Vector3.INF:
		return
	target += zoom_anchor - now
	_clamp_target()
	_update_camera()

func _zoom_toward(screen_pos: Vector2, factor: float) -> void:
	# factor < 1 = zoom in, > 1 = zoom out. Anchor di titik layar itu.
	# Dipakai wheel & double-tap. ATOMIK ala Game-WorldBox zoomStep:
	# jarak diubah seketika + koreksi anchor sekali — tanpa lerp per-frame.
	# (Lerp 0,25 dtk + koreksi anchor tiap frame = feedback loop yang
	# bikin zoom loncat; lihat Hotfix v0.1.7.)
	var anchor_ok: bool = _begin_anchor(screen_pos)
	var new_distance: float = clampf(target_distance * factor, min_distance, max_distance)
	distance = new_distance
	target_distance = new_distance
	_update_camera()
	if anchor_ok:
		_apply_anchor()

func _start_pinch() -> void:
	# Referensi pinch (ala Game-WorldBox pinchInfo): titik dunia di bawah
	# midpoint + jarak jari + jarak kamera, semua saat gesture MULAI.
	if _touches.size() < 2:
		return
	var points: Array = _touches.values()
	var mid: Vector2 = ((points[0] as Vector2) + (points[1] as Vector2)) * 0.5
	var hit: Vector3 = _try_ray_to_terrain(mid)
	if hit == Vector3.INF:
		# Midpoint di atas langit — pakai titik target (tengah layar) jadi
		# anchor, pinch tetap jalan sebagai zoom-ke-tengah, bukan miss.
		if world != null:
			_pinch_anchor = Vector3(target.x, world.get_height_at(target.x, target.z), target.z)
		else:
			_pinch_anchor = target
	else:
		_pinch_anchor = hit
	_pinch_dist = (points[0] as Vector2).distance_to(points[1] as Vector2)
	_pinch_distance = distance
	_pinch_active = true
	zoom_anchor_valid = false

func _pinch_frame(mid: Vector2, d: float) -> void:
	# Tiap frame dihitung ulang dari referensi awal — midpoint bergeser =
	# pan, jari merenggang = zoom in. Tidak ada akumulasi, tidak ada
	# koreksi ganda, jadi tidak loncat. Kalau ray midpoint miss, tahan
	# target frame ini (jangan teleport) — frame berikut bisa kena lagi.
	if d <= 0.0 or _pinch_dist <= 0.0:
		return
	distance = clampf(_pinch_distance * (_pinch_dist / d), min_distance, max_distance)
	target_distance = distance
	_update_camera()
	var now: Vector3 = _try_ray_to_terrain(mid)
	if now == Vector3.INF:
		return
	target += _pinch_anchor - now
	_clamp_target()
	_update_camera()

func _end_pinch() -> void:
	if _pinch_active:
		_pinch_active = false
		target_distance = distance
	_pinch_dist = 0.0

# ------------------------------------------------------------------- input ---

func _unhandled_input(event: InputEvent) -> void:
	# FIREWALL INPUT (Hotfix v0.1.7): saat mode Peta Jauh, SEMUA input 3D
	# mati — PixelMap sudah menangani eventnya sendiri + menandainya
	# handled, tapi sabuk pengaman kedua ini menutup jalur kalau ada event
	# yang lolos (tanpa ini, pinch di peta ikut menggerakkan kamera 3D di
	# background sampai distance < 150 dan peta ketutup paksa ke tengah).
	if input_blocked:
		return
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
			_touch_started[st.index] = true
			if _touches.size() == 1:
				# Double-tap = zoom in ke titik tap (kecuali mode Spawn aktif).
				var now_msec: int = Time.get_ticks_msec()
				if not select_mode and now_msec - _last_tap_msec < 350 and st.position.distance_to(_last_tap_pos) < 50.0:
					_zoom_toward(st.position, 0.5)
					_last_tap_msec = 0
				else:
					_last_tap_msec = now_msec
					_last_tap_pos = st.position
			elif _touches.size() == 2:
				_start_pinch()
		else:
			_touches.erase(st.index)
			_touch_started.erase(st.index)
			if _touches.size() < 2:
				_end_pinch()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			# Jari yang sudah menekan SEBELUM masuk 3D (mis. lanjut cubit
			# dari Peta Jauh) tidak memutar kamera — drag-nya milik gesture lama.
			if not _touch_started.has(sd.index):
				return
			yaw -= sd.relative.x * 0.006
			pitch = clampf(pitch + sd.relative.y * 0.004, 0.35, 1.35)
			zoom_anchor_valid = false
			_update_camera()
		elif _touches.size() == 2:
			var points: Array = _touches.values()
			var mid: Vector2 = ((points[0] as Vector2) + (points[1] as Vector2)) * 0.5
			var d: float = (points[0] as Vector2).distance_to(points[1] as Vector2)
			if not _pinch_active:
				_start_pinch()
			else:
				_pinch_frame(mid, d)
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
