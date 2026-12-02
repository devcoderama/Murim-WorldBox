# ============================================================
# Murim-WorldBox Godot 2D — scripts/render/map_labels.gd
# class_name MapLabels — label peta di kanvas (Labels di Main).
#
# Port sistem label berlapis web (renderer.ts): provinsi ->
# puncak suci -> kota -> desa, dengan anti-tabrakan AABB.
# Semua ambang dalam zoom web z (1..7); z = zoom Godot /
# zoom_fit (zoom_fit = 0.625 di viewport 720x1280).
# Font skala: label_scale = z^0.55; ukuran font = dasar /
# label_scale (teks nyaris konstan di layar).
#
# Data desa dibaca LEWAT KONTRAK, bukan file builder lain:
# - set_villages(Array[Dictionary]) — dipanggil Simulation/Game
#   saat desa berubah (kontrak integrasi), atau
# - auto-discovery: node mana pun di scene tree yang punya
#   method get_villages() (duck typing, tanpa class_name
#   Builder 3) — dipoll tiap 0.5 dtk.
# Tiap desa: {name, tier, x, y, color, ruin, flags}.
# Bila belum ada desa/provider, label provinsi + puncak tetap jalan.
#
# Catatan emoji: label web memakai emoji (⛰️/🏘️/🏪/🏙️/⭐).
# Di Godot emoji dirender lewat fallback font sistem — di
# Android umumnya tampil; bila di HP Rams muncul kotak tofu,
# ganti ke penanda teks/segitiga (▲) — dicatat di laporan.
# ============================================================
class_name MapLabels
extends Node2D

## Zoom Godot saat peta pas-lebar (PORT_SPEC §3).
const ZOOM_FIT_FALLBACK: float = 0.625
## Radius wilayah desa (px dunia) — lingkaran putus-putus web.
const TERRITORY_RADIUS: float = 46.0

## Desa aktif (Array[Dictionary]). Diisi via set_villages() atau
## provider get_villages(). Kosong = belum ada peradaban.
var villages: Array = []

var _font: Font = null
var _pill_style: StyleBoxFlat = null
var _provider: Node = null
var _provider_searched: bool = false
var _village_sig: String = ""
var _refresh_timer: float = 0.0
var _last_zoom: float = -1.0
var _last_center: Vector2 = Vector2.INF

func _ready() -> void:
	_font = ThemeDB.fallback_font
	_pill_style = StyleBoxFlat.new()
	_pill_style.bg_color = Color(10.0 / 255.0, 16.0 / 255.0, 12.0 / 255.0, 0.72)
	_pill_style.set_corner_radius_all(7)
	_pill_style.set_border_width_all(0)
	_find_provider()
	var w: Node = get_parent()
	if w != null and w.has_signal("world_generated"):
		w.world_generated.connect(func(_seed: int) -> void: queue_redraw())

## Pasang daftar desa baru (dipanggil Simulation/Game).
## Tiap entri Dictionary: {name, tier, x, y, color, ruin, flags}.
func set_villages(v: Array) -> void:
	villages = v
	_village_sig = _signature(v)
	queue_redraw()

func _signature(v: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for item in v:
		var d: Dictionary = _normalize_village(item)
		parts.append(str(d.get("name", "")) + "|" + str(int(d.get("tier", 0))) + "|" + str(int(d.get("x", 0))) + "|" + str(int(d.get("y", 0))))
	return "|".join(parts)

## Normalisasi satu desa: Dictionary langsung, atau Object
## (class Village Builder 3) dibaca lewat get().
func _normalize_village(item: Variant) -> Dictionary:
	if item is Dictionary:
		return item
	if item is Object:
		var d: Dictionary = {}
		d["name"] = str(item.get("name")) if item.get("name") != null else "?"
		d["tier"] = int(item.get("tier")) if item.get("tier") != null else 0
		d["x"] = int(item.get("x")) if item.get("x") != null else 0
		d["y"] = int(item.get("y")) if item.get("y") != null else 0
		d["color"] = str(item.get("color")) if item.get("color") != null else "#e9b949"
		d["ruin"] = bool(item.get("ruin")) if item.get("ruin") != null else false
		d["flags"] = item.get("flags") if item.get("flags") != null else {}
		return d
	return {}

## Cari provider desa: node mana pun di scene tree yang punya
## method get_villages() ATAU properti villages (Array) —
## Simulation (Builder 3) punya `var villages: Array` berisi
## Village (name/tier/x/y/color/ruin/flags).
func _find_provider() -> void:
	_provider = null
	_provider_searched = true
	var root: Node = get_tree().current_scene
	if root == null:
		root = get_tree().root
	_provider = _search_provider(root)

func _search_provider(node: Node) -> Node:
	if node == null or node == self:
		return null
	if node.has_method("get_villages"):
		return node
	if node.get("villages") is Array:
		return node
	for child in node.get_children():
		var found: Node = _search_provider(child)
		if found != null:
			return found
	return null

func _refresh_from_provider() -> void:
	if _provider == null:
		if not _provider_searched:
			_find_provider()
		return
	if not is_instance_valid(_provider):
		_provider = null
		_provider_searched = false
		return
	var v: Variant = null
	if _provider.has_method("get_villages"):
		v = _provider.call("get_villages")
	elif _provider.get("villages") is Array:
		v = _provider.get("villages")
	else:
		_provider = null
		_provider_searched = false
		return
	if v is Array:
		var sig: String = _signature(v)
		if sig != _village_sig:
			villages = v
			_village_sig = sig
			queue_redraw()

# ----------------------------------------------------------------
# Kamera / zoom.
# ----------------------------------------------------------------
func _camera() -> Camera2D:
	var vp: Viewport = get_viewport()
	if vp == null:
		return null
	return vp.get_camera_2d()

func _zoom_fit() -> float:
	var vp: Viewport = get_viewport()
	if vp == null:
		return ZOOM_FIT_FALLBACK
	var size: Vector2 = vp.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return ZOOM_FIT_FALLBACK
	return minf(size.x / 1152.0, size.y / 768.0)

## Zoom skala web (1..7).
func web_zoom() -> float:
	var cam: Camera2D = _camera()
	var zg: float = ZOOM_FIT_FALLBACK
	if cam != null:
		zg = cam.zoom.x
	return zg / _zoom_fit()

func _visible_rect(margin_tiles: float = 12.0) -> Rect2:
	var cam: Camera2D = _camera()
	if cam == null:
		return Rect2(-margin_tiles * 8.0, -margin_tiles * 8.0, 1152.0 + margin_tiles * 16.0, 768.0 + margin_tiles * 16.0)
	var vp: Viewport = get_viewport()
	var size: Vector2 = vp.get_visible_rect().size / cam.zoom
	var center: Vector2 = cam.get_screen_center_position()
	var m: float = margin_tiles * 8.0
	return Rect2(center - size * 0.5 - Vector2(m, m), size + Vector2(m * 2.0, m * 2.0))

func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= 0.5:
		_refresh_timer = 0.0
		_refresh_from_provider()
		if _provider == null and not _provider_searched:
			_find_provider()
	var cam: Camera2D = _camera()
	if cam == null:
		return
	var z: float = cam.zoom.x
	var c: Vector2 = cam.get_screen_center_position()
	if not is_equal_approx(z, _last_zoom) or _last_center.distance_to(c) > 0.5:
		_last_zoom = z
		_last_center = c
		queue_redraw()

# ----------------------------------------------------------------
# Gambar label.
# ----------------------------------------------------------------
func _draw() -> void:
	if _font == null:
		return
	var z: float = web_zoom()
	var label_scale: float = pow(maxf(z, 0.01), 0.55)
	var vis: Rect2 = _visible_rect()
	var rects: Array = []  # Rect2 label yang sudah digambar (anti-tabrakan)

	# 0) Wilayah desa: lingkaran radius 46 px, isi warna desa
	#    alpha 0.10 + garis putus-putus alpha 0.55 (selalu, semua zoom).
	for item in villages:
		var v: Dictionary = _normalize_village(item)
		var center: Vector2 = Vector2(float(int(v.get("x", 0))) * 8.0 + 4.0, float(int(v.get("y", 0))) * 8.0 + 4.0)
		if not vis.intersects(Rect2(center - Vector2(TERRITORY_RADIUS, TERRITORY_RADIUS), Vector2(TERRITORY_RADIUS * 2.0, TERRITORY_RADIUS * 2.0))):
			continue
		var col: Color = Color(String(v.get("color", "#e9b949")))
		draw_circle(center, TERRITORY_RADIUS, Color(col.r, col.g, col.b, 0.10))
		_draw_dashed_circle(center, TERRITORY_RADIUS, Color(col.r, col.g, col.b, 0.55), z)

	# 1) Provinsi (Jungwon, zoom web < 2) — prioritas tertinggi.
	if z < 2.0:
		for p in MurimProvinces.PROVINCES:
			var pcx: float = float(p["cx"]) * 8.0 + 4.0
			var pcy: float = float(p["cy"]) * 8.0 + 4.0
			if not vis.has_point(Vector2(pcx, pcy)):
				continue
			rects.append(_draw_halo_text(pcx, pcy, _spaced_caps(String(p["name"])), 17.0 / label_scale, Color("#f5ead0"), 3.5 / label_scale))

	# 2) Puncak suci: Wuyue selalu; non-Wuyue zoom web >= 1.6.
	#    Coba offset vertikal [-14, 0, +14]/label_scale bila menabrak.
	for pk in MurimProvinces.SACRED_PEAKS:
		var wuyue: bool = bool(pk["wuyue"])
		if not wuyue and z < 1.6:
			continue
		var pk_cx: float = float(pk["tx"]) * 8.0 + 4.0
		var pk_cy0: float = float(pk["ty"]) * 8.0 + 4.0
		if not vis.has_point(Vector2(pk_cx, pk_cy0)):
			continue
		var text: String = "⛰️ " + String(pk["name"])
		var fs: float = 9.0 / label_scale
		var tw: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(fs)).x
		var step: float = 14.0 / label_scale
		var placed: bool = false
		for off in [-step, 0.0, step]:
			var cy: float = pk_cy0 + off
			var r: Rect2 = Rect2(pk_cx - tw * 0.5, cy - fs * 0.7, tw, fs * 1.4)
			if not _rect_hits(rects, r):
				rects.append(_draw_halo_text(pk_cx, cy, text, fs, Color("#e8e8e8"), 1.5 / label_scale))
				placed = true
				break
		if not placed:
			rects.append(_draw_halo_text(pk_cx, pk_cy0, text, fs, Color("#e8e8e8"), 1.5 / label_scale))

	# 3) Permukiman: kota tier >= 2 selalu; desa tier 0-1 hanya
	#    zoom web >= 1.6 dan dilewati bila menabrak label prioritas.
	var show_villages: bool = z >= 1.6
	for item in villages:
		var v: Dictionary = _normalize_village(item)
		var vx: float = float(int(v.get("x", 0))) * 8.0 + 4.0
		var vy: float = float(int(v.get("y", 0))) * 8.0 + 4.0
		if not vis.has_point(Vector2(vx, vy)):
			continue
		var tier: int = int(v.get("tier", 0))
		var is_city: bool = tier >= 2
		if not is_city and not show_villages:
			continue
		var fs: float = 10.0 / label_scale
		var fg: Color = Color("#ffffff")
		var emoji: String = "🏘️ "
		var border: Color = Color(0, 0, 0, 0)
		var has_border: bool = false
		var alpha: float = 1.0
		if tier == 4:
			fs = 13.0 / label_scale
			fg = Color("#ffd76a")
			emoji = "⭐ "
			border = Color("#ffd76a")
			has_border = true
		elif tier == 3:
			fs = 12.0 / label_scale
			fg = Color("#ffe9a8")
			emoji = "🏙️ "
		elif tier == 2:
			fs = 11.0 / label_scale
			emoji = "🏪 "
		var label: String = emoji + String(v.get("name", "?"))
		if bool(v.get("ruin", false)):
			alpha = 0.55
			fg = Color("#b9b9b9")
			label = String(v.get("name", "?"))
		else:
			var flags: Dictionary = v.get("flags", {})
			if bool(flags.get("mageTower", false)):
				label += " 🗼🔮"
		var lh: float = fs * 1.5
		var top: float = float(int(v.get("y", 0))) * 8.0 - 12.0 - lh
		var vw: float = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(fs)).x + 10.0 / label_scale
		var rect: Rect2 = Rect2(vx - vw * 0.5, top, vw, lh)
		if _rect_hits(rects, rect):
			var top2: float = float(int(v.get("y", 0))) * 8.0 + 4.0
			var rect2: Rect2 = Rect2(rect.position.x, top2, rect.size.x, rect.size.y)
			if not _rect_hits(rects, rect2):
				top = top2
				rect = rect2
			elif not is_city:
				continue  # desa: lewati bila kedua posisi bertabrakan
			# kota: tetap gambar di posisi default walau bertabrakan
		rects.append(_draw_pill(vx, top, label, fs, fg, border, has_border, alpha, label_scale))

# ----------------------------------------------------------------
# Primitif gambar.
# ----------------------------------------------------------------
func _rect_hits(rects: Array, r: Rect2) -> bool:
	for o in rects:
		if r.intersects(o):
			return true
	return false

## "HENAN" -> "H E N A N" (spasi antar huruf, kata dipisah 3 spasi).
func _spaced_caps(s: String) -> String:
	var words: PackedStringArray = s.to_upper().split(" ")
	var out: PackedStringArray = PackedStringArray()
	for w in words:
		var chars: PackedStringArray = PackedStringArray()
		for ch in w:
			chars.append(ch)
		out.append(" ".join(chars))
	return "   ".join(out)

## Teks + halo gelap, posisi tengah (cx, cy). Kembalikan Rect2 dunia.
func _draw_halo_text(cx: float, cy: float, text: String, fs: float, fg: Color, halo_w: float) -> Rect2:
	var fsi: int = maxi(1, int(fs))
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsi).x
	var baseline: Vector2 = Vector2(cx - w * 0.5, cy + _font.get_ascent(fsi) * 0.35)
	draw_string_outline(_font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsi, maxi(1, int(halo_w)), Color(8.0 / 255.0, 10.0 / 255.0, 8.0 / 255.0, 0.85))
	draw_string(_font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsi, fg)
	return Rect2(cx - w * 0.5, cy - fs * 0.7, w, fs * 1.4)

## Pill gelap + teks putih (permukiman). Kembalikan Rect2 dunia.
func _draw_pill(cx: float, top: float, text: String, fs: float, fg: Color, border: Color, has_border: bool, alpha: float, label_scale: float) -> Rect2:
	var fsi: int = maxi(1, int(fs))
	var pad: float = 5.0 / label_scale
	var lh: float = fs * 1.5
	var text_w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsi).x
	var w: float = text_w + pad * 2.0
	var rect: Rect2 = Rect2(cx - w * 0.5, top, w, lh)
	_pill_style.bg_color = Color(10.0 / 255.0, 16.0 / 255.0, 12.0 / 255.0, 0.72 * alpha)
	_pill_style.set_corner_radius_all(maxi(1, int(7.0 / label_scale)))
	if has_border:
		_pill_style.set_border_width_all(maxi(1, int(1.0 / label_scale)))
		_pill_style.border_color = Color(border.r, border.g, border.b, alpha)
	else:
		_pill_style.set_border_width_all(0)
	draw_style_box(_pill_style, rect)
	var baseline: Vector2 = Vector2(cx - text_w * 0.5, top + lh * 0.75)
	draw_string(_font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsi, Color(fg.r, fg.g, fg.b, alpha))
	return rect

## Lingkaran garis putus-putus (aproksimasi: segmen-segmen busur).
func _draw_dashed_circle(center: Vector2, radius: float, col: Color, web_z: float) -> void:
	var width: float = (1.5 * web_z / maxf(1.0, web_z * 0.6)) / maxf(web_zoom(), 0.01)
	width = clampf(width, 0.5, 4.0)
	var dashes: int = 28
	var step: float = TAU / float(dashes)
	var dash_len: float = step * 0.55
	for i in range(dashes):
		var a0: float = float(i) * step
		draw_arc(center, radius, a0, a0 + dash_len, 4, col, width, true)
