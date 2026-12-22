extends Node2D

const MAX_PARTICLES := 700
const MAX_DAMAGE_LABELS := 80
const MAX_RINGS := 32

var pixel_font := FontFile.new()
var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []

func _ready() -> void:
	pixel_font.load_bitmap_font("res://fonts/unhinged_pixel.fnt")

func spawn_burst(at: Vector2, color: Color, count: int = 8, speed: float = 145.0, size: float = 4.0) -> void:
	var spawn_count := mini(maxi(count, 0), MAX_PARTICLES - particles.size())
	for i in spawn_count:
		var angle := TAU * float(i) / float(maxi(count,1)) + randf_range(-0.2, 0.2)
		particles.append({"position": at, "velocity": Vector2.RIGHT.rotated(angle) * randf_range(speed * 0.25, speed), "color": color, "life": randf_range(0.18, 0.42), "max_life": 0.42, "size": size})
	queue_redraw()

func spawn_trail(at: Vector2, color: Color, count: int = 3, spread: float = 10.0) -> void:
	var spawn_count := mini(maxi(count, 0), MAX_PARTICLES - particles.size())
	for i in spawn_count:
		particles.append({"position": at + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), "velocity": Vector2(randf_range(-12,12), randf_range(-18,6)), "color": color, "life": randf_range(0.12, 0.28), "max_life": 0.28, "size": 3.0})
	queue_redraw()

func spawn_damage_number(at: Vector2, amount: int, critical: bool = false) -> void:
	if get_child_count() >= MAX_DAMAGE_LABELS: return
	var label := Label.new()
	label.text = ("!" if critical else "") + str(amount)
	label.position = at + Vector2(randf_range(-8, 8), -20)
	label.add_theme_font_override("font", pixel_font)
	label.add_theme_font_size_override("font_size", 9 if critical else 8)
	label.add_theme_color_override("font_color", Color("fff07a") if critical else Color("ffe8f1"))
	label.add_theme_color_override("font_outline_color", Color("1c162b"))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 24.0, 0.48)
	tween.tween_property(label, "modulate:a", 0.0, 0.48)
	tween.chain().tween_callback(label.queue_free)

func spawn_ring(at: Vector2, color: Color, radius: float, duration: float = 0.32) -> void:
	if rings.size() >= MAX_RINGS: rings.pop_front()
	rings.append({"position": at, "color": color, "radius": maxf(radius, 1.0), "life": maxf(duration, 0.05), "duration": maxf(duration, 0.05)})
	queue_redraw()

func _process(delta: float) -> void:
	if particles.is_empty() and rings.is_empty(): return
	for i in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[i]
		particle.life -= delta
		particle.position += particle.velocity * delta
		particle.velocity *= 0.92
		if particle.life <= 0.0: particles.remove_at(i)
		else: particles[i] = particle
	for i in range(rings.size() - 1, -1, -1):
		var ring: Dictionary = rings[i]
		ring.life -= delta
		if ring.life <= 0.0: rings.remove_at(i)
		else: rings[i] = ring
	queue_redraw()

func _draw() -> void:
	for ring in rings:
		var progress := 1.0 - float(ring.life) / float(ring.duration)
		var color: Color = ring.color
		color.a *= 1.0 - progress
		draw_arc(ring.position, lerpf(3.0, float(ring.radius), progress), 0.0, TAU, 28, color, 2.0)
	for particle in particles:
		var alpha: float = particle.life / particle.max_life
		var color: Color = particle.color
		color.a = alpha
		var s := float(particle.get("size", 4.0))
		draw_rect(Rect2(particle.position - Vector2(s * 0.5, s * 0.5), Vector2(s, s)), color)
