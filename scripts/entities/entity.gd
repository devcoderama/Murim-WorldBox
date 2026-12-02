# ============================================================
# Murim-WorldBox Godot 2D — scripts/entities/entity.gd
# Base class semua entitas hidup (manusia, domba, serigala).
# Port dari murim-pixel/src/entities/species.ts (SPECIES,
# spawnCritter) + life.ts (ageStage, rollTraits, speedFor) +
# cultivation.ts (rollTalent) + skema save PORT_SPEC §12.4.
# Posisi logis = koordinat TILE float (tile_pos); posisi Node2D
# (piksel dunia) disinkronkan lewat sync_position():
#   piksel = tile * 8 + (4, 4)  (tengah tile, PORT_SPEC §3).
# Kecepatan dalam TILE/detik sim (web: speedFor, tile/detik).
# CATATAN:
# - RNG di sini masih randf()/randf_range() (Godot). Begitu
#   autoload Game (Builder 1, mulberry32 ber-seed) ada, ganti
#   semua randf_* di file ini + turunan ke Game.rng_* supaya
#   dunia ber-seed bisa diulang — lihat PORT_SPEC §6.1.
# - `sex`: 0 = betina, 1 = jantan (web tidak memberi label;
#   asumsi ini — reproduksi di Simulation yang memakai).
# - Field role (role, mana, bless_until, dst.) = default netral
#   saja, supaya save v1 kompatibel dengan Fase 2 (PORT_SPEC §5.7).
# ============================================================
class_name Entity
extends Node2D

const Realms := preload("res://data/realms.gd")

## Ukuran dunia logis (PORT_SPEC §3). Duplikat lokal sampai
## constants.gd Builder 1 ada — jangan hardcode di file lain.
const TW: int = 144
const TH: int = 96
const CELL: int = 8
## Pengali kecepatan gerak global (WORLD_RULES.SPEED_SCALE).
const SPEED_SCALE: float = 0.5

## Config spesies (species.ts SPECIES). life = [min, maks] tahun.
const SPECIES: Dictionary = {
	"manusia": {"hp": 34.0, "speed": 7.5, "life_min": 55.0, "life_max": 90.0, "adult_age": 14.0, "gest_years": 0.75, "gap_years": 1.5, "twin_chance": 0.02, "diet": "plant", "build": true},
	"domba": {"hp": 14.0, "speed": 6.0, "life_min": 10.0, "life_max": 18.0, "adult_age": 2.0, "gest_years": 0.42, "gap_years": 0.9, "twin_chance": 0.10, "diet": "plant", "build": false},
	"serigala": {"hp": 34.0, "speed": 10.0, "life_min": 12.0, "life_max": 20.0, "adult_age": 2.0, "gest_years": 0.2, "gap_years": 1.0, "twin_chance": 0.40, "diet": "meat", "build": false},
}
const ALL_TRAITS: Array = ["kuat", "lincah", "subur", "rakus", "bijak", "pemberani", "penakut", "tahanpenyakit", "saleh"]

signal died(e: Entity)

## --- Identitas & posisi ---
var sp: String = "manusia"
var tile_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO
var entity_name: String = ""
var sex: int = 0
var traits: Array = []
var clan_id: int = -1
var job: String = "takada"
var village_id: int = -1
var village_name: String = ""
var village_color: String = ""
## --- Tubuh ---
var hp: float = 34.0
var max_hp: float = 34.0
var age: float = 0.0
var max_age: float = 80.0
var hunger: float = 100.0
var preg: float = 0.0
var poison: float = 0.0
var sick_id: int = 0
var graze_mult: float = 1.0
var wob: float = 0.0
var facing: int = 1
var dead: bool = false
## --- Timer sim ---
var think: float = 0.0
var atk_cd: float = 0.0
var repro_cd: float = 0.0
var immune_t: float = 0.0
## --- Kultivasi (manusia saja; hewan realm 0, talent 0) ---
var qi: float = 0.0
var realm: int = 0
var realm_stage: int = 0
var talent: int = 0
var cultivate_until: float = 0.0
var bless_until: float = 0.0
## --- Role Fase 2 (default netral, PORT_SPEC §5.7) ---
var role: String = ""
var role_tier: int = 0
var role_xp: int = 0
var mana: float = 0.0
var mana_max: float = 0.0
var ability_cd: Dictionary = {}
var deeds: Array = []
var school: String = ""
var fx_atk: float = 1.0
var fx_def: float = 1.0
var fx_until: float = 0.0
var stash: int = 0
var stash_cur: int = -1
## --- Target buru (serigala -> domba); Simulation yang mengisi. ---
var prey_ref: Entity = null


func _init(sp_: String = "manusia", pos: Vector2 = Vector2.ZERO) -> void:
	sp = sp_
	tile_pos = pos
	target_pos = pos
	var cfg: Dictionary = species_cfg()
	max_hp = float(cfg["hp"])
	hp = max_hp
	max_age = randf_range(float(cfg["life_min"]), float(cfg["life_max"]))
	age = randf_range(float(cfg["adult_age"]), float(cfg["adult_age"]) + 10.0)
	hunger = randf_range(65.0, 100.0)
	think = randf_range(0.0, 0.4)
	repro_cd = randf_range(0.2, 1.0)
	sex = 1 if randf() < 0.5 else 0
	traits = roll_traits([])
	wob = randf_range(0.0, TAU)
	if sp == "manusia":
		realm = 1
		talent = roll_talent()
	else:
		realm = 0
		talent = 0


func species_cfg() -> Dictionary:
	return SPECIES.get(sp, SPECIES["manusia"])


func adult_age() -> float:
	return float(species_cfg()["adult_age"])


## Tahap usia (life.ts ageStage): bayi <2, anak <dewasa, tua >75% max_age.
func age_stage() -> String:
	if age < 2.0:
		return "bayi"
	if age < adult_age():
		return "anak"
	if age > max_age * 0.75:
		return "tua"
	return "dewasa"


func is_adult() -> bool:
	return age_stage() == "dewasa"


func age_speed_mult() -> float:
	match age_stage():
		"dewasa":
			return 1.0
		"tua":
			return 0.75
	return 0.6


func has_trait(t: String) -> bool:
	return traits.has(t)


## Pengali medan per tile (life.ts terrainSpeedMult).
## Tile: 0 DEEP, 1 WATER, 2 SAND, 3 GRASS, 4 FOREST, 5 MOUNT, 6 SNOW.
static func terrain_speed_mult(sp_: String, tile: int) -> float:
	match tile:
		0, 1:
			return 0.35
		2:
			return 0.85
		3:
			return 1.0
		4:
			return 1.0 if sp_ == "serigala" else 0.75
		5:
			return 0.45
		6:
			return 0.90 if sp_ == "serigala" else 0.65
	return 1.0


## Kecepatan jalan (tile/detik sim), rumus PORT_SPEC §5.5:
## base_speed * 0.5 * mult, mult dijepit 0.2-1.8.
func speed_for(tile: int, season_mult: float = 1.0, weather_mult: float = 1.0) -> float:
	var mult: float = terrain_speed_mult(sp, tile) * season_mult * weather_mult
	mult *= age_speed_mult()
	if hunger <= 0.0:
		mult *= 0.6
	if has_trait("lincah"):
		mult *= 1.15
	mult = clampf(mult, 0.2, 1.8)
	return float(species_cfg()["speed"]) * SPEED_SCALE * mult


## Bergerak menuju target (koordinat tile). Mengembalikan true
## bila sudah sampai. `speed` dalam tile/detik sim.
func move_to_target(target: Vector2, delta: float, speed: float) -> bool:
	var d: Vector2 = target - tile_pos
	var dist: float = d.length()
	if dist <= 0.001:
		return true
	var step: float = speed * delta
	if step >= dist:
		tile_pos = target
		return true
	tile_pos += d / dist * step
	if d.x > 0.01:
		facing = 1
	elif d.x < -0.01:
		facing = -1
	return false


## Sinkronkan posisi Node2D (piksel dunia) dari tile_pos.
func sync_position() -> void:
	position = tile_pos * CELL + Vector2(CELL * 0.5, CELL * 0.5)


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if hp <= 0.0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	visible = false
	died.emit(self)


## Langkah dasar tiap step sim (PORT_SPEC §5.4 langkah 1-2):
## penuaan, lapar, racun, cooldown, cek mati. True = masih hidup.
func step_base(dt: float, dt_year: float) -> bool:
	if dead:
		return false
	atk_cd = maxf(0.0, atk_cd - dt)
	think = maxf(0.0, think - dt)
	repro_cd = maxf(0.0, repro_cd - dt_year)
	immune_t = maxf(0.0, immune_t - dt_year)
	if preg > 0.0:
		preg = maxf(0.0, preg - dt_year)
	age += dt_year
	var hunger_rate: float = 9.0
	if has_trait("rakus"):
		hunger_rate *= 1.25
	if preg > 0.0:
		hunger_rate *= 1.3
	hunger = maxf(0.0, hunger - dt_year * hunger_rate)
	if poison > 0.0:
		poison = maxf(0.0, poison - dt)
		hp -= dt * 2.2
	if hunger <= 0.0:
		hp -= dt * 1.6
	if age >= max_age or hp <= 0.0:
		die()
		return false
	return true


## True bila sesi kultivasi masih berjalan pada year_float ini.
func is_cultivating(year_float: float) -> bool:
	return realm >= 1 and cultivate_until > 0.0 and year_float < cultivate_until


## --- Bantuan World (World Builder 2 belum ada: pakai .call() agar
## check-only lolos walau World belum ditulis; kembalikan default
## darat bila world null / tanpa method tile_at). ---
func world_tile_at(world: Node, pos: Vector2) -> int:
	if world == null or not world.has_method("tile_at"):
		return 3 # GRASS
	return int(world.call("tile_at", int(pos.x), int(pos.y)))


func world_water_near(world: Node, pos: Vector2, radius: int = 2) -> bool:
	if world == null or not world.has_method("tile_at"):
		return false
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var t: int = int(world.call("tile_at", int(pos.x) + dx, int(pos.y) + dy))
			if t == 0 or t == 1:
				return true
	return false


## --- Undian (species.ts / life.ts / cultivation.ts) ---
static func roll_talent() -> int:
	var r: float = randf()
	if r < float(Realms.TALENT_P_5):
		return 5
	if r < float(Realms.TALENT_P_4):
		return 4
	return randi_range(1, 3)


## Undi sifat bayi: waris tiap sifat orang tua 40% (maks 2 total),
## lalu undi jumlah: 35% 0 sifat, 45% 1, 20% 2.
static func roll_traits(parents: Array) -> Array:
	var out: Array = []
	for p in parents:
		if p == null:
			continue
		for t in p.traits:
			if not out.has(t) and out.size() < 2 and randf() < 0.4:
				out.append(t)
	var r: float = randf()
	var want: int = 0 if r < 0.35 else (1 if r < 0.8 else 2)
	while out.size() < want:
		var cand: String = ALL_TRAITS[randi_range(0, ALL_TRAITS.size() - 1)]
		if not out.has(cand):
			out.append(cand)
	return out


## --- Save/load JSON v1 (PORT_SPEC §12.4). prey_idx TIDAK bisa
## dipulihkan di sini (butuh array entities) — Simulation yang
## menyelesaikan sesudah muat; disimpan sebagai -1 bila tak ada. ---
func to_dict() -> Dictionary:
	return {
		"sp": sp, "x": tile_pos.x, "y": tile_pos.y,
		"tx": target_pos.x, "ty": target_pos.y,
		"hp": hp, "max_hp": max_hp, "age": age, "max_age": max_age,
		"hunger": hunger, "think": think, "atk_cd": atk_cd,
		"repro_cd": repro_cd, "poison": poison, "village": village_id,
		"sex": sex, "preg": preg, "traits": traits.duplicate(),
		"name": entity_name, "clan_id": clan_id, "job": job,
		"sick_id": sick_id, "role": role, "role_tier": role_tier,
		"role_xp": role_xp, "qi": qi, "realm": realm,
		"realm_stage": realm_stage, "cultivate_until": cultivate_until,
		"talent": talent, "bless_until": bless_until,
		"prey_idx": -1,
	}


static func from_dict(d: Dictionary):
	# Konstruksi lewat load() path (bukan Entity.new): class_name
	# Entity belum masuk global_script_class_cache sampai ada
	# import editor; check-only gagal me-resolve `Entity` di sini.
	var script: GDScript = load("res://scripts/entities/entity.gd")
	var e = script.new(String(d.get("sp", "manusia")),
		Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0))))
	e.target_pos = Vector2(float(d.get("tx", e.tile_pos.x)), float(d.get("ty", e.tile_pos.y)))
	e.hp = float(d.get("hp", e.max_hp))
	e.max_hp = float(d.get("max_hp", e.max_hp))
	e.age = float(d.get("age", 0.0))
	e.max_age = float(d.get("max_age", e.max_age))
	e.hunger = float(d.get("hunger", 100.0))
	e.think = float(d.get("think", 0.0))
	e.atk_cd = float(d.get("atk_cd", 0.0))
	e.repro_cd = float(d.get("repro_cd", 0.0))
	e.poison = float(d.get("poison", 0.0))
	e.village_id = int(d.get("village", -1))
	e.sex = int(d.get("sex", 0))
	e.preg = float(d.get("preg", 0.0))
	e.traits = Array(d.get("traits", []))
	e.entity_name = String(d.get("name", ""))
	e.clan_id = int(d.get("clan_id", -1))
	e.job = String(d.get("job", "takada"))
	e.sick_id = int(d.get("sick_id", 0))
	e.role = String(d.get("role", ""))
	e.role_tier = int(d.get("role_tier", 0))
	e.role_xp = int(d.get("role_xp", 0))
	e.qi = float(d.get("qi", 0.0))
	e.realm = int(d.get("realm", 0))
	e.realm_stage = int(d.get("realm_stage", 0))
	e.cultivate_until = float(d.get("cultivate_until", 0.0))
	e.talent = int(d.get("talent", 0))
	e.bless_until = float(d.get("bless_until", 0.0))
	return e
