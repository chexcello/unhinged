extends Node2D

var pixel_font := FontFile.new()
var particles: Array[Dictionary] = []

func _ready() -> void:
	pixel_font.load_bitmap_font("res://fonts/unhinged_pixel.fnt")

func spawn_burst(at: Vector2, color: Color, count: int = 8) -> void:
	for i in count:
		var angle := TAU * float(i) / float(count) + randf_range(-0.2, 0.2)
		particles.append({"position": at, "velocity": Vector2.RIGHT.rotated(angle) * randf_range(35.0, 145.0), "color": color, "life": randf_range(0.18, 0.42), "max_life": 0.42})
	queue_redraw()

func spawn_damage_number(at: Vector2, amount: int, critical: bool = false) -> void:
	var label := Label.new()
	label.text = ("!" if critical else "") + str(amount)
	label.position = at + Vector2(randf_range(-8, 8), -20)
	label.add_theme_font_override("font", pixel_font)
	label.add_theme_font_size_override("font_size", 12 if critical else 9)
	label.add_theme_color_override("font_color", Color("fff07a") if critical else Color("ffe8f1"))
	label.add_theme_color_override("font_outline_color", Color("1c162b"))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 24.0, 0.48)
	tween.tween_property(label, "modulate:a", 0.0, 0.48)
	tween.chain().tween_callback(label.queue_free)

func _process(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[i]
		particle.life -= delta
		particle.position += particle.velocity * delta
		particle.velocity *= 0.92
		if particle.life <= 0.0: particles.remove_at(i)
		else: particles[i] = particle
	queue_redraw()

func _draw() -> void:
	for particle in particles:
		var alpha: float = particle.life / particle.max_life
		var color: Color = particle.color
		color.a = alpha
		draw_rect(Rect2(particle.position, Vector2(4, 4)), color)
