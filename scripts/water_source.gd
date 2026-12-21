extends Node2D

var radius := Vector2(190, 118)
var phase := 0.0

func configure(pool_radius: Vector2) -> void:
	radius = pool_radius

func _ready() -> void:
	add_to_group("water_sources")
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	var polygon := CollisionPolygon2D.new()
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		points.append(Vector2(cos(angle) * (radius.x - 14.0), sin(angle) * (radius.y - 14.0)))
	polygon.polygon = points
	body.add_child(polygon)
	add_child(body)

func distance_to(world_point: Vector2) -> float:
	var local := to_local(world_point)
	var scaled := Vector2(local.x / radius.x, local.y / radius.y)
	return maxf(0.0, scaled.length() - 1.0) * minf(radius.x, radius.y)

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		points.append(Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, Color("286b91"))
	var inner := PackedVector2Array()
	for point in points:
		inner.append(point * 0.86)
	draw_colored_polygon(inner, Color("398eae"))
	for i in 6:
		var x := -radius.x * 0.65 + fposmod(float(i) * 67.0 + phase * 19.0, radius.x * 1.3)
		var y := sin(phase * 1.7 + i * 2.2) * radius.y * 0.52
		draw_rect(Rect2(x, y, 18, 3), Color("b3f1df"))
	# Pebbly shore marks stay outside the solid water polygon.
	for i in 14:
		var angle := TAU * float(i) / 14.0
		var pos := Vector2(cos(angle) * radius.x * 1.02, sin(angle) * radius.y * 1.02)
		draw_rect(Rect2(pos, Vector2(10, 6)), Color("868678"))
