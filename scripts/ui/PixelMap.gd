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
const MAX_ZOOM: float = 14.0
const OCEAN_COLOR := Color(0.16, 0.32, 0.62)

var game_manager: GameManager
var world: WorldGenerator
var map_texture: Texture2D
var map_zoom: float = 9.0
var map_offset: Vector2 = Vector2.ZERO

var _redraw_timer: float = 0.0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	var hint := Label.new()
	hint.text = "Peta Jauh — scroll / cubit buat zoom, seret buat geser"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -340
	hint.offset_right = 340
	hint.offset_top = -204
	hint.offset_bottom = -172
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	add_child(hint)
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
	# 1 piksel = 1 tile 10 m, di-sample dari noise yang sama dengan terrain 3D.
	var img := Image.create(TILES, TILES, false, Image.FORMAT_RGB8)
	var half: float = TILES * TILE_METERS * 0.5
	for ty in range(TILES):
		for tx in range(TILES):
			var wx: float = -half + (float(tx) + 0.5) * TILE_METERS
			var wz: float = -half + (float(ty) + 0.5) * TILE_METERS
			img.set_pixel(tx, ty, world.color_for_height(world.get_height_at(wx, wz), wx, wz))
	map_texture = ImageTexture.create_from_image(img)

func screen_center_world() -> Vector3:
	# Titik dunia yang lagi di tengah layar peta — ini yang dibuka di 3D
	# pas keluar dari mode peta (biar zoom ke danau beneran buka danau).
	var center: Vector2 = get_viewport_rect().size * 0.5
	var tile: Vector2 = (center - map_offset) / map_zoom
	var half: float = TILES * TILE_METERS * 0.5
	var wx: float = clampf(tile.x * TILE_METERS - half, -600.0, 600.0)
	var wz: float = clampf(tile.y * TILE_METERS - half, -600.0, 600.0)
	var wy: float = 0.0
	if world != null:
		wy = world.get_height_at(wx, wz)
	return Vector3(wx, wy, wz)

func center_map() -> void:
	# Peta muat lebar layar, di tengah; laut biru mengisi sisanya.
	var vp: Vector2 = get_viewport_rect().size
	map_zoom = clampf(vp.x / float(TILES), MIN_ZOOM, MAX_ZOOM)
	var map_size: Vector2 = Vector2(TILES, TILES) * map_zoom
	map_offset = (vp - map_size) * 0.5
	queue_redraw()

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
		for w in world.water_discs:
			var c: Vector2 = _world_to_map(Vector3(w.x, 0.0, w.y))
			draw_circle(c, w.z / TILE_METERS * map_zoom, Color(0.20, 0.50, 0.80))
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
	# NPC jalan terus — gambar ulang 4x/detik biar titiknya ikut gerak.
	_redraw_timer += delta
	if _redraw_timer >= 0.25:
		_redraw_timer = 0.0
		queue_redraw()

func _zoom_at(cursor: Vector2, factor: float) -> void:
	# Zoom mentok ke dalam = balik ke tampilan 3D.
	if factor > 1.0 and map_zoom >= MAX_ZOOM:
		if game_manager != null:
			game_manager.exit_map_mode()
		return
	var before: Vector2 = (cursor - map_offset) / map_zoom
	map_zoom = clampf(map_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	map_offset = cursor - before * map_zoom
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	# Touch di HP juga masuk sebagai event mouse (emulasi), jadi cukup
	# tangani jalur mouse + MagnifyGesture buat cubit.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(mb.position, 1.15)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(mb.position, 1.0 / 1.15)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			map_offset += mm.relative
			queue_redraw()
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		_zoom_at(get_viewport_rect().size * 0.5, mg.factor)

func _on_back_pressed() -> void:
	if game_manager != null:
		game_manager.exit_map_mode()
