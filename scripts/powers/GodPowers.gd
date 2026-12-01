extends Node
class_name GodPowers
## Fase 0 — Kekuatan Dewa, baru 1 power: Spawn Manusia (biaya 5).
## Biaya & batas lengkap di docs/07-balance-numbers.md & docs/08-god-powers.md.
## Energi Dewa: maks 100, regen 1 per 5 detik di 1x.

const MAX_ENERGY: float = 100.0
const REGEN_PER_5S: float = 1.0
const COST_SPAWN_MANUSIA: float = 5.0

var energy: float = 100.0
var _regen_timer: float = 0.0
var game_manager: Node = null

func _process(delta: float) -> void:
	if game_manager == null:
		return
	var tm = game_manager.get("time_manager")
	var speed: float = 1.0
	if tm != null:
		speed = tm.speed
	if speed <= 0.0:
		return
	_regen_timer += delta * speed
	if _regen_timer >= 5.0:
		_regen_timer = 0.0
		energy = minf(MAX_ENERGY, energy + REGEN_PER_5S)

func can_spawn_manusia() -> bool:
	return energy >= COST_SPAWN_MANUSIA

func spawn_manusia(at: Vector3) -> bool:
	if not can_spawn_manusia():
		return false
	if game_manager == null:
		return false
	energy -= COST_SPAWN_MANUSIA
	game_manager.spawn_pendekar(at)
	return true
