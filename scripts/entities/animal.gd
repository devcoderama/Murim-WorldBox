# ============================================================
# Murim-WorldBox Godot 2D — scripts/entities/animal.gd
# Hewan: domba + serigala dalam SATU file (satu class Animal
# dengan kind enum — perilaku berburu/menghindar butuh akses
# yang sama ke daftar entitas, jadi satu file lebih sederhana
# daripada dua class kecil yang saling mengimpor).
# Port dari murim-pixel/src/entities/species.ts (config domba/
# serigala) + simulation.ts §5.4 (prioritas pikir: predator cari
# mangsa radius 9 bila lapar <55 else 5; makan tumbuhan; gerak)
# + render/creatures.ts (sprite domba/serigala via SpriteFactory).
# Perilaku SENGAJA sederhana (Fase 1): tanpa pathfinding rumit
# — kejar/lari = garis lurus + geser, air dihindari hanya lewat
# pengali kecepatan (tile air 0.35, entity.gd).
# Serigala makan domba: lapar +45, HP +4 (simulation.ts §5.4.6).
# Reproduksi & makan dari lumbung desa BUKAN di sini (Simulation).
# ============================================================
class_name Animal
extends "res://scripts/entities/entity.gd"

const Factory := preload("res://scripts/render/sprite_factory.gd")
const Sprites := preload("res://data/sprites.gd")

enum Kind { SHEEP, WOLF }
enum State { IDLE, WALK, GRAZE, FLEE, HUNT, EAT }

const WORLD_TW: int = 144
const WORLD_TH: int = 96

## Jarak domba mulai lari dari serigala (tile). Web tidak memberi
## angka eksplisit untuk "menghindar" — 6 tile dipilih supaya
## domba sempat lari sebelum serigala (radius buru 5-9) sampai.
const FLEE_RADIUS: float = 6.0
## Jarak serang (tile, web §5.4.6: < 1.7 tile).
const ATTACK_RANGE: float = 1.7

var kind: int = Kind.SHEEP
var state: int = State.IDLE
var sprite: Sprite2D
var anim_time: float = 0.0
var _prey = null
var _last_tile_pos: Vector2 = Vector2(-9999.0, -9999.0)


func _init(kind_: int = Kind.SHEEP, pos: Vector2 = Vector2.ZERO) -> void:
	kind = kind_
	var sp_name: String = "domba" if kind == Kind.SHEEP else "serigala"
	super._init(sp_name, pos)
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, -7)
	add_child(sprite)
	refresh_visual()


func _ready() -> void:
	refresh_visual()


func refresh_visual() -> void:
	var baby: bool = age < 3.0
	var k: String = "domba" if kind == Kind.SHEEP else "serigala"
	sprite.texture = Factory.get_animal_texture(k, baby)


func _process(delta: float) -> void:
	anim_time += delta
	# step() tidak pernah dipanggil (Simulation yang menggerakkan) —
	# bob jalan diturunkan dari pergerakan tile_pos.
	state = State.WALK if tile_pos != _last_tile_pos else State.IDLE
	_last_tile_pos = tile_pos
	sync_position()
	sprite.flip_h = facing < 0
	if state == State.WALK or state == State.FLEE or state == State.HUNT:
		sprite.offset.y = -7.0 - absf(sin(anim_time * 9.0)) * 1.0
	else:
		sprite.offset.y = -7.0


## Satu step sim. `others` = array semua entitas hidup (untuk
## cari mangsa / pemangsa). Makan/bertarung/reproduksi penuh
## tetap wewenang Simulation — di sini hanya gerak + buru makan.
func step(dt: float, dt_year: float, year_float: float, world: Node = null, others: Array = []) -> void:
	if dead:
		return
	if not step_base(dt, dt_year):
		return
	if kind == Kind.SHEEP:
		_step_sheep(dt, world, others)
	else:
		_step_wolf(dt, world, others)


func _step_sheep(dt: float, world: Node, others: Array) -> void:
	# (a) Bahaya: serigala dekat -> lari menjauh.
	var wolf = _nearest_of(others, "serigala", FLEE_RADIUS)
	if wolf != null:
		state = State.FLEE
		var away: Vector2 = tile_pos - wolf.tile_pos
		if away.length() < 0.01:
			away = Vector2(1, 0)
		target_pos = _clamp_target(tile_pos + away.normalized() * 6.0)
		var tile_now: int = world_tile_at(world, tile_pos)
		move_to_target(target_pos, dt, speed_for(tile_now) * 1.2)
		return
	# (c) Makan di tempat: rumput/hutan + lapar < 92 -> merumput.
	var tile_here: int = world_tile_at(world, tile_pos)
	if (tile_here == Sprites.TILE_GRASS or tile_here == Sprites.TILE_FOREST) and hunger < 92.0:
		state = State.GRAZE
		hunger = minf(100.0, hunger + dt * 16.0 * graze_mult)
		hp = minf(max_hp, hp + dt * 1.2)
		return
	# (e/f) Jalan acak: lapar -> radius 9 (cari rumput), else ±6.
	if think <= 0.0:
		think = randf_range(0.25, 0.55)
		var radius: float = 9.0 if hunger < 55.0 else 6.0
		_pick_random_target(tile_pos.x, tile_pos.y, radius)
	if state == State.WALK or state == State.IDLE:
		state = State.WALK
		if move_to_target(target_pos, dt, speed_for(tile_here)):
			state = State.IDLE


func _step_wolf(dt: float, world: Node, others: Array) -> void:
	# (a) Predator: cari domba terdekat — radius 9 bila lapar <55 else 5.
	var hunt_radius: float = 9.0 if hunger < 55.0 else 5.0
	if _prey == null or _prey.dead:
		_prey = _nearest_of(others, "domba", hunt_radius)
	if _prey != null:
		state = State.HUNT
		var tile_now: int = world_tile_at(world, tile_pos)
		move_to_target(_prey.tile_pos, dt, speed_for(tile_now))
		var dist: float = tile_pos.distance_to(_prey.tile_pos)
		if dist < ATTACK_RANGE and atk_cd <= 0.0:
			atk_cd = randf_range(0.5, 0.9)
			var dmg: float = randf_range(4.0, 9.0)
			_prey.take_damage(dmg)
			if _prey.dead:
				hunger = minf(100.0, hunger + 45.0)
				hp = minf(max_hp, hp + 4.0)
				_prey = null
				state = State.EAT
				think = 0.3
		return
	# Tanpa mangsa: jalan acak ±7.
	if think <= 0.0:
		think = randf_range(0.25, 0.55)
		_pick_random_target(tile_pos.x, tile_pos.y, 7.0)
	state = State.WALK
	var tile_here: int = world_tile_at(world, tile_pos)
	if move_to_target(target_pos, dt, speed_for(tile_here)):
		state = State.IDLE


func _pick_random_target(cx: float, cy: float, radius: float) -> void:
	target_pos = _clamp_target(Vector2(
		cx + randf_range(-radius, radius),
		cy + randf_range(-radius, radius)))
	state = State.WALK


func _clamp_target(t: Vector2) -> Vector2:
	return Vector2(clampf(t.x, 1.0, WORLD_TW - 2.0), clampf(t.y, 1.0, WORLD_TH - 2.0))


## Entitas hidup terdekat dari spesies `sp_name` dalam radius
## (tile). Mengembalikan null bila tidak ada.
func _nearest_of(others: Array, sp_name: String, max_dist: float):
	var best = null
	var best_d2: float = max_dist * max_dist
	for o in others:
		if o == self or o.dead or o.sp != sp_name:
			continue
		var d2: float = tile_pos.distance_squared_to(o.tile_pos)
		if d2 < best_d2:
			best_d2 = d2
			best = o
	return best
