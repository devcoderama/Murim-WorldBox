# ============================================================
# Murim-WorldBox Godot 2D — scripts/render/sprite_factory.gd
# Bake grid string (data/sprites.gd) jadi ImageTexture SEKALI
# saat start, lalu cache dalam dict — jangan pernah bake per frame.
# Sumber grid: murim-pixel/src/render/murim-sprites.ts (pendekar
# 16x16 + tile 16x16, persis) + objects.ts paintHouse (rumah 15x14,
# hasil bakar — PORT_SPEC §0.8).
# Sprite hewan (domba/serigala): TIDAK ADA grid string di web —
# yang ada pelukis prosedural paintSheep/paintWolf di
# render/creatures.ts. Di sini pelukis itu DITERJEMAHKAN ke rect
# piksel 14x14 (frame diam/idle saja); frame jalan/makan/serang
# dan varian anak memakai pelukis yang sama (baby=true).
# CATATAN KONFLIK SPEC: PORT_SPEC §1.3/§1.4 menaruh scripts/render/
# di Builder 4 (file sprite_atlas.gd, API bake_atlas/sprite_rect).
# Brief parent menugaskan file ini ke Builder 2 dengan API
# get_*_texture. File ini mengikuti BRIEF; bila Builder 4 butuh
# atlas gabungan, ia bisa memanggil get_*_texture lalu memotong
# dari texture yang dikembalikan (semua texture 16x16/15x14/14x14).
# TextureFilter Nearest: ProjectSettings sudah Nearest global
# (canvas_textures/default_texture_filter=0); pemakai tetap
# disarankan setel sprite.texture_filter = NEAREST eksplisit.
# ============================================================
class_name SpriteFactory
extends RefCounted

const Sprites := preload("res://data/sprites.gd")
const Realms := preload("res://data/realms.gd")

## Warna fallback bila grid memakai karakter palet yang tidak ada
## di data (seharusnya tidak terjadi — grid disalin persis).
const FALLBACK_COLOR: Color = Color(1.0, 0.0, 1.0, 1.0)

static var _cache: Dictionary = {}
## Karakter palet tak dikenal yang pernah ditemui saat bake.
static var _unknown_chars: Array = []


## Karakter palet tak dikenal (kosong bila semua grid bersih).
static func unknown_palette_chars() -> Array:
	return _unknown_chars.duplicate()


## Hash string web (murim-sprites.ts murimHashStr): h*31+c, 32-bit.
static func hash_str(s: String) -> int:
	var h: int = 0
	for i in s.length():
		h = (h * 31 + s.unicode_at(i)) & 0xFFFFFFFF
		if h >= 0x80000000:
			h -= 0x100000000
	return abs(h)


## Varian sekte entitas (murim-sprites.ts sectVariantOf):
## desa (nama+warna) -> hash % 5; gelandangan dari nama; tanpa
## keduanya -> Umum (4). PERBEDAAN: web mengecek village < jumlah
## desa; di sini village_name kosong = desa tak dikenal (Village
## Builder 3 belum ada — Simulation nanti mengisi village_name /
## village_color di Entity; sebelum itu jatuh ke hash nama).
static func sect_variant_of(entity_name: String, village_id: int, village_name: String, village_color: String) -> int:
	if village_id >= 0 and village_name != "":
		return hash_str(village_name + village_color) % 5
	if entity_name != "":
		return hash_str(entity_name) % 5
	return 4


## Warna aura realm (data/realms.gd REALM_AURA). Realm 1 / hewan
## -> transparan (tanpa aura).
static func aura_color(realm: int) -> Color:
	var idx: int = clampi(realm, 0, 8)
	var s: String = String(Realms.REALM_AURA[idx])
	if s == "":
		return Color(1, 1, 1, 0)
	return Color(s)


## ---------- Pendekar ----------

## Tekstur pendekar 16x16. sitting=true -> pose duduk bersila
## (terjemahan paintHumanoid state 4, creatures.ts); baby=true ->
## sprite diperkecil 16->10 di tengah bawah sel 14x14 (murid cilik).
static func get_human_texture(sect_index: int, sitting: bool = false, baby: bool = false) -> Texture2D:
	var sect: int = clampi(sect_index, 0, 4)
	var key: String = "human_%d_%d_%d" % [sect, 1 if sitting else 0, 1 if baby else 0]
	if _cache.has(key):
		return _cache[key]
	var pal: Dictionary = Sprites.PENDEKAR_PALS[sect]
	var img: Image = _bake_grid(Sprites.PENDEKAR_GRID, pal, 16, 16)
	if sitting:
		_apply_sitting_pose(img, sect)
	var tex: Texture2D
	if baby:
		tex = ImageTexture.create_from_image(_shrink_to_cell(img, 10, 10, 2, 4))
	else:
		tex = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Pose duduk bersila: terjemahan paintHumanoid state 4
## (creatures.ts, koordinat sel 14x14 -> grid 16x16: +1 di x dan y).
static func _apply_sitting_pose(img: Image, sect: int) -> void:
	var pal_sect: Dictionary = Sprites.SECT_PALS[sect]
	var skin: Color = Sprites.MURIM_SKIN
	var robe: Color = pal_sect["robe"]
	var robe_d: Color = pal_sect["robeD"]
	var robe_l: Color = pal_sect["robeL"]
	var boot: Color = Sprites.MURIM_BOOT
	_clear_rect(img, 3, 12, 10, 3) # tutup selempang bawah + rok + kaki
	_fill_rect(img, 7, 11, 2, 1, skin) # tangan bertaut di pangkuan
	_fill_rect(img, 4, 12, 1, 1, robe_l)
	_fill_rect(img, 5, 12, 6, 1, robe)
	_fill_rect(img, 11, 12, 1, 1, robe_d)
	_fill_rect(img, 3, 13, 1, 1, robe_l)
	_fill_rect(img, 4, 13, 8, 1, robe)
	_fill_rect(img, 12, 13, 1, 1, robe_d)
	_fill_rect(img, 3, 14, 2, 1, boot)
	_fill_rect(img, 5, 14, 6, 1, robe)
	_fill_rect(img, 11, 14, 2, 1, boot)


## ---------- Tile ----------

## Tekstur tile 16x16 dari enum tile (0 DEEP, 1 WATER, 2 SAND,
## 3 GRASS, 4 FOREST, 5 MOUNT, 6 SNOW). DEEP memakai air frame 0.
static func get_tile_texture(tile: int) -> Texture2D:
	match tile:
		0, 1:
			return get_tile_texture_by_name("tile_water0")
		2:
			return get_tile_texture_by_name("tile_sand")
		3:
			return get_tile_texture_by_name("tile_grass")
		4:
			return get_tile_texture_by_name("tile_forest")
		5:
			return get_tile_texture_by_name("tile_mount")
		6:
			return get_tile_texture_by_name("tile_snow")
	return get_tile_texture_by_name("tile_grass")


## Tekstur tile dari nama sprite (tile_grass, tile_water0,
## tile_water1 = frame animasi air, tile_sand, tile_snow,
## tile_mount, tile_forest). Nama tak dikenal -> tile_grass.
static func get_tile_texture_by_name(sprite_name: String) -> Texture2D:
	var key: String = "tile_" + sprite_name
	if _cache.has(key):
		return _cache[key]
	var found: Dictionary = {}
	for def in Sprites.TILE_SPRITES:
		if String(def["name"]) == sprite_name:
			found = def
			break
	if found.is_empty():
		if not _unknown_chars.has("tile:" + sprite_name):
			_unknown_chars.append("tile:" + sprite_name)
		return get_tile_texture_by_name("tile_grass")
	var img: Image = _bake_grid(found["rows"], found["pal"], 16, 16)
	var tex: Texture2D = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## ---------- Rumah ----------

## Tekstur rumah 15x14. Varian: 0 pelana, 1 lebar landai,
## 2 pagoda kecil (dipilih dari hash posisi rumah — PORT_SPEC §11).
static func get_house_texture(variant: int) -> Texture2D:
	var v: int = clampi(variant, 0, 2)
	var key: String = "house_%d" % v
	if _cache.has(key):
		return _cache[key]
	var img: Image = _bake_grid(Sprites.HOUSE_GRIDS[v], Sprites.HOUSE_PALETTE, 15, 14)
	var tex: Texture2D = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## ---------- Hewan (terjemahan paintSheep / paintWolf) ----------

## Tekstur hewan 14x14, frame diam (state 1, frame 0 web).
## kind: "domba" / "serigala" (alias "sheep"/"wolf" diterima).
## baby=true -> anak (lebih kecil, kepala besar — pelukis web).
static func get_animal_texture(kind: String, baby: bool = false) -> Texture2D:
	var k: String = kind.to_lower()
	if k == "sheep":
		k = "domba"
	elif k == "wolf":
		k = "serigala"
	var key: String = "animal_%s_%d" % [k, 1 if baby else 0]
	if _cache.has(key):
		return _cache[key]
	var img: Image = Image.create(14, 14, false, Image.FORMAT_RGBA8)
	if k == "serigala":
		_paint_wolf(img, baby)
	else:
		_paint_sheep(img, baby)
	var tex: Texture2D = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Domba (creatures.ts paintSheep, state diam). Badan wol, kepala
## gelap di kanan (arah hadap). baby: by 7, bh 4, bx 3, bw 7.
static func _paint_sheep(img: Image, baby: bool) -> void:
	var w1: Color = Color("#f7f7f2")
	var w2: Color = Color("#eceade")
	var w3: Color = Color("#c9c9ba")
	var hd: Color = Color("#3a3a3a")
	var lg: Color = Color("#4a4a44")
	var by: int = 7 if baby else 5
	var bh: int = 4 if baby else 5
	var bx: int = 3 if baby else 2
	var bw: int = 7 if baby else 9
	var leg_top: int = by + bh
	var leg_bot: int = 12
	var legs_x: Array = [4, 6, 8] if baby else [3, 5, 8, 10]
	for lx in legs_x:
		_fill_rect(img, lx, leg_top, 1, leg_bot - leg_top + 1, lg)
	_fill_rect(img, bx, by, bw, bh, w2)
	_fill_rect(img, bx, by, bw, 2, w1)
	_fill_rect(img, bx, by + bh - 1, bw, 1, w3)
	_fill_rect(img, bx + 1, by - 1, 2, 1, w1)
	_fill_rect(img, bx + 4, by - 1, 2, 1, w1)
	if not baby:
		_fill_rect(img, bx + 7, by - 1, 1, 1, w1)
	_fill_rect(img, bx - 1, by + 1, 1, 2, w2) # ekor wol kecil
	var hx: int = bx + bw
	var hy: int = by
	_fill_rect(img, hx, hy, 3, 3, hd)
	_fill_rect(img, hx, hy - 1, 1, 1, hd) # telinga
	_fill_rect(img, hx + 2, hy + 1, 1, 1, Color("#ffffff")) # mata


## Serigala (creatures.ts paintWolf, state diam). Badan abu,
## moncong di kanan, mata merah. baby: by 7, bx 2, bw 7.
static func _paint_wolf(img: Image, baby: bool) -> void:
	var b1: Color = Color("#98a2ad")
	var b2: Color = Color("#79828d")
	var b3: Color = Color("#5d656f")
	var dk: Color = Color("#2e2a26")
	var by: int = 7 if baby else 6
	var bx: int = 2 if baby else 1
	var bw: int = 7 if baby else 9
	_fill_rect(img, bx - 1, by - 1, 1, 2, b3) # ekor naik
	var leg_top: int = by + 4
	var legs_x: Array = [3, 5, 7] if baby else [2, 4, 7, 9]
	for lx in legs_x:
		_fill_rect(img, lx, leg_top, 1, 12 - leg_top + 1, b3)
	_fill_rect(img, bx, by, bw, 4, b2)
	_fill_rect(img, bx, by, bw, 1, b1)
	_fill_rect(img, bx, by + 3, bw, 1, b3)
	var hx: int = bx + bw
	var hy: int = by - 1 if baby else by - 2
	_fill_rect(img, hx, hy, 3, 3, b2)
	_fill_rect(img, hx, hy, 3, 1, b1)
	_fill_rect(img, hx, hy - 1, 1, 1, b3) # telinga
	_fill_rect(img, hx + 3, hy + 2, 1, 1, dk) # moncong
	_fill_rect(img, hx + 2, hy + 1, 1, 1, Color("#e0483e")) # mata merah


## ---------- Glow aura ----------

## Tekstur glow radial putih 24x24 (di-tint lewat modulate dengan
## warna aura realm). Dipakai aura kultivasi + efek lain.
static func get_glow_texture() -> Texture2D:
	if _cache.has("glow"):
		return _cache["glow"]
	var size: int = 24
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) * 0.5
	for y in size:
		for x in size:
			var d: float = Vector2(x - c, y - c).length() / c
			if d >= 1.0:
				continue
			var a: float = (1.0 - d) * (1.0 - d)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex: Texture2D = ImageTexture.create_from_image(img)
	_cache["glow"] = tex
	return tex


## ---------- Util bake ----------

## Bake grid string -> Image. '.' transparan; karakter tak dikenal
## di palet -> magenta fallback + dicatat di _unknown_chars.
static func _bake_grid(rows: Array, pal: Dictionary, w: int, h: int) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in mini(h, rows.size()):
		var row: String = String(rows[y])
		for x in mini(w, row.length()):
			var ch: String = row.substr(x, 1)
			if ch == ".":
				continue
			if not pal.has(ch):
				if not _unknown_chars.has(ch):
					_unknown_chars.append(ch)
				img.set_pixel(x, y, FALLBACK_COLOR)
				continue
			var col: Color = pal[ch]
			img.set_pixel(x, y, col)
	return img


## Perkecil image sumber jadi sel 14x14 (bayi): gambar w×h di
## offset (ox, oy), skala nearest (creatures.ts: drawImage 16->10).
static func _shrink_to_cell(src: Image, w: int, h: int, ox: int, oy: int) -> Image:
	var small: Image = src.duplicate()
	small.resize(w, h, Image.INTERPOLATE_NEAREST)
	var cell: Image = Image.create(14, 14, false, Image.FORMAT_RGBA8)
	cell.blit_rect(small, Rect2i(0, 0, w, h), Vector2i(ox, oy))
	return cell


static func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for dy in h:
		for dx in w:
			var px: int = x + dx
			var py: int = y + dy
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				img.set_pixel(px, py, col)


static func _clear_rect(img: Image, x: int, y: int, w: int, h: int) -> void:
	for dy in h:
		for dx in w:
			var px: int = x + dx
			var py: int = y + dy
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
				img.set_pixel(px, py, Color(0, 0, 0, 0))
