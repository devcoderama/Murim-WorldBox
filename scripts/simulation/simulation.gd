# ============================================================
# Murim-WorldBox Godot 2D — scripts/simulation/simulation.gd
# Loop simulasi Fase 1 (PORT_SPEC §5): fixed timestep 0.05 dtk,
# makan/berburu/kawin/lahir/mati, desa berdiri + naik tier,
# ekonomi ringkas, api, regrowth tahunan, kultivasi (trigger
# terobosan), seed_civilization, dan serialisasi entitas/desa
# untuk save v1.
#
# Sumber: murim-pixel/src/simulation/simulation.ts,
# entities/villages.ts, society/economy.ts, entities/life.ts,
# entities/cultivation.ts. Angka mengikuti spec §5 (GDD menang).
#
# KETERGANTUNGAN (duck-typing, bukan type hint — supaya file ini
# lolos check-only sebelum Builder 2/3 mendarat):
# - Entity: scripts/entities/entity.gd (Builder 3) — dimuat dinamis
#   via ResourceLoader.exists; bila belum ada, spawn_* kembalikan
#   null + push_warning, sim jalan tanpa entitas baru.
# - World: /root/Main/World (Builder 2) — tile_at/set_tile; bila
#   belum ada, semua tile dianggap GRASS (sim tetap jalan).
# - Game: autoload /root/Game — RNG, year_float, era, cuaca.
# - Kultivasi: rumus §8 diimplementasikan DI SINI (metode
#   qi_* / try_breakthrough) memakai data/realms.gd, karena
#   cultivation.gd Builder 3 belum ada dan step_entity harus
#   jalan; saat cultivation.gd mendarat, integrasi tinggal
#   mengarahkan ulang pemanggilan ini ke sana (rumus sama).
# - Nama orang/tempat: generator sederhana NAME_A+NAME_B (web
#   memakai sistem bahasa; Fase 2 bisa menggantinya tanpa
#   mengubah save — nama hanya string).
# ============================================================
class_name Simulation
extends Node

const VillageScript = preload("res://scripts/simulation/village.gd")
const RealmsData = preload("res://data/realms.gd")
const ProvincesData = preload("res://data/provinces.gd")

## --- Tile (web types.ts: Deep 0, Water 1, Sand 2, Grass 3,
## Forest 4, Mountain 5, Snow 6) — HARUS sama dengan
## constants.gd Builder 1. ---
const TILE_DEEP: int = 0
const TILE_WATER: int = 1
const TILE_SAND: int = 2
const TILE_GRASS: int = 3
const TILE_FOREST: int = 4
const TILE_MOUNT: int = 5
const TILE_SNOW: int = 6

const TW: int = 144
const TH: int = 96
const YEAR_SEC: float = 60.0
const SPEED_SCALE: float = 0.5
const SIM_STEP: float = 0.05
const POP_CAP: int = 850
const VILLAGE_FOUND_NEIGHBORS: int = 5
const VILLAGE_JOIN_RADIUS2: float = 120.0
const FIRE_SPREAD_SEC: float = 0.35
const FIRE_SPREAD_CHANCE: float = 0.06
const FIRE_DAMAGE: float = 2.4
const FIRE_DURATION_MIN: float = 1.2
const FIRE_DURATION_MAX: float = 2.4
const RETALIATE_DAMAGE_MIN: float = 2.0
const RETALIATE_DAMAGE_MAX: float = 5.0
const CULTIVATE_START_CHANCE: float = 0.01

## Spesies (web species.ts §5.3).
const SPECIES: Dictionary = {
	"manusia": {
		"hp": 34.0, "speed": 7.5, "life": [55.0, 90.0], "diet": "plant",
		"build": true, "adult_age": 14.0, "gest": 0.75, "gap": 1.5,
		"twin": 0.02, "pref": [TILE_GRASS, TILE_FOREST, TILE_SAND],
	},
	"domba": {
		"hp": 14.0, "speed": 6.0, "life": [10.0, 18.0], "diet": "plant",
		"build": false, "adult_age": 2.0, "gest": 0.42, "gap": 0.9,
		"twin": 0.10, "pref": [TILE_GRASS, TILE_FOREST],
	},
	"serigala": {
		"hp": 34.0, "speed": 10.0, "life": [12.0, 20.0], "diet": "meat",
		"build": false, "adult_age": 2.0, "gest": 0.2, "gap": 1.0,
		"twin": 0.40, "pref": [TILE_GRASS, TILE_FOREST, TILE_SNOW],
	},
}
const ALL_TRAITS: Array[String] = [
	"kuat", "lincah", "subur", "rakus", "bijak",
	"pemberani", "penakut", "tahanpenyakit", "saleh",
]
## Bagian nama (web species.ts NAME_A / NAME_B).
const NAME_A: Array[String] = [
	"Astra", "Bumi", "Kala", "Tirta", "Wana", "Arga", "Sura", "Nusa",
	"Cakra", "Bayu", "Rimba", "Mega", "Loka", "Dewata", "Pala",
]
const NAME_B: Array[String] = [
	"pura", "giri", "sari", "nagara", "wangi", "tani", "mukta",
	"loka", "jaya", "sena", "ratih", "bumi", "kencana",
]
const LEADER_TRAITS: Array[String] = [
	"Adil", "Serakah", "Agresif", "Diplomatis", "Saleh", "Cendekia",
]
const SEASON_GROWTH: Dictionary = {
	"semi": 1.5, "panas": 1.0, "gugur": 0.6, "dingin": 0.1,
}

## --- State sim ---
var entities: Array = []
var villages: Array = []
var kingdoms: Array = []
var pop_history: Array = []
## Api: {tile_idx: sisa_detik}.
var fire: Dictionary = {}
var ever_lived_species: Dictionary = {}
var next_village_id: int = 1
var next_kingdom_id: int = 1
var village_color_idx: int = 0
var colonize_cd: Dictionary = {}

var _fire_timer: float = 0.0
var _village_timer: float = 0.0
var _last_month_idx: int = -1
var _last_year_idx: int = -1


# ============================================================
# Akses ke Game / World (duck-typing — lihat header).
# ============================================================

func _game():
	return get_node_or_null("/root/Game")


func _world():
	return get_node_or_null("/root/Main/World")


func _rng_next() -> float:
	var g = _game()
	if g != null:
		return float(g.rng_next())
	return randf()


func _rng_chance(p: float) -> bool:
	return _rng_next() < p


func _rng_range(a: float, b: float) -> float:
	return a + _rng_next() * (b - a)


func _rng_int(a: int, b: int) -> int:
	return a + int(_rng_next() * float(b - a + 1))


func _year() -> float:
	var g = _game()
	if g != null:
		return float(g.year_float)
	return 1.0


func _season() -> String:
	var g = _game()
	if g != null:
		return str(g.current_season())
	return "semi"


func _weather() -> String:
	var g = _game()
	if g != null:
		return str(g.weather_now)
	return "cerah"


func _era() -> String:
	var g = _game()
	if g != null:
		return str(g.era_now)
	return "harapan"


func _emit(signal_name: String, args: Array = []) -> void:
	var g = _game()
	if g != null:
		g.emit_signal(signal_name, args)


## Kontrak §13: delegasi kalender ke Game (pemilik year_float).
func current_season() -> String:
	return _season()


func month_index() -> int:
	var g = _game()
	if g != null:
		return int(g.month_index())
	return 0


# ============================================================
# Tile (via World; fallback GRASS bila World belum ada).
# ============================================================

func tile_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= TW or y >= TH:
		return TILE_WATER
	var w = _world()
	if w != null and w.has_method("tile_at"):
		return int(w.tile_at(x, y))
	return TILE_GRASS


func set_tile(x: int, y: int, t: int) -> void:
	var w = _world()
	if w != null and w.has_method("set_tile"):
		w.set_tile(x, y, t)


func is_water_tile(t: int) -> bool:
	return t == TILE_DEEP or t == TILE_WATER


func is_land_tile(t: int) -> bool:
	return t >= TILE_SAND


func _is_flammable(t: int) -> bool:
	return t == TILE_FOREST or t == TILE_GRASS


static func _dist2(ax: float, ay: float, bx: float, by: float) -> float:
	var dx: float = ax - bx
	var dy: float = ay - by
	return dx * dx + dy * dy


## Cari darat dekat (cx, cy): radius membesar 2..26, 14 cobaan
## per radius; cadangan 200 titik acak. (-1,-1) bila gagal.
func find_land_near(cx: int, cy: int, prefs: Array) -> Vector2i:
	for r in range(2, 26, 2):
		for i in range(14):
			var x: int = clampi(int(round(cx + _rng_range(-r, r))), 1, TW - 2)
			var y: int = clampi(int(round(cy + _rng_range(-r, r))), 1, TH - 2)
			var t: int = tile_at(x, y)
			if is_land_tile(t) and (prefs.is_empty() or prefs.has(t)):
				return Vector2i(x, y)
	for k in range(200):
		var x2: int = _rng_int(1, TW - 2)
		var y2: int = _rng_int(1, TH - 2)
		if is_land_tile(tile_at(x2, y2)):
			return Vector2i(x2, y2)
	return Vector2i(-1, -1)


# ============================================================
# Entity — baca/tulis field toleran + spawn.
# ============================================================

## Script entitas per spesies (INTEGRASI): "manusia" -> Pendekar (sprite
## sekte + kultivasi), "domba"/"serigala" -> Animal, lainnya -> Entity
## dasar. Sebelumnya SEMUA spesies memakai entity.gd dasar (tanpa
## Sprite2D) sehingga entitas tidak terlihat sama sekali.
var _entity_scripts: Dictionary = {}


func _get_entity_script(sp: String = ""):
	if _entity_scripts.has(sp):
		return _entity_scripts.get(sp)
	var path: String = "res://scripts/entities/entity.gd"
	match sp:
		"manusia":
			path = "res://scripts/entities/pendekar.gd"
		"domba", "serigala":
			path = "res://scripts/entities/animal.gd"
	if ResourceLoader.exists(path):
		_entity_scripts[sp] = load(path)
		return _entity_scripts[sp]
	return null


## Baca field entitas; default bila field tidak ada (mis. Entity
## versi lama). Dipakai jalur save + logika yang harus toleran.
## Peta field gaya-web -> field Entity (Node2D): web memakai "x"/"y"/
## "tx"/"ty"/"village"/"name", Entity memakai tile_pos/target_pos/
## village_id/entity_name. Dict (data save) memakai kunci web apa adanya.
func _ef(e, field: String, default):
	if e == null:
		return default
	if e is Dictionary:
		return e.get(field, default)
	match field:
		"x":
			if "tile_pos" in e:
				var tp: Vector2 = e.get("tile_pos")
				return tp.x
		"y":
			if "tile_pos" in e:
				var tp: Vector2 = e.get("tile_pos")
				return tp.y
		"tx":
			if "target_pos" in e:
				var tp: Vector2 = e.get("target_pos")
				return tp.x
		"ty":
			if "target_pos" in e:
				var tp: Vector2 = e.get("target_pos")
				return tp.y
		"village":
			if "village_id" in e:
				return e.get("village_id")
		"name":
			if "entity_name" in e:
				return e.get("entity_name")
	if field in e:
		var v = e.get(field)
		return default if v == null else v
	return default


func _set_field(e, field: String, value) -> void:
	if e == null:
		return
	if e is Dictionary:
		e[field] = value
		return
	match field:
		"x":
			if "tile_pos" in e:
				var tp: Vector2 = e.get("tile_pos")
				tp.x = float(value)
				e.set("tile_pos", tp)
			return
		"y":
			if "tile_pos" in e:
				var tp: Vector2 = e.get("tile_pos")
				tp.y = float(value)
				e.set("tile_pos", tp)
			return
		"tx":
			if "target_pos" in e:
				var tp: Vector2 = e.get("target_pos")
				tp.x = float(value)
				e.set("target_pos", tp)
			return
		"ty":
			if "target_pos" in e:
				var tp: Vector2 = e.get("target_pos")
				tp.y = float(value)
				e.set("target_pos", tp)
			return
		"village":
			if "village_id" in e:
				e.set("village_id", int(value))
				return
		"name":
			# JANGAN pernah set Node.name ("" -> error set_name) —
			# nama orang ada di entity_name.
			if "entity_name" in e:
				e.set("entity_name", str(value))
				return
			if str(value) != "":
				e.set("name", str(value))
			return
	if field in e:
		e.set(field, value)


## Tetapkan desa ke entitas SEKALIGUS nama/warna desa + warna sekte
## (Pendekar.refresh_sect). Satu-satunya tempat penugasan desa untuk
## entitas hidup; lepas desa (kelaparan) tetap pakai _set_field.
func _assign_village(e, v) -> void:
	if e == null or v == null:
		return
	_set_field(e, "village", int(v.id))
	if "village_name" in e:
		e.set("village_name", str(v.name))
	if "village_color" in e:
		e.set("village_color", str(v.color))
	if e.has_method("refresh_sect"):
		e.refresh_sect()


func _has_trait(e, t: String) -> bool:
	return t in (_ef(e, "traits", []) as Array)


func _age_stage(e) -> String:
	var cfg: Dictionary = SPECIES.get(str(_ef(e, "sp", "manusia")), {})
	var adult: float = float(cfg.get("adult_age", 14.0))
	var age: float = float(_ef(e, "age", 0.0))
	var max_age: float = float(_ef(e, "max_age", 80.0))
	if age < 2.0:
		return "bayi"
	if age < adult:
		return "anak"
	if age > max_age * 0.75:
		return "tua"
	return "dewasa"


func _gen_person_name() -> String:
	return NAME_A[_rng_int(0, NAME_A.size() - 1)] + NAME_B[_rng_int(0, NAME_B.size() - 1)]


func _gen_place_name() -> String:
	return NAME_A[_rng_int(0, NAME_A.size() - 1)] + NAME_B[_rng_int(0, NAME_B.size() - 1)]


## Undi bakat 1..5 (spec §8): r<0.001 -> 5, r<0.021 -> 4, else 1..3.
func roll_talent() -> int:
	var r: float = _rng_next()
	if r < 0.001:
		return 5
	if r < 0.021:
		return 4
	return _rng_int(1, 3)


## Undi sifat bayi: tiap sifat orang tua 40% diwariskan (maks 2),
## lalu jumlah akhir 35% 0 / 45% 1 / 20% 2 (web life.ts).
func roll_traits(parents: Array) -> Array:
	var out: Array = []
	for p in parents:
		for t in (_ef(p, "traits", []) as Array):
			if not out.has(t) and out.size() < 2 and _rng_chance(0.4):
				out.append(t)
	var r: float = _rng_next()
	var want: int = 0 if r < 0.35 else (1 if r < 0.8 else 2)
	while out.size() < want:
		var cand: String = ALL_TRAITS[_rng_int(0, ALL_TRAITS.size() - 1)]
		if not out.has(cand):
			out.append(cand)
	return out


## Spawn satu makhluk (web spawnCritter). Kembalikan null bila
## POP_CAP penuh, spesies tak dikenal, atau entity.gd belum ada.
func spawn_critter(sp: String, tx: int, ty: int, age: float = -1.0, talent_override: int = -1):
	if entities.size() >= POP_CAP:
		return null
	if not SPECIES.has(sp):
		return null
	var script = _get_entity_script(sp)
	if script == null:
		push_warning("Simulation.spawn_critter: script entitas %s belum ada — spawn dibatalkan." % sp)
		return null
	var cfg: Dictionary = SPECIES[sp]
	var e = script.new()
	# Animal._init default kind = SHEEP; serigala di-set eksplisit
	# SEBELUM add_child (refresh_visual jalan di _ready).
	if sp == "serigala":
		_set_field(e, "kind", 1)
	var life: Array = cfg["life"]
	_set_field(e, "sp", sp)
	_set_field(e, "x", float(tx) + _rng_range(-0.4, 0.4))
	_set_field(e, "y", float(ty) + _rng_range(-0.4, 0.4))
	_set_field(e, "tx", float(tx))
	_set_field(e, "ty", float(ty))
	_set_field(e, "hp", float(cfg["hp"]))
	_set_field(e, "max_hp", float(cfg["hp"]))
	_set_field(e, "age", age if age >= 0.0 else _rng_range(float(cfg["adult_age"]), float(cfg["adult_age"]) + 10.0))
	_set_field(e, "max_age", _rng_range(float(life[0]), float(life[1])))
	_set_field(e, "hunger", _rng_range(65.0, 100.0))
	_set_field(e, "think", _rng_range(0.0, 0.4))
	_set_field(e, "atk_cd", 0.0)
	_set_field(e, "repro_cd", _rng_range(0.2, 1.0))
	_set_field(e, "poison", 0.0)
	_set_field(e, "village", -1)
	_set_field(e, "wob", _rng_range(0.0, TAU))
	_set_field(e, "dead", false)
	_set_field(e, "sex", 1 if _rng_chance(0.5) else 0)
	_set_field(e, "preg", 0.0)
	_set_field(e, "traits", roll_traits([]))
	_set_field(e, "name", _gen_person_name() if bool(cfg["build"]) else "")
	_set_field(e, "clan_id", -1)
	_set_field(e, "job", "takada")
	_set_field(e, "sick_id", 0)
	_set_field(e, "sick_phase", 0)
	_set_field(e, "sick_t", 0.0)
	_set_field(e, "sick_will_die", false)
	_set_field(e, "immune_t", 0.0)
	_set_field(e, "graze_mult", 1.0)
	_set_field(e, "role", "")
	_set_field(e, "role_tier", 0)
	_set_field(e, "role_xp", 0)
	_set_field(e, "mana", 0.0)
	_set_field(e, "mana_max", 0.0)
	_set_field(e, "ability_cd", {})
	_set_field(e, "deeds", [])
	_set_field(e, "school", "")
	_set_field(e, "fx_atk", 1.0)
	_set_field(e, "fx_def", 1.0)
	_set_field(e, "fx_until", 0.0)
	_set_field(e, "bless_until", 0.0)
	_set_field(e, "stash", 0.0)
	_set_field(e, "stash_cur", -1)
	_set_field(e, "qi", 0.0)
	_set_field(e, "realm", 1 if sp == "manusia" else 0)
	_set_field(e, "realm_stage", 0)
	_set_field(e, "cultivate_until", 0.0)
	_set_field(e, "talent", talent_override if (sp == "manusia" and talent_override >= 1) else (roll_talent() if sp == "manusia" else 0))
	_set_field(e, "prey_ref", null)
	if e is Node:
		add_child(e)
	entities.append(e)
	ever_lived_species[sp] = true
	return e


## Klaster: n makhluk di sekitar (cx, cy), radius ±4 tile,
## hanya di tile only_tiles. Kembalikan jumlah yang lahir.
func spawn_cluster(sp: String, cx: int, cy: int, n: int, only_tiles: Array) -> int:
	var placed: int = 0
	var tries: int = 0
	while placed < n and tries < n * 30:
		tries += 1
		var x: int = clampi(int(round(cx + _rng_range(-4.0, 4.0))), 1, TW - 2)
		var y: int = clampi(int(round(cy + _rng_range(-4.0, 4.0))), 1, TH - 2)
		var t: int = tile_at(x, y)
		if is_land_tile(t) and (only_tiles.is_empty() or only_tiles.has(t)):
			if spawn_critter(sp, x, y) != null:
				placed += 1
	return placed


func entity_count() -> int:
	return entities.size()


# ============================================================
# Kultivasi (PORT_SPEC §8; data/realms.gd).
# ============================================================

func qi_needed_for_next_realm(realm: int) -> float:
	if realm < 1 or realm >= 8:
		return INF
	return float(RealmsData.QI_NEEDED[realm - 1])


func terrain_qi_mult(e) -> float:
	var t: int = tile_at(int(round(float(_ef(e, "x", 0.0)))), int(round(float(_ef(e, "y", 0.0)))))
	var m: float = 1.0
	if t == TILE_MOUNT or t == TILE_SNOW:
		m = float(RealmsData.QI_MULT_MOUNT_SNOW)
	elif t == TILE_FOREST:
		m = float(RealmsData.QI_MULT_FOREST)
	var ex: int = int(round(float(_ef(e, "x", 0.0))))
	var ey: int = int(round(float(_ef(e, "y", 0.0))))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if is_water_tile(tile_at(ex + dx, ey + dy)):
				return m * float(RealmsData.QI_MULT_WATER_NEAR)
	return m


func qi_gain_per_year(e) -> float:
	var realm: int = int(_ef(e, "realm", 0))
	var talent: int = int(_ef(e, "talent", 0))
	if realm < 1 or talent < 1:
		return 0.0
	var gain: float = float(RealmsData.QI_BASE_PER_YEAR) * (0.5 + talent * 0.5) * terrain_qi_mult(e)
	if float(_ef(e, "bless_until", 0.0)) > _year():
		gain *= 3.0
	return gain


func update_realm_stage(e) -> void:
	var realm: int = int(_ef(e, "realm", 0))
	if realm < 1:
		_set_field(e, "realm_stage", 0)
		return
	var need: float = qi_needed_for_next_realm(realm)
	if need == INF or need <= 0.0:
		_set_field(e, "realm_stage", 3)
		return
	var frac: float = clampf(float(_ef(e, "qi", 0.0)) / need, 0.0, 1.0)
	_set_field(e, "realm_stage", mini(3, int(frac * 4.0)))


func is_cultivating(e) -> bool:
	return int(_ef(e, "realm", 0)) >= 1 and float(_ef(e, "cultivate_until", 0.0)) > 0.0 and _year() < float(_ef(e, "cultivate_until", 0.0))


func can_start_cultivation(e) -> bool:
	return str(_ef(e, "sp", "")) == "manusia" \
		and int(_ef(e, "realm", 0)) >= 1 \
		and float(_ef(e, "cultivate_until", 0.0)) <= 0.0 \
		and _age_stage(e) == "dewasa" \
		and int(_ef(e, "village", -1)) >= 0 \
		and float(_ef(e, "hunger", 0.0)) >= 30.0 \
		and float(_ef(e, "preg", 0.0)) <= 0.0 \
		and int(_ef(e, "sick_id", 0)) == 0 \
		and _ef(e, "prey_ref", null) == null


func start_cultivation(e) -> void:
	_set_field(e, "cultivate_until", _year() + _rng_range(float(RealmsData.CULTIVATE_MIN_YEARS), float(RealmsData.CULTIVATE_MAX_YEARS)))
	_set_field(e, "tx", float(_ef(e, "x", 0.0)))
	_set_field(e, "ty", float(_ef(e, "y", 0.0)))


func cancel_cultivation(e) -> void:
	_set_field(e, "cultivate_until", 0.0)


func end_cultivation_session(e) -> void:
	_set_field(e, "cultivate_until", 0.0)
	try_breakthrough(e)


## Terobosan: sukses -> realm+1 (surplus Qi terbawa), umur maks
## diperpanjang; gagal -> Qi dipotong setengah, TANPA kematian
## (Fase 1, spec §8). Realm 8 maks 1 per dunia (tanpa penalti).
func try_breakthrough(e) -> bool:
	var realm: int = int(_ef(e, "realm", 0))
	if realm < 1 or realm >= 8:
		return false
	var need: float = qi_needed_for_next_realm(realm)
	if float(_ef(e, "qi", 0.0)) < need:
		return false
	var next: int = realm + 1
	if next == 8:
		for o in entities:
			if o != e and int(_ef(o, "realm", 0)) == 8:
				return false
	var talent: int = int(_ef(e, "talent", 0))
	var chance: float = clampf(
		float(RealmsData.BREAKTHROUGH_BASE) + talent * float(RealmsData.BREAKTHROUGH_PER_TALENT) - float(RealmsData.BREAKTHROUGH_PER_REALM_ABOVE_2) * float(maxi(0, next - 2)),
		float(RealmsData.BREAKTHROUGH_MIN), float(RealmsData.BREAKTHROUGH_MAX))
	if _rng_chance(chance):
		_set_field(e, "qi", float(_ef(e, "qi", 0.0)) - need)
		_set_field(e, "realm", next)
		update_realm_stage(e)
		var max_age: float = float(RealmsData.REALM_MAX_AGE[next - 1])
		if max_age > float(_ef(e, "max_age", 0.0)):
			_set_field(e, "max_age", max_age)
		_emit("breakthrough", [e, next, true])
		return true
	_set_field(e, "qi", float(int(float(_ef(e, "qi", 0.0)) / 2.0)))
	update_realm_stage(e)
	_emit("breakthrough", [e, next, false])
	return false


func realm_display_name(e) -> String:
	var realm: int = int(_ef(e, "realm", 0))
	if realm < 1:
		return "—"
	var stage: int = clampi(int(_ef(e, "realm_stage", 0)), 0, 3)
	return str(RealmsData.REALM_NAMES[realm - 1]) + " " + str(RealmsData.REALM_STAGE_NAMES[stage])


func talent_stars(talent: int) -> String:
	var s: String = ""
	for i in range(5):
		s += "★" if i < talent else "☆"
	return s


# ============================================================
# Desa — found_village, update_villages, village_pop.
# ============================================================

func village_by_id(id: int):
	for v in villages:
		if int(v.id) == id:
			return v
	return null


func village_pop(v) -> int:
	if v == null:
		return 0
	return v.village_pop(entities)


func _house_at(x: int, y: int) -> bool:
	for v in villages:
		for h in (v.houses as Array):
			if int(h.x) == x and int(h.y) == y:
				return true
	return false


## Dirikan desa dari anchor (web foundVillage). no_recruit=true
## untuk kota bernama saat seed_civilization (klaster ditetapkan
## eksplisit pemanggil supaya situs dekat tak saling mencuri warga).
func found_village(anchor, no_recruit: bool = false):
	var g = _game()
	var color: String = VillageScript.VILLAGE_COLORS[village_color_idx % VillageScript.VILLAGE_COLORS.size()]
	village_color_idx += 1
	var v = VillageScript.new()
	v.setup(
		next_village_id, float(_ef(anchor, "x", 0.0)), float(_ef(anchor, "y", 0.0)),
		str(_ef(anchor, "sp", "manusia")), color,
		int(g.year_int()) if g != null else 1, _gen_place_name())
	next_village_id += 1
	for i in range(3):
		var p: Vector2i = find_land_near(int(v.x), int(v.y), [TILE_GRASS, TILE_FOREST, TILE_SAND, TILE_SNOW])
		if p.x >= 0 and not _house_at(p.x, p.y):
			v.add_house(p)
	villages.append(v)
	if not no_recruit:
		for e in entities:
			if str(_ef(e, "sp", "")) == str(v.sp) and int(_ef(e, "village", -1)) < 0 \
					and _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(v.x), float(v.y)) <= 144.0:
				_assign_village(e, v)
	_adopt_city_site(v)
	_emit("village_founded", [v])
	return v


## Adopsi kota bernama (Jungwon): desa baru dalam jarak^2 <= 144
## dari situs CITY_SITES yang namanya belum diklaim desa lain ->
## ambil nama + tier situs itu (situs terdekat yang masih bebas).
## Tier 2 -> rumah sampai 8; tier 3 -> sampai 20 (maks 60 cobaan);
## tier >= 2 -> pasar dibuka.
func _adopt_city_site(v) -> void:
	var best: Dictionary = {}
	var best_d: float = 144.0
	for cs in (ProvincesData.CITY_SITES as Array):
		var d: float = _dist2(float(v.x), float(v.y), float(cs["tx"]), float(cs["ty"]))
		if d > best_d:
			continue
		var claimed: bool = false
		for q in villages:
			if str(q.name) == str(cs["name"]):
				claimed = true
				break
		if claimed:
			continue
		best_d = d
		best = cs
	if best.is_empty():
		return
	var s_tier: int = int(best.get("tier_awal", 0))
	v.name = str(best["name"])
	v.tier = s_tier
	var target: int = 20 if s_tier == 3 else 8
	var guard: int = 0
	while v.houses.size() < target and guard < 60:
		guard += 1
		var hp: Vector2i = find_land_near(int(v.x), int(v.y), [TILE_GRASS, TILE_FOREST, TILE_SAND, TILE_SNOW])
		if hp.x >= 0 and not _house_at(hp.x, hp.y):
			v.add_house(hp)
	if s_tier >= 2:
		v.flags["market"] = true


## Cek pendirian desa baru, 1× per detik sim (spec §5.6):
## manusia dewasa tanpa desa + >=5 dewasa sejenis radius 6.
func update_villages(_dt: float) -> void:
	for e in entities:
		if bool(_ef(e, "dead", false)):
			continue
		if str(_ef(e, "sp", "")) != "manusia":
			continue
		if int(_ef(e, "village", -1)) >= 0:
			continue
		if _age_stage(e) != "dewasa" and _age_stage(e) != "tua":
			continue
		var near: int = 0
		for o in entities:
			if o == e or bool(_ef(o, "dead", false)):
				continue
			if str(_ef(o, "sp", "")) != "manusia":
				continue
			var st: String = _age_stage(o)
			if st != "dewasa" and st != "tua":
				continue
			if _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(_ef(o, "x", 0.0)), float(_ef(o, "y", 0.0))) <= 36.0:
				near += 1
		if near >= VILLAGE_FOUND_NEIGHBORS:
			found_village(e)
			break


# ============================================================
# Kerajaan (aliansi) — Fase 1: data + ibu kota tier 4 saja.
# Perang/diplomasi Fase 2 (spec §5.6).
# ============================================================

func _kingdom_by_id(id: int):
	for k in kingdoms:
		if int((k as Dictionary).get("id", -1)) == id:
			return k
	return null


func form_kingdom(v) -> Dictionary:
	var ruler_name: String = "—"
	var oldest: float = -1.0
	for e in entities:
		if int(_ef(e, "village", -1)) == int(v.id) and not bool(_ef(e, "dead", false)):
			if float(_ef(e, "age", 0.0)) > oldest:
				oldest = float(_ef(e, "age", 0.0))
				ruler_name = str(_ef(e, "name", "—"))
	var k: Dictionary = {
		"id": next_kingdom_id,
		"name": _gen_place_name(),
		"sp": str(v.sp),
		"capital_id": int(v.id),
		"ruler_name": ruler_name,
		"tax_rate": 0.10,
		"leader_trait": LEADER_TRAITS[_rng_int(0, LEADER_TRAITS.size() - 1)],
		"founded_year": int(_game().year_int()) if _game() != null else 1,
	}
	next_kingdom_id += 1
	kingdoms.append(k)
	v.kingdom_id = int(k["id"])
	# Desa sejenis merdeka di sekitar (radius 40) ikut bergabung.
	for q in villages:
		if q == v:
			continue
		if int(q.kingdom_id) >= 0:
			continue
		if str(q.sp) != str(v.sp):
			continue
		if _dist2(float(q.x), float(q.y), float(v.x), float(v.y)) <= 1600.0:
			q.kingdom_id = int(k["id"])
	# Ibu kota -> tier 4 + istana (lewat upgrade).
	var old_tier: int = int(v.tier)
	if v.upgrade(true, false) > old_tier:
		_emit("village_tier_up", [v, int(v.tier)])
	return k


# ============================================================
# step_entity — prioritas perilaku web simulation.ts §5.4.
# ============================================================

func _nearest_prey(e, search_range: float):
	var cfg: Dictionary = SPECIES.get(str(_ef(e, "sp", "manusia")), {})
	var best = null
	var bd: float = search_range * search_range
	var weak = null
	var wd: float = search_range * search_range
	for o in entities:
		if o == e or bool(_ef(o, "dead", false)):
			continue
		var osp: String = str(_ef(o, "sp", ""))
		var is_prey: bool = osp == "domba" \
			or (cfg.get("hostile", []) as Array).has(osp) \
			or (str(cfg.get("diet", "")) == "meat" and osp != "serigala" and osp != str(_ef(e, "sp", "")))
		if str(_ef(e, "sp", "")) == "serigala" and osp == "serigala":
			is_prey = false
		if not is_prey:
			continue
		var d: float = _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(_ef(o, "x", 0.0)), float(_ef(o, "y", 0.0)))
		if osp == "domba" and d < wd:
			wd = d
			weak = o
		if d < bd:
			bd = d
			best = o
	if str(cfg.get("diet", "")) == "meat" and weak != null:
		return weak
	return best


func _food_tile_near(e, search_range: float) -> Vector2i:
	for i in range(10):
		var x: int = clampi(int(round(float(_ef(e, "x", 0.0)) + _rng_range(-search_range, search_range))), 0, TW - 1)
		var y: int = clampi(int(round(float(_ef(e, "y", 0.0)) + _rng_range(-search_range, search_range))), 0, TH - 1)
		var t: int = tile_at(x, y)
		if t == TILE_GRASS or t == TILE_FOREST:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


func _speed_for(e) -> float:
	var cfg: Dictionary = SPECIES.get(str(_ef(e, "sp", "manusia")), {})
	var t: int = tile_at(int(round(float(_ef(e, "x", 0.0)))), int(round(float(_ef(e, "y", 0.0)))))
	var mult: float
	if t == TILE_GRASS:
		mult = 1.0
	elif t == TILE_SAND:
		mult = 0.85
	elif t == TILE_FOREST:
		mult = 1.0 if str(_ef(e, "sp", "")) == "serigala" else 0.75
	elif t == TILE_MOUNT:
		mult = 0.45
	elif t == TILE_SNOW:
		mult = 0.90 if str(_ef(e, "sp", "")) == "serigala" else 0.65
	elif is_water_tile(t):
		mult = 0.35
	else:
		mult = 1.0
	mult *= 0.85 if _season() == "dingin" else 1.0
	mult *= 0.85 if _weather() != "cerah" else 1.0
	var st: String = _age_stage(e)
	mult *= 1.0 if st == "dewasa" else (0.75 if st == "tua" else 0.6)
	if float(_ef(e, "hunger", 100.0)) <= 0.0:
		mult *= 0.6
	if int(_ef(e, "sick_id", 0)) > 0 and int(_ef(e, "sick_phase", 0)) == 2:
		mult *= 0.7
	if _has_trait(e, "lincah"):
		mult *= 1.15
	mult = clampf(mult, 0.2, 1.8)
	return float(cfg.get("speed", 7.5)) * SPEED_SCALE * mult


func step_entity(e, dt: float) -> void:
	var cfg: Dictionary = SPECIES.get(str(_ef(e, "sp", "manusia")), {})
	var dt_year: float = dt / YEAR_SEC
	# 1. Penuaan & lapar.
	_set_field(e, "age", float(_ef(e, "age", 0.0)) + dt_year)
	var hunger_drain: float = dt_year * 9.0 * (1.25 if _has_trait(e, "rakus") else 1.0) * (1.3 if float(_ef(e, "preg", 0.0)) > 0.0 else 1.0)
	_set_field(e, "hunger", float(_ef(e, "hunger", 100.0)) - hunger_drain)
	_set_field(e, "atk_cd", float(_ef(e, "atk_cd", 0.0)) - dt)
	_set_field(e, "think", float(_ef(e, "think", 0.0)) - dt)
	_set_field(e, "repro_cd", float(_ef(e, "repro_cd", 0.0)) - dt_year)
	if float(_ef(e, "immune_t", 0.0)) > 0.0:
		_set_field(e, "immune_t", float(_ef(e, "immune_t", 0.0)) - dt_year)
	if float(_ef(e, "poison", 0.0)) > 0.0:
		_set_field(e, "poison", float(_ef(e, "poison", 0.0)) - dt)
		_set_field(e, "hp", float(_ef(e, "hp", 0.0)) - dt * 2.2)
	# 2. Mati: usia / kelaparan / HP habis / tenggelam.
	if float(_ef(e, "age", 0.0)) >= float(_ef(e, "max_age", 80.0)):
		_set_field(e, "dead", true)
		return
	if float(_ef(e, "hunger", 100.0)) <= 0.0:
		_set_field(e, "hunger", 0.0)
		_set_field(e, "hp", float(_ef(e, "hp", 0.0)) - dt * 1.6)
	if float(_ef(e, "hp", 0.0)) <= 0.0:
		_set_field(e, "dead", true)
		return
	var my_tile: int = tile_at(int(round(float(_ef(e, "x", 0.0)))), int(round(float(_ef(e, "y", 0.0)))))
	if is_water_tile(my_tile):
		_set_field(e, "hp", float(_ef(e, "hp", 0.0)) - dt * 4.0)
		if float(_ef(e, "hp", 0.0)) <= 0.0:
			_set_field(e, "dead", true)
			return
	# 3. Makan di tempat (tumbuhan).
	if str(cfg.get("diet", "")) == "plant" and (my_tile == TILE_GRASS or my_tile == TILE_FOREST) and float(_ef(e, "hunger", 100.0)) < 92.0:
		_set_field(e, "hunger", minf(100.0, float(_ef(e, "hunger", 0.0)) + dt * 16.0 * float(_ef(e, "graze_mult", 1.0))))
		if float(_ef(e, "hp", 0.0)) < float(_ef(e, "max_hp", 0.0)):
			_set_field(e, "hp", minf(float(_ef(e, "max_hp", 0.0)), float(_ef(e, "hp", 0.0)) + dt * 1.2))
	# 4. Siklus pikir.
	if float(_ef(e, "think", 0.0)) <= 0.0:
		_set_field(e, "think", _rng_range(0.25, 0.55))
		# Daya dukung padang: >12 sejenis dalam radius 2 -> rumput 0.45.
		if str(cfg.get("diet", "")) == "plant" and not bool(cfg.get("build", false)):
			var crowd: int = 0
			for o in entities:
				if o != e and str(_ef(o, "sp", "")) == str(_ef(e, "sp", "")) \
						and _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(_ef(o, "x", 0.0)), float(_ef(o, "y", 0.0))) <= 4.0:
					crowd += 1
			_set_field(e, "graze_mult", 0.45 if crowd > 12 else 1.0)
		# Warga desa makan dari lumbung bila lapar < 55.
		if int(_ef(e, "village", -1)) >= 0 and float(_ef(e, "hunger", 100.0)) < 55.0:
			var home = village_by_id(int(_ef(e, "village", -1)))
			if home != null and float(home.stock.get("food", 0.0)) >= 1.0:
				var need: int = int(ceil((55.0 - float(_ef(e, "hunger", 0.0))) / 20.0))
				var take: int = mini(need, int(home.stock.get("food", 0.0)))
				if take > 0:
					home.stock["food"] = float(home.stock.get("food", 0.0)) - float(take)
					_set_field(e, "hunger", minf(100.0, float(_ef(e, "hunger", 0.0)) + take * 20.0))
		var prey = null
		if str(cfg.get("diet", "")) == "meat" or not (cfg.get("hostile", []) as Array).is_empty():
			prey = _nearest_prey(e, 9.0 if float(_ef(e, "hunger", 100.0)) < 55.0 or not (cfg.get("hostile", []) as Array).is_empty() else 5.0)
		if prey != null:
			if is_cultivating(e):
				cancel_cultivation(e)
			_set_field(e, "tx", float(_ef(prey, "x", 0.0)))
			_set_field(e, "ty", float(_ef(prey, "y", 0.0)))
			_set_field(e, "prey_ref", prey)
		elif is_cultivating(e):
			_set_field(e, "tx", float(_ef(e, "x", 0.0)))
			_set_field(e, "ty", float(_ef(e, "y", 0.0)))
		elif float(_ef(e, "hunger", 100.0)) < 55.0:
			var f: Vector2i = _food_tile_near(e, 9.0)
			if f.x >= 0:
				_set_field(e, "tx", float(f.x))
				_set_field(e, "ty", float(f.y))
		elif can_start_cultivation(e) and _rng_chance(CULTIVATE_START_CHANCE):
			start_cultivation(e)
		elif int(_ef(e, "village", -1)) >= 0:
			var v = village_by_id(int(_ef(e, "village", -1)))
			if v != null and _rng_chance(0.6):
				_set_field(e, "tx", float(v.x) + _rng_range(-5.0, 5.0))
				_set_field(e, "ty", float(v.y) + _rng_range(-5.0, 5.0))
			else:
				_set_field(e, "tx", float(_ef(e, "x", 0.0)) + _rng_range(-7.0, 7.0))
				_set_field(e, "ty", float(_ef(e, "y", 0.0)) + _rng_range(-7.0, 7.0))
		else:
			_set_field(e, "tx", float(_ef(e, "x", 0.0)) + _rng_range(-8.0, 8.0))
			_set_field(e, "ty", float(_ef(e, "y", 0.0)) + _rng_range(-8.0, 8.0))
		_set_field(e, "tx", clampf(float(_ef(e, "tx", 0.0)), 1.0, float(TW - 2)))
		_set_field(e, "ty", clampf(float(_ef(e, "ty", 0.0)), 1.0, float(TH - 2)))
	# 5. Kultivasi tiap step.
	if float(_ef(e, "cultivate_until", 0.0)) > 0.0:
		if float(_ef(e, "hunger", 100.0)) < 30.0:
			cancel_cultivation(e)
			_set_field(e, "think", 0.0)
		elif _year() >= float(_ef(e, "cultivate_until", 0.0)):
			end_cultivation_session(e)
		else:
			_set_field(e, "qi", float(_ef(e, "qi", 0.0)) + qi_gain_per_year(e) * dt_year)
			update_realm_stage(e)
			_set_field(e, "tx", float(_ef(e, "x", 0.0)))
			_set_field(e, "ty", float(_ef(e, "y", 0.0)))
	# 6. Berburu / bertarung.
	var target = _ef(e, "prey_ref", null)
	if target != null and not bool(_ef(target, "dead", false)) \
			and _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(_ef(target, "x", 0.0)), float(_ef(target, "y", 0.0))) < 1.7:
		var stage: String = _age_stage(e)
		if stage == "bayi" or stage == "anak" or _has_trait(e, "penakut"):
			_set_field(e, "tx", float(_ef(e, "x", 0.0)) + (float(_ef(e, "x", 0.0)) - float(_ef(target, "x", 0.0))) * 3.0)
			_set_field(e, "ty", float(_ef(e, "y", 0.0)) + (float(_ef(e, "y", 0.0)) - float(_ef(target, "y", 0.0))) * 3.0)
			_set_field(e, "tx", clampf(float(_ef(e, "tx", 0.0)), 1.0, float(TW - 2)))
			_set_field(e, "ty", clampf(float(_ef(e, "ty", 0.0)), 1.0, float(TH - 2)))
		elif float(_ef(e, "atk_cd", 0.0)) <= 0.0:
			_set_field(e, "atk_cd", _rng_range(0.5, 0.9))
			_set_field(target, "hp", float(_ef(target, "hp", 0.0)) - _rng_range(4.0, 9.0))
			if float(_ef(target, "hp", 0.0)) > 0.0 and not bool(_ef(target, "dead", false)) \
					and float(_ef(target, "atk_cd", 0.0)) <= 0.0 \
					and _age_stage(target) == "dewasa" and not _has_trait(target, "penakut"):
				_set_field(target, "atk_cd", _rng_range(0.6, 1.0))
				_set_field(e, "hp", float(_ef(e, "hp", 0.0)) - _rng_range(RETALIATE_DAMAGE_MIN, RETALIATE_DAMAGE_MAX))
				_set_field(target, "prey_ref", e)
				if float(_ef(e, "hp", 0.0)) <= 0.0:
					_set_field(e, "dead", true)
				# Pertahanan kelompok: warga desa sejenis radius 4 (maks 3).
				if not bool(_ef(e, "dead", false)) and bool(SPECIES.get(str(_ef(target, "sp", "")), {}).get("build", false)):
					var helpers: int = 0
					for h in entities:
						if helpers >= 3 or h == target or h == e or bool(_ef(h, "dead", false)):
							continue
						if _age_stage(h) != "dewasa" or _has_trait(h, "penakut"):
							continue
						if str(_ef(h, "sp", "")) == str(_ef(target, "sp", "")) \
								or (int(_ef(target, "village", -1)) >= 0 and int(_ef(h, "village", -1)) == int(_ef(target, "village", -1))):
							_set_field(h, "prey_ref", e)
							helpers += 1
			if float(_ef(target, "hp", 0.0)) <= 0.0 and not bool(_ef(target, "dead", false)):
				_set_field(target, "dead", true)
				if str(cfg.get("diet", "")) == "meat":
					_set_field(e, "hunger", minf(100.0, float(_ef(e, "hunger", 0.0)) + 45.0))
					_set_field(e, "hp", minf(float(_ef(e, "max_hp", 0.0)), float(_ef(e, "hp", 0.0)) + 4.0))
	elif target != null and (bool(_ef(target, "dead", false)) \
			or _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(_ef(target, "x", 0.0)), float(_ef(target, "y", 0.0))) > 130.0):
		_set_field(e, "prey_ref", null)
	# 7. Gerak (hindari air: geser menyamping; buntu -> pikir ulang).
	var dx: float = float(_ef(e, "tx", 0.0)) - float(_ef(e, "x", 0.0))
	var dy: float = float(_ef(e, "ty", 0.0)) - float(_ef(e, "y", 0.0))
	var length: float = sqrt(dx * dx + dy * dy)
	if length > 0.25:
		var sp: float = _speed_for(e)
		var nx: float = float(_ef(e, "x", 0.0)) + dx / length * sp * dt
		var ny: float = float(_ef(e, "y", 0.0)) + dy / length * sp * dt
		var nt: int = tile_at(int(round(nx)), int(round(ny)))
		if is_water_tile(nt) and not is_water_tile(my_tile):
			if not is_water_tile(tile_at(int(round(nx)), int(round(float(_ef(e, "y", 0.0)))))):
				_set_field(e, "x", nx)
			elif not is_water_tile(tile_at(int(round(float(_ef(e, "x", 0.0)))), int(round(ny)))):
				_set_field(e, "y", ny)
			else:
				_set_field(e, "think", 0.0)
		else:
			_set_field(e, "x", nx)
			_set_field(e, "y", ny)
	_set_field(e, "wob", float(_ef(e, "wob", 0.0)) + dt * 7.0)
	# 8. Reproduksi: lahir + konsepsi.
	if float(_ef(e, "preg", 0.0)) > 0.0:
		_set_field(e, "preg", float(_ef(e, "preg", 0.0)) - dt_year)
		if float(_ef(e, "preg", 0.0)) <= 0.0:
			var litter: int = 1
			if str(_ef(e, "sp", "")) == "serigala":
				litter = _rng_int(2, 4)
			elif _rng_chance(float(cfg.get("twin", 0.0))):
				litter = 2
			for li in range(litter):
				var baby = spawn_critter(str(_ef(e, "sp", "")), int(round(float(_ef(e, "x", 0.0)))), int(round(float(_ef(e, "y", 0.0)))), 0.0)
				if baby != null:
					var pv = village_by_id(int(_ef(e, "village", -1)))
					if pv != null:
						_assign_village(baby, pv)
					else:
						_set_field(baby, "village", -1)
					_set_field(baby, "hunger", 80.0)
					_set_field(baby, "traits", roll_traits([e]))
					_set_field(baby, "clan_id", int(_ef(e, "clan_id", -1)))
					if bool(cfg.get("build", false)):
						_set_field(baby, "name", _gen_person_name())
	if int(_ef(e, "sex", 1)) == 0 and float(_ef(e, "preg", 0.0)) <= 0.0 \
			and float(_ef(e, "repro_cd", 0.0)) <= 0.0 \
			and _age_stage(e) == "dewasa" \
			and float(_ef(e, "age", 0.0)) < float(_ef(e, "max_age", 80.0)) * 0.6 \
			and float(_ef(e, "hunger", 100.0)) > 58.0 and entities.size() < POP_CAP:
		var starving: bool = false
		if int(_ef(e, "village", -1)) >= 0:
			var hv = village_by_id(int(_ef(e, "village", -1)))
			if hv != null and int(hv.starve_months) >= 3:
				starving = true
		if not starving:
			var mate = null
			for o in entities:
				if o != e and str(_ef(o, "sp", "")) == str(_ef(e, "sp", "")) \
						and int(_ef(o, "sex", 0)) == 1 and _age_stage(o) == "dewasa" \
						and float(_ef(o, "repro_cd", 0.0)) <= 0.0 \
						and _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(_ef(o, "x", 0.0)), float(_ef(o, "y", 0.0))) <= 9.0:
					mate = o
					break
			if mate != null:
				_set_field(e, "repro_cd", float(cfg.get("gap", 1.5)))
				_set_field(mate, "repro_cd", float(cfg.get("gap", 1.5)) * 0.5)
				var conception: float = 0.6 * _era_birth_mult() * (1.2 if (_has_trait(e, "subur") or _has_trait(mate, "subur")) else 1.0)
				if _rng_chance(conception):
					_set_field(e, "preg", float(cfg.get("gest", 0.75)))
			elif float(_ef(e, "repro_cd", 0.0)) <= 0.0:
				_set_field(e, "repro_cd", 0.2)


func _era_birth_mult() -> float:
	if _era() == "harapan":
		return 1.1
	if _era() == "abu":
		return 0.8
	return 1.0


# ============================================================
# Bulanan / tahunan.
# ============================================================

func roll_weather() -> void:
	var g = _game()
	if g == null:
		return
	var season: String = _season()
	var rain_p: float = 0.35 if (season == "semi" or season == "gugur") else (0.2 if season == "dingin" else 0.12)
	if _rng_chance(rain_p):
		g.weather_now = "badai" if _rng_chance(0.25) else "hujan"
	else:
		g.weather_now = "cerah"


func _harvest_mult() -> float:
	if _era() == "keajaiban":
		return 1.2
	if _era() == "es":
		return 0.5
	if _era() == "keputusasaan":
		return 0.4
	return 1.0


## Tick permukiman bulanan (economy.ts, ringkas Fase 1):
## gabung pengembara, produksi sederhana (panen abstrak per
## dewasa — job petani/pedagang/dll. adalah Fase 2, jadi tidak
## ada assignJobs di sini), rumah baru, tier, aliansi, kelaparan.
func tick_settlements_monthly() -> void:
	var hm: float = _harvest_mult()
	for vi in range(villages.size() - 1, -1, -1):
		var v = villages[vi]
		var pop: int = village_pop(v)
		if pop == 0:
			if not bool(v.ruin):
				v.ruin = true
			continue
		if bool(v.ruin):
			v.ruin = false
		# Pengembara sejenis di sekitar bergabung.
		for e in entities:
			if str(_ef(e, "sp", "")) == str(v.sp) and int(_ef(e, "village", -1)) < 0 \
					and _dist2(float(_ef(e, "x", 0.0)), float(_ef(e, "y", 0.0)), float(v.x), float(v.y)) <= VILLAGE_JOIN_RADIUS2:
				_assign_village(e, v)
		var adults: Array = []
		for e in entities:
			if int(_ef(e, "village", -1)) == int(v.id) and not bool(_ef(e, "dead", false)) and _age_stage(e) == "dewasa":
				adults.append(e)
		# Produksi sederhana: panen + kayu per dewasa.
		v.stock["food"] = float(v.stock.get("food", 0.0)) + float(adults.size()) * 2.0 * hm
		v.stock["wood"] = float(v.stock.get("wood", 0.0)) + float(adults.size()) * 0.5
		# Rumah baru (Fase 1: dewasa mana pun boleh membangun;
		# web mensyaratkan job pembangun — itu Fase 2).
		if not adults.is_empty() and float(v.stock.get("wood", 0.0)) >= 20.0 \
				and pop > v.houses.size() * 4 - 2 and v.houses.size() < VillageScript.MAX_HOUSES:
			var hp: Vector2i = find_land_near(int(v.x), int(v.y), [TILE_GRASS, TILE_FOREST, TILE_SAND, TILE_SNOW])
			if hp.x >= 0 and not _house_at(hp.x, hp.y) and _dist2(float(hp.x), float(hp.y), float(v.x), float(v.y)) < 110.0:
				v.add_house(hp)
				v.stock["wood"] = float(v.stock.get("wood", 0.0)) - 20.0
		# Tier + bangunan.
		var is_capital: bool = false
		if int(v.kingdom_id) >= 0:
			var kk = _kingdom_by_id(int(v.kingdom_id))
			if kk != null and int(kk.get("capital_id", -1)) == int(v.id):
				is_capital = true
		if v.can_upgrade(is_capital):
			var grant_temple: bool = _rng_chance(0.7)
			var old_tier: int = int(v.tier)
			if v.upgrade(is_capital, grant_temple) > old_tier:
				_emit("village_tier_up", [v, int(v.tier)])
		# Aliansi lahir dari Kota Pasar (tier >= 2).
		if int(v.tier) >= 2 and int(v.kingdom_id) < 0:
			form_kingdom(v)
		# Kelaparan: lumbung kosong -> bulan kelaparan; >=3 bulan
		# -> sebagian warga migrasi pergi (30% tiap warga, maks 2).
		if float(v.stock.get("food", 0.0)) <= 0.0:
			v.starve_months = int(v.starve_months) + 1
			if int(v.starve_months) >= 3:
				var leavers: int = 0
				for e in entities:
					if int(_ef(e, "village", -1)) == int(v.id) and leavers < 2 and _rng_chance(0.3):
						_set_field(e, "village", -1)
						if e.has_method("refresh_sect"):
							e.refresh_sect()
						_set_field(e, "job", "takada")
						leavers += 1
		else:
			v.starve_months = 0
		# Kolonisasi: hook Fase 1 (studi: pop > 90% kapasitas +
		# makanan > pop*2 + pop >= 12 + cooldown 5 tahun).
		var cd: int = int(colonize_cd.get(int(v.id), 0))
		var g = _game()
		var year_now: int = int(g.year_int()) if g != null else 1
		if year_now >= cd and pop > v.capacity() * 0.9 and float(v.stock.get("food", 0.0)) > pop * 2 and pop >= 12:
			_colonize_hook(v)
			colonize_cd[int(v.id)] = year_now + 5


## Hook kolonisasi Fase 1 — sengaja kosong (spec §5.6: boleh
## stub). Implementasi penuh (pemukim + desa baru) Fase 2.
func _colonize_hook(_v) -> void:
	pass


## Tick tahunan alam: regrowth per tile (spec §5.5, §5.2).
## 200 percobaan acak/tahun (penyederhanaan Fase 1 dari
## REGROW_PER_SEC 840/dtk): pasir di samping rumput menghijau
## 30%, rumput jadi hutan 5% bila hutan < 40% daratan.
func _tick_nature_yearly() -> void:
	if _world() == null:
		return
	var growth: float = float(SEASON_GROWTH.get(_season(), 1.0))
	var land: int = 0
	var forest: int = 0
	for y in range(TH):
		for x in range(TW):
			var t: int = tile_at(x, y)
			if is_land_tile(t):
				land += 1
				if t == TILE_FOREST:
					forest += 1
	if land == 0:
		return
	for i in range(200):
		var x: int = _rng_int(0, TW - 1)
		var y: int = _rng_int(0, TH - 1)
		var t: int = tile_at(x, y)
		if t == TILE_SAND:
			var near_grass: bool = false
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				if tile_at(x + int(d[0]), y + int(d[1])) == TILE_GRASS:
					near_grass = true
					break
			if near_grass and _rng_chance(0.3 * growth):
				set_tile(x, y, TILE_GRASS)
		elif t == TILE_GRASS:
			if float(forest) / float(land) < 0.40 and _rng_chance(0.05 * growth):
				set_tile(x, y, TILE_FOREST)
				forest += 1


## Stub tahunan Fase 2 (hook kosong — spec §5.2).
func _tick_economy_yearly() -> void:
	pass


func _tick_kingdoms_yearly() -> void:
	pass


func _tick_roles_yearly() -> void:
	pass


func _tick_languages_yearly() -> void:
	pass


func _tick_religion_yearly() -> void:
	pass


func _tick_culture_yearly() -> void:
	pass


func _tick_diplomacy_yearly() -> void:
	pass


func _tick_disasters_yearly() -> void:
	pass


func _tick_era_yearly() -> void:
	var g = _game()
	if g == null:
		return
	g.era_years_left = int(g.era_years_left) - 1
	if int(g.era_years_left) <= 0:
		g.advance_era()


## Stub bulanan Fase 2 (hook kosong — spec §5.2).
func _tick_disease_monthly() -> void:
	pass


func _tick_diplomacy_monthly() -> void:
	pass


func _tick_disasters_monthly() -> void:
	pass


func _tick_abilities_monthly() -> void:
	pass


func on_month_tick() -> void:
	roll_weather()
	tick_settlements_monthly()
	_tick_disease_monthly()
	_tick_diplomacy_monthly()
	_tick_disasters_monthly()
	_tick_abilities_monthly()


func on_year_tick() -> void:
	_tick_nature_yearly()
	_tick_economy_yearly()
	_tick_kingdoms_yearly()
	_tick_roles_yearly()
	_tick_abilities_yearly()
	_tick_languages_yearly()
	_tick_religion_yearly()
	_tick_culture_yearly()
	_tick_diplomacy_yearly()
	_tick_disasters_yearly()
	_tick_era_yearly()


func _tick_abilities_yearly() -> void:
	pass


# ============================================================
# Api (PORT_SPEC §5.5).
# ============================================================

func set_fire(x: int, y: int, dur: float) -> void:
	if x < 0 or y < 0 or x >= TW or y >= TH:
		return
	fire[y * TW + x] = dur


func _era_fire_mult() -> float:
	if _era() == "matahari":
		return 2.0
	if _era() == "airmata":
		return 0.3
	return 1.0


func _tick_fire() -> void:
	if fire.is_empty():
		return
	var season_fire: float = 1.5 if _season() == "panas" else (0.4 if _season() == "dingin" else 0.7)
	var weather_fire: float = 1.0 if _weather() == "cerah" else 0.4
	var spread_p: float = FIRE_SPREAD_CHANCE * season_fire * weather_fire * _era_fire_mult()
	var keys: Array = fire.keys()
	for id in keys:
		if not fire.has(id):
			continue
		var t_left: float = float(fire[id]) - FIRE_SPREAD_SEC * (1.0 if _weather() == "cerah" else 2.2)
		var x: int = int(id) % TW
		var y: int = int(id) / TW
		# Makhluk di tile terbakar kena damage.
		for e in entities:
			if int(round(float(_ef(e, "x", 0.0)))) == x and int(round(float(_ef(e, "y", 0.0)))) == y:
				_set_field(e, "hp", float(_ef(e, "hp", 0.0)) - FIRE_DAMAGE)
		# Menjalar ke 4 tetangga mudah terbakar.
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var nx: int = x + int(d[0])
			var ny: int = y + int(d[1])
			if nx < 0 or ny < 0 or nx >= TW or ny >= TH:
				continue
			var nid: int = ny * TW + nx
			if _is_flammable(tile_at(nx, ny)) and not fire.has(nid) and _rng_chance(spread_p):
				fire[nid] = _rng_range(FIRE_DURATION_MIN, FIRE_DURATION_MAX)
		if t_left <= 0.0:
			var t: int = tile_at(x, y)
			set_tile(x, y, TILE_GRASS if t == TILE_FOREST else TILE_SAND)
			fire.erase(id)
		else:
			fire[id] = t_left


# ============================================================
# Loop dunia (PORT_SPEC §5.2).
# ============================================================

func step_world(dt: float) -> void:
	var g = _game()
	if g != null:
		g.year_float = float(g.year_float) + dt / YEAR_SEC
	for e in entities:
		if not bool(_ef(e, "dead", false)):
			step_entity(e, dt)
	# Bersihkan yang mati (mundur supaya splice aman).
	for j in range(entities.size() - 1, -1, -1):
		if bool(_ef(entities[j], "dead", false)):
			var d = entities[j]
			if d is Node:
				d.queue_free()
			entities.remove_at(j)
	_village_timer -= dt
	if _village_timer <= 0.0:
		_village_timer = 1.0
		update_villages(1.0)
	# Kalender: ganti bulan / tahun.
	var mi: int = month_index()
	if mi != _last_month_idx:
		_last_month_idx = mi
		on_month_tick()
	var yi: int = int(g.year_int()) if g != null else 1
	if yi != _last_year_idx:
		_last_year_idx = yi
		on_year_tick()
		_emit("year_ticked", [yi])
	# Api tiap 0.35 dtk sim.
	_fire_timer -= dt
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_SPREAD_SEC
		_tick_fire()
	# pop_history: 1 entri/tahun, maks 60.
	var yr: int = yi
	if pop_history.is_empty() or int((pop_history[pop_history.size() - 1] as Dictionary).get("year", -1)) != yr:
		pop_history.append({"year": yr, "pop": entities.size()})
		if pop_history.size() > 60:
			pop_history.remove_at(0)


# ============================================================
# seed_civilization — Lahirkan Peradaban (web ui.ts §12.3).
# Dunia baru TIDAK pernah auto-seed; hanya dari tombol HUD.
# Jungwon: tiap CITY_SITES (14) -> klaster 12 manusia +
# found_village(no_recruit) + tetapkan klaster ke desa itu.
# Lalu klaster domba 24 + serigala 7 (jarak antar-klaster
# ~19.5 tile bila memungkinkan; cadangan: abaikan jarak).
# ============================================================

func seed_civilization(announce: bool = true) -> void:
	var safe_tiles: Array = [TILE_GRASS, TILE_FOREST, TILE_SAND]
	for cs in (ProvincesData.CITY_SITES as Array):
		var cp: Vector2i = find_land_near(int(cs["tx"]), int(cs["ty"]), [TILE_GRASS, TILE_FOREST])
		if cp.x < 0:
			continue
		var before: int = entities.size()
		var placed: int = spawn_cluster("manusia", cp.x, cp.y, 12, safe_tiles)
		if placed <= 0:
			continue
		var anchor = entities[before] if before < entities.size() else null
		if anchor == null:
			continue
		var nv = found_village(anchor, true)
		for ei in range(before, entities.size()):
			if str(_ef(entities[ei], "sp", "")) == "manusia":
				_assign_village(entities[ei], nv)
	_place_cluster("domba", 24, [TILE_GRASS, TILE_FOREST], safe_tiles)
	_place_cluster("serigala", 7, [TILE_GRASS, TILE_FOREST], safe_tiles)
	_emit("civilization_seeded", [])


func _place_cluster(sp: String, n: int, prefs: Array, safe_tiles: Array) -> bool:
	var spots: Array = []
	for tries in range(60):
		var cx: int = _rng_int(14, TW - 15)
		var cy: int = _rng_int(12, TH - 13)
		var ok: bool = true
		for s in spots:
			if _dist2(float(cx), float(cy), float(s.x), float(s.y)) < 380.0:
				ok = false
				break
		if not ok:
			continue
		var p: Vector2i = find_land_near(cx, cy, prefs)
		if p.x >= 0 and safe_tiles.has(tile_at(p.x, p.y)):
			spawn_cluster(sp, p.x, p.y, n, safe_tiles)
			spots.append(p)
			return true
	var p2: Vector2i = find_land_near(_rng_int(10, TW - 11), _rng_int(10, TH - 11), prefs)
	if p2.x >= 0 and safe_tiles.has(tile_at(p2.x, p2.y)):
		spawn_cluster(sp, p2.x, p2.y, n, safe_tiles)
		spots.append(p2)
		return true
	return false


# ============================================================
# Reset / load.
# ============================================================

func reset_state() -> void:
	for e in entities:
		if e is Node:
			e.queue_free()
	entities.clear()
	villages.clear()
	kingdoms.clear()
	pop_history.clear()
	fire.clear()
	ever_lived_species.clear()
	colonize_cd.clear()
	next_village_id = 1
	next_kingdom_id = 1
	village_color_idx = 0
	_fire_timer = 0.0
	_village_timer = 0.0
	_last_month_idx = -1
	_last_year_idx = -1


## Sesudah load: sinkronkan penanda kalender supaya tidak ada
## tick bulan/tahun ekstra yang menggeser urutan RNG.
func after_load() -> void:
	_last_month_idx = month_index()
	var g = _game()
	_last_year_idx = int(g.year_int()) if g != null else 1
	_fire_timer = 0.0
	_village_timer = 0.0


# ============================================================
# Serialisasi save v1 (PORT_SPEC §12.4).
# ============================================================

func serialize_entities() -> Array:
	var out: Array = []
	for e in entities:
		var prey = _ef(e, "prey_ref", null)
		var prey_idx: int = -1
		if prey != null:
			prey_idx = entities.find(prey)
		out.append({
			"sp": str(_ef(e, "sp", "manusia")),
			"x": float(_ef(e, "x", 0.0)), "y": float(_ef(e, "y", 0.0)),
			"tx": float(_ef(e, "tx", 0.0)), "ty": float(_ef(e, "ty", 0.0)),
			"hp": float(_ef(e, "hp", 0.0)), "max_hp": float(_ef(e, "max_hp", 0.0)),
			"age": float(_ef(e, "age", 0.0)), "max_age": float(_ef(e, "max_age", 80.0)),
			"hunger": float(_ef(e, "hunger", 100.0)),
			"think": float(_ef(e, "think", 0.0)),
			"atk_cd": float(_ef(e, "atk_cd", 0.0)),
			"repro_cd": float(_ef(e, "repro_cd", 0.0)),
			"poison": float(_ef(e, "poison", 0.0)),
			"village": int(_ef(e, "village", -1)),
			"sex": int(_ef(e, "sex", 0)),
			"preg": float(_ef(e, "preg", 0.0)),
			"traits": (_ef(e, "traits", []) as Array).duplicate(),
			"name": str(_ef(e, "name", "")),
			"clan_id": int(_ef(e, "clan_id", -1)),
			"job": str(_ef(e, "job", "takada")),
			"sick_id": int(_ef(e, "sick_id", 0)),
			"role": str(_ef(e, "role", "")),
			"role_tier": int(_ef(e, "role_tier", 0)),
			"role_xp": int(_ef(e, "role_xp", 0)),
			"qi": float(_ef(e, "qi", 0.0)),
			"realm": int(_ef(e, "realm", 0)),
			"realm_stage": int(_ef(e, "realm_stage", 0)),
			"cultivate_until": float(_ef(e, "cultivate_until", 0.0)),
			"talent": int(_ef(e, "talent", 0)),
			"bless_until": float(_ef(e, "bless_until", 0.0)),
			"prey_idx": prey_idx,
		})
	return out


func serialize_villages() -> Array:
	var out: Array = []
	for v in villages:
		out.append(v.to_dict())
	return out


func serialize_fire() -> Array:
	var out: Array = []
	for id in fire:
		out.append([int(id), float(fire[id])])
	return out


func load_fire(arr: Array) -> void:
	fire.clear()
	for pair in arr:
		if pair is Array and (pair as Array).size() >= 2:
			fire[int(pair[0])] = float(pair[1])


func load_villages(arr: Array) -> void:
	villages.clear()
	var max_id: int = 0
	for raw in arr:
		if not (raw is Dictionary):
			continue
		var v = VillageScript.new()
		v.from_dict(raw)
		villages.append(v)
		max_id = maxi(max_id, int(v.id))
	next_village_id = maxi(next_village_id, max_id + 1)


## Muat entitas dari save; kembalikan peta indeks lama -> baru
## (-1 = dilewati: spesies tak dikenal / Entity belum ada).
## Field hilang diisi default spawn (toleran, PORT_SPEC §12.4).
func load_entities(arr: Array) -> Array:
	var index_map: Array = []
	for raw in arr:
		if not (raw is Dictionary):
			index_map.append(-1)
			continue
		var sp: String = str(raw.get("sp", ""))
		if not SPECIES.has(sp):
			index_map.append(-1)
			continue
		var e = spawn_critter(sp, int(raw.get("x", 0.0)), int(raw.get("y", 0.0)), float(raw.get("age", -1.0)))
		if e == null:
			index_map.append(-1)
			continue
		_set_field(e, "x", float(raw.get("x", 0.0)))
		_set_field(e, "y", float(raw.get("y", 0.0)))
		_set_field(e, "tx", float(raw.get("tx", 0.0)))
		_set_field(e, "ty", float(raw.get("ty", 0.0)))
		_set_field(e, "hp", float(raw.get("hp", 34.0)))
		_set_field(e, "max_hp", float(raw.get("max_hp", 34.0)))
		_set_field(e, "age", float(raw.get("age", 0.0)))
		_set_field(e, "max_age", float(raw.get("max_age", 80.0)))
		_set_field(e, "hunger", float(raw.get("hunger", 100.0)))
		_set_field(e, "think", float(raw.get("think", 0.0)))
		_set_field(e, "atk_cd", float(raw.get("atk_cd", 0.0)))
		_set_field(e, "repro_cd", float(raw.get("repro_cd", 0.0)))
		_set_field(e, "poison", float(raw.get("poison", 0.0)))
		var vid: int = int(raw.get("village", -1))
		if vid >= 0 and village_by_id(vid) == null:
			vid = -1
		_set_field(e, "village", vid)
		if vid >= 0:
			var lv = village_by_id(vid)
			if lv != null:
				_assign_village(e, lv)
		_set_field(e, "sex", int(raw.get("sex", 0)))
		_set_field(e, "preg", float(raw.get("preg", 0.0)))
		var traits_raw: Array = raw.get("traits", [])
		_set_field(e, "traits", traits_raw.duplicate())
		_set_field(e, "name", str(raw.get("name", "")))
		_set_field(e, "clan_id", int(raw.get("clan_id", -1)))
		_set_field(e, "job", str(raw.get("job", "takada")))
		_set_field(e, "sick_id", int(raw.get("sick_id", 0)))
		_set_field(e, "role", str(raw.get("role", "")))
		_set_field(e, "role_tier", int(raw.get("role_tier", 0)))
		_set_field(e, "role_xp", int(raw.get("role_xp", 0)))
		_set_field(e, "qi", float(raw.get("qi", 0.0)))
		_set_field(e, "realm", int(raw.get("realm", 1 if sp == "manusia" else 0)))
		_set_field(e, "realm_stage", int(raw.get("realm_stage", 0)))
		_set_field(e, "cultivate_until", float(raw.get("cultivate_until", 0.0)))
		_set_field(e, "talent", int(raw.get("talent", 0 if sp != "manusia" else roll_talent())))
		_set_field(e, "bless_until", float(raw.get("bless_until", 0.0)))
		_set_field(e, "prey_ref", null)
		index_map.append(entities.size() - 1)
	# Pass kedua: petakan ulang prey_idx (indeks lama -> baru).
	for i in range(arr.size()):
		var ni: int = int(index_map[i])
		if ni < 0:
			continue
		var raw: Dictionary = arr[i]
		var pi: int = int(raw.get("prey_idx", -1))
		if pi >= 0 and pi < index_map.size() and int(index_map[pi]) >= 0:
			_set_field(entities[ni], "prey_ref", entities[int(index_map[pi])])
	return index_map
