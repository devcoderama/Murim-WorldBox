# ============================================================
# Murim-WorldBox Godot 2D — scripts/render/tile_renderer.gd
# class_name TileRenderer — gambar tanah (Ground di Main).
#
# PILIHAN RENDER (brief menyerahkan pilihan ke builder):
# custom draw _draw() + SATU ImageTexture dunia yang di-bake
# sekali saat generate — setara pendekatan web (tileCanvas yang
# di-bake dari drawTile, lalu di-blit per frame). BUKAN TileMapLayer:
# tile 8x8 dengan detail prosedural per-tile (segitiga hutan,
# tudung salju gunung, kilau air, rumput, overlay api/jalan/
# ladang/abu/banjir/salju musiman) tidak pas dipetakan ke atlas
# TileMap tanpa kehilangan variasi shade; bake penuh juga lebih
# murah (1 blit per frame, culling lewat src_rect).
#
# Per frame yang digambar hanya area terlihat (+ tint provinsi
# radial, zoom web < 1.6). Perubahan satu tile (tool dewa / api)
# hanya mewarnai ulang 8x8 tile itu di Image lalu texture.update().
# Animasi air 2 frame (web LOD>=1) TIDAK di-bake di Fase 1 —
# dicatat untuk world_renderer (Builder 4, LOD detail 16x16).
# ============================================================
class_name TileRenderer
extends Node2D

## Ukuran dunia dalam px (World.TW*CELL x World.TH*CELL).
const WORLD_W_PX: int = 1152
const WORLD_H_PX: int = 768
## Zoom Godot saat peta pas-lebar di viewport 720x1280
## (PORT_SPEC §3: zoom_fit = min(720/1152, 1280/768) = 0.625).
const ZOOM_FIT_FALLBACK: float = 0.625

var world: World = null
var _image: Image = null
var _texture: ImageTexture = null
## Tekstur gradient radial putih (alpha 1 -> 0) untuk tint provinsi.
var _gradient_tex: ImageTexture = null
## Cache kamera terakhir supaya _process hanya queue_redraw bila
## zoom/posisi berubah (tint + culling bergantung kamera).
var _last_zoom: float = -1.0
var _last_center: Vector2 = Vector2.INF
var _gradient_ready: bool = false

func _ready() -> void:
	_build_gradient_texture()
	world = get_parent() as World
	if world != null:
		world.world_generated.connect(_on_world_generated)
		world.tile_changed.connect(_on_tile_changed)
		if world.is_generated:
			bake_world()

# ----------------------------------------------------------------
# Bake
# ----------------------------------------------------------------
## Bake seluruh dunia ke satu ImageTexture (dipanggil saat generate
## + bila overlay berubah massal). Mirip redrawTiles() web.
func bake_world() -> void:
	if world == null or not world.is_generated:
		return
	_image = Image.create(WORLD_W_PX, WORLD_H_PX, false, Image.FORMAT_RGBA8)
	for y in range(World.TH):
		for x in range(World.TW):
			_paint_tile(x, y)
	_texture = ImageTexture.create_from_image(_image)
	queue_redraw()

## Bake ulang SATU tile (tool dewa / api / overlay berubah).
func rebake_tile(x: int, y: int) -> void:
	if _image == null or _texture == null or world == null:
		return
	if not world.in_bounds(x, y):
		return
	_paint_tile(x, y)
	_texture.update(_image)
	queue_redraw()

## Bake ulang seluruh dunia (mis. api padam massal / overlay berubah).
func rebake() -> void:
	bake_world()

func _on_world_generated(_seed: int) -> void:
	bake_world()

func _on_tile_changed(x: int, y: int, _tile: int) -> void:
	rebake_tile(x, y)

## Gambar satu tile 8x8 ke _image — port drawTile + drawOverlays
## web (tiles.ts): warna dasar TILE_COLORS[shade] + detail.
func _paint_tile(x: int, y: int) -> void:
	var t: int = world.tile_at(x, y)
	var s: float = world.shade_at(x, y)
	var px: int = x * World.CELL
	var py: int = y * World.CELL
	var cols: Array = MurimSprites.TILE_COLORS[t]
	var base: Color = cols[mini(2, int(s * 3.0))]
	_fill_rect(px, py, World.CELL, World.CELL, base)
	if t == World.Tile.FOREST:
		var ox: int = int(s * 4.0)
		var oy: int = int(fmod(s * 7.0, 3.0))
		_fill_triangle(px + 4 + ox - 1, py + 1 + oy, px + 7, py + 7, px + 1, py + 7, Color(16.0 / 255.0, 66.0 / 255.0, 26.0 / 255.0, 0.85))
	elif t == World.Tile.MOUNT:
		_fill_triangle(px + 4, py + 1, px + 6, py + 4, px + 2, py + 4, Color(240.0 / 255.0, 240.0 / 255.0, 245.0 / 255.0, 0.9))
		_blend_rect(px + 4, py + 4, 3, 3, Color(70.0 / 255.0, 70.0 / 255.0, 78.0 / 255.0, 0.35))
	elif t == World.Tile.WATER:
		if s > 0.72:
			_blend_rect(px + 1, py + 3, 3, 1, Color(1, 1, 1, 0.28))
	elif t == World.Tile.GRASS:
		if s > 0.8:
			_blend_rect(px + 5, py + 2, 1, 3, Color(30.0 / 255.0, 90.0 / 255.0, 35.0 / 255.0, 0.35))
			_blend_rect(px + 2, py + 5, 1, 2, Color(30.0 / 255.0, 90.0 / 255.0, 35.0 / 255.0, 0.35))
	elif t == World.Tile.SNOW:
		if s > 0.75:
			_blend_rect(px + 2, py + 5, 3, 1, Color(160.0 / 255.0, 190.0 / 255.0, 215.0 / 255.0, 0.5))
	# Overlay api (web: fireT > 0 -> gelap).
	if world.is_burning(x, y):
		_blend_rect(px, py, World.CELL, World.CELL, Color(30.0 / 255.0, 18.0 / 255.0, 8.0 / 255.0, 0.45))
	_paint_overlays(x, y, px, py)

## Overlay jalan/salju/abu/ladang/banjir (drawOverlays web).
## Urutan persis web: banjir (return) -> abu -> ladang -> jalan -> salju.
func _paint_overlays(x: int, y: int, px: int, py: int) -> void:
	var id: int = y * World.TW + x
	var t: int = world.tile_at(x, y)
	if world.flood_layer[id] > 0 and World.is_land_tile(t):
		_blend_rect(px, py, World.CELL, World.CELL, Color(47.0 / 255.0, 127.0 / 255.0, 196.0 / 255.0, 0.72))
		return
	if world.ash_layer[id] > 0 and World.is_land_tile(t):
		_blend_rect(px, py, World.CELL, World.CELL, Color(90.0 / 255.0, 88.0 / 255.0, 84.0 / 255.0, 0.35))
	if world.farm_layer[id] > 0 and t == World.Tile.GRASS:
		var farm_col: Color = Color(201.0 / 255.0, 162.0 / 255.0, 39.0 / 255.0, 1.0) if world.farm_layer[id] >= 5 else Color(125.0 / 255.0, 155.0 / 255.0, 58.0 / 255.0, 1.0)
		_fill_rect(px + 1, py + 2, 6, 1, farm_col)
		_fill_rect(px + 1, py + 5, 6, 1, farm_col)
	if world.road_layer[id] == 1 and World.is_land_tile(t):
		_blend_rect(px, py + 3, World.CELL, 2, Color(146.0 / 255.0, 110.0 / 255.0, 62.0 / 255.0, 0.85))
	if world.snow_layer[id] == 1 and World.is_land_tile(t) and t != World.Tile.SNOW:
		_blend_rect(px, py, World.CELL, World.CELL, Color(238.0 / 255.0, 243.0 / 255.0, 246.0 / 255.0, 0.55))

# ----------------------------------------------------------------
# Helper gambar ke Image (clip ke batas gambar).
# ----------------------------------------------------------------
func _fill_rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(maxi(y, 0), mini(y + h, WORLD_H_PX)):
		for xx in range(maxi(x, 0), mini(x + w, WORLD_W_PX)):
			_image.set_pixel(xx, yy, col)

## Rect semi-transparan (alpha blend src-over).
func _blend_rect(x: int, y: int, w: int, h: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	for yy in range(maxi(y, 0), mini(y + h, WORLD_H_PX)):
		for xx in range(maxi(x, 0), mini(x + w, WORLD_W_PX)):
			_image.set_pixel(xx, yy, _blend_over(_image.get_pixel(xx, yy), col))

func _blend_over(dst: Color, src: Color) -> Color:
	var a: float = src.a + dst.a * (1.0 - src.a)
	if a <= 0.0:
		return Color(0, 0, 0, 0)
	var r: float = (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / a
	var g: float = (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / a
	var b: float = (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / a
	return Color(r, g, b, a)

## Segitiga terisi (uji tepi per piksel — tile cuma 8x8, murah).
func _fill_triangle(ax: int, ay: int, bx: int, by: int, cx: int, cy: int, col: Color) -> void:
	var min_x: int = maxi(mini(ax, mini(bx, cx)), 0)
	var max_x: int = mini(maxi(ax, maxi(bx, cx)), WORLD_W_PX - 1)
	var min_y: int = maxi(mini(ay, mini(by, cy)), 0)
	var max_y: int = mini(maxi(ay, maxi(by, cy)), WORLD_H_PX - 1)
	for yy in range(min_y, max_y + 1):
		for xx in range(min_x, max_x + 1):
			if _point_in_triangle(xx, yy, ax, ay, bx, by, cx, cy):
				if col.a >= 1.0:
					_image.set_pixel(xx, yy, col)
				else:
					_image.set_pixel(xx, yy, _blend_over(_image.get_pixel(xx, yy), col))

func _point_in_triangle(px: int, py: int, ax: int, ay: int, bx: int, by: int, cx: int, cy: int) -> bool:
	var d1: int = (px - bx) * (ay - by) - (ax - bx) * (py - by)
	var d2: int = (px - cx) * (by - cy) - (bx - cx) * (py - cy)
	var d3: int = (px - ax) * (cy - ay) - (cx - ax) * (py - ay)
	var has_neg: bool = (d1 < 0) or (d2 < 0) or (d3 < 0)
	var has_pos: bool = (d1 > 0) or (d2 > 0) or (d3 > 0)
	return not (has_neg and has_pos)

# ----------------------------------------------------------------
# Gradient radial untuk tint provinsi.
# ----------------------------------------------------------------
func _build_gradient_texture() -> void:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half: float = float(size) * 0.5
	for yy in range(size):
		for xx in range(size):
			var d: float = Vector2(float(xx) + 0.5 - half, float(yy) + 0.5 - half).length() / half
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)  # smoothstep — tepi lebih lembut
			img.set_pixel(xx, yy, Color(1, 1, 1, a))
	_gradient_tex = ImageTexture.create_from_image(img)
	_gradient_ready = true

# ----------------------------------------------------------------
# Gambar per frame: blit area terlihat + tint provinsi.
# ----------------------------------------------------------------
func _camera() -> Camera2D:
	var vp: Viewport = get_viewport()
	if vp == null:
		return null
	return vp.get_camera_2d()

## zoom_fit (PORT_SPEC §3) dari ukuran viewport aktual.
func _zoom_fit() -> float:
	var vp: Viewport = get_viewport()
	if vp == null:
		return ZOOM_FIT_FALLBACK
	var size: Vector2 = vp.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return ZOOM_FIT_FALLBACK
	return minf(size.x / float(WORLD_W_PX), size.y / float(WORLD_H_PX))

## Zoom skala web (1..7) dari zoom Godot kamera.
func web_zoom() -> float:
	var cam: Camera2D = _camera()
	var zg: float = ZOOM_FIT_FALLBACK
	if cam != null:
		zg = cam.zoom.x
	return zg / _zoom_fit()

func _visible_rect() -> Rect2:
	var cam: Camera2D = _camera()
	if cam == null:
		return Rect2(0, 0, WORLD_W_PX, WORLD_H_PX)
	var vp: Viewport = get_viewport()
	var size: Vector2 = vp.get_visible_rect().size / cam.zoom
	var center: Vector2 = cam.get_screen_center_position()
	return Rect2(center - size * 0.5, size)

func _draw() -> void:
	if _texture == null or not _gradient_ready:
		return
	var vis: Rect2 = _visible_rect()
	var src: Rect2 = vis.intersection(Rect2(0, 0, WORLD_W_PX, WORLD_H_PX))
	if src.size.x > 0.0 and src.size.y > 0.0:
		draw_texture_rect_region(_texture, src, src)
	# Tint wilayah provinsi (web render(): radial gradient warna
	# provinsi alpha 0.08 -> 0, hanya zoom web < 1.6).
	if web_zoom() < 1.6:
		for p in MurimProvinces.PROVINCES:
			var pcx: float = float(p["cx"]) * World.CELL + 4.0
			var pcy: float = float(p["cy"]) * World.CELL + 4.0
			var pr: float = float(p["radius"]) * World.CELL
			var rect: Rect2 = Rect2(pcx - pr, pcy - pr, pr * 2.0, pr * 2.0)
			if not rect.intersects(vis):
				continue
			var col: Color = Color(String(p["color"]))
			draw_texture_rect(_gradient_tex, rect, false, Color(col.r, col.g, col.b, 0.08))

func _process(_delta: float) -> void:
	if _texture == null and world != null and world.is_generated:
		bake_world()
		return
	var cam: Camera2D = _camera()
	if cam == null:
		return
	var z: float = cam.zoom.x
	var c: Vector2 = cam.get_screen_center_position()
	if not is_equal_approx(z, _last_zoom) or _last_center.distance_to(c) > 0.5:
		_last_zoom = z
		_last_center = c
		queue_redraw()
