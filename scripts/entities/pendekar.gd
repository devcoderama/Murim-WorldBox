# ============================================================
# Murim-WorldBox Godot 2D — scripts/entities/pendekar.gd
# Manusia pendekar: sprite sekte + state IDLE/WALK/CULTIVATE +
# kultivasi (Qi, realm, terobosan).
# Port dari murim-pixel/src/entities/cultivation.ts (sesi duduk,
# laju Qi, terobosan), simulation.ts §5.4 (siklus pikir, gerak),
# render/creatures.ts (pose duduk bersila + aura realm + animasi
# langkah). Sprite & aura dari SpriteFactory.
# CATATAN:
# - Logika kultivasi di sini MENDUPLIKASI rumus cultivation.ts
#   karena cultivation.gd (Builder 3, kontrak PORT_SPEC §13)
#   belum ada saat file ini ditulis. Begitu cultivation.gd ada,
#   qi_gain_per_year / try_breakthrough / update_realm_stage di
#   sini HARUS diganti delegasi ke sana (satu sumber kebenaran)
#   — rumus di kedua tempat saat ini IDENTIK, diverifikasi dari
#   cultivation.ts yang sama.
# - Kecepatan: web 7.5 tile/dtk * 0.5 = 3.75 tile/dtk di rumput
#   (PORT_SPEC §5.5). Brief menyebut "2 m/s" — angka itu TIDAK
#   ada di spec/web, jadi spec yang dipakai (selisih dicatat).
# - Target jalan: web ±5 tile (desa) / ±8 tile (gelandangan).
#   Brief menyebut "±400 unit dunia" (±50 tile) — bertentangan
#   dengan spec §5.4, jadi spec yang dipakai (selisih dicatat).
# - Pusat desa TIDAK dikenal Pendekar (Village Builder 3 belum
#   ada): jalan "dekat desa" memakai posisi sendiri ±5 tile.
#   Simulation boleh mengarahkan lewat set_walk_target().
# - block_realm8: Simulation yang mengisi (true bila sudah ada
#   Dewa Bela Diri lain) — aturan "maks 1 realm 8 per dunia".
# ============================================================
class_name Pendekar
extends "res://scripts/entities/entity.gd"

const Factory := preload("res://scripts/render/sprite_factory.gd")
# const Realms diwarisi dari Entity (preload data/realms.gd).
const Sprites := preload("res://data/sprites.gd")

signal breakthrough(entity: Pendekar, new_realm: int, success: bool)

enum State { IDLE, WALK, CULTIVATE }

const WORLD_TW: int = 144
const WORLD_TH: int = 96

var state: int = State.IDLE
var sect_index: int = 4
var sprite: Sprite2D
var aura: Sprite2D
var anim_time: float = 0.0
## True bila sudah ada Dewa Bela Diri lain di dunia (diisi Simulation).
var block_realm8: bool = false
var _visual_sitting: bool = false
var _last_tile_pos: Vector2 = Vector2(-9999.0, -9999.0)


func _init(pos: Vector2 = Vector2.ZERO, sect: int = -1, entity_name_: String = "") -> void:
	super._init("manusia", pos)
	if entity_name_ != "":
		entity_name = entity_name_
	if sect >= 0:
		sect_index = clampi(sect, 0, 4)
	else:
		sect_index = Factory.sect_variant_of(entity_name, village_id, village_name, village_color)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, -8)
	add_child(sprite)
	aura = Sprite2D.new()
	aura.texture = Factory.get_glow_texture()
	aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aura.offset = Vector2(0, -8)
	aura.visible = false
	add_child(aura)
	refresh_visual()


func _ready() -> void:
	refresh_visual()


## Bangun ulang tekstur + aura dari state sekarang. Dipanggil
## hanya saat state/umur/sekte berubah (tekstur sudah di-cache).
func refresh_visual() -> void:
	var sitting: bool = state == State.CULTIVATE
	var baby: bool = age < 3.0
	sprite.texture = Factory.get_human_texture(sect_index, sitting, baby)
	_visual_sitting = sitting
	var ac: Color = Factory.aura_color(realm)
	if sitting and ac.a > 0.0:
		aura.visible = true
		aura.modulate = Color(ac.r, ac.g, ac.b, 0.55)
	else:
		aura.visible = false


## Hitung ulang warna sekte dari desa sekarang (nama + warna desa).
## Dipanggil Simulation._assign_village — _init menghitung sekte
## dari entity_name kosong sebelum desa ditetapkan.
func refresh_sect() -> void:
	sect_index = Factory.sect_variant_of(entity_name, village_id, village_name, village_color)
	refresh_visual()


func _process(delta: float) -> void:
	anim_time += delta
	# step() TIDAK pernah dipanggil (Simulation yang menggerakkan) —
	# turunkan status visual dari data: sesi kultivasi aktif -> duduk
	# + aura, posisi tile berubah -> jalan (bob), sisanya diam.
	# step()/_decide() jadi kode mati Fase 1 (Fase 2 konsolidasi).
	var want_state: int = State.IDLE
	if cultivate_until > 0.0:
		want_state = State.CULTIVATE
	elif tile_pos != _last_tile_pos:
		want_state = State.WALK
	if want_state != state:
		state = want_state
		refresh_visual()
	_last_tile_pos = tile_pos
	sync_position()
	sprite.flip_h = facing < 0
	if state == State.WALK:
		sprite.offset.y = -8.0 - absf(sin(anim_time * 9.0)) * 1.0
	else:
		sprite.offset.y = -8.0
	if aura.visible:
		var pulse: float = 0.45 + 0.20 * sin(anim_time * 3.0)
		var c: Color = aura.modulate
		aura.modulate = Color(c.r, c.g, c.b, pulse)
		aura.scale = Vector2.ONE * (1.15 + 0.10 * sin(anim_time * 3.0))


## Satu step sim (dt detik sim, dt_year = dt/60 tahun game).
## Simulation yang memanggil, tiap entitas tiap fixed step 0.05.
## Makan/bertarung/kawin BUKAN di sini (Simulation §5.4) — di sini
## hanya: dasar hidup, siklus pikir, jalan, kultivasi.
func step(dt: float, dt_year: float, year_float: float, world: Node = null) -> void:
	if dead:
		return
	if not step_base(dt, dt_year):
		return
	# --- Sesi kultivasi berjalan: diam, Qi mengalir ---
	if cultivate_until > 0.0:
		if hunger < 30.0:
			cancel_cultivation()
		elif year_float >= cultivate_until:
			end_cultivation_session()
		else:
			state = State.CULTIVATE
			if not _visual_sitting:
				refresh_visual()
			var tile: int = world_tile_at(world, tile_pos)
			var water_near: bool = world_water_near(world, tile_pos)
			qi += qi_gain_per_year(year_float, tile, water_near) * dt_year
			update_realm_stage()
		return
	# --- Siklus pikir (tiap 0.25-0.55 dtk sim) ---
	if think <= 0.0:
		think = randf_range(0.25, 0.55)
		_decide(year_float)
	# --- Gerak ---
	if state == State.WALK:
		var tile_now: int = world_tile_at(world, tile_pos)
		if move_to_target(target_pos, dt, speed_for(tile_now)):
			state = State.IDLE


## Keputusan tiap siklus pikir (PORT_SPEC §5.4): kultivasi 1%,
## else jalan acak. Bahaya/mangsa & lapar ditangani Simulation
## (di sini pendekar tidak punya prey_ref; bila diserang,
## Simulation membatalkan sesi lewat cancel_cultivation()).
func _decide(year_float: float) -> void:
	if can_start_cultivation() and randf() < float(Realms.CULTIVATE_START_CHANCE):
		start_cultivation(year_float)
		return
	if village_id >= 0 and randf() < 0.6:
		_pick_random_target(tile_pos.x, tile_pos.y, 5.0)
	else:
		_pick_random_target(tile_pos.x, tile_pos.y, 8.0)


func _pick_random_target(cx: float, cy: float, radius: float) -> void:
	target_pos = Vector2(
		clampf(cx + randf_range(-radius, radius), 1.0, WORLD_TW - 2.0),
		clampf(cy + randf_range(-radius, radius), 1.0, WORLD_TH - 2.0))
	state = State.WALK


## Simulation boleh mengarahkan jalan (mis. ke pusat desa).
func set_walk_target(t: Vector2) -> void:
	target_pos = Vector2(clampf(t.x, 1.0, WORLD_TW - 2.0), clampf(t.y, 1.0, WORLD_TH - 2.0))
	state = State.WALK


## ---------- Kultivasi (cultivation.ts, rumus identik) ----------

func can_start_cultivation() -> bool:
	return sp == "manusia" and realm >= 1 and cultivate_until <= 0.0 \
		and age_stage() == "dewasa" and village_id >= 0 \
		and hunger >= 30.0 and preg <= 0.0 and sick_id == 0 \
		and prey_ref == null


func start_cultivation(year_float: float) -> void:
	cultivate_until = year_float + randf_range(
		float(Realms.CULTIVATE_MIN_YEARS), float(Realms.CULTIVATE_MAX_YEARS))
	target_pos = tile_pos
	state = State.CULTIVATE
	refresh_visual()


func cancel_cultivation() -> void:
	cultivate_until = 0.0
	if state == State.CULTIVATE:
		state = State.IDLE
		refresh_visual()


func end_cultivation_session() -> void:
	cultivate_until = 0.0
	try_breakthrough()
	state = State.IDLE
	refresh_visual()


## Qi yang dibutuhkan untuk naik ke realm berikut (progres DALAM
## realm). INF bila hewan / sudah Dewa Bela Diri.
func qi_needed_for_next_realm() -> float:
	if realm < 1 or realm >= 8:
		return INF
	return float(Realms.QI_NEEDED[realm - 1])


## Pengali medan Qi: gunung/salju 1.5, hutan 1.1, lain 1.0;
## ada air radius 2 tile -> kali lagi 1.2.
func terrain_qi_mult(tile: int, water_near: bool) -> float:
	var m: float = 1.0
	if tile == Sprites.TILE_MOUNT or tile == Sprites.TILE_SNOW:
		m = float(Realms.QI_MULT_MOUNT_SNOW)
	elif tile == Sprites.TILE_FOREST:
		m = float(Realms.QI_MULT_FOREST)
	else:
		m = float(Realms.QI_MULT_OTHER)
	if water_near:
		m *= float(Realms.QI_MULT_WATER_NEAR)
	return m


## Laju Qi per tahun-game saat duduk: 4 * (0.5 + talent*0.5) *
## mult medan. Berkah Qi (bless_until) -> kali 3 (PORT_SPEC §0.4).
func qi_gain_per_year(year_float: float, tile: int, water_near: bool) -> float:
	if realm < 1 or talent < 1:
		return 0.0
	var gain: float = float(Realms.QI_BASE_PER_YEAR) * (0.5 + talent * 0.5) \
		* terrain_qi_mult(tile, water_near)
	if bless_until > year_float:
		gain *= 3.0
	return gain


## Sub-level dari progres Qi: 0-25% Awal, 25-50% Menengah,
## 50-75% Akhir, 75%+ Puncak. Dewa Bela Diri selalu Puncak.
func update_realm_stage() -> void:
	if realm < 1:
		realm_stage = 0
		return
	var need: float = qi_needed_for_next_realm()
	if need == INF or need <= 0.0:
		realm_stage = 3
		return
	var frac: float = clampf(qi / need, 0.0, 1.0)
	realm_stage = mini(3, int(frac * 4.0))


## Coba naik realm bila Qi cukup. Sukses: realm+1, Qi dikurangi
## ambang (surplus terbawa), max_age diperpanjang. Gagal Fase 1:
## Qi dipotong setengah, TANPA kematian. Realm 8 ditolak bila
## block_realm8 (maks 1 Dewa Bela Diri per dunia), tanpa penalti.
func try_breakthrough() -> bool:
	if realm < 1 or realm >= 8:
		return false
	var need: float = qi_needed_for_next_realm()
	if qi < need:
		return false
	var next_realm: int = realm + 1
	if next_realm == 8 and block_realm8:
		return false
	var chance: float = clampf(
		float(Realms.BREAKTHROUGH_BASE) + talent * float(Realms.BREAKTHROUGH_PER_TALENT)
		- float(Realms.BREAKTHROUGH_PER_REALM_ABOVE_2) * maxi(0, next_realm - 2),
		float(Realms.BREAKTHROUGH_MIN), float(Realms.BREAKTHROUGH_MAX))
	if randf() < chance:
		qi -= need
		realm = next_realm
		update_realm_stage()
		if float(Realms.REALM_MAX_AGE[realm - 1]) > max_age:
			max_age = float(Realms.REALM_MAX_AGE[realm - 1])
		breakthrough.emit(self, realm, true)
		return true
	qi = floorf(qi / 2.0)
	update_realm_stage()
	breakthrough.emit(self, realm, false)
	return false


## ---------- Tampilan ----------

func realm_display_name() -> String:
	if realm < 1:
		return "—"
	return String(Realms.REALM_NAMES[realm - 1]) + " " \
		+ String(Realms.REALM_STAGE_NAMES[realm_stage])


static func talent_stars(talent_: int) -> String:
	var s: String = ""
	for i in 5:
		s += "★" if i < talent_ else "☆"
	return s
