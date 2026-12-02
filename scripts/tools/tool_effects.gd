class_name ToolEffects
extends Node2D

## Murim-WorldBox 2D — efek visual ringan alat dewa (PORT_SPEC §10–§11).
## Node2D di bawah "Effects". Tanpa suara. Partikel kosmetik boleh
## memakai randf() (bukan RNG ber-seed — hanya visual).
## Semua efek membersihkan dirinya sendiri (finished / tween / timer).

const BOLT_DURATION: float = 0.28 # detik, sama seperti web
const RAIN_LIFETIME: float = 0.7
const BLESS_DURATION: float = 1.2


func _ready() -> void:
	z_index = 100


## Hujan di atas titik dunia (radius dalam tile). CPUParticles2D sekali jalan.
func rain_at(world_pos: Vector2, radius_tiles: float) -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos + Vector2(0.0, -radius_tiles * 4.0)
	p.amount = 48
	p.lifetime = RAIN_LIFETIME
	p.one_shot = true
	p.explosiveness = 0.85
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(maxf(8.0, radius_tiles * 8.0), 4.0)
	p.direction = Vector2(0.15, 1.0)
	p.spread = 12.0
	p.gravity = Vector2(0.0, 900.0)
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 320.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.49, 0.76, 0.95, 0.9))
	grad.set_color(1, Color(0.49, 0.76, 0.95, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Petir: garis zigzag 6 segmen dari atas layar ke titik + kilat.
## top_y diambil dari atas area terlihat kamera bila ada.
func strike_lightning(world_pos: Vector2) -> void:
	var top_y: float = world_pos.y - 384.0
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != null:
		var vp: Vector2 = get_viewport_rect().size
		top_y = cam.position.y - vp.y / (2.0 * cam.zoom.x) - 96.0
	var target: Vector2 = world_pos
	var pts: PackedVector2Array = PackedVector2Array()
	var start_x: float = target.x + randf_range(-6.0, 6.0)
	pts.append(Vector2(start_x, top_y))
	var steps: int = 6
	for i in range(1, steps + 1):
		var f: float = float(i) / float(steps)
		var px: float = target.x + randf_range(-7.0, 7.0) * (1.0 - f * 0.5)
		var py: float = top_y + (target.y - top_y) * f
		pts.append(Vector2(px, py))
	pts.append(target)
	var bolt: Line2D = Line2D.new()
	bolt.points = pts
	bolt.width = 3.0
	bolt.default_color = Color(1.0, 0.91, 0.54)
	bolt.antialiased = true
	add_child(bolt)
	var core: Line2D = Line2D.new()
	core.points = pts
	core.width = 1.5
	core.default_color = Color(1.0, 1.0, 1.0)
	core.antialiased = true
	add_child(core)
	# Kilat: cakram putih-kuning di titik sambaran.
	var flash: Polygon2D = Polygon2D.new()
	flash.polygon = _circle_points(26.0, 16)
	flash.position = target
	flash.color = Color(1.0, 0.95, 0.6, 0.75)
	add_child(flash)
	_burst_particles(target, Color(1.0, 0.91, 0.54), 8)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(bolt, "modulate:a", 0.0, BOLT_DURATION)
	tw.tween_property(core, "modulate:a", 0.0, BOLT_DURATION)
	tw.tween_property(flash, "modulate:a", 0.0, BOLT_DURATION)
	tw.chain().tween_callback(bolt.queue_free)
	tw.tween_callback(core.queue_free)
	tw.tween_callback(flash.queue_free)


## Aura berkah: cincin emas + cakram lembut di atas target, lalu memudar.
func bless_glow(world_pos: Vector2, radius_tiles: float) -> void:
	var r: float = maxf(16.0, (radius_tiles + 2.0) * 8.0)
	var ring: Line2D = Line2D.new()
	var pts: PackedVector2Array = _circle_points(r, 28)
	pts.append(pts[0])
	ring.points = pts
	ring.width = 2.0
	ring.default_color = Color(1.0, 0.85, 0.35)
	ring.position = world_pos
	ring.antialiased = true
	add_child(ring)
	var disc: Polygon2D = Polygon2D.new()
	disc.polygon = _circle_points(r, 28)
	disc.position = world_pos
	disc.color = Color(1.0, 0.85, 0.35, 0.12)
	add_child(disc)
	_burst_particles(world_pos, Color(1.0, 0.91, 0.54), 10)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "modulate:a", 0.0, BLESS_DURATION)
	tw.tween_property(disc, "modulate:a", 0.0, BLESS_DURATION)
	tw.chain().tween_callback(ring.queue_free)
	tw.tween_callback(disc.queue_free)


## Partikel sembur generik (dipakai petir + berkah).
func _burst_particles(world_pos: Vector2, color: Color, count: int) -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = world_pos
	p.amount = count
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 6.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, 120.0)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(color.r, color.g, color.b, 1.0))
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a) * radius, sin(a) * radius))
	return pts
