# ============================================================
# Murim-WorldBox Godot 2D — scripts/core/save.gd
# Save/load JSON v1 (PORT_SPEC §12.4) ke user://murim_save.json.
# Adaptasi dari save web v5 (murim-pixel/src/core/save.ts) —
# BUKAN salinan mentah: skema Godot v1 lebih ramping (tanpa
# bahasa/agama/budaya/mata uang/relasi — sistem Fase 2), layer
# overlay hanya "fire" (yang sudah diimplementasikan sim).
#
# Toleransi muat: field hilang diisi default aman; versi != 1
# atau tiles != 13824 atau entities bukan array -> ditolak
# dengan pesan di last_error (TIDAK crash).
# Sesudah muat: paused = true, timer kalender disinkronkan
# (tanpa tick bulan/tahun ekstra), rng_state dipulihkan.
# ============================================================
class_name MurimSave
extends RefCounted

const SAVE_VERSION: int = 1
const SAVE_PATH: String = "user://murim_save.json"
const TILE_COUNT: int = 144 * 96
const VALID_SPECIES: Array[String] = ["manusia", "domba", "serigala"]

## Pesan error terakhir ("" = tidak ada error).
static var last_error: String = ""


# ============================================================
# Tulis
# ============================================================

static func save_game(game, path: String = SAVE_PATH) -> bool:
	last_error = ""
	var data: Dictionary = serialize(game)
	if data.is_empty():
		if last_error == "":
			last_error = "Serialisasi gagal (data kosong)."
		push_error("MurimSave: " + last_error)
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		last_error = "Gagal membuka %s untuk tulis." % path
		push_error("MurimSave: " + last_error)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


## Bangun dict save v1 dari state Game + Simulation + World.
## Kembalikan {} bila dunia belum siap (mis. World belum ada).
static func serialize(game) -> Dictionary:
	var sim = game.simulation_node()
	if sim == null:
		last_error = "Simulation belum ada — simpan dibatalkan."
		return {}
	var w = game.world_node()
	if w == null:
		last_error = "World belum ada — simpan dibatalkan."
		return {}
	var tiles: Array = []
	var shade: Array = []
	if "tiles" in w:
		tiles = Array(w.get("tiles"))
	elif w.has_method("tile_at"):
		for y in range(96):
			for x in range(144):
				tiles.append(int(w.tile_at(x, y)))
	if tiles.size() != TILE_COUNT:
		last_error = "Tile World bukan 144x96 (%d)." % tiles.size()
		return {}
	if "shade" in w:
		shade = Array(w.get("shade"))
	if shade.size() != TILE_COUNT:
		shade = []
		shade.resize(TILE_COUNT)
		shade.fill(0.0)
	return {
		"version": SAVE_VERSION,
		"seed": int(game.seed),
		"rng_state": int(game.rng_state),
		"year_float": float(game.year_float),
		"preset": str(game.preset),
		"tiles": tiles,
		"shade": shade,
		"entities": sim.serialize_entities(),
		"villages": sim.serialize_villages(),
		"kingdoms": (sim.kingdoms as Array).duplicate(true),
		"era": {
			"now": str(game.era_now),
			"years_left": int(game.era_years_left),
		},
		"weather": str(game.weather_now),
		"pop_history": (sim.pop_history as Array).duplicate(true),
		"next_ids": {
			"kingdom": int(sim.next_kingdom_id),
			"clan": 1,
			"village": int(sim.next_village_id),
			"village_color_idx": int(sim.village_color_idx),
		},
		"layers": {"fire": sim.serialize_fire()},
	}


# ============================================================
# Baca
# ============================================================

static func load_game(game, path: String = SAVE_PATH) -> bool:
	last_error = ""
	if not FileAccess.file_exists(path):
		last_error = "File simpanan tidak ada: %s" % path
		push_error("MurimSave: " + last_error)
		return false
	var text: String = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		last_error = "File simpanan rusak — bukan JSON yang valid."
		push_error("MurimSave: " + last_error)
		return false
	return apply_data(game, parsed)


## Terapkan dict save ke dunia berjalan. Tahan terhadap field
## hilang (default aman); tolak versi/ukuran yang tidak cocok.
static func apply_data(game, data: Dictionary) -> bool:
	if int(data.get("version", -1)) != SAVE_VERSION:
		last_error = "Versi simpanan %s tidak didukung (butuh v%d)." % [
			str(data.get("version", "?")), SAVE_VERSION,
		]
		push_error("MurimSave: " + last_error)
		return false
	var tiles_raw = data.get("tiles", null)
	if not (tiles_raw is Array) or (tiles_raw as Array).size() != TILE_COUNT:
		last_error = "Simpanan tidak cocok: tiles bukan 144x96."
		push_error("MurimSave: " + last_error)
		return false
	var entities_raw = data.get("entities", null)
	if not (entities_raw is Array):
		last_error = "Simpanan tidak cocok: entities bukan array."
		push_error("MurimSave: " + last_error)
		return false
	var sim = game.simulation_node()
	if sim == null:
		last_error = "Simulation belum ada — muat dibatalkan."
		push_error("MurimSave: " + last_error)
		return false
	var w = game.world_node()
	if w == null:
		last_error = "World belum ada — muat dibatalkan."
		push_error("MurimSave: " + last_error)
		return false

	# --- Waktu + RNG + era + cuaca ---
	game.seed_rng(int(data.get("seed", 1)))
	game.rng_state = int(data.get("rng_state", 1))
	game.year_float = float(data.get("year_float", 1.0))
	game.preset = str(data.get("preset", "jungwon"))
	var era_d: Dictionary = data.get("era", {})
	game.era_now = str(era_d.get("now", "harapan"))
	game.era_years_left = int(era_d.get("years_left", 40))
	game.weather_now = str(data.get("weather", "cerah"))

	# --- Tile + shade ---
	var tiles_arr: Array = tiles_raw
	var shade_arr: Array = data.get("shade", [])
	if "tiles" in w:
		w.set("tiles", PackedByteArray(tiles_arr))
		if shade_arr.size() == TILE_COUNT:
			w.set("shade", PackedFloat32Array(shade_arr))
	elif w.has_method("load_tiles"):
		w.load_tiles(tiles_arr, shade_arr)
	elif w.has_method("set_tile"):
		for y in range(96):
			for x in range(144):
				w.set_tile(x, y, int(tiles_arr[y * 144 + x]))
	# Bila World tidak menyediakan satu pun jalur di atas, tile
	# tetap dari generate terakhir — dicatat sebagai celah integrasi.

	# --- Entitas / desa / kerajaan (desa dulu: rujukan village
	# entitas divalidasi terhadap desa yang termuat) ---
	sim.reset_state()
	sim.load_villages(data.get("villages", []))
	sim.load_entities(entities_raw)
	var kingdoms_raw: Array = data.get("kingdoms", [])
	sim.kingdoms = []
	for k in kingdoms_raw:
		if k is Dictionary:
			sim.kingdoms.append(_kingdom_defaults(k))
	var pop_raw: Array = data.get("pop_history", [])
	sim.pop_history = pop_raw.duplicate(true)
	var next_d: Dictionary = data.get("next_ids", {})
	sim.next_kingdom_id = int(next_d.get("kingdom", sim.next_kingdom_id))
	sim.next_village_id = int(next_d.get("village", sim.next_village_id))
	sim.village_color_idx = int(next_d.get("village_color_idx", 0))
	var layers_d: Dictionary = data.get("layers", {})
	sim.load_fire(layers_d.get("fire", []))

	# --- Sesudah muat: JEDA + sinkron timer kalender ---
	game.paused = true
	game.set("_sim_acc", 0.0)
	sim.after_load()
	return true


## Default aman untuk satu kerajaan (field hilang -> default).
static func _kingdom_defaults(k: Dictionary) -> Dictionary:
	return {
		"id": int(k.get("id", -1)),
		"name": str(k.get("name", "")),
		"sp": str(k.get("sp", "manusia")),
		"capital_id": int(k.get("capital_id", -1)),
		"ruler_name": str(k.get("ruler_name", "")),
		"tax_rate": float(k.get("tax_rate", 0.10)),
		"leader_trait": str(k.get("leader_trait", "Adil")),
		"founded_year": int(k.get("founded_year", 1)),
	}
