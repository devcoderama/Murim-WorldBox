class_name MurimPanels
extends CanvasLayer

## Murim-WorldBox 2D — panel Info, Perguruan, Inspeksi, Kronik
## (PORT_SPEC §12.1–§12.2). Panel = Control di dalam CanvasLayer ini;
## buka/tutup via HUD atau tool Inspeksi. Isi Inspeksi mengikuti persis
## web ui.ts inspect(): koordinat, tanah (+terbakar/banjir), makhluk
## radius 2 tile + detail individu terdekat + blok Kultivasi
## (realm/stage, bakat bintang, Qi/ambang, status berkultivasi).
## Hewan (realm 0) TIDAK tampil blok kultivasi.
## Bahasa/agama desa + nama penyakit: Fase 1 belum ada datanya di
## modul Builder 3 — bila field-nya ada di save, ditampilkan; bila
## tidak, barisnya dilewati (bukan dikarang).

const RealmsData = preload("res://data/realms.gd")

const TW: int = 144
const TH: int = 96
const CELL: float = 8.0

const TILE_NAMES: Array = ["Laut Dalam", "Laut", "Pasir", "Rumput", "Hutan", "Gunung", "Salju"]
const TIER_NAMES: Array = ["Perkemahan", "Perguruan", "Kota Pasar", "Kota", "Markas Aliansi"]
const ERA_NAMES: Dictionary = {
	"harapan": "Harapan", "matahari": "Matahari", "gelap": "Gelap",
	"airmata": "Air Mata", "bulan": "Bulan", "kekacauan": "Kekacauan",
	"keajaiban": "Keajaiban", "es": "Es", "abu": "Abu",
	"keputusasaan": "Keputusasaan",
}
const SPECIES_INFO: Dictionary = {
	"manusia": {"nama": "Manusia", "ikon": "🧑", "dewasa": 14},
	"domba": {"nama": "Domba", "ikon": "🐑", "dewasa": 2},
	"serigala": {"nama": "Serigala", "ikon": "🐺", "dewasa": 2},
}
const TRAIT_NAMES: Dictionary = {
	"kuat": "Kuat", "lincah": "Lincah", "subur": "Subur", "rakus": "Rakus",
	"bijak": "Bijak", "pemberani": "Pemberani", "penakut": "Penakut",
	"tahanpenyakit": "Tahan Penyakit", "saleh": "Saleh",
}
const LOG_CATEGORIES: Array = ["semua", "umum", "desa", "penyakit", "bencana", "budaya", "agama", "perang", "era"]

var _info_panel: PanelContainer
var _village_panel: PanelContainer
var _inspect_panel: PanelContainer
var _log_panel: PanelContainer
var _inspect_body: Label
var _village_body: VBoxContainer
var _log_body: Label
var _log_filter: String = "semua"
var _log_entries: Array = [] # [{tahun:int, teks:String, kat:String}], terbaru dulu, maks 200
var _last_inspect_tile: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	layer = 10
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_info_panel = _build_panel(root, "Tentang Murim-WorldBox", 560.0)
	_village_panel = _build_panel(root, "Perguruan", 560.0)
	_inspect_panel = _build_panel(root, "Inspeksi", 560.0)
	_log_panel = _build_panel(root, "Kronik Dunia", 560.0)
	_build_info(_info_panel)
	_build_villages(_village_panel)
	_build_inspect(_inspect_panel)
	_build_log(_log_panel)
	hide_all()


## --- API publik (dipakai HUD + ToolManager) ---

func show_info() -> void:
	_refresh_info()
	_show_only(_info_panel)


func show_villages() -> void:
	_refresh_villages()
	_show_only(_village_panel)


func show_inspect(tile: Vector2i) -> void:
	_last_inspect_tile = tile
	_inspect_body.text = _inspect_text(tile)
	_show_only(_inspect_panel)


func refresh_inspect() -> void:
	if _last_inspect_tile.x >= 0 and _inspect_panel.visible:
		_inspect_body.text = _inspect_text(_last_inspect_tile)


func toggle_log() -> void:
	if _log_panel.visible:
		_log_panel.hide()
	else:
		_render_log()
		_show_only(_log_panel)


func show_log() -> void:
	_render_log()
	_show_only(_log_panel)


func hide_all() -> void:
	_info_panel.hide()
	_village_panel.hide()
	_inspect_panel.hide()
	_log_panel.hide()


func add_log(text: String, cat: String = "umum") -> void:
	var year: int = int(floor(_year_float()))
	_log_entries.push_front({"tahun": year, "teks": text, "kat": cat})
	while _log_entries.size() > 200:
		_log_entries.pop_back()
	if _log_panel.visible:
		_render_log()


## --- Bangun panel ---

func _build_panel(root: Control, title: String, width: float) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(width, 0.0)
	panel.size = Vector2(width, 0.0)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.08, 0.96)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14.0)
	sb.border_color = Color(0.85, 0.75, 0.45, 0.6)
	sb.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", sb)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head: HBoxContainer = HBoxContainer.new()
	var title_label: Label = Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(44.0, 44.0)
	close_btn.pressed.connect(panel.hide)
	head.add_child(close_btn)
	vb.add_child(head)
	root.add_child(panel)
	return panel


func _panel_body(panel: PanelContainer) -> VBoxContainer:
	return panel.get_child(0) as VBoxContainer


func _make_label(text: String, font_size: int = 15) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _make_button(text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 48.0)
	b.add_theme_font_size_override("font_size", 15)
	return b


func _build_info(panel: PanelContainer) -> void:
	var vb: VBoxContainer = _panel_body(panel)
	var body: Label = _make_label("")
	body.name = "Body"
	vb.add_child(body)
	var row: HBoxContainer = HBoxContainer.new()
	var btn_civ: Button = _make_button("🏛️ Lahirkan Peradaban")
	btn_civ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_civ.pressed.connect(_on_civ_pressed)
	row.add_child(btn_civ)
	var btn_wipe: Button = _make_button("🧹 Musnahkan Semua")
	btn_wipe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_wipe.pressed.connect(_on_wipe_pressed)
	row.add_child(btn_wipe)
	vb.add_child(row)


func _build_villages(panel: PanelContainer) -> void:
	var vb: VBoxContainer = _panel_body(panel)
	var civ_btn: Button = _make_button("🏛️ Lahirkan Peradaban")
	civ_btn.pressed.connect(_on_civ_pressed)
	vb.add_child(civ_btn)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 420.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var body: VBoxContainer = VBoxContainer.new()
	body.name = "Body"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	vb.add_child(scroll)
	_village_body = body


func _build_inspect(panel: PanelContainer) -> void:
	var vb: VBoxContainer = _panel_body(panel)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 480.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_body = _make_label("Klik peta dengan alat Inspeksi (🔍).")
	_inspect_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_inspect_body)
	vb.add_child(scroll)


func _build_log(panel: PanelContainer) -> void:
	var vb: VBoxContainer = _panel_body(panel)
	var filter_row: HBoxContainer = HBoxContainer.new()
	for cat in LOG_CATEGORIES:
		var b: Button = Button.new()
		b.text = cat.capitalize()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0.0, 40.0)
		b.toggle_mode = true
		b.button_pressed = cat == "semua"
		b.pressed.connect(_on_log_filter.bind(cat))
		filter_row.add_child(b)
	vb.add_child(filter_row)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 480.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_body = _make_label("Belum ada kronik.")
	_log_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_log_body)
	vb.add_child(scroll)


func _on_log_filter(cat: String) -> void:
	_log_filter = cat
	_render_log()


func _show_only(panel: PanelContainer) -> void:
	hide_all()
	panel.show()


## --- Isi panel ---

func _refresh_info() -> void:
	var game: Node = _game()
	var seed_text: String = "—"
	var year_text: String = "1"
	if game != null:
		var s: Variant = game.get("seed")
		if s is int:
			seed_text = str(s)
		year_text = str(int(floor(_year_float())))
	var body: Label = _info_panel.get_child(0).get_node("Body") as Label
	body.text = "Murim-WorldBox 2D — Fase 1 (v0.2.0-fase0)\n\n"
	body.text += "Dunia Jungwon 144×96 tile. Tahun game: " + year_text + " · Seed: " + seed_text + "\n\n"
	body.text += "Cara main:\n"
	body.text += "• Pilih alat dewa di dock bawah, lalu klik / seret di peta.\n"
	body.text += "• Cubit 2 jari (atau scroll) untuk zoom; geser 1 jari saat tombol Geser aktif.\n"
	body.text += "• Tekan 🏛️ Lahirkan Peradaban untuk menurunkan manusia ke kota-kota Jungwon.\n"
	body.text += "• Alat Inspeksi (🔍) menampilkan tanah, makhluk, dan perguruan di titik yang diklik.\n"
	body.text += "• Spasi = jeda / lanjut. Tombol 1×/2×/5× mengatur kecepatan waktu.\n\n"
	body.text += "Dunia mulai kosong dan dijeda — kehidupan hanya lahir dari tangan dewa."


func _refresh_villages() -> void:
	for child in _village_body.get_children():
		child.queue_free()
	var villages: Array = _villages()
	if villages.is_empty():
		var empty: Label = _make_label("Belum ada perguruan. Tekan 🏛️ Lahirkan Peradaban.")
		_village_body.add_child(empty)
		return
	for v in villages:
		var vid: int = int(_field(v, "village_id", _field(v, "id", -1)))
		var vname: String = str(_field(v, "name", "Tanpa Nama"))
		var tier: int = int(_field(v, "tier", 0))
		var tier_name: String = TIER_NAMES[tier] if tier >= 0 and tier < TIER_NAMES.size() else "?"
		var pop: int = _village_pop(v)
		var houses: int = 0
		var hs: Variant = _field(v, "houses", null)
		if hs is Array:
			houses = (hs as Array).size()
		var b: Button = _make_button("🏘️ " + vname + " · " + tier_name + " · 👥 " + str(pop) + " · 🏠 " + str(houses))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_village_pressed.bind(v))
		_village_body.add_child(b)


func _on_village_pressed(v: Variant) -> void:
	var cam: Node = _find_script_node("map_camera.gd")
	if cam != null and cam.has_method("screen_to_world"):
		var vx: float = float(_field(v, "x", 72.0))
		var vy: float = float(_field(v, "y", 48.0))
		cam.set("position", Vector2(vx * CELL + 4.0, vy * CELL + 4.0))
		if cam.has_method("clamp_cam"):
			cam.call("clamp_cam")
	hide_all()


func _render_log() -> void:
	var lines: Array = []
	var shown: int = 0
	for e in _log_entries:
		if shown >= 12:
			break
		if _log_filter != "semua" and str(e.get("kat", "umum")) != _log_filter:
			continue
		lines.append("Tahun " + str(e.get("tahun", 1)) + " — " + str(e.get("teks", "")))
		shown += 1
	_log_body.text = "\n\n".join(lines) if not lines.is_empty() else "Belum ada kronik."


## --- Inspeksi (isi persis web ui.ts inspect()) ---

func _inspect_text(tile: Vector2i) -> String:
	var t: int = _tile_at(tile.x, tile.y)
	var tile_name: String = TILE_NAMES[t] if t >= 0 and t < TILE_NAMES.size() else "?"
	var out: String = "📍 Koordinat " + str(tile.x) + ", " + str(tile.y) + "\n"
	out += "🌍 Tanah: " + tile_name
	if _is_burning(tile.x, tile.y):
		out += " — SEDANG TERBAKAR!"
	if _is_flooded(tile.x, tile.y):
		out += " — TERGENANG BANJIR"
	out += "\n"
	# Makhluk radius 2 tile.
	var near: Array = _entities_near_tile(tile, 2.0)
	var counts: Dictionary = {}
	for e in near:
		var sp: String = str(_field(e, "sp", "?"))
		counts[sp] = int(counts.get(sp, 0)) + 1
	if near.is_empty():
		out += "🐾 Makhluk di sekitar: kosong\n"
	else:
		var parts: Array = []
		for sp in counts:
			var info: Dictionary = SPECIES_INFO.get(sp, {"nama": sp, "ikon": "❓"})
			parts.append(str(info.get("ikon", "❓")) + " " + str(info.get("nama", sp)) + " × " + str(counts[sp]))
		out += "🐾 Makhluk di sekitar: " + str(near.size()) + " (" + ", ".join(parts) + ")\n"
	# Detail individu terdekat.
	var nearest: Variant = null
	var best_d2: float = 1e9
	for e in near:
		var dx: float = float(_field(e, "x", 0.0)) - float(tile.x)
		var dy: float = float(_field(e, "y", 0.0)) - float(tile.y)
		var d2: float = dx * dx + dy * dy
		if d2 < best_d2:
			best_d2 = d2
			nearest = e
	if nearest != null:
		out += _entity_detail_text(nearest)
	# Desa terdekat (jarak2 < 120).
	var nv: Variant = null
	for v in _villages():
		var dx: float = float(_field(v, "x", 0.0)) - float(tile.x)
		var dy: float = float(_field(v, "y", 0.0)) - float(tile.y)
		if dx * dx + dy * dy < 120.0:
			nv = v
			break
	if nv != null:
		out += _village_detail_text(nv)
	else:
		out += "🏳️ Bukan wilayah desa mana pun."
	return out


func _entity_detail_text(e: Variant) -> String:
	var sp: String = str(_field(e, "sp", "?"))
	var info: Dictionary = SPECIES_INFO.get(sp, {"nama": sp, "ikon": "❓", "dewasa": 14})
	var ename: String = str(_field(e, "name", ""))
	if ename.is_empty():
		ename = str(info.get("nama", sp))
	var sex: int = int(_field(e, "sex", 1))
	var age: float = float(_field(e, "age", 0.0))
	var max_age: float = float(_field(e, "max_age", 80.0))
	var stage: String = _age_stage(e, age, max_age, int(info.get("dewasa", 14)))
	var out: String = "👤 " + ename + " (" + str(info.get("ikon", "❓")) + " " + str(info.get("nama", sp)) + ", " + ("jantan" if sex == 1 else "betina") + ")\n"
	out += "   Usia " + str(int(age)) + " th (" + stage + ") · HP " + str(int(ceil(float(_field(e, "hp", 0.0))))) + "/" + str(int(_field(e, "max_hp", 0))) + " · lapar " + str(int(round(float(_field(e, "hunger", 0.0))))) + "\n"
	var traits: Variant = _field(e, "traits", null)
	if traits is Array and not (traits as Array).is_empty():
		var names: Array = []
		for tr in traits as Array:
			names.append(str(TRAIT_NAMES.get(str(tr), str(tr))))
		out += "   Sifat: " + ", ".join(names) + "\n"
	var job: String = str(_field(e, "job", "takada"))
	if job != "takada" and not job.is_empty():
		out += "   Pekerjaan: " + job + "\n"
	var role: String = str(_field(e, "role", ""))
	if not role.is_empty():
		out += "   Role: " + role + " (tingkat " + str(int(_field(e, "role_tier", 0))) + ")\n"
	var deeds: Variant = _field(e, "deeds", null)
	if deeds is Array and not (deeds as Array).is_empty():
		out += "   Perbuatan: " + str((deeds as Array)[0]) + "\n"
	# Bahasa + iman dari desa si individu (bila modul Builder 3 menyediakannya).
	var village: Variant = _village_of(e)
	if village != null:
		var lang: String = _language_name(village)
		if not lang.is_empty():
			out += "   Bahasa: " + lang + "\n"
		var rel: String = _religion_name(village)
		if not rel.is_empty():
			out += "   Iman: " + rel + "\n"
	var sick_id: int = int(_field(e, "sick_id", 0))
	if sick_id > 0:
		out += "   🦠 Sakit (penyakit #" + str(sick_id) + ")\n"
	var preg: float = float(_field(e, "preg", 0.0))
	if preg > 0.0:
		out += "   🤰 Sedang hamil\n"
	var realm: int = int(_field(e, "realm", 0))
	if realm >= 1:
		out += _cultivation_text(e, realm)
	return out


func _cultivation_text(e: Variant, realm: int) -> String:
	var realm_name: String = str(RealmsData.REALM_NAMES[realm - 1]) if realm >= 1 and realm <= RealmsData.REALM_NAMES.size() else "?"
	var stage_idx: int = int(_field(e, "realm_stage", 0))
	var stage_name: String = str(RealmsData.REALM_STAGE_NAMES[stage_idx]) if stage_idx >= 0 and stage_idx < RealmsData.REALM_STAGE_NAMES.size() else "Awal"
	var talent: int = int(_field(e, "talent", 1))
	var qi: float = float(_field(e, "qi", 0.0))
	var out: String = "   ⚡ Kultivasi: " + realm_name + " " + stage_name + " · Bakat " + _talent_stars(talent) + "\n"
	if realm < 8:
		var needed: float = float(RealmsData.QI_NEEDED[realm - 1])
		var next_name: String = str(RealmsData.REALM_NAMES[realm])
		out += "   🔹 Qi: " + str(int(floor(qi))) + " / " + str(int(needed)) + " (menuju " + next_name + ")\n"
	else:
		out += "   🔹 Qi: " + str(int(floor(qi))) + " — Dewa Bela Diri\n"
	var cult_until: float = float(_field(e, "cultivate_until", 0.0))
	if cult_until > 0.0 and cult_until > _year_float():
		out += "   🧘 Berkultivasi (sisa " + str(snappedf(cult_until - _year_float(), 0.1)) + " thn)\n"
	return out


func _talent_stars(talent: int) -> String:
	var t: int = clampi(talent, 0, 5)
	return "★".repeat(t) + "☆".repeat(5 - t)


func _age_stage(e: Variant, age: float, max_age: float, adult_age: int) -> String:
	if age < 2.0:
		return "bayi"
	if age < float(adult_age):
		return "anak"
	if max_age > 0.0 and age > max_age * 0.75:
		return "tua"
	return "dewasa"


func _village_detail_text(v: Variant) -> String:
	var vname: String = str(_field(v, "name", "Tanpa Nama"))
	var tier: int = int(_field(v, "tier", 0))
	var tier_name: String = TIER_NAMES[tier] if tier >= 0 and tier < TIER_NAMES.size() else "?"
	var sp: String = str(_field(v, "sp", "manusia"))
	var sp_name: String = str(SPECIES_INFO.get(sp, {"nama": sp}).get("nama", sp))
	var out: String = "🏘️ Wilayah " + vname + " (" + tier_name + " " + sp_name + ", populasi " + str(_village_pop(v)) + ", berdiri tahun " + str(int(_field(v, "founded_year", 1))) + ")\n"
	var stock: Variant = _field(v, "stock", null)
	if stock is Dictionary:
		var sd: Dictionary = stock as Dictionary
		out += "   Stok: 🍞 " + str(int(sd.get("food", 0))) + " · 🪵 " + str(int(sd.get("wood", 0))) + " · 🪨 " + str(int(sd.get("stone", 0))) + " · ⛏️ besi " + str(int(sd.get("iron", 0))) + " · emas " + str(int(sd.get("gold", 0))) + "\n"
	var kid: int = int(_field(v, "kingdom_id", -1))
	if kid >= 0:
		out += "   Kerajaan: " + _kingdom_name(kid) + " · loyalitas " + str(int(round(float(_field(v, "loyalty", 0.0))))) + "\n"
	return out


## --- Aksi panel ---

func _on_civ_pressed() -> void:
	var game: Node = _game()
	if game != null and game.has_method("seed_civilization"):
		game.call("seed_civilization", true)
		_set_paused(true)
		add_log("🏛️ Dewa menurunkan <b>peradaban awal</b>: manusia lahir di kota-kota Jungwon — Luoyang, Chang'an, Chengdu, Wuhan, dan kawan-kawan — ditemani domba dan serigala liar!", "desa")
		return
	var sim: Node = _find_script_node("simulation.gd")
	if sim != null and sim.has_method("seed_civilization"):
		sim.call("seed_civilization", true)
		_set_paused(true)
		return
	add_log("⚠️ Lahirkan Peradaban belum tersedia — modul simulasi (Builder 3) belum terpasang.", "umum")


func _on_wipe_pressed() -> void:
	var game: Node = _game()
	if game != null and game.has_method("wipe_world"):
		game.call("wipe_world")
	else:
		var sim: Node = _simulation()
		if sim != null:
			var entities: Variant = sim.get("entities")
			if entities is Array:
				for e in (entities as Array):
					if e is Node:
						(e as Node).queue_free()
				(entities as Array).clear()
			var villages: Variant = sim.get("villages")
			if villages is Array:
				(villages as Array).clear()
	add_log("☠️ Semua makhluk <b>dimusnahkan</b> oleh tangan dewa. Dunia kembali sunyi.", "umum")
	hide_all()


## --- Akses modul lain (duck-typed) ---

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


func _field(v: Variant, field: String, fallback: Variant) -> Variant:
	if v == null:
		return fallback
	if v is Dictionary:
		return (v as Dictionary).get(field, fallback)
	if v is Object:
		# Terjemahan field gaya-web -> Entity (sama seperti Simulation._ef).
		match field:
			"x":
				if "tile_pos" in v:
					var tp: Vector2 = (v as Object).get("tile_pos")
					return tp.x
			"y":
				if "tile_pos" in v:
					var tp: Vector2 = (v as Object).get("tile_pos")
					return tp.y
			"tx":
				if "target_pos" in v:
					var tp: Vector2 = (v as Object).get("target_pos")
					return tp.x
			"ty":
				if "target_pos" in v:
					var tp: Vector2 = (v as Object).get("target_pos")
					return tp.y
			"village":
				if "village_id" in v:
					return (v as Object).get("village_id")
			"name":
				if "entity_name" in v:
					return (v as Object).get("entity_name")
		var val: Variant = (v as Object).get(field)
		return fallback if val == null else val
	return fallback


func _tile_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= TW or y >= TH:
		return 1
	var world: Node = _world()
	if world != null and world.has_method("tile_at"):
		return int(world.call("tile_at", x, y))
	if world != null:
		var tiles: Variant = world.get("tiles")
		if tiles is PackedByteArray and (tiles as PackedByteArray).size() == TW * TH:
			return (tiles as PackedByteArray)[y * TW + x]
	return 1


func _is_burning(x: int, y: int) -> bool:
	var world: Node = _world()
	if world == null:
		return false
	if world.has_method("is_burning"):
		return bool(world.call("is_burning", x, y))
	var fire: Variant = world.get("fire_t")
	if fire is PackedFloat32Array and (fire as PackedFloat32Array).size() == TW * TH:
		return (fire as PackedFloat32Array)[y * TW + x] > 0.0
	if fire is Array and (fire as Array).size() == TW * TH:
		return float((fire as Array)[y * TW + x]) > 0.0
	return false


func _is_flooded(x: int, y: int) -> bool:
	var world: Node = _world()
	if world == null:
		return false
	for key in ["flood_layer", "flood"]:
		var f: Variant = world.get(key)
		if f is PackedFloat32Array and (f as PackedFloat32Array).size() == TW * TH:
			return (f as PackedFloat32Array)[y * TW + x] > 0.0
		if f is Array and (f as Array).size() == TW * TH:
			return float((f as Array)[y * TW + x]) > 0.0
	return false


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


func _entities_near_tile(tile: Vector2i, radius: float) -> Array:
	var out: Array = []
	for e in _entities():
		var dx: float = absf(float(_field(e, "x", 0.0)) - float(tile.x))
		var dy: float = absf(float(_field(e, "y", 0.0)) - float(tile.y))
		if dx <= radius and dy <= radius:
			out.append(e)
	return out


func _villages() -> Array:
	var sim: Node = _simulation()
	if sim != null:
		var list: Variant = sim.get("villages")
		if list is Array:
			return list
	var scene: Node = get_tree().current_scene
	if scene != null:
		var layer: Node = scene.get_node_or_null("Entities/VillageLayer")
		if layer != null:
			return layer.get_children()
	return []


func _village_of(e: Variant) -> Variant:
	var vid: int = int(_field(e, "village", -1))
	if vid < 0:
		return null
	var game: Node = _game()
	if game != null and game.has_method("village_by_id"):
		return game.call("village_by_id", vid)
	for v in _villages():
		if int(_field(v, "id", -1)) == vid:
			return v
	return null


func _village_pop(v: Variant) -> int:
	var game: Node = _game()
	if game != null and game.has_method("village_pop"):
		return int(game.call("village_pop", v))
	var vid: int = int(_field(v, "id", -1))
	var n: int = 0
	for e in _entities():
		if int(_field(e, "village", -1)) == vid:
			n += 1
	return n


func _kingdom_name(kid: int) -> String:
	var game: Node = _game()
	if game != null and game.has_method("kingdom_by_id"):
		var k: Variant = game.call("kingdom_by_id", kid)
		if k != null:
			return str(_field(k, "name", "Kerajaan #" + str(kid)))
	if game != null:
		var list: Variant = game.get("kingdoms")
		if list is Array:
			for k2 in list as Array:
				if int(_field(k2, "id", -1)) == kid:
					return str(_field(k2, "name", "Kerajaan #" + str(kid)))
	return "Kerajaan #" + str(kid)


func _language_name(village: Variant) -> String:
	var lid: int = int(_field(village, "language_id", -1))
	if lid < 0:
		return ""
	var game: Node = _game()
	if game != null and game.has_method("language_by_id"):
		var l: Variant = game.call("language_by_id", lid)
		if l != null:
			return str(_field(l, "name", ""))
	return ""


func _religion_name(village: Variant) -> String:
	var rid: int = int(_field(village, "religion_id", -1))
	if rid < 0:
		return ""
	var game: Node = _game()
	if game != null and game.has_method("religion_by_id"):
		var r: Variant = game.call("religion_by_id", rid)
		if r != null:
			return str(_field(r, "name", ""))
	return ""


func _year_float() -> float:
	var game: Node = _game()
	if game != null:
		var y: Variant = game.get("year_float")
		if y is float or y is int:
			return float(y)
	return 1.0


func _set_paused(p: bool) -> void:
	var game: Node = _game()
	if game != null:
		game.set("paused", p)
		if game.has_signal("game_paused"):
			game.emit_signal("game_paused", p)
