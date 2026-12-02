class_name MurimHUD
extends CanvasLayer

## Murim-WorldBox 2D — HUD (PORT_SPEC §12.1).
## Pills atas (tahun/bulan/musim/era, populasi, desa, kecepatan, zoom,
## seed), tombol kecepatan Jeda/1x/2x/5x (spec §0.2 — GDD menang atas
## web 1/2/4/8/16), tombol zoom -/+/Penuh, dock alat bawah (kategori
## Semua/Alam/Kehidupan/Kekuatan Dewa + tombol dari data/tools.gd),
## ukuran kuas Kecil/Sedang/Besar/Raksasa, tombol Lahirkan Peradaban
## + Simpan/Muat (+ Simpan Cepat / Muat Cepat).
## Bahasa Indonesia semua. Layout portrait 720x1280, tombol >= 48 px
## agar nyaman disentuh. UI dibangun via kode (tanpa .tscn) supaya
## node HUD langsung jalan begitu dipasang di Main.
## Spasi = jeda/lanjut (di sini, bukan di kamera — tombol terfokus
## dimatikan supaya Spasi tidak ikut menekan tombol).

const ToolsData = preload("res://data/tools.gd")

const SPEED_OPTIONS: Array = [1, 2, 5]
const BRUSH_SIZES: Array = [
	{"r": 1, "nama": "Kecil"},
	{"r": 2, "nama": "Sedang"},
	{"r": 3, "nama": "Besar"},
	{"r": 4, "nama": "Raksasa"},
]
const CATEGORIES: Array = [
	{"id": "all", "nama": "Semua"},
	{"id": "terrain", "nama": "Alam"},
	{"id": "life", "nama": "Kehidupan"},
	{"id": "power", "nama": "Kekuatan Dewa"},
]
const ERA_NAMES: Dictionary = {
	"harapan": "Harapan", "matahari": "Matahari", "gelap": "Gelap",
	"airmata": "Air Mata", "bulan": "Bulan", "kekacauan": "Kekacauan",
	"keajaiban": "Keajaiban", "es": "Es", "abu": "Abu",
	"keputusasaan": "Keputusasaan",
}
const SEASON_NAMES: Array = ["Semi", "Semi", "Semi", "Panas", "Panas", "Panas", "Gugur", "Gugur", "Gugur", "Dingin", "Dingin", "Dingin"]

var _pill_year: Label
var _pill_pop: Label
var _pill_village: Label
var _pill_speed: Label
var _pill_zoom: Label
var _pill_seed: Label
var _tool_desc: Label
var _tool_buttons: Dictionary = {}
var _brush_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _pause_btn: Button
var _pan_btn: Button
var _category: String = "all"
var _refresh_timer: float = 0.0
var _quick_save: String = ""


func _ready() -> void:
	layer = 5
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top(root)
	_build_zoom_dock(root)
	_build_bottom(root)
	_refresh_all()


func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= 0.25:
		_refresh_timer = 0.0
		_refresh_pills()


## --- Bangun UI ---

func _panel_style(alpha: float = 0.82) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.06, alpha)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8.0)
	return sb


func _pill(text: String) -> Label:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_style())
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	p.add_child(l)
	return l


func _wrap_pill(l: Label) -> PanelContainer:
	# _pill di atas mengembalikan Label yang sudah dibungkus PanelContainer
	# lewat parent — dipakai ulang di _build_top dengan cara berbeda.
	return l.get_parent() as PanelContainer


func _make_button(text: String, min_size: Vector2 = Vector2(56.0, 48.0), font_size: int = 15) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	return b


func _build_top(root: Control) -> void:
	var top: VBoxContainer = VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 8.0
	top.offset_right = -8.0
	top.offset_top = 8.0
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	# Baris pill.
	var pills: HBoxContainer = HBoxContainer.new()
	pills.add_theme_constant_override("separation", 6)
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(pills)
	_pill_year = _pill("Tahun 1 · Bln 1 · Semi · Era Harapan")
	_pill_pop = _pill("👥 0")
	_pill_village = _pill("🏘️ 0")
	_pill_speed = _pill("⏸️ Jeda")
	_pill_zoom = _pill("100% · Peta")
	_pill_seed = _pill("Seed —")
	for l in [_pill_year, _pill_pop, _pill_village, _pill_speed, _pill_zoom, _pill_seed]:
		pills.add_child(_wrap_pill(l))
	# Baris kecepatan.
	var speeds: HBoxContainer = HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 6)
	top.add_child(speeds)
	_pause_btn = _make_button("▶️ Lanjut", Vector2(120.0, 48.0))
	_pause_btn.pressed.connect(_on_pause_pressed)
	speeds.add_child(_pause_btn)
	for s in SPEED_OPTIONS:
		var b: Button = _make_button(str(s) + "×", Vector2(64.0, 48.0))
		b.pressed.connect(_on_speed_pressed.bind(s))
		speeds.add_child(b)
		_speed_buttons[s] = b
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speeds.add_child(spacer)
	var info_btn: Button = _make_button("ℹ️ Info", Vector2(88.0, 48.0))
	info_btn.pressed.connect(_on_info_pressed)
	speeds.add_child(info_btn)


func _build_zoom_dock(root: Control) -> void:
	var dock: VBoxContainer = VBoxContainer.new()
	dock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	dock.offset_left = -72.0
	dock.offset_right = -8.0
	dock.offset_top = -140.0
	dock.offset_bottom = 140.0
	dock.add_theme_constant_override("separation", 6)
	root.add_child(dock)
	var zin: Button = _make_button("＋", Vector2(64.0, 56.0), 20)
	zin.pressed.connect(_on_zoom_in)
	dock.add_child(zin)
	var zout: Button = _make_button("－", Vector2(64.0, 56.0), 20)
	zout.pressed.connect(_on_zoom_out)
	dock.add_child(zout)
	var zfit: Button = _make_button("Penuh", Vector2(64.0, 48.0), 13)
	zfit.pressed.connect(_on_zoom_fit)
	dock.add_child(zfit)
	var fs: Button = _make_button("⛶", Vector2(64.0, 48.0), 18)
	fs.pressed.connect(_on_fullscreen)
	dock.add_child(fs)
	_pan_btn = _make_button("✋ Geser", Vector2(64.0, 48.0), 12)
	_pan_btn.toggle_mode = true
	_pan_btn.pressed.connect(_on_pan_toggle)
	dock.add_child(_pan_btn)


func _build_bottom(root: Control) -> void:
	var dock: PanelContainer = PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 6.0
	dock.offset_right = -6.0
	dock.offset_top = -308.0
	dock.offset_bottom = -6.0
	dock.add_theme_stylebox_override("panel", _panel_style(0.9))
	root.add_child(dock)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	dock.add_child(vb)
	# Deskripsi alat aktif.
	_tool_desc = Label.new()
	_tool_desc.text = "Pilih alat dewa, lalu klik / seret di peta."
	_tool_desc.add_theme_font_size_override("font_size", 14)
	_tool_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_tool_desc)
	# Tab kategori.
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	vb.add_child(tabs)
	for c in CATEGORIES:
		var b: Button = _make_button(str(c["nama"]), Vector2(0.0, 44.0), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = str(c["id"]) == "all"
		b.pressed.connect(_on_category.bind(str(c["id"])))
		tabs.add_child(b)
	# Grid alat (5 kolom, tombol 64x56 — cukup besar untuk jari).
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)
	for d in ToolsData.TOOLS:
		var id: String = str(d.get("id", ""))
		var fase1: bool = bool(d.get("fase1", false))
		var label: String = str(d.get("ikon", "?")) + "\n" + str(d.get("nama", id))
		var b: Button = _make_button(label, Vector2(64.0, 56.0), 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = str(d.get("deskripsi", ""))
		if id == "inspect" or fase1:
			b.pressed.connect(_on_tool_pressed.bind(id))
		else:
			# Alat Fase 2: tampil tapi nonaktif (abu-abu + tooltip).
			b.disabled = true
			b.tooltip_text = str(d.get("deskripsi", "")) + " (Fase 2)"
			b.modulate = Color(0.55, 0.55, 0.55)
		grid.add_child(b)
		_tool_buttons[id] = b
	# Baris kuas.
	var brush_row: HBoxContainer = HBoxContainer.new()
	brush_row.add_theme_constant_override("separation", 6)
	vb.add_child(brush_row)
	var brush_label: Label = Label.new()
	brush_label.text = "Kuas:"
	brush_label.add_theme_font_size_override("font_size", 14)
	brush_row.add_child(brush_label)
	for bs in BRUSH_SIZES:
		var r: int = int(bs["r"])
		var b2: Button = _make_button(str(bs["nama"]), Vector2(0.0, 44.0), 14)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.toggle_mode = true
		b2.button_pressed = r == 1
		b2.pressed.connect(_on_brush_pressed.bind(r))
		brush_row.add_child(b2)
		_brush_buttons[r] = b2
	# Baris aksi.
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	vb.add_child(actions)
	var civ: Button = _make_button("🏛️ Lahirkan Peradaban", Vector2(0.0, 52.0), 14)
	civ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	civ.pressed.connect(_on_civ_pressed)
	actions.add_child(civ)
	var save_btn: Button = _make_button("💾 Simpan", Vector2(0.0, 52.0), 14)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.pressed.connect(_on_save_pressed)
	actions.add_child(save_btn)
	var load_btn: Button = _make_button("📂 Muat", Vector2(0.0, 52.0), 14)
	load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_btn.pressed.connect(_on_load_pressed)
	actions.add_child(load_btn)
	# Baris aksi 2: panel + simpan cepat.
	var actions2: HBoxContainer = HBoxContainer.new()
	actions2.add_theme_constant_override("separation", 6)
	vb.add_child(actions2)
	var qsave: Button = _make_button("💾 Simpan Cepat", Vector2(0.0, 44.0), 13)
	qsave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qsave.pressed.connect(_on_quick_save)
	actions2.add_child(qsave)
	var qload: Button = _make_button("📂 Muat Cepat", Vector2(0.0, 44.0), 13)
	qload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qload.pressed.connect(_on_quick_load)
	actions2.add_child(qload)
	var vill_btn: Button = _make_button("🏘️ Perguruan", Vector2(0.0, 44.0), 13)
	vill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vill_btn.pressed.connect(_on_villages_pressed)
	actions2.add_child(vill_btn)
	var log_btn: Button = _make_button("📜 Kronik", Vector2(0.0, 44.0), 13)
	log_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_btn.pressed.connect(_on_log_pressed)
	actions2.add_child(log_btn)
	var insp_btn: Button = _make_button("🔍 Inspeksi", Vector2(0.0, 44.0), 13)
	insp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_btn.pressed.connect(_on_inspect_tool)
	actions2.add_child(insp_btn)


## --- Handler ---

func _on_pause_pressed() -> void:
	_set_paused(not _is_paused())


func _on_speed_pressed(s: int) -> void:
	_set_paused(false)
	_set_speed(s)


func _on_zoom_in() -> void:
	_camera_call("zoom_step", [1.45])


func _on_zoom_out() -> void:
	_camera_call("zoom_step", [1.0 / 1.45])


func _on_zoom_fit() -> void:
	_camera_call("reset_zoom", [])


func _on_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_pan_toggle() -> void:
	var cam: Node = _camera()
	if cam == null:
		return
	var on: bool = not bool(cam.get("pan_mode"))
	cam.set("pan_mode", on)
	_pan_btn.button_pressed = on


func _on_category(cat: String) -> void:
	_category = cat
	for id in _tool_buttons:
		var b: Button = _tool_buttons[id] as Button
		var def: Dictionary = _tool_def(id)
		var tool_cat: String = str(def.get("kategori", ""))
		b.visible = cat == "all" or tool_cat == cat


func _on_tool_pressed(id: String) -> void:
	_select_tool(id)


func _on_inspect_tool() -> void:
	_select_tool("inspect")


func _select_tool(id: String) -> void:
	var tm: Node = _tool_manager()
	if tm != null and tm.has_method("select_tool"):
		tm.call("select_tool", id)
	var def: Dictionary = _tool_def(id)
	_tool_desc.text = str(def.get("ikon", "")) + " " + str(def.get("nama", id)) + " — " + str(def.get("deskripsi", ""))
	for tid in _tool_buttons:
		var b: Button = _tool_buttons[tid] as Button
		if b.disabled:
			continue
		b.modulate = Color(1.0, 0.85, 0.4) if tid == id else Color.WHITE


func _on_brush_pressed(r: int) -> void:
	var tm: Node = _tool_manager()
	if tm != null and tm.has_method("set_brush"):
		tm.call("set_brush", r)
	for k in _brush_buttons:
		(_brush_buttons[k] as Button).button_pressed = int(k) == r


func _on_civ_pressed() -> void:
	var panels: Node = _panels()
	if panels != null and panels.has_method("_on_civ_pressed"):
		panels.call("_on_civ_pressed")
	else:
		var game: Node = _game()
		if game != null and game.has_method("seed_civilization"):
			game.call("seed_civilization", true)
			_set_paused(true)


func _on_info_pressed() -> void:
	_panels_call("show_info", [])


func _on_villages_pressed() -> void:
	_panels_call("show_villages", [])


func _on_log_pressed() -> void:
	_panels_call("toggle_log", [])


func _on_save_pressed() -> void:
	if _try_game_methods(["save_game", "save_to_file", "save_world"], ["user://murim-save.json"]):
		_log("💾 Dunia disimpan ke murim-save.json.", "umum")
		return
	# Fallback: dialog file bila Game tidak menyediakan simpan berkas.
	var dlg: FileDialog = FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dlg.current_path = "user://murim-save.json"
	dlg.file_selected.connect(_on_save_file_chosen)
	add_child(dlg)
	dlg.popup_centered(Vector2(560.0, 420.0))


func _on_save_file_chosen(path: String) -> void:
	if _try_game_methods(["save_game", "save_to_file", "save_world"], [path]):
		_log("💾 Dunia disimpan ke " + path + ".", "umum")
	else:
		_log("⚠️ Simpan berkas belum tersedia — modul Game (Builder 1) belum menyediakan save.", "umum")


func _on_load_pressed() -> void:
	var dlg: FileDialog = FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dlg.current_path = "user://murim-save.json"
	dlg.file_selected.connect(_on_load_file_chosen)
	add_child(dlg)
	dlg.popup_centered(Vector2(560.0, 420.0))


func _on_load_file_chosen(path: String) -> void:
	if _try_game_methods(["load_game", "load_from_file", "load_world"], [path]):
		_set_paused(true)
		_camera_call("reset_zoom", [])
		_log("📂 Dunia dimuat dari " + path + ".", "umum")
	else:
		_log("⚠️ Muat berkas belum tersedia — modul Game (Builder 1) belum menyediakan load.", "umum")


func _on_quick_save() -> void:
	var game: Node = _game()
	if game != null and game.has_method("serialize_world"):
		_quick_save = str(game.call("serialize_world"))
		_log("💾 <b>Simpan cepat</b> tersimpan di sesi ini (tahun " + str(int(floor(_year_float()))) + ").", "umum")
	elif _try_game_methods(["quick_save"], []):
		_log("💾 Simpan cepat tersimpan.", "umum")
	else:
		_log("⚠️ Simpan cepat belum tersedia — modul Game (Builder 1) belum menyediakan serialize.", "umum")


func _on_quick_load() -> void:
	if _quick_save.is_empty():
		_log("⚠️ Belum ada simpan cepat di sesi ini.", "umum")
		return
	var game: Node = _game()
	if game != null and game.has_method("apply_save"):
		if bool(game.call("apply_save", _quick_save)):
			_set_paused(true)
			_camera_call("reset_zoom", [])
			_log("📂 Simpan cepat dimuat.", "umum")
		return
	_log("⚠️ Muat cepat belum tersedia — modul Game (Builder 1) belum menyediakan apply_save.", "umum")


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_SPACE:
			_set_paused(not _is_paused())
			get_viewport().set_input_as_handled()


## --- Refresh pills ---

func _refresh_all() -> void:
	_refresh_pills()
	_select_tool("manusia")


func _refresh_pills() -> void:
	var game: Node = _game()
	var year_f: float = _year_float()
	var year: int = int(floor(year_f))
	var month: int = int(floor((year_f - 1.0) * 12.0)) % 12 + 1
	var season: String = SEASON_NAMES[month - 1]
	var era: String = _era_display_name()
	_pill_year.text = "Tahun " + str(year) + " · Bln " + str(month) + " · " + season + " · Era " + era
	var pop: int = 0
	var counts: Dictionary = {}
	if game != null and game.has_method("entity_count"):
		pop = int(game.call("entity_count"))
	else:
		var entities: Array = _entities()
		pop = entities.size()
		for e in entities:
			var sp: String = str(_entity_field(e, "sp", "?"))
			counts[sp] = int(counts.get(sp, 0)) + 1
	var pop_text: String = "👥 " + str(pop)
	if not counts.is_empty():
		var parts: Array = []
		for sp in counts:
			parts.append(sp + " " + str(counts[sp]))
		pop_text += " (" + ", ".join(parts) + ")"
	_pill_pop.text = pop_text
	_pill_village.text = "🏘️ " + str(_villages().size())
	_pill_speed.text = "⏸️ Jeda" if _is_paused() else "Jalan " + str(_speed()) + "×"
	var cam: Node = _camera()
	if cam != null and cam.has_method("web_zoom"):
		var wz: float = float(cam.call("web_zoom"))
		var pct: int = int(round(wz * 100.0))
		var label: String = "Peta" if wz < 1.6 else ("Dekat" if wz < 2.0 else "Blok ⛏️")
		_pill_zoom.text = str(pct) + "% · " + label
	if game != null:
		var s: Variant = game.get("seed")
		if s is int:
			_pill_seed.text = "Seed " + str(s)
	_pause_btn.text = "▶️ Lanjut" if _is_paused() else "⏸️ Jeda"
	for k in _speed_buttons:
		(_speed_buttons[k] as Button).button_pressed = not _is_paused() and int(k) == _speed()


func _era_display_name() -> String:
	var game: Node = _game()
	if game == null:
		return "Harapan"
	var era: Variant = game.get("era")
	if era is Dictionary:
		return str(ERA_NAMES.get(str((era as Dictionary).get("now", "harapan")), "Harapan"))
	if era is String:
		return str(ERA_NAMES.get(str(era), "Harapan"))
	return "Harapan"


## --- Akses modul lain (duck-typed) ---

func _game() -> Node:
	return get_node_or_null("/root/Game")


func _camera() -> Node:
	return _find_script_node("map_camera.gd")


func _tool_manager() -> Node:
	return _find_script_node("tool_manager.gd")


func _panels() -> Node:
	return _find_script_node("panels.gd")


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


func _camera_call(method: String, args: Array) -> void:
	var cam: Node = _camera()
	if cam != null and cam.has_method(method):
		cam.callv(method, args)


func _panels_call(method: String, args: Array) -> void:
	var p: Node = _panels()
	if p != null and p.has_method(method):
		p.callv(method, args)


func _tool_def(id: String) -> Dictionary:
	for d in ToolsData.TOOLS:
		if str(d.get("id", "")) == id:
			return d
	return {}


func _is_paused() -> bool:
	var game: Node = _game()
	if game != null:
		return bool(game.get("paused"))
	return true


func _speed() -> int:
	var game: Node = _game()
	if game != null:
		return int(game.get("speed"))
	return 1


func _set_paused(p: bool) -> void:
	var game: Node = _game()
	if game == null:
		return
	game.set("paused", p)
	if game.has_signal("game_paused"):
		game.emit_signal("game_paused", p)
	_refresh_pills()


func _set_speed(s: int) -> void:
	var game: Node = _game()
	if game == null:
		return
	game.set("speed", s)
	if game.has_signal("speed_changed"):
		game.emit_signal("speed_changed", s)
	_refresh_pills()


func _year_float() -> float:
	var game: Node = _game()
	if game != null:
		var y: Variant = game.get("year_float")
		if y is float or y is int:
			return float(y)
	return 1.0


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
	return []


func _villages() -> Array:
	var sim: Node = _simulation()
	if sim != null:
		var list: Variant = sim.get("villages")
		if list is Array:
			return list
	return []


func _entity_field(e: Variant, field: String, fallback: Variant) -> Variant:
	if e == null:
		return fallback
	if e is Dictionary:
		return (e as Dictionary).get(field, fallback)
	if e is Object:
		var v: Variant = (e as Object).get(field)
		return fallback if v == null else v
	return fallback


func _try_game_methods(names: Array, args: Array) -> bool:
	var game: Node = _game()
	if game == null:
		return false
	for m in names:
		if game.has_method(str(m)):
			game.callv(str(m), args)
			return true
	return false


func _log(text: String, cat: String) -> void:
	var p: Node = _panels()
	if p != null and p.has_method("add_log"):
		p.call("add_log", text, cat)
