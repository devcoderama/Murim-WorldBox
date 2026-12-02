class_name MapCamera
extends Camera2D

## Murim-WorldBox 2D — kamera (PORT_SPEC §3–§4).
## SATU kamera kontinu, TANPA mode/ambang/exit (pola 3D TIDAK dibawa).
## - Zoom ATOMIK: set langsung, tanpa lerp/tween/smoothing.
## - Pinch referensi-sekali: saat jari ke-2 turun simpan SEKALI
##   jarak awal + midpoint dunia + zoom awal; tiap frame
##   zoom = zoom_awal * (jarak_skrg / max(20, jarak_awal)),
##   titik dunia di bawah midpoint dipertahankan. Lepas bila < 2 jari.
## - Drag pan 1 jari HANYA saat pan_mode aktif atau tombol tengah mouse
##   (spec §4: pointer 1 jari tanpa pan = melukis tool).
## - Wheel: 1 notch = x1.212 (exp(0.192)), anchor = kursor.
## - Tombol +/-: x1.45. Keyboard: +/= x1.3, - x1/1.3, 0 reset,
##   panah geser 40/zoom_web. Dblclick x1.8 (Shift = 1/1.8).
## - Clamp ke batas dunia (margin mx=90, my=70); recenter ke tengah
##   dunia saat zoom minimum.
## Input lewat _unhandled_input supaya klik di HUD (Control) tidak
## ikut menggerakkan kamera.
##
## CATATAN: Camera2D bawaan sudah punya setter set_zoom(Vector2).
## Kontrak spec §13 memakai set_zoom(z: float). Override ini memakai
## parameter tak-bertipe (menerima float dari pemanggil spec MAUPUN
## Vector2 dari engine saat properti zoom ditulis), dan semua penulisan
## zoom internal lewat _set_zoom_raw() -> super.set_zoom() supaya
## tidak terjadi rekursi setter.

const WORLD_W: float = 1152.0 # TW=144 tile * CELL=8
const WORLD_H: float = 768.0 # TH=96 tile * CELL=8
const WORLD_CENTER: Vector2 = Vector2(576.0, 384.0)
const MARGIN_X: float = 90.0
const MARGIN_Y: float = 70.0
const ZOOM_MAX_MULT: float = 7.0
const PINCH_MIN_DIST: float = 20.0
const WHEEL_FACTOR: float = 1.212 # exp(0.192) per notch wheel
const BUTTON_FACTOR: float = 1.45
const KEY_FACTOR: float = 1.3
const DBLCLICK_FACTOR: float = 1.8
const PAN_STEP: float = 40.0 # unit dunia per tekan panah, dibagi zoom_web

# Zoom fit dihitung dari viewport nyata (720x1280 -> 0.625).
var zoom_fit: float = 0.625
var zoom_min: float = 0.625
var zoom_max: float = 4.375

## Bila true, drag 1 jari / klik-kiri menggeser peta (bukan melukis).
## Diatur tombol "Geser" di HUD.
var pan_mode: bool = false

var _touches: Dictionary = {} # id jari -> posisi layar (px)
var _pinch_dist0: float = 0.0
var _pinch_mid_world: Vector2 = Vector2.ZERO
var _pinch_zoom0: float = 1.0
var _pinching: bool = false
var _panning: bool = false
var _last_pan_px: Vector2 = Vector2.ZERO


func _ready() -> void:
	make_current()
	_recompute_fit()
	position = WORLD_CENTER
	_set_zoom_raw(Vector2(zoom_fit, zoom_fit))
	get_viewport().size_changed.connect(_on_viewport_resized)
	_emit_zoom()


func _on_viewport_resized() -> void:
	_recompute_fit()
	clamp_cam()
	_emit_zoom()


func _recompute_fit() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	zoom_fit = minf(vp.x / WORLD_W, vp.y / WORLD_H)
	zoom_min = zoom_fit
	zoom_max = zoom_fit * ZOOM_MAX_MULT
	_set_zoom_raw(Vector2(clampf(zoom.x, zoom_min, zoom_max), clampf(zoom.x, zoom_min, zoom_max)))


## Penulisan zoom mentah (langsung ke setter bawaan, tanpa logika kamera).
func _set_zoom_raw(zv: Vector2) -> void:
	super.set_zoom(zv)


## --- API kontrak spec §13 (z = zoom Godot) ---

@warning_ignore("native_method_override")
func set_zoom(z) -> void:
	var zv: Vector2 = Vector2(z, z) if z is float or z is int else (z as Vector2)
	zv.x = clampf(zv.x, zoom_min, zoom_max)
	zv.y = zv.x
	_set_zoom_raw(zv)
	_recenter_if_min()
	clamp_cam()
	_emit_zoom()


func zoom_step(factor: float, anchor_px: Vector2 = Vector2.INF) -> void:
	var anchor_world: Vector2 = Vector2.ZERO
	var has_anchor: bool = anchor_px != Vector2.INF
	if has_anchor:
		anchor_world = screen_to_world(anchor_px)
	var new_z: float = clampf(zoom.x * factor, zoom_min, zoom_max)
	_set_zoom_raw(Vector2(new_z, new_z))
	if has_anchor:
		var vp: Vector2 = get_viewport_rect().size
		position = anchor_world - (anchor_px - vp * 0.5) / zoom.x
	_recenter_if_min()
	clamp_cam()
	_emit_zoom()


func reset_zoom() -> void:
	_set_zoom_raw(Vector2(zoom_fit, zoom_fit))
	position = WORLD_CENTER
	clamp_cam()
	_emit_zoom()


## Zoom skala web 1..7 (dipakai HUD persen + ambang label).
func web_zoom() -> float:
	if zoom_fit <= 0.0:
		return 1.0
	return zoom.x / zoom_fit


func screen_to_world(screen_px: Vector2) -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	return position + (screen_px - vp * 0.5) / zoom.x


func world_to_screen(world_px: Vector2) -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	return (world_px - position) * zoom.x + vp * 0.5


func clamp_cam() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var half: Vector2 = vp / (2.0 * zoom.x)
	if half.x >= WORLD_W * 0.5:
		position.x = WORLD_W * 0.5
	else:
		position.x = clampf(position.x, half.x - MARGIN_X, WORLD_W - half.x + MARGIN_X)
	if half.y >= WORLD_H * 0.5:
		position.y = WORLD_H * 0.5
	else:
		position.y = clampf(position.y, half.y - MARGIN_Y, WORLD_H - half.y + MARGIN_Y)


func _recenter_if_min() -> void:
	if zoom.x <= zoom_min * 1.001:
		position = WORLD_CENTER


func _emit_zoom() -> void:
	var game: Node = get_node_or_null("/root/Game")
	if game != null and game.has_signal("zoom_changed"):
		game.emit_signal("zoom_changed", web_zoom())


## --- Input (hanya _unhandled_input: klik HUD tidak sampai ke sini) ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventKey:
		_handle_key(event as InputEventKey)


func _handle_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		_touches[ev.index] = ev.position
		if _touches.size() == 2:
			# Jari ke-2 turun: simpan referensi SEKALI (jangan re-referensi).
			_panning = false
			var pts: Array = _touches.values()
			var p0: Vector2 = pts[0]
			var p1: Vector2 = pts[1]
			_pinch_dist0 = p0.distance_to(p1)
			_pinch_mid_world = screen_to_world((p0 + p1) * 0.5)
			_pinch_zoom0 = zoom.x
			_pinching = true
	else:
		_touches.erase(ev.index)
		if _touches.size() < 2:
			_pinching = false
		if _touches.is_empty():
			_panning = false


func _handle_drag(ev: InputEventScreenDrag) -> void:
	if not _touches.has(ev.index):
		return
	_touches[ev.index] = ev.position
	if _pinching and _touches.size() == 2:
		var pts: Array = _touches.values()
		var p0: Vector2 = pts[0]
		var p1: Vector2 = pts[1]
		var dist_now: float = p0.distance_to(p1)
		var mid_px: Vector2 = (p0 + p1) * 0.5
		var new_z: float = clampf(_pinch_zoom0 * (dist_now / maxf(PINCH_MIN_DIST, _pinch_dist0)), zoom_min, zoom_max)
		_set_zoom_raw(Vector2(new_z, new_z))
		var vp: Vector2 = get_viewport_rect().size
		position = _pinch_mid_world - (mid_px - vp * 0.5) / zoom.x
		_recenter_if_min()
		clamp_cam()
		_emit_zoom()
		return
	if pan_mode and _touches.size() == 1:
		# Pan 1 jari hanya saat pan_mode (spec §4).
		position -= ev.relative / zoom.x
		clamp_cam()


func _handle_mouse_button(ev: InputEventMouseButton) -> void:
	match ev.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if ev.pressed:
				zoom_step(WHEEL_FACTOR, ev.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if ev.pressed:
				zoom_step(1.0 / WHEEL_FACTOR, ev.position)
		MOUSE_BUTTON_MIDDLE:
			_panning = ev.pressed
			_last_pan_px = ev.position
		MOUSE_BUTTON_LEFT:
			if ev.pressed:
				if ev.double_click:
					zoom_step(DBLCLICK_FACTOR if not ev.shift_pressed else 1.0 / DBLCLICK_FACTOR, ev.position)
				elif pan_mode:
					_panning = true
					_last_pan_px = ev.position
			else:
				_panning = false


func _handle_mouse_motion(ev: InputEventMouseMotion) -> void:
	if not _panning:
		return
	var middle_held: bool = (ev.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0
	var left_held: bool = (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if middle_held or (pan_mode and left_held):
		position -= ev.relative / zoom.x
		clamp_cam()


func _handle_key(ev: InputEventKey) -> void:
	if not ev.pressed or ev.echo:
		return
	match ev.keycode:
		KEY_EQUAL, KEY_PLUS:
			zoom_step(KEY_FACTOR)
		KEY_MINUS:
			zoom_step(1.0 / KEY_FACTOR)
		KEY_0:
			reset_zoom()
		KEY_LEFT:
			position.x -= PAN_STEP / web_zoom()
			clamp_cam()
		KEY_RIGHT:
			position.x += PAN_STEP / web_zoom()
			clamp_cam()
		KEY_UP:
			position.y -= PAN_STEP / web_zoom()
			clamp_cam()
		KEY_DOWN:
			position.y += PAN_STEP / web_zoom()
			clamp_cam()
