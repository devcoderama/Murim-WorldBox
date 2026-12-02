# ============================================================
# Murim-WorldBox Godot 2D — scripts/core/game.gd
# Autoload tunggal `Game` (PORT_SPEC §1.2, §2, §5, §7).
# Isi: seed + RNG mulberry32, year_float, paused, speed, era,
# cuaca, sinyal global (14 sinyal §2), referensi World/Simulation,
# dan entry save/load (delegasi ke MurimSave).
#
# CATATAN KONFLIK SPEC vs BRIEF (spec menang, sesuai instruksi):
# - Kecepatan: brief minta 0/1/2/4/8/16; spec §0.2 + GDD 02
#   menetapkan Jeda + 1x/2x/5x. Dipakai 1/2/5 (16x TIDAK dibawa).
# - Sinyal: brief menyebut 13; spec §2 mendaftar 14 (termasuk
#   zoom_changed). Dipakai 14.
# - Argumen sinyal entity/village TIDAK diberi type hint (Entity /
#   Village milik Builder 3, belum ada) — untyped supaya file ini
#   lolos check-only sebelum integrasi; tipe aslinya tetap Entity /
#   Village sesuai kontrak §13.
# - 1 tahun game = 60 dtk di 1x (spec §0.1, GDD menang atas web 12 dtk).
# ============================================================
# File ini diakses global sebagai autoload `Game` (project.godot);
# class_name sengaja TIDAK dipakai — Godot 4 menolak class_name
# yang namanya sama dengan autoload ("hides an autoload singleton").
extends Node

## Save/load di-load dinamis (bukan class_name) supaya game.gd
## tidak bergantung pada global class cache saat check-only.
const SaveScript = preload("res://scripts/core/save.gd")

## --- Aturan angka global (PORT_SPEC §5.1; GDD menang) ---
const YEAR_SEC: float = 60.0
const SIM_STEP: float = 0.05
const MAX_STEPS_PER_FRAME: int = 16
const SPEED_SCALE: float = 0.5
const POP_CAP: int = 850
const MONTHS_PER_YEAR: int = 12
const TW: int = 144
const TH: int = 96
const CELL: int = 8
## Kecepatan yang diizinkan (spec §0.2): 1x/2x/5x + paused terpisah.
const SPEEDS: Array[int] = [1, 2, 5]
## 10 era (spec §7). Urutan = urutan undian ganti era.
const ERAS: Array[String] = [
	"harapan", "matahari", "gelap", "airmata", "bulan",
	"kekacauan", "keajaiban", "es", "abu", "keputusasaan",
]
const ERA_NAMES: Dictionary = {
	"harapan": "Harapan", "matahari": "Matahari", "gelap": "Gelap",
	"airmata": "Air Mata", "bulan": "Bulan", "kekacauan": "Kekacauan",
	"keajaiban": "Keajaiban", "es": "Es", "abu": "Abu",
	"keputusasaan": "Keputusasaan",
}
## Durasi satu era dalam tahun game (web: era awal 40 tahun).
const ERA_YEARS: int = 40

## --- Sinyal global (PORT_SPEC §2) ---
signal world_generated(seed: int)
signal civilization_seeded
signal tool_selected(tool_id: String)
signal tool_applied(tool_id: String, tile: Vector2i)
signal entity_inspected(entity)
signal tile_inspected(tile: Vector2i)
signal village_founded(village)
signal village_tier_up(village, tier_baru: int)
signal breakthrough(entity, realm_baru: int, sukses: bool)
signal era_changed(era_baru: String)
signal year_ticked(tahun: int)
signal game_paused(paused: bool)
signal speed_changed(speed: int)
signal zoom_changed(zoom_web: float)

## --- State global ---
var seed: int = 1
var rng_state: int = 1
var preset: String = "jungwon"
## Tahun game berjalan, mulai 1.0 (spec §7).
var year_float: float = 1.0
## Dunia mulai dalam keadaan JEDA (spec §4).
var paused: bool = true
var speed: int = 1
var era_now: String = "harapan"
var era_years_left: int = ERA_YEARS
var weather_now: String = "cerah"

var _sim_acc: float = 0.0
var _world_cache: Node = null
var _sim_cache: Node = null


func _ready() -> void:
	seed_rng(seed)


# ============================================================
# RNG mulberry32 — salinan persis web rng.ts (PORT_SPEC §6.1).
# Semua acak LOGIKA lewat sini; Math.random / randf() hanya
# untuk visual murni. State disimpan di save (§12.4).
# ============================================================

## Perkalian 32-bit (imitasi Math.imul): hasil dibungkus ke 32 bit
## tanpa overflow int64 (dihitung per 16-bit).
func _imul32(a: int, b: int) -> int:
	var a_lo: int = a & 0xFFFF
	var a_hi: int = (a >> 16) & 0xFFFF
	var b_lo: int = b & 0xFFFF
	var b_hi: int = (b >> 16) & 0xFFFF
	var lo: int = a_lo * b_lo
	var mid: int = a_lo * b_hi + a_hi * b_lo
	return (lo + ((mid & 0xFFFF) << 16)) & 0xFFFFFFFF


## Pasang seed baru: reset state RNG (web seedRng).
func seed_rng(s: int) -> void:
	seed = s
	rng_state = seed & 0xFFFFFFFF
	if rng_state == 0:
		rng_state = 1


## Angka acak berikutnya, [0, 1).
func rng_next() -> float:
	rng_state = (rng_state + 0x6D2B79F5) & 0xFFFFFFFF
	var t: int = rng_state
	t = _imul32(t ^ (t >> 15), t | 1)
	t = (t ^ ((t + _imul32(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


func rng_chance(p: float) -> bool:
	return rng_next() < p


func rng_range(a: float, b: float) -> float:
	return a + rng_next() * (b - a)


## Integer inklusif [a, b] (web irand).
func rng_int(a: int, b: int) -> int:
	return a + int(rng_next() * float(b - a + 1))


# ============================================================
# Waktu: tahun / bulan / musim / era (PORT_SPEC §7).
# ============================================================

func year_int() -> int:
	return int(year_float)


## Bulan absolut sejak tahun 1 (0-based).
func month_index() -> int:
	return int((year_float - 1.0) * float(MONTHS_PER_YEAR))


## Bulan dalam tahun, 1..12.
func month_in_year() -> int:
	return month_index() % MONTHS_PER_YEAR + 1


## Musim: bln 1-3 Semi, 4-6 Panas, 7-9 Gugur, 10-12 Dingin.
func current_season() -> String:
	var m: int = month_in_year()
	if m <= 3:
		return "semi"
	if m <= 6:
		return "panas"
	if m <= 9:
		return "gugur"
	return "dingin"


func era_display_name() -> String:
	return String(ERA_NAMES.get(era_now, era_now))


## Ganti era: undi era lain (tidak boleh sama); 'keputusasaan'
## selalu diikuti 'harapan' (spec §7). Dipanggil Simulation tiap
## pergantian tahun bila era_years_left habis.
func advance_era() -> String:
	var next: String
	if era_now == "keputusasaan":
		next = "harapan"
	else:
		next = era_now
		while next == era_now:
			next = ERAS[rng_int(0, ERAS.size() - 1)]
	era_now = next
	era_years_left = ERA_YEARS
	era_changed.emit(era_now)
	return era_now


# ============================================================
# Pause / kecepatan (PORT_SPEC §4, §0.2).
# ============================================================

func set_paused(p: bool) -> void:
	if p == paused:
		return
	paused = p
	game_paused.emit(paused)


func toggle_pause() -> void:
	set_paused(not paused)


func set_speed(v: int) -> void:
	if v in SPEEDS:
		if v != speed:
			speed = v
			speed_changed.emit(speed)
	else:
		push_warning("Game.set_speed: kecepatan %d tidak dikenal (pakai 1/2/5)." % v)


# ============================================================
# Referensi node — dicari malas (autoload _ready jalan sebelum
# Main ada). Path sesuai scene tree spec §1.1; Simulation dicoba
# di /root/Main/Simulation lalu /root/Main/Entities/Simulation
# (posisinya belum dipatok Builder 1 — integrasi yang menetapkan).
# ============================================================

func world_node() -> Node:
	if _world_cache != null and is_instance_valid(_world_cache):
		return _world_cache
	_world_cache = get_node_or_null("/root/Main/World")
	return _world_cache


func simulation_node() -> Node:
	if _sim_cache != null and is_instance_valid(_sim_cache):
		return _sim_cache
	_sim_cache = get_node_or_null("/root/Main/Simulation")
	if _sim_cache == null:
		_sim_cache = get_node_or_null("/root/Main/Entities/Simulation")
	return _sim_cache


func entities_node() -> Node:
	return get_node_or_null("/root/Main/Entities")


# ============================================================
# Kontrak §13 (Game autoload): spawn + lookup, delegasi ke
# Simulation. Kembalikan null bila Simulation belum ada.
# ============================================================

func spawn_human(pos: Vector2, talent_override: int = -1):
	var sim = simulation_node()
	if sim == null:
		return null
	return sim.spawn_critter("manusia", int(pos.x), int(pos.y), -1.0, talent_override)


func spawn_critter(sp: String, tx: int, ty: int, age: float = -1.0):
	var sim = simulation_node()
	if sim == null:
		return null
	return sim.spawn_critter(sp, tx, ty, age)


func village_by_id(id: int):
	var sim = simulation_node()
	if sim == null:
		return null
	return sim.village_by_id(id)


func entity_count() -> int:
	var sim = simulation_node()
	if sim == null:
		return 0
	return int(sim.entities.size())


# ============================================================
# Dunia baru: reset state + generate + sinyal. Dunia baru TIDAK
# auto-seed (spec §14.9) — pemain tekan "Lahirkan Peradaban".
# ============================================================

func new_world(new_seed: int, new_preset: String = "jungwon") -> void:
	seed_rng(new_seed)
	preset = new_preset
	year_float = 1.0
	era_now = "harapan"
	era_years_left = ERA_YEARS
	weather_now = "cerah"
	paused = true
	_sim_acc = 0.0
	var sim = simulation_node()
	if sim != null and sim.has_method("reset_state"):
		sim.reset_state()
	var w = world_node()
	if w != null and w.has_method("generate_world"):
		w.generate_world(new_seed)
	world_generated.emit(new_seed)


# ============================================================
# Loop utama (PORT_SPEC §5.2): fixed timestep 0.05 dtk sim,
# maks 16 step/frame, sisa akumulator dibuang bila lag.
# ============================================================

func _process(delta: float) -> void:
	if paused:
		return
	var sim = simulation_node()
	if sim == null:
		return
	var dt: float = minf(0.1, delta)
	_sim_acc += dt * float(speed)
	var steps: int = 0
	while _sim_acc >= SIM_STEP and steps < MAX_STEPS_PER_FRAME:
		sim.step_world(SIM_STEP)
		_sim_acc -= SIM_STEP
		steps += 1
	if steps >= MAX_STEPS_PER_FRAME:
		_sim_acc = 0.0


# ============================================================
# Save / load — delegasi ke MurimSave (scripts/core/save.gd).
# ============================================================

func save_game(path: String = SaveScript.SAVE_PATH) -> bool:
	return SaveScript.save_game(self, path)


func load_game(path: String = SaveScript.SAVE_PATH) -> bool:
	return SaveScript.load_game(self, path)


## Simpan cepat (dipakai HUD): serialize ke string JSON (sesi) +
## file cepat terpisah. apply_save dipakai HUD saat muat cepat.
const QUICK_SAVE_PATH: String = "user://murim_quick.json"


func serialize_world() -> String:
	return JSON.stringify(SaveScript.serialize(self))


func apply_save(json_text: String) -> bool:
	var data = JSON.parse_string(json_text)
	if not (data is Dictionary):
		return false
	return SaveScript.apply_data(self, data)


func quick_save() -> bool:
	return save_game(QUICK_SAVE_PATH)


func quick_load() -> bool:
	return load_game(QUICK_SAVE_PATH)
