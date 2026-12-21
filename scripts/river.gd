extends Node2D

const RIVER_HALF_WIDTH := 56.0
const RANGES := [Vector2(220, 650), Vector2(750, 1250), Vector2(1350, 1850), Vector2(1950, 2450), Vector2(2550, 2710)]
const BRIDGE_X := [700.0, 1300.0, 1900.0, 2500.0]
var ripple_time := 0.0

func _ready() -> void:
	add_to_group("water_sources")
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	for segment in RANGES:
		for x in range(int(segment.x), int(segment.y), 32):
			var x2 := minf(float(x + 32), segment.y)
			var shape := CollisionPolygon2D.new()
			shape.polygon = PackedVector2Array([Vector2(x, center_y(x) - RIVER_HALF_WIDTH + 12.0), Vector2(x2, center_y(x2) - RIVER_HALF_WIDTH + 12.0), Vector2(x2, center_y(x2) + RIVER_HALF_WIDTH - 12.0), Vector2(x, center_y(x) + RIVER_HALF_WIDTH - 12.0)])
			body.add_child(shape)
	add_child(body)

func center_y(x: float) -> float:
	return 690.0 + sin(x / 430.0) * 155.0 + sin(x / 170.0) * 40.0

func distance_to(world_point: Vector2) -> float:
	for bridge in BRIDGE_X:
		if absf(world_point.x - bridge) < 38.0 and absf(world_point.y - center_y(bridge)) < 74.0:
			return 180.0
	var nearest_x := clampf(world_point.x, 220.0, 2710.0)
	return maxf(0.0, absf(world_point.y - center_y(nearest_x)) - RIVER_HALF_WIDTH)

func _process(delta: float) -> void:
	ripple_time += delta
	queue_redraw()

func _segment_polygon(start_x: float, end_x: float, half_width: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for x in range(int(start_x), int(end_x) + 1, 32):
		points.append(Vector2(x, center_y(x) - half_width))
	points.append(Vector2(end_x, center_y(end_x) - half_width))
	for x in range(int(end_x), int(start_x) - 1, -32):
		points.append(Vector2(x, center_y(x) + half_width))
	points.append(Vector2(start_x, center_y(start_x) + half_width))
	return points

func _draw() -> void:
	# Continuous river channel with sandy banks so water flows visibly under every bridge.
	draw_colored_polygon(_segment_polygon(220.0, 2710.0, RIVER_HALF_WIDTH + 9.0), Color("3c3b46"))
	draw_colored_polygon(_segment_polygon(220.0, 2710.0, RIVER_HALF_WIDTH + 5.0), Color("9a8f6f"))
	draw_colored_polygon(_segment_polygon(220.0, 2710.0, RIVER_HALF_WIDTH), Color("1f5d84"))
	draw_colored_polygon(_segment_polygon(220.0, 2710.0, RIVER_HALF_WIDTH * 0.72), Color("2e86b2"))
	draw_colored_polygon(_segment_polygon(220.0, 2710.0, RIVER_HALF_WIDTH * 0.42), Color("44a3c9"))
	for end_x in [220.0, 2710.0]:
		var ey := center_y(end_x)
		draw_rect(Rect2(end_x - 10, ey - RIVER_HALF_WIDTH - 10, 20, (RIVER_HALF_WIDTH + 10) * 2.0), Color("5d5c66"))
		draw_rect(Rect2(end_x - 7, ey - RIVER_HALF_WIDTH - 6, 14, (RIVER_HALF_WIDTH + 6) * 2.0), Color("7d7b74"))
	for x in range(240, 2690, 72):
		var y := center_y(x) + sin(ripple_time * 1.5 + x) * 21.0
		draw_rect(Rect2(x + fmod(ripple_time * 16.0, 20.0), y, 22, 3), Color("b8f4ea", 0.8))
	for bridge in BRIDGE_X:
		var y := center_y(bridge)
		draw_rect(Rect2(bridge - 42, y - 78, 84, 156), Color("2c2230"))
		draw_rect(Rect2(bridge - 38, y - 76, 76, 152), Color("423447"))
		draw_rect(Rect2(bridge - 34, y - 72, 68, 144), Color("986d4d"))
		for plank_y in range(int(y - 64), int(y + 64), 16):
			draw_rect(Rect2(bridge - 31, plank_y, 62, 3), Color("c08a5a"))
		draw_rect(Rect2(bridge - 39, y - 76, 4, 152), Color("3d3345"))
		draw_rect(Rect2(bridge + 35, y - 76, 4, 152), Color("3d3345"))
		for post_y in [y - 74, y - 24, y + 24, y + 70]:
			draw_rect(Rect2(bridge - 41, post_y - 3, 8, 8), Color("6a4430"))
			draw_rect(Rect2(bridge + 33, post_y - 3, 8, 8), Color("6a4430"))
