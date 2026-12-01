extends CanvasLayer
class_name HUD
## Fase 0 — HUD sederhana: info dunia, tombol Spawn Manusia, kontrol waktu.
## Desain lengkap di docs/11-ui-ux-audio.md — Fase 4 baru dirapikan.

var game_manager: GameManager
var info_label: Label
var spawn_button: Button
var pause_button: Button
var speed1_button: Button
var speed2_button: Button
var speed5_button: Button

func _ready() -> void:
	# Dibangun via kode supaya scene HUD tetap kecil di Fase 0.
	var top := Label.new()
	top.name = "InfoLabel"
	top.position = Vector2(16, 16)
	top.add_theme_font_size_override("font_size", 20)
	add_child(top)
	info_label = top
	spawn_button = Button.new()
	spawn_button.name = "SpawnButton"
	spawn_button.text = "Spawn Manusia (5 Energi)"
	spawn_button.position = Vector2(16, 560)
	spawn_button.size = Vector2(260, 48)
	spawn_button.pressed.connect(_on_spawn_pressed)
	add_child(spawn_button)
	pause_button = Button.new()
	pause_button.text = "Pause"
	pause_button.position = Vector2(16, 620)
	pause_button.size = Vector2(80, 48)
	pause_button.pressed.connect(func() -> void: _set_speed(0.0))
	add_child(pause_button)
	speed1_button = Button.new()
	speed1_button.text = "1x"
	speed1_button.position = Vector2(104, 620)
	speed1_button.size = Vector2(80, 48)
	speed1_button.pressed.connect(func() -> void: _set_speed(1.0))
	add_child(speed1_button)
	speed2_button = Button.new()
	speed2_button.text = "2x"
	speed2_button.position = Vector2(192, 620)
	speed2_button.size = Vector2(80, 48)
	speed2_button.pressed.connect(func() -> void: _set_speed(2.0))
	add_child(speed2_button)
	speed5_button = Button.new()
	speed5_button.text = "5x"
	speed5_button.position = Vector2(280, 620)
	speed5_button.size = Vector2(80, 48)
	speed5_button.pressed.connect(func() -> void: _set_speed(5.0))
	add_child(speed5_button)

func bind(gm: GameManager) -> void:
	game_manager = gm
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

func _process(_delta: float) -> void:
	# Refresh ringan tiap frame untuk Energi Dewa & tahun — murah, cuma 1 label.
	refresh()

func _on_spawn_pressed() -> void:
	if game_manager == null:
		return
	if game_manager.god_powers == null or not game_manager.god_powers.can_spawn_manusia():
		return
	game_manager.set_spawn_mode(true)
	set_spawn_mode(true)

func set_spawn_mode(enabled: bool) -> void:
	if spawn_button == null:
		return
	if enabled:
		spawn_button.text = "Tap di tanah untuk spawn..."
	else:
		spawn_button.text = "Spawn Manusia (5 Energi)"

func _set_speed(s: float) -> void:
	if game_manager == null or game_manager.time_manager == null:
		return
	game_manager.time_manager.set_speed(s)
