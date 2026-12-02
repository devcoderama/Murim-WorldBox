# ============================================================
# Murim-WorldBox Godot 2D — scripts/world/world.gd
# class_name World — grid tile 144x96 + worldgen Jungwon.
#
# Port dari murim-pixel/src/world/generator.ts (+ utils.ts:
# hash2/fbm, rng.ts: mulberry32) dan provinces.ts (provinceAt /
# nearestCitySite). Urutan pemanggilan RNG dipertahankan persis
# seperti web supaya seed sama = peta sama (RNG sim boleh beda
# urutan — lihat PORT_SPEC §14.1).
#
# Catatan kepemilikan (PORT_SPEC §1.4 menaruh file ini di
# Builder 2, tapi brief paralel menugaskannya ke Builder 1):
# kontrak di sini mengikuti PORT_SPEC §13 persis (nama +
# signature), jadi Builder 2/3/4 bisa memakai tanpa perubahan.
#
# RNG mulberry32 + hash2/fbm diimplementasikan SENDIRI di sini
# (bukan lewat autoload Game) supaya worldgen tetap deterministik
# walau scripts/core/game.gd belum ada. Bila Game sudah ada,
# Game boleh memanggil rng_state dari sini untuk save/load.
# ============================================================
class_name World
extends Node2D

## Sinyal: dunia selesai di-generate (HUD reset, kamera reset).
signal world_generated(seed: int)
## Sinyal: satu tile berubah (TileRenderer bake ulang tile itu).
signal tile_changed(x: int, y: int, tile: int)

## Ukuran dunia logis (PORT_SPEC §3): 144x96 tile, 8 px/tile.
const TW: int = 144
const TH: int = 96
const CELL: int = 8
const WORLD_W_PX: int = TW * CELL  # 1152
const WORLD_H_PX: int = TH * CELL  # 768
## Seed bawaan bila Main dimuat tanpa generate eksplisit.
const DEFAULT_SEED: int = 12345

## Enum tile — SAMA dengan MurimSprites TILE_* (0..6).
enum Tile { DEEP = 0, WATER = 1, SAND = 2, GRASS = 3, FOREST = 4, MOUNT = 5, SNOW = 6 }

## Nama tile tampil (sama urutan dengan MurimSprites.TILE_NAMES).
const TILE_NAMES: Array = ["Laut Dalam", "Laut", "Pasir", "Padang Rumput", "Hutan", "Gunung", "Salju"]

## Grid tile (TW*TH = 13824, nilai 0..6) + shade per tile (0..1).
var tiles: PackedByteArray = PackedByteArray()
var shade: PackedFloat32Array = PackedFloat32Array()
## Layer overlay Fase 1 — struktur data saja (PORT_SPEC §1.3):
## jalan / salju musiman / abu / ladang / banjir (0 = tidak ada),
## fire_t = sisa detik api per tile (0 = tidak terbakar).
var road_layer: PackedByteArray = PackedByteArray()
var snow_layer: PackedByteArray = PackedByteArray()
var ash_layer: PackedByteArray = PackedByteArray()
var farm_layer: PackedByteArray = PackedByteArray()
var flood_layer: PackedByteArray = PackedByteArray()
var fire_t: PackedFloat32Array = PackedFloat32Array()
## Bijih (nature.ts genOres — struktur data saja, Fase 1):
## ore_type 0 = tidak ada, 1 = besi, 2 = emas; ore_amt = sisa deposit.
var ore_type: PackedByteArray = PackedByteArray()
var ore_amt: PackedByteArray = PackedByteArray()

## Seed dunia aktif + state RNG mulberry32 (untuk save/load).
var current_seed: int = 0
var is_generated: bool = false
var _seed: int = 1
var _rng_state: int = 1
## Set tile alur sungai/danau (guarded_water web) — dipakai
## carve_sacred_peak supaya timbunan darat tidak menimbun air.
var _guarded_water: PackedByteArray = PackedByteArray()
## Chunk kotor (16x16 tile) — dicatat tiap set_tile (PORT_SPEC §13).
var dirty_chunks: Dictionary = {}

# ----------------------------------------------------------------
# Util 32-bit (JS memakai int32; GDScript int 64-bit — emulasi
# eksplisit supaya mulberry32 + hash2 bit-persis dengan web).
# ----------------------------------------------------------------
static func _u32(v: int) -> int:
	return v & 0xFFFFFFFF

static func _s32(v: int) -> int:
	var u: int = v & 0xFFFFFFFF
	if u >= 0x80000000:
		return u - 0x100000000
	return u

## Unsigned shift kanan (JS >>>).
static func _ushr(v: int, n: int) -> int:
	return (v & 0xFFFFFFFF) >> n

static func _xor32(a: int, b: int) -> int:
	return _s32(a ^ b)

## Math.imul 32-bit (hasil = 32 bit rendah perkalian).
static func _imul32(a: int, b: int) -> int:
	var au: int = a & 0xFFFFFFFF
	var bu: int = b & 0xFFFFFFFF
	var a0: int = au & 0xFFFF
	var a1: int = (au >> 16) & 0xFFFF
	var b0: int = bu & 0xFFFF
	var b1: int = (bu >> 16) & 0xFFFF
	var lo: int = (a0 * b0 + ((a0 * b1 + a1 * b0) << 16)) & 0xFFFFFFFF
	return _s32(lo)

# ----------------------------------------------------------------
# RNG mulberry32 ber-seed (rng.ts — salin persis).
# ----------------------------------------------------------------
func _seed_rng(s: int) -> void:
	_seed = _s32(s)
	current_seed = _seed
	var u: int = _seed & 0xFFFFFFFF
	_rng_state = _s32(u) if u != 0 else 1

## Angka acak berikutnya, [0, 1).
func rng_next() -> float:
	_rng_state = _s32(_rng_state + 0x6D2B79F5)
	var t: int = _rng_state
	t = _imul32(_xor32(t, _ushr(t, 15)), _s32(t | 1))
	t = _xor32(t, _s32(t + _imul32(_xor32(t, _ushr(t, 7)), _s32(t | 61))))
	return float(_u32(_xor32(t, _ushr(t, 14)))) / 4294967296.0

func rng_chance(p: float) -> bool:
	return rng_next() < p

func rng_range(a: float, b: float) -> float:
	return a + rng_next() * (b - a)

func rng_int(a: int, b: int) -> int:
	return int(floor(rng_range(float(a), float(b + 1))))

## State RNG untuk save/load (PORT_SPEC §12.4: rng_state).
func get_rng_state() -> int:
	return _rng_state

func set_rng_state(s: int) -> void:
	_rng_state = _s32(s)

# ----------------------------------------------------------------
# Noise deterministik ber-seed (utils.ts — salin persis).
# hash2 memakai _seed (seed dunia), bukan state RNG.
# ----------------------------------------------------------------
func _hash2(x: int, y: int) -> float:
	var n: int = _s32(x * 374761393 + y * 668265263 + _seed * 974634211)
	n = _imul32(_xor32(n, _ushr(n, 13)), 1274126177)
	return float(_u32(_xor32(n, _ushr(n, 16)))) / 4294967295.0

func _vnoise(x: float, y: float) -> float:
	var xi: int = int(floor(x))
	var yi: int = int(floor(y))
	var xf: float = x - float(xi)
	var yf: float = y - float(yi)
	var u: float = xf * xf * (3.0 - 2.0 * xf)
	var v: float = yf * yf * (3.0 - 2.0 * yf)
	var a: float = _hash2(xi, yi)
	var b: float = _hash2(xi + 1, yi)
	var c: float = _hash2(xi, yi + 1)
	var d: float = _hash2(xi + 1, yi + 1)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

func _fbm(x: float, y: float, oct: int) -> float:
	var s: float = 0.0
	var amp: float = 0.5
	var f: float = 1.0
	var tot: float = 0.0
	for i in range(oct):
		s += _vnoise(x * f, y * f) * amp
		tot += amp
		amp *= 0.5
		f *= 2.1
	return s / tot

# ----------------------------------------------------------------
# API grid (PORT_SPEC §13).
# ----------------------------------------------------------------
func _idx(x: int, y: int) -> int:
	return y * TW + x

func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < TW and y < TH

## Di luar peta -> TILE_WATER (1), seperti tileAt web.
func tile_at(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return Tile.WATER
	return tiles[_idx(x, y)]

func shade_at(x: int, y: int) -> float:
	if not in_bounds(x, y):
		return 0.0
	return shade[_idx(x, y)]

static func is_water_tile(t: int) -> bool:
	return t == Tile.DEEP or t == Tile.WATER

static func is_land_tile(t: int) -> bool:
	return t >= Tile.SAND

func is_land(x: int, y: int) -> bool:
	return in_bounds(x, y) and is_land_tile(tile_at(x, y))

func world_to_tile(world_pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(world_pos.x / CELL)), int(floor(world_pos.y / CELL)))

func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile) * CELL + Vector2(4, 4)

## Ubah satu tile + tandai chunk kotor + beri tahu renderer.
func set_tile(x: int, y: int, t: int) -> void:
	if not in_bounds(x, y):
		return
	tiles[_idx(x, y)] = t
	var chunk: Vector2i = Vector2i(x / 16, y / 16)
	dirty_chunks[chunk] = true
	tile_changed.emit(x, y, t)

## Nyalakan api di satu tile (durasi detik sim).
func set_fire(x: int, y: int, dur: float) -> void:
	if in_bounds(x, y):
		fire_t[_idx(x, y)] = dur

func is_burning(x: int, y: int) -> bool:
	return in_bounds(x, y) and fire_t[_idx(x, y)] > 0.0

## Cari darat dekat (cx, cy) — port findLandNear web (species.ts):
## radius membesar 2..24 (14 coba tiap radius, RNG ber-seed),
## lalu 200 coba acak seluruh peta (abaikan prefs). Gagal -> (-1,-1).
## prefs kosong = semua darat boleh.
func find_land_near(cx: int, cy: int, prefs: Array) -> Vector2i:
	for r in range(2, 26, 2):
		for i in range(14):
			var x: int = clampi(int(round(rng_range(float(-r), float(r)))) + cx, 1, TW - 2)
			var y: int = clampi(int(round(rng_range(float(-r), float(r)))) + cy, 1, TH - 2)
			var t: int = tile_at(x, y)
			if is_land_tile(t) and (prefs.is_empty() or prefs.has(t)):
				return Vector2i(x, y)
	for k in range(200):
		var x2: int = rng_int(1, TW - 2)
		var y2: int = rng_int(1, TH - 2)
		if is_land_tile(tile_at(x2, y2)):
			return Vector2i(x2, y2)
	return Vector2i(-1, -1)

## Provinsi yang menaungi tile (x, y) — port provinceAt web:
## jarak < radius * 1.4, pilih yang terdekat. {} bila tidak ada.
func province_at(x: int, y: int) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	for p in MurimProvinces.PROVINCES:
		var d: float = Vector2(float(x - int(p["cx"])), float(y - int(p["cy"]))).length()
		if d < float(p["radius"]) * 1.4 and d < best_d:
			best = p
			best_d = d
	return best

## Situs kota bernama terdekat dalam max_dist tile. {} bila tidak ada.
func nearest_city_site(x: int, y: int, max_dist: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	for s in MurimProvinces.CITY_SITES:
		var d: float = Vector2(float(x - int(s["tx"])), float(y - int(s["ty"]))).length()
		if d <= max_dist and d < best_d:
			best = s
			best_d = d
	return best

# ----------------------------------------------------------------
# Worldgen Jungwon (generator.ts — salin persis, preset jungwon).
# Urutan WAJIB: base terrain -> pantai -> sungai -> danau ->
# puncak -> salju utara. Urutan pemanggilan RNG dipertahankan
# supaya seed sama = peta sama dengan web.
# ----------------------------------------------------------------
func generate_world(p_seed: int = DEFAULT_SEED) -> void:
	_seed_rng(p_seed)
	tiles.resize(TW * TH)
	shade.resize(TW * TH)
	fire_t.resize(TW * TH)
	road_layer.resize(TW * TH)
	snow_layer.resize(TW * TH)
	ash_layer.resize(TW * TH)
	farm_layer.resize(TW * TH)
	flood_layer.resize(TW * TH)
	ore_type.resize(TW * TH)
	ore_amt.resize(TW * TH)
	_guarded_water.resize(TW * TH)
	tiles.fill(0)
	shade.fill(0.0)
	fire_t.fill(0.0)
	road_layer.fill(0)
	snow_layer.fill(0)
	ash_layer.fill(0)
	farm_layer.fill(0)
	flood_layer.fill(0)
	ore_type.fill(0)
	ore_amt.fill(0)
	_guarded_water.fill(0)
	dirty_chunks.clear()

	var freq: float = MurimProvinces.GEN_FREQ  # 0.035
	var fall_pow: float = MurimProvinces.GEN_FALL_POW  # 0.7
	var sea: float = MurimProvinces.GEN_SEA  # 0.45
	for y in range(TH):
		for x in range(TW):
			var nx: float = float(x) / float(TW) - 0.5
			var ny: float = float(y) / float(TH) - 0.5
			var d: float = sqrt(nx * nx * 1.15 + ny * ny * 1.6) * 2.0
			var e: float = _fbm(float(x) * freq, float(y) * freq, 5) - d * d * fall_pow * 0.55 + 0.18
			var m: float = _fbm(float(x) * 0.05 + 40.0, float(y) * 0.05 + 40.0, 4)
			var t: int
			if e < sea - 0.07:
				t = Tile.DEEP
			elif e < sea:
				t = Tile.WATER
			elif e < sea + 0.025:
				t = Tile.SAND
			elif e > sea + 0.34:
				t = Tile.MOUNT
			else:
				var polar: float = absf(ny) * 2.0
				if polar > 0.82 and rng_chance(0.75):
					t = Tile.SNOW
				elif m > 0.52:
					t = Tile.FOREST
				else:
					t = Tile.GRASS
			tiles[_idx(x, y)] = t
			shade[_idx(x, y)] = _hash2(x * 3 + 11, y * 3 + 7)

	# Perapian pantai: GRASS/FOREST di samping air -> 45% jadi SAND.
	var copy: PackedByteArray = PackedByteArray(tiles)
	for y2 in range(1, TH - 1):
		for x2 in range(1, TW - 1):
			var tt: int = copy[_idx(x2, y2)]
			if tt == Tile.GRASS or tt == Tile.FOREST:
				if (is_water_tile(copy[_idx(x2 + 1, y2)]) or is_water_tile(copy[_idx(x2 - 1, y2)])
						or is_water_tile(copy[_idx(x2, y2 + 1)]) or is_water_tile(copy[_idx(x2, y2 - 1)])):
					if rng_chance(0.45):
						tiles[_idx(x2, y2)] = Tile.SAND

	_carve_jungwon()
	_gen_ores()
	is_generated = true
	world_generated.emit(current_seed)

## Bijih di gunung (nature.ts genOres — port persis, termasuk
## konsumsi RNG: 1 rng_next() per tile MOUNT). Dipanggil TERAKHIR
## sesudah carveJungwon supaya rng_state akhir sama dengan web.
## Catatan: ore TIDAK masuk skema save v1 (PORT_SPEC §12.4) —
## apply_loaded_data membiarkannya 0; persistensi bijih = Fase 2.
func _gen_ores() -> void:
	ore_type.fill(0)
	ore_amt.fill(0)
	for i in range(TW * TH):
		if tiles[i] == Tile.MOUNT:
			var r: float = rng_next()
			if r < 0.03:
				ore_type[i] = 2
				ore_amt[i] = 50
			elif r < 0.08:
				ore_type[i] = 1
				ore_amt[i] = 100

## Alias nama dari brief (generate(seed)).
func generate(p_seed: int = DEFAULT_SEED) -> void:
	generate_world(p_seed)

func _carve_jungwon() -> void:
	_guarded_water.fill(0)
	for r in MurimProvinces.RIVERS:
		_carve_river(int(r["base_y"]), float(r["phase"]))
	for lake in MurimProvinces.LAKES:
		_carve_lake(int(lake["cx"]), int(lake["cy"]), int(lake["rx"]), int(lake["ry"]))
	for pk in MurimProvinces.SACRED_PEAKS:
		_carve_sacred_peak(int(pk["tx"]), int(pk["ty"]), int(pk["radius"]))
	# Salju ujung utara (y < SNOW_LINE_Y = 13): GRASS/FOREST -> SNOW 85%.
	for y in range(MurimProvinces.SNOW_LINE_Y):
		for x in range(TW):
			var t: int = tiles[_idx(x, y)]
			if (t == Tile.GRASS or t == Tile.FOREST) and rng_chance(MurimProvinces.SNOW_CHANCE):
				tiles[_idx(x, y)] = Tile.SNOW

## Pita sungai WATER lebar 2 tile, meander sinus ±4. Hanya ukir
## GRASS/FOREST/SAND; MOUNT/SNOW dilewati, DEEP/WATER dibiarkan.
func _carve_river(base_y: int, phase: float) -> void:
	for x in range(TW):
		var cy: int = int(round(float(base_y) + 4.0 * sin(float(x) * 0.09 + phase)))
		for dy in range(2):
			var y: int = cy + dy
			if not in_bounds(x, y):
				continue
			var id: int = _idx(x, y)
			_guarded_water[id] = 1
			var t: int = tiles[id]
			if t == Tile.GRASS or t == Tile.FOREST or t == Tile.SAND:
				tiles[id] = Tile.WATER

func _carve_lake(cx: int, cy: int, rx: int, ry: int) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			if not in_bounds(x, y):
				continue
			var dx: float = float(x - cx) / float(rx)
			var dy: float = float(y - cy) / float(ry)
			if dx * dx + dy * dy <= 1.0:
				tiles[_idx(x, y)] = Tile.WATER
				_guarded_water[_idx(x, y)] = 1

## Puncak suci: (a) timbun darat dulu — cakram radius peakR+6,
## WATER/DEEP -> GRASS/FOREST (hash2 > 0.6 -> FOREST), tile
## guarded_water TIDAK ditimbun; (b) inti SNOW radius peakR*0.5,
## cincin MOUNT sampai peakR.
func _carve_sacred_peak(cx: int, cy: int, peak_r: int) -> void:
	var land_r: int = peak_r + 6
	for y in range(cy - land_r, cy + land_r + 1):
		for x in range(cx - land_r, cx + land_r + 1):
			if not in_bounds(x, y):
				continue
			var id: int = _idx(x, y)
			if _guarded_water[id] == 1:
				continue
			var d: float = Vector2(float(x - cx), float(y - cy)).length()
			if d > float(land_r):
				continue
			var t: int = tiles[id]
			if t == Tile.WATER or t == Tile.DEEP:
				tiles[id] = Tile.FOREST if _hash2(x, y) > 0.6 else Tile.GRASS
	for y2 in range(cy - peak_r, cy + peak_r + 1):
		for x2 in range(cx - peak_r, cx + peak_r + 1):
			if not in_bounds(x2, y2):
				continue
			var d2: float = Vector2(float(x2 - cx), float(y2 - cy)).length()
			if d2 <= float(peak_r) * 0.5:
				tiles[_idx(x2, y2)] = Tile.SNOW
			elif d2 <= float(peak_r):
				tiles[_idx(x2, y2)] = Tile.MOUNT

# ----------------------------------------------------------------
# Save/load (PORT_SPEC §12.4) — Game memanggil ini.
# ----------------------------------------------------------------
## Terapkan data tile hasil load save (tanpa generate ulang).
func apply_loaded_data(p_tiles: PackedByteArray, p_shade: PackedFloat32Array, p_seed: int, p_rng_state: int) -> void:
	if p_tiles.size() != TW * TH or p_shade.size() != TW * TH:
		push_error("World.apply_loaded_data: ukuran tile/shade salah")
		return
	tiles = PackedByteArray(p_tiles)
	shade = PackedFloat32Array(p_shade)
	_seed = _s32(p_seed)
	current_seed = _seed
	_rng_state = _s32(p_rng_state)
	fire_t.resize(TW * TH)
	fire_t.fill(0.0)
	road_layer.resize(TW * TH)
	snow_layer.resize(TW * TH)
	ash_layer.resize(TW * TH)
	farm_layer.resize(TW * TH)
	flood_layer.resize(TW * TH)
	ore_type.resize(TW * TH)
	ore_amt.resize(TW * TH)
	road_layer.fill(0)
	snow_layer.fill(0)
	ash_layer.fill(0)
	farm_layer.fill(0)
	flood_layer.fill(0)
	ore_type.fill(0)
	ore_amt.fill(0)
	dirty_chunks.clear()
	is_generated = true
	world_generated.emit(current_seed)

func _ready() -> void:
	if not is_generated:
		generate_world(DEFAULT_SEED)
