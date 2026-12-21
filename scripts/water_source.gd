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
	# Outer dark shoreline bank & sandy rim so water pools stand out unmistakably.
	var outer := PackedVector2Array()
	var bank := PackedVector2Array()
	var points := PackedVector2Array()
	var inner := PackedVector2Array()
	var deep := PackedVector2Array()
	for i in 28:
		var angle := TAU * float(i) / 28.0
		var pt := Vector2(cos(angle) * radius.x, sin(angle) * radius.y)
		outer.append(pt * 1.07)
		bank.append(pt * 1.03)
		points.append(pt)
		inner.append(pt * 0.85)
		deep.append(pt * 0.56)
	draw_colored_polygon(outer, Color("3c3b46"))
	draw_colored_polygon(bank, Color("9a8f6f"))
	draw_colored_polygon(points, Color("1f5d84"))
	draw_colored_polygon(inner, Color("2e86b2"))
	draw_colored_polygon(deep, Color("44a3c9"))
	for i in 6:
		var x := -radius.x * 0.58 + fposmod(float(i) * 67.0 + phase * 19.0, radius.x * 1.16)
		var y := sin(phase * 1.7 + i * 2.2) * radius.y * 0.48
		draw_rect(Rect2(x, y, 16, 3), Color("b8f4ea", 0.85))
		draw_rect(Rect2(x + 4, y + 5, 8, 2), Color("7ad7e8", 0.6))
	# Pebbly shore marks and little lily pads around the water edge.
	for i in 16:
		var angle := TAU * float(i) / 16.0
		var pos := Vector2(cos(angle) * radius.x * 1.05, sin(angle) * radius.y * 1.05)
		var pebble_color := Color("76797f") if i % 2 == 0 else Color("a5a08c")
		draw_rect(Rect2(pos - Vector2(5, 3), Vector2(10, 6)), pebble_color)
		draw_rect(Rect2(pos - Vector2(4, 3), Vector2(6, 2)), pebble_color.lightened(0.2))
	if radius.x >= 90.0:
		for pad in [Vector2(-0.42, 0.25), Vector2(0.38, -0.32)]:
			var lp := Vector2(pad.x * radius.x, pad.y * radius.y)
			draw_rect(Rect2(lp - Vector2(9, 6), Vector2(18, 12)), Color("2d7a4a"))
			draw_rect(Rect2(lp - Vector2(7, 4), Vector2(14, 8)), Color("4ea860"))
			draw_rect(Rect2(lp + Vector2(2, -1), Vector2(6, 3)), Color("2e86b2"))
