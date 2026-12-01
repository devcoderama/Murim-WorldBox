extends Control
class_name PixelMap
## Peta Jauh pixel ala WorldBox — tampil saat kamera zoom out melewati batas.
## Render 2D: 1 piksel = 1 tile 10 m, di-scale dengan filter nearest biar chunky.
## NPC = titik warna jubah, bambu = titik hijau tua, batu = titik abu-abu.
## Laut biru di sekeliling peta, kayak peta WorldBox.
## Scroll / cubit: zoom peta; zoom mentok ke dalam = balik ke 3D.
## Docs: roadmap/phase-0-prototype.md (Hotfix 2)

const TILES: int = 128
const TILE_METERS: float = 10.0
const MIN_ZOOM: float = 3.0
const MAX_ZOOM: float = 10.0
const OCEAN_COLOR := Color(0.16, 0.32, 0.62)

var game_manager: GameManager
var world: WorldGenerator
var map_texture: Texture2D
var map_zoom: float = 9.0
var map_offset: Vector2 = Vector2.ZERO
var hint_label: Label

var _redraw_timer: float = 0.0
var _hint_time: float = 0.0
var _hint_hidden: bool = false
var _touches: Dictionary = {}
var _touch_started: Dictionary = {} # jari yang tekan-nya terlihat di peta
var _pinch_active: bool = false
var _pinch_prev_dist: float = 0.0 # jarak antar jari di frame sebelumnya (zoom inkremental)

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	hint_label = Label.new()
	hint_label.text = "Peta Jauh — cubit buat zoom, ketuk 2x buat masuk 3D, seret buat geser"
	hint_label.anchor_left = 0.5
	hint_label.anchor_right = 0.5
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = -340
	hint_label.offset_right = 340
	hint_label.offset_top = -204
	hint_label.offset_bottom = -172
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 20)
	hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hint_label.add_theme_constant_override("shadow_offset_x", 2)
	hint_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(hint_label)
	var back := Button.new()
	back.text = "Lihat 3D"
	back.anchor_left = 1.0
	back.anchor_right = 1.0
	back.offset_left = -160
	back.offset_right = -16
	back.offset_top = 64
	back.offset_bottom = 116
	back.add_theme_font_size_override("font_size", 22)
	back.pressed.connect(_on_back_pressed)
	add_child(back)

func setup(gm: GameManager, w: WorldGenerator) -> void:
	game_manager = gm
	world = w
	_generate_map()

func _generate_map() -> void:
	# 1 piksel = 1 tile 10 m, dari data tile yang SAMA dengan terrain 3D
	# (tinggi + biome + air) — jadi peta dan 3D tidak bisa beda.
	var img := Image.create(TILES, TILES, false, Image.FORMAT_RGB8)
	var half: float = TILES * TILE_METERS * 0.5
	for ty in range(TILES):
		for tx in range(TILES):
			var wx: float = -half + (float(tx) + 0.5) * TILE_METERS
			var wz: float = -half + (float(ty) + 0.5) * TILE_METERS
			img.set_pixel(tx, ty, world.tile_color(wx, wz))
	map_texture = ImageTexture.create_from_image(img)

func screen_point_to_world(screen_pos: Vector2) -> Vector3:
	# Titik dunia di bawah satu titik layar peta — dipakai zoom-to-cursor
	# (Tugas B): keluar mode peta langsung ke titik yang dicubit.
	var tile: Vector2 = (screen_pos - map_offset) / map_zoom
	var half: float = TILES * TILE_METERS * 0.5
	var wx: float = clampf(tile.x * TILE_METERS - half, -600.0, 600.0)
	var wz: float = clampf(tile.y * TILE_METERS - half, -600.0, 600.0)
	var wy: float = 0.0
	if world != null:
		wy = world.get_height_at(wx, wz)
	return Vector3(wx, wy, wz)

func screen_center_world() -> Vector3:
	return screen_point_to_world(get_viewport_rect().size * 0.5)

func _reset_hint() -> void:
	# Hint kontrol muncul lagi tiap masuk mode peta, lalu hilang sendiri.
	_hint_time = 0.0
	_hint_hidden = false
	if hint_label != null:
		hint_label.visible = true
		hint_label.modulate.a = 1.0

func center_map() -> void:
	# Peta muat lebar layar, di tengah; laut biru mengisi sisanya.
	var vp: Vector2 = get_viewport_rect().size
	map_zoom = clampf(vp.x / float(TILES), MIN_ZOOM, MAX_ZOOM)
	var map_size: Vector2 = Vector2(TILES, TILES) * map_zoom
	map_offset = (vp - map_size) * 0.5
	_reset_hint()
	queue_redraw()

func center_on_world(world_pos: Vector3, zoom: float) -> void:
	# Buka peta dengan satu titik dunia TEPAT di tengah layar — dipakai saat
	# masuk dari 3D supaya titik yang sedang dilihat tidak hilang (sebelumnya
	# center_map() selalu membuka peta utuh di tengah). Kebalikan persis dari
	# screen_point_to_world(): titik itu harus kembali ke tengah layar.
	map_zoom = clampf(zoom, MIN_ZOOM, MAX_ZOOM)
	var half: float = TILES * TILE_METERS * 0.5
	var tile: Vector2 = Vector2((world_pos.x + half) / TILE_METERS, (world_pos.z + half) / TILE_METERS)
	map_offset = get_viewport_rect().size * 0.5 - tile * map_zoom
	_reset_hint()
	queue_redraw()

func _hide_hint() -> void:
	# Gesture pertama = pemain sudah paham kontrol → hint mulai memudar.
	if _hint_hidden:
		return
	_hint_time = 5.0

func _world_to_map(p: Vector3) -> Vector2:
	var half: float = TILES * TILE_METERS * 0.5
	return map_offset + Vector2((p.x + half) / TILE_METERS, (p.z + half) / TILE_METERS) * map_zoom

func _draw_tile_dot(pos: Vector3, color: Color, frac: float) -> void:
	var s: Vector2 = _world_to_map(pos)
	var d: float = map_zoom * frac
	draw_rect(Rect2(s - Vector2(d, d) * 0.5, Vector2(d, d)), color)

func _draw() -> void:
	if map_texture == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), OCEAN_COLOR)
	draw_texture_rect(map_texture, Rect2(map_offset, Vector2(TILES, TILES) * map_zoom), false)
	if world != null:
		for r in world.rock_positions:
			_draw_tile_dot(r, Color(0.45, 0.45, 0.45), 0.45)
		for b in world.bamboo_positions:
			_draw_tile_dot(b, Color(0.15, 0.45, 0.15), 0.6)
	if game_manager != null:
		for npc in game_manager.npcs:
			var p: Vector3 = (npc as Node3D).global_position
			var s: Vector2 = _world_to_map(p)
			var r: float = maxf(2.5, map_zoom * 0.4)
			draw_circle(s, r, (npc as Pendekar).robe_color)
			draw_arc(s, r, 0.0, TAU, 12, Color(1, 1, 1, 0.8), 1.0)

func _process(delta: float) -> void:
	if not visible:
		return
	# Hint hilang otomatis setelah 5 detik (fade 0.5 detik).
	if not _hint_hidden and hint_label != null:
		_hint_time += delta
		if _hint_time > 5.0:
			hint_label.modulate.a = maxf(0.0, 1.0 - (_hint_time - 5.0) / 0.5)
			if hint_label.modulate.a <= 0.0:
				hint_label.visible = false
				_hint_hidden = true
	# NPC jalan terus — gambar ulang 4x/detik biar titiknya ikut gerak.
	_redraw_timer += delta
	if _redraw_timer >= 0.25:
		_redraw_timer = 0.0
		queue_redraw()

func _zoom_at(cursor: Vector2, factor: float) -> void:
	_hide_hint()
	# Zoom mentok ke dalam = balik ke tampilan 3D, fokus ke titik kursor
	# (zoom-to-cursor, Tugas B) — bukan ke tengah layar.
	if factor > 1.0 and map_zoom * factor >= MAX_ZOOM:
		if game_manager != null:
			game_manager.exit_map_mode(cursor)
		return
	var before: Vector2 = (cursor - map_offset) / map_zoom
	map_zoom = clampf(map_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	map_offset = cursor - before * map_zoom
	queue_redraw()

func reset_touch_state() -> void:
	# Dipanggil saat pindah mode peta <-> 3D: jari yang masih menekan adalah
	# milik gesture lama — jangan pakai referensi pinch yang sudah basi.
	_touches.clear()
	_touch_started.clear()
	_pinch_active = false
	_pinch_prev_dist = 0.0

func _start_pinch() -> void:
	# Awal gesture: simpan jarak jari sebagai referensi frame pertama.
	# Zoom dihitung INKREMENTAL per frame (bukan rasio dari referensi
	# awal): tiap frame zoom dikali renggang frame itu dibagi renggang
	# frame lalu — jadi cubit yang mulai dari jari lebar pun tetap nambah
	# zoom, dan cubit ulang selalu lanjut dari zoom sekarang. Sebelumnya
	# (referensi awal): keluar ke 3D butuh renggang 2,5x dalam SATU
	# gesture dari zoom buka 5,6 ke MAX 14 — di HP hampir mustahil kalau
	# jari mulai lebar (laporan Rams v0.1.8: "gabisa di zoom mentok").
	if _touches.size() < 2:
		return
	var pts: Array = _touches.values()
	_pinch_prev_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
	_pinch_active = true
	_hide_hint()

func _pinch_frame(mid: Vector2, d: float) -> void:
	# Zoom inkremental: faktor = renggang sekarang / renggang frame lalu.
	# Titik di bawah midpoint dipertahankan (mid geser = pan, jari
	# merenggang = zoom in) — sama seperti _zoom_at, tapi per frame.
	if d <= 0.0 or _pinch_prev_dist <= 0.0:
		_pinch_prev_dist = d
		return
	var factor: float = d / _pinch_prev_dist
	_pinch_prev_dist = d
	# Zoom mentok ke dalam = balik ke 3D, fokus ke midpoint yang sekarang
	# (tile di bawah jari — danau tetap danau, bukan tengah peta).
	# Exit langsung di frame yang sama saat target melewati MAX.
	if factor > 1.0 and map_zoom * factor >= MAX_ZOOM:
		if game_manager != null:
			game_manager.exit_map_mode(mid)
		_pinch_active = false
		return
	var before: Vector2 = (mid - map_offset) / map_zoom
	map_zoom = clampf(map_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	map_offset = mid - before * map_zoom
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	# Touch ditangani langsung (ScreenTouch/ScreenDrag), BUKAN lewat emulasi
	# mouse + MagnifyGesture: emulasi mouse ikut menggeser peta saat pinch
	# (bug v0.1.5 — danau geser dari bawah jari, zoom malah buka tengah peta).
	# FIREWALL INPUT (Hotfix v0.1.7): tiap event yang ditangani di sini WAJIB
	# set_input_as_handled() — kalau tidak, event yang sama diteruskan ke
	# _unhandled_input dan CameraOrbit ikut mencubit/memutar di background:
	# pinch 3D itu menurunkan distance < 150 sehingga GameManager keluar
	# mode peta TANPA fokus (= tengah layar, tanda X). mouse_filter = STOP
	# saja TIDAK cukup — STOP cuma menahan control di bawah, bukan
	# _unhandled_input.
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			# Ketuk 2x di satu titik = langsung masuk 3D di titik itu
			# (jalan pintas kalau cubit terasa berat di HP).
			if st.double_tap:
				if game_manager != null:
					game_manager.exit_map_mode(st.position)
				get_viewport().set_input_as_handled()
				return
			_touches[st.index] = st.position
			_touch_started[st.index] = true
			if _touches.size() == 2:
				_start_pinch()
		else:
			_touches.erase(st.index)
			_touch_started.erase(st.index)
			if _touches.size() < 2:
				_pinch_active = false
				_pinch_prev_dist = 0.0
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			# Jari yang sudah menekan SEBELUM masuk peta (lanjut cubit dari
			# 3D) tidak menggeser peta — drag-nya milik gesture lama.
			if not _touch_started.has(sd.index):
				return
			_hide_hint()
			map_offset += sd.relative
			queue_redraw()
		elif _touches.size() == 2:
			var pts: Array = _touches.values()
			var mid: Vector2 = ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5
			var d: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if not _pinch_active:
				_start_pinch()
			else:
				_pinch_frame(mid, d)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		# Touch di HP diemulasi jadi mouse — abaikan saat ada jari aktif.
		if not _touches.is_empty():
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(mb.position, 1.15)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(mb.position, 1.0 / 1.15)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if not _touches.is_empty():
			return
		var mm := event as InputEventMouseMotion
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_hide_hint()
			map_offset += mm.relative
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		# Fallback trackpad — diabaikan saat pinch sentuh aktif (zoom dobel).
		if _pinch_active or _touches.size() >= 2:
			return
		var mg := event as InputEventMagnifyGesture
		_zoom_at(mg.position, mg.factor)
		get_viewport().set_input_as_handled()

func _on_back_pressed() -> void:
	if game_manager != null:
		game_manager.exit_map_mode()
