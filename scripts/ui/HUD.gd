extends CanvasLayer
class_name HUD
## Fase 0 — HUD sederhana: info dunia, tombol Spawn Manusia, kontrol waktu.
## Desain lengkap di docs/11-ui-ux-audio.md — Fase 4 baru dirapikan.

var game_manager: GameManager
var info_label: Label
var pixel_map: PixelMap
var fps_label: Label
var spawn_button: Button
var pause_button: Button
var speed1_button: Button
var speed2_button: Button
var speed5_button: Button
var _fps_timer: float = 0.0

func _ready() -> void:
	# Dibangun via kode supaya scene HUD tetap kecil di Fase 0.
	# Peta Jauh dibuat PALING DULU supaya tombol & label tampil di atasnya.
	pixel_map = PixelMap.new()
	pixel_map.name = "PixelMap"
	add_child(pixel_map)
	var top := Label.new()
	top.name = "InfoLabel"
	# Hormati safe area / notch: label tidak ketutup poni kamera HP.
	var safe: Rect2 = DisplayServer.get_display_safe_area()
	top.position = Vector2(maxf(16.0, safe.position.x + 8.0), maxf(16.0, safe.position.y + 8.0))
	top.add_theme_font_size_override("font_size", 22)
	add_child(top)
	info_label = top
	# FPS kecil di kanan atas — alat ukur performa (Tugas A7), dibaca di HP.
	fps_label = Label.new()
	fps_label.name = "FpsLabel"
	fps_label.anchor_left = 1.0
	fps_label.anchor_right = 1.0
	fps_label.offset_left = -160
	fps_label.offset_right = -16
	fps_label.offset_top = 16
	fps_label.offset_bottom = 48
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 20)
	add_child(fps_label)
	# Tombol ditempel ke bawah layar (anchor bottom) supaya tidak melayang
	# di tengah layar HP yang tinggi.
	spawn_button = Button.new()
	spawn_button.name = "SpawnButton"
	spawn_button.text = "Spawn Manusia (5 Energi)"
	spawn_button.anchor_top = 1.0
	spawn_button.anchor_bottom = 1.0
	spawn_button.offset_left = 16
	spawn_button.offset_top = -148
	spawn_button.offset_right = 316
	spawn_button.offset_bottom = -96
	spawn_button.add_theme_font_size_override("font_size", 22)
	spawn_button.pressed.connect(_on_spawn_pressed)
	add_child(spawn_button)
	pause_button = Button.new()
	pause_button.text = "Pause"
	pause_button.anchor_top = 1.0
	pause_button.anchor_bottom = 1.0
	pause_button.offset_left = 16
	pause_button.offset_top = -80
	pause_button.offset_right = 104
	pause_button.offset_bottom = -24
	pause_button.add_theme_font_size_override("font_size", 22)
	pause_button.pressed.connect(func() -> void: _set_speed(0.0))
	add_child(pause_button)
	speed1_button = Button.new()
	speed1_button.text = "1x"
	speed1_button.anchor_top = 1.0
	speed1_button.anchor_bottom = 1.0
	speed1_button.offset_left = 112
	speed1_button.offset_top = -80
	speed1_button.offset_right = 200
	speed1_button.offset_bottom = -24
	speed1_button.add_theme_font_size_override("font_size", 22)
	speed1_button.pressed.connect(func() -> void: _set_speed(1.0))
	add_child(speed1_button)
	speed2_button = Button.new()
	speed2_button.text = "2x"
	speed2_button.anchor_top = 1.0
	speed2_button.anchor_bottom = 1.0
	speed2_button.offset_left = 208
	speed2_button.offset_top = -80
	speed2_button.offset_right = 296
	speed2_button.offset_bottom = -24
	speed2_button.add_theme_font_size_override("font_size", 22)
	speed2_button.pressed.connect(func() -> void: _set_speed(2.0))
	add_child(speed2_button)
	speed5_button = Button.new()
	speed5_button.text = "5x"
	speed5_button.anchor_top = 1.0
	speed5_button.anchor_bottom = 1.0
	speed5_button.offset_left = 304
	speed5_button.offset_top = -80
	speed5_button.offset_right = 392
	speed5_button.offset_bottom = -24
	speed5_button.add_theme_font_size_override("font_size", 22)
	speed5_button.pressed.connect(func() -> void: _set_speed(5.0))
	add_child(speed5_button)

func bind(gm: GameManager) -> void:
	game_manager = gm
	if pixel_map != null and gm.world != null:
		pixel_map.setup(gm, gm.world)
	refresh()

func refresh() -> void:
	if game_manager == null or info_label == null:
		return
	var tm = game_manager.time_manager
	var gp = game_manager.god_powers
	var year: int = 1
	var season: String = "Semi"
	if tm != null:
		year = tm.get_year()
		season = tm.get_season()
	var energy: float = 0.0
	if gp != null:
		energy = gp.energy
	info_label.text = "Tahun %d — %s\nPenduduk: %d\nEnergi Dewa: %d / 100" % [year, season, game_manager.npc_count, int(energy)]

func _process(delta: float) -> void:
	# Refresh ringan tiap frame untuk Energi Dewa & tahun — murah, cuma 1 label.
	refresh()
	_fps_timer += delta
	if _fps_timer >= 0.5 and fps_label != null:
		_fps_timer = 0.0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _on_spawn_pressed() -> void:
	if game_manager == null:
		return
	# Tap lagi saat mode spawn aktif = batal.
	if game_manager.spawn_mode:
		game_manager.set_spawn_mode(false)
		set_spawn_mode(false)
		return
	if game_manager.god_powers == null or not game_manager.god_powers.can_spawn_manusia():
		return
	game_manager.set_spawn_mode(true)
	set_spawn_mode(true)

func set_spawn_mode(enabled: bool) -> void:
	if spawn_button == null:
		return
	if enabled:
		spawn_button.text = "Tap tanah untuk spawn (tap lagi = batal)"
	else:
		spawn_button.text = "Spawn Manusia (5 Energi)"

func _set_speed(s: float) -> void:
	if game_manager == null or game_manager.time_manager == null:
		return
	game_manager.time_manager.set_speed(s)
