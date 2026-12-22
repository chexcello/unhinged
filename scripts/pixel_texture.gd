extends RefCounted

static func scatter(target: CanvasItem, area: Rect2, seed_value: int, count: int, light: Color, shade: Color) -> void:
	if area.size.x < 2.0 or area.size.y < 2.0: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var max_x := maxi(0, floori((area.size.x - 4.0) / 2.0))
	var max_y := maxi(0, floori((area.size.y - 4.0) / 2.0))
	for i in count:
		var px := area.position.x + rng.randi_range(0, max_x) * 2
		var py := area.position.y + rng.randi_range(0, max_y) * 2
		var width := 4 if rng.randi_range(0, 3) == 0 else 2
		var height := 4 if rng.randi_range(0, 4) == 0 else 2
		target.draw_rect(Rect2(px, py, width, height), light if rng.randi_range(0, 1) == 0 else shade)
