class_name ToolManager
extends Node2D

## Murim-WorldBox 2D — framework tool berbasis data (PORT_SPEC §10, §13).
## Membaca MurimTools.TOOLS (data/tools.gd); TIDAK ada hardcode daftar
## alat di luar dispatch match id di apply_tool.
## Fase 1 (5 alat): manusia, pendekar, rain, lightning, bless.
## Inspect aktif sejak Fase 1 (spec §10.2) tapi bukan "tool Fase 1".
## 21 alat lain: TIDAK diimplementasi efeknya (HUD menonaktifkannya).
##
## Akses ke Game / World / efek / panel lewat duck-typing (has_method /
## get / call) karena modul Builder 1–3 belum tentu ada saat file ini
## di-check-only. Bila modul belum ada, tool diam-diam tidak berbuat
## apa-apa (tanpa crash) — integrasi memverifikasi ulang.

const ToolsData = preload("res://data/tools.gd")

const TILE_DEEP: int = 0
const TILE_WATER: int = 1
const TILE_SAND: int = 2
const TILE_GRASS: int = 3
const TILE_FOREST: int = 4
const TILE_MOUNT: int = 5
const TILE_SNOW: int = 6
const TW: int = 144
const TH: int = 96
const CELL: float = 8.0
const BRUSH_MIN: int = 1
const BRUSH_MAX: int = 4

var current_tool: String = "manusia"
var brush_r: int = ToolsData.BRUSH_DEFAULT

var _last_apply_msec: int = -100000
var _painting: bool = false


func _ready() -> void:
	# Tool default web = manusia.
	select_tool("manusia")


## --- API kontrak spec §13 ---

func tool_def(id: String) -> Dictionary:
	for d in ToolsData.TOOLS:
		if str(d.get("id", "")) == id:
			return d
	return {}


func select_tool(id: String) -> void:
	var def: Dictionary = tool_def(id)
	if def.is_empty():
		return
	# Alat non-Fase 1 (kecuali inspect) belum boleh dipilih — efeknya
	# memang belum ada. HUD juga menonaktifkan tombolnya.
	if not bool(def.get("fase1", false)) and id != "inspect":
		return
	current_tool = id
	var game: Node = _game()
	if game != null and game.has_signal("tool_selected"):
		game.emit_signal("tool_selected", id)


func set_brush(r: int) -> void:
	brush_r = clampi(r, BRUSH_MIN, BRUSH_MAX)


## Terapkan tool aktif di tile. is_drag = true saat seret (cooldown
## alat diskret berlaku; alat kuas boleh diseret tanpa jeda).
func apply_tool(tile: Vector2i, is_drag: bool) -> void:
	var def: Dictionary = tool_def(current_tool)
	if def.is_empty():
		return
	var cd_ms: int = int(def.get("cooldown_ms", 0))
	if cd_ms > 0 and is_drag:
		var now: int = Time.get_ticks_msec()
		if now - _last_apply_msec < cd_ms:
			return
		_last_apply_msec = now
	elif cd_ms > 0:
		_last_apply_msec = Time.get_ticks_msec()
	match current_tool:
		"manusia":
			_tool_manusia(tile)
		"pendekar":
			_tool_pendekar(tile)
		"rain":
			_tool_rain(tile)
		"lightning":
			_tool_lightning(tile)
		"bless":
			_tool_bless(tile)
		"inspect":
			_inspect(tile)
		_:
			# Alat Fase 2: tampil di dock tapi nonaktif — tanpa efek.
			return
	var game: Node = _game()
	if game != null and game.has_signal("tool_applied"):
		game.emit_signal("tool_applied", current_tool, tile)


## Terapkan tool di posisi layar (dipakai input mouse/sentuh).
## Mengembalikan true bila tool diterapkan.
func apply_at_screen(screen_px: Vector2, is_drag: bool) -> bool:
	var cam: Node = _find_script_node("map_camera.gd")
	if cam == null or not cam.has_method("screen_to_world"):
		return false
	var world_pos: Vector2 = cam.call("screen_to_world", screen_px)
	apply_tool(_world_to_tile(world_pos), is_drag)
	return true


## --- Input lukis (hanya _unhandled_input: klik HUD tidak sampai) ---

func _unhandled_input(event: InputEvent) -> void:
	var cam: Node = _find_script_node("map_camera.gd")
	if cam != null:
		# Saat pan mode / pinch, kamera yang pegang input — jangan melukis.
		if bool(cam.get("pan_mode")) or bool(cam.get("_pinching")):
			_painting = false
			return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event as InputEventScreenTouch
		if t.pressed:
			_painting = true
			apply_at_screen(t.position, false)
		else:
			_painting = false
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event as InputEventScreenDrag
		if _painting:
			apply_at_screen(d.position, true)
	elif event is InputEventMouseButton:
		var b: InputEventMouseButton = event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_painting = true
				apply_at_screen(b.position, false)
			else:
				_painting = false
	elif event is InputEventMouseMotion:
		var m: InputEventMouseMotion = event as InputEventMouseMotion
		if _painting and (m.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			apply_at_screen(m.position, true)


## --- 5 tool Fase 1 (efek persis web tools.ts / PORT_SPEC §10.1) ---

func _tool_manusia(tile: Vector2i) -> void:
	if not _is_land_tile(_tile_at(tile.x, tile.y)):
		return
	var game: Node = _game()
	if game == null or not game.has_method("spawn_critter"):
		return
	# Web: 3 + brush*2 manusia, tiap spawn di tile darat acak radius brush.
	var n: int = 3 + brush_r * 2
	for i in range(n):
		var sx: int = clampi(tile.x + _rng_int(-brush_r, brush_r), 1, TW - 2)
		var sy: int = clampi(tile.y + _rng_int(-brush_r, brush_r), 1, TH - 2)
		if _is_land_tile(_tile_at(sx, sy)):
			game.call("spawn_critter", "manusia", sx, sy)


func _tool_pendekar(tile: Vector2i) -> void:
	if not _is_land_tile(_tile_at(tile.x, tile.y)):
		return
	var game: Node = _game()
	if game == null or not game.has_method("spawn_critter"):
		return
	var e: Variant = game.call("spawn_critter", "manusia", tile.x, tile.y)
	if e == null:
		return
	# Web: talent 4 atau 5 (50/50), realm 1, qi 0.
	var talent: int = 5 if _rng_chance(0.5) else 4
	_set_entity_field(e, "talent", talent)
	_set_entity_field(e, "realm", 1)
	_set_entity_field(e, "qi", 0.0)
	_log("🧘 <b>Pendekar Berbakat</b> lahir — bakat " + str(talent) + " bintang!", "desa")


func _tool_rain(tile: Vector2i) -> void:
	_for_brush(tile, _rain_tile)
	_effects_call("rain_at", [_tile_to_world(tile), float(brush_r)])


func _rain_tile(x: int, y: int) -> void:
	_extinguish(x, y)
	var t: int = _tile_at(x, y)
	if t == TILE_SAND and _rng_chance(0.4):
		_set_tile(x, y, TILE_GRASS)
	elif t == TILE_GRASS and _rng_chance(0.10):
		_set_tile(x, y, TILE_FOREST)


func _tool_lightning(tile: Vector2i) -> void:
	_effects_call("strike_lightning", [_tile_to_world(tile)])
	_damage_radius(tile, 1.6, 999.0)
	var t: int = _tile_at(tile.x, tile.y)
	if _is_flammable(t):
		_set_fire(tile.x, tile.y, _rng_range(1.4, 2.4))
	if t == TILE_FOREST:
		_set_tile(tile.x, tile.y, TILE_GRASS)


func _tool_bless(tile: Vector2i) -> void:
	_for_brush(tile, _bless_tile)
	# GDD §0.4: Qi x3 selama 1 tahun game (bless_until per entitas).
	var year: float = _year_float()
	var radius: float = float(brush_r + 2)
	for e in _entities_near(tile, radius):
		_set_entity_field(e, "hp", _entity_field(e, "max_hp", 34.0))
		_set_entity_field(e, "hunger", 100.0)
		_set_entity_field(e, "poison", 0.0)
		if _entity_field(e, "sick_id", null) != null:
			_set_entity_field(e, "sick_id", 0)
		_set_entity_field(e, "bless_until", year + 1.0)
	_effects_call("bless_glow", [_tile_to_world(tile), float(brush_r)])


func _bless_tile(x: int, y: int) -> void:
	_extinguish(x, y)
	var t: int = _tile_at(x, y)
	if t == TILE_SAND:
		_set_tile(x, y, TILE_GRASS)
	elif t == TILE_GRASS and _rng_chance(0.25):
		_set_tile(x, y, TILE_FOREST)


func _inspect(tile: Vector2i) -> void:
	var panels: Node = _find_script_node("panels.gd")
	if panels != null and panels.has_method("show_inspect"):
		panels.call("show_inspect", tile)


## --- Kuas ---

func _for_brush(center: Vector2i, fn: Callable) -> void:
	for y in range(center.y - brush_r, center.y + brush_r + 1):
		for x in range(center.x - brush_r, center.x + brush_r + 1):
			if x < 0 or y < 0 or x >= TW or y >= TH:
				continue
			var dx: int = x - center.x
			var dy: int = y - center.y
			# Web for_brush: jarak2 <= brushR^2 + brushR.
			if dx * dx + dy * dy <= brush_r * brush_r + brush_r:
				fn.call(x, y)


## --- Akses dunia (duck-typed, modul Builder 1–3) ---

func _game() -> Node:
	return get_node_or_null("/root/Game")


func _world() -> Node:
	var scene: Node = get_tree().current_scene
	if scene != null:
		var w: Node = scene.get_node_or_null("World")
		if w != null:
			return w
	return _find_script_node("world.gd")


func _find_script_node(suffix: String) -> Node:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return null
	return _find_script_recursive(scene, suffix)


func _find_script_recursive(node: Node, suffix: String) -> Node:
	var s: Script = node.get_script()
	if s != null and (s as Resource).resource_path.ends_with(suffix):
		return node
	for child in node.get_children():
		var found: Node = _find_script_recursive(child, suffix)
		if found != null:
			return found
	return null


func _tile_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= TW or y >= TH:
		return TILE_WATER
	var world: Node = _world()
	if world != null and world.has_method("tile_at"):
		return int(world.call("tile_at", x, y))
	if world != null:
		var tiles: Variant = world.get("tiles")
		if tiles is PackedByteArray and (tiles as PackedByteArray).size() == TW * TH:
			return (tiles as PackedByteArray)[y * TW + x]
	return TILE_WATER


func _set_tile(x: int, y: int, t: int) -> void:
	if x < 0 or y < 0 or x >= TW or y >= TH:
		return
	var world: Node = _world()
	if world != null and world.has_method("set_tile"):
		world.call("set_tile", x, y, t)


func _is_land_tile(t: int) -> bool:
	return t >= TILE_SAND


func _is_flammable(t: int) -> bool:
	return t == TILE_GRASS or t == TILE_FOREST


func _extinguish(x: int, y: int) -> void:
	var world: Node = _world()
	if world == null:
		return
	if world.has_method("extinguish"):
		world.call("extinguish", x, y)
		return
	var fire: Variant = world.get("fire_t")
	if fire is PackedFloat32Array and (fire as PackedFloat32Array).size() == TW * TH:
		(fire as PackedFloat32Array)[y * TW + x] = 0.0
	elif fire is Array and (fire as Array).size() == TW * TH:
		(fire as Array)[y * TW + x] = 0.0


func _set_fire(x: int, y: int, seconds: float) -> void:
	var world: Node = _world()
	if world == null:
		return
	if world.has_method("set_fire"):
		world.call("set_fire", x, y, seconds)
		return
	var fire: Variant = world.get("fire_t")
	if fire is PackedFloat32Array and (fire as PackedFloat32Array).size() == TW * TH:
		(fire as PackedFloat32Array)[y * TW + x] = seconds
	elif fire is Array and (fire as Array).size() == TW * TH:
		(fire as Array)[y * TW + x] = seconds


## Entitas/desa tinggal di Simulation (bukan Game, bukan EntityLayer —
## spawn_critter add_child ke Simulation). Satu jalur akses untuk semua.
func _simulation() -> Node:
	var game: Node = _game()
	if game != null and game.has_method("simulation_node"):
		var sim: Node = game.call("simulation_node")
		if sim != null:
			return sim
	return _find_script_node("simulation.gd")


func _entities() -> Array:
	var sim: Node = _simulation()
	if sim != null:
		var list: Variant = sim.get("entities")
		if list is Array:
			return list
	var scene: Node = get_tree().current_scene
	if scene != null:
		var layer: Node = scene.get_node_or_null("Entities/EntityLayer")
		if layer != null:
			return layer.get_children()
	return []


func _entities_near(center: Vector2i, radius: float) -> Array:
	var out: Array = []
	var r2: float = radius * radius
	for e in _entities():
		var ex: float = float(_entity_field(e, "x", 0.0))
		var ey: float = float(_entity_field(e, "y", 0.0))
		var dx: float = ex - float(center.x)
		var dy: float = ey - float(center.y)
		if dx * dx + dy * dy <= r2:
			out.append(e)
	return out


func _damage_radius(center: Vector2i, radius: float, dmg: float) -> void:
	for e in _entities_near(center, radius):
		var hp: float = float(_entity_field(e, "hp", 0.0))
		_set_entity_field(e, "hp", hp - dmg)


func _entity_field(e: Variant, field: String, fallback: Variant) -> Variant:
	if e == null:
		return fallback
	if e is Dictionary:
		return (e as Dictionary).get(field, fallback)
	if e is Object:
		# Terjemahan field gaya-web -> Entity (sama seperti Simulation._ef):
		# tanpa ini _entities_near membaca x/y = 0,0 untuk semua entitas.
		match field:
			"x":
				if "tile_pos" in e:
					var tp: Vector2 = (e as Object).get("tile_pos")
					return tp.x
			"y":
				if "tile_pos" in e:
					var tp: Vector2 = (e as Object).get("tile_pos")
					return tp.y
			"tx":
				if "target_pos" in e:
					var tp: Vector2 = (e as Object).get("target_pos")
					return tp.x
			"ty":
				if "target_pos" in e:
					var tp: Vector2 = (e as Object).get("target_pos")
					return tp.y
			"village":
				if "village_id" in e:
					return (e as Object).get("village_id")
			"name":
				if "entity_name" in e:
					return (e as Object).get("entity_name")
		var v: Variant = (e as Object).get(field)
		return fallback if v == null else v
	return fallback


func _set_entity_field(e: Variant, field: String, value: Variant) -> void:
	if e == null:
		return
	if e is Dictionary:
		(e as Dictionary)[field] = value
		return
	if e is Object:
		match field:
			"x":
				if "tile_pos" in e:
					var tp: Vector2 = (e as Object).get("tile_pos")
					tp.x = float(value)
					(e as Object).set("tile_pos", tp)
				return
			"y":
				if "tile_pos" in e:
					var tp: Vector2 = (e as Object).get("tile_pos")
					tp.y = float(value)
					(e as Object).set("tile_pos", tp)
				return
			"tx":
				if "target_pos" in e:
					var tp: Vector2 = (e as Object).get("target_pos")
					tp.x = float(value)
					(e as Object).set("target_pos", tp)
				return
			"ty":
				if "target_pos" in e:
					var tp: Vector2 = (e as Object).get("target_pos")
					tp.y = float(value)
					(e as Object).set("target_pos", tp)
				return
			"village":
				if "village_id" in e:
					(e as Object).set("village_id", int(value))
					return
			"name":
				if "entity_name" in e:
					(e as Object).set("entity_name", str(value))
					return
				if str(value) != "":
					(e as Object).set("name", str(value))
				return
		(e as Object).set(field, value)


func _year_float() -> float:
	var game: Node = _game()
	if game != null:
		var y: Variant = game.get("year_float")
		if y is float or y is int:
			return float(y)
	return 1.0


func _tile_to_world(tile: Vector2i) -> Vector2:
	var world: Node = _world()
	if world != null and world.has_method("tile_to_world"):
		return world.call("tile_to_world", tile)
	return Vector2(tile) * CELL + Vector2(4.0, 4.0)


func _world_to_tile(world_pos: Vector2) -> Vector2i:
	var world: Node = _world()
	if world != null and world.has_method("world_to_tile"):
		return world.call("world_to_tile", world_pos)
	return Vector2i(int(floor(world_pos.x / CELL)), int(floor(world_pos.y / CELL)))


func _effects_call(method: String, args: Array) -> void:
	var fx: Node = _find_script_node("tool_effects.gd")
	if fx != null and fx.has_method(method):
		fx.callv(method, args)


func _log(text: String, cat: String) -> void:
	var panels: Node = _find_script_node("panels.gd")
	if panels != null and panels.has_method("add_log"):
		panels.call("add_log", text, cat)


## --- RNG ber-seed (Game) dengan fallback randf lokal ---

func _rng_chance(p: float) -> bool:
	var game: Node = _game()
	if game != null and game.has_method("rng_chance"):
		return bool(game.call("rng_chance", p))
	return randf() < p


func _rng_range(a: float, b: float) -> float:
	var game: Node = _game()
	if game != null and game.has_method("rng_range"):
		return float(game.call("rng_range", a, b))
	return randf_range(a, b)


func _rng_int(a: int, b: int) -> int:
	var game: Node = _game()
	if game != null and game.has_method("rng_int"):
		return int(game.call("rng_int", a, b))
	return randi_range(a, b)
