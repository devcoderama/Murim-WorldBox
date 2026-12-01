extends Node
class_name TimeManager
## Fase 0 — Waktu game. 1 tahun game = 60 detik di 1x (docs/02-world-rules.md).
## Kecepatan: 0 = pause, 1, 2, 5. Musim ganti tiap 3 bulan game.

signal time_changed(year: int, season: String, speed: float)

const SECONDS_PER_YEAR: float = 60.0

var speed: float = 1.0
var elapsed_years: float = 0.0
var current_year: int = 1

func _process(delta: float) -> void:
	if speed <= 0.0:
		return
	elapsed_years += (delta * speed) / SECONDS_PER_YEAR
	var new_year: int = 1 + int(elapsed_years)
	if new_year != current_year:
		current_year = new_year
		time_changed.emit(current_year, get_season(), speed)

func set_speed(new_speed: float) -> void:
	# Sengaja TIDAK menyentuh Engine.time_scale — pause di sini berarti
	# speed = 0, jadi elapsed_years & regen Energi Dewa berhenti, tapi UI tetap jalan.
	speed = new_speed
	time_changed.emit(current_year, get_season(), speed)

func get_season() -> String:
	# 1 tahun = 4 musim, tiap musim 0.25 tahun.
	var frac: float = fmod(elapsed_years, 1.0)
	if frac < 0.25:
		return "Semi"
	if frac < 0.5:
		return "Panas"
	if frac < 0.75:
		return "Gugur"
	return "Dingin"

func get_year() -> int:
	return current_year
