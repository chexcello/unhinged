extends Node2D
## Hand-placed landmarks layered over the procedural biomes: ruins, abandoned structures,
## the cave ridge, monster lairs, the Hollow Altar and the Moonwell.

const Biomes := preload("res://scripts/biomes.gd")
const PixelTexture := preload("res://scripts/pixel_texture.gd")

var body: StaticBody2D
var time := 0.0
var ruin_walls: Array[Rect2] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	body = StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	add_child(body)
	# Sunken ruins: broken wall segments arranged around the altar.
	var altar := Biomes.poi_world("ruins_altar")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	for i in 9:
		var angle := TAU * float(i) / 9.0 + 0.2
		var at := altar + Vector2(cos(angle) * 230.0, sin(angle) * 170.0)
		var horizontal := i % 2 == 0
		var size := Vector2(rng.randi_range(70, 120), 26) if horizontal else Vector2(26, rng.randi_range(60, 100))
		ruin_walls.append(Rect2(at - size * 0.5, size))
	for i in 6:
		var at := Vector2(rng.randf_range(2050, 2820), rng.randf_range(1450, 1860)) * Biomes.WORLD_SCALE
		if at.distance_to(altar) < 300.0: continue
		if at.distance_to(Vector2(1980, 1510) * Biomes.WORLD_SCALE) < 220.0: continue
		var size := Vector2(rng.randi_range(60, 110), 24)
		ruin_walls.append(Rect2(at - size * 0.5, size))
	for rect in ruin_walls: _box(rect.size, rect.get_center())
	# Abandoned cabin, old watchtower, mine shaft frame.
	_box(Vector2(120, 70), Biomes.poi_world("abandoned_cabin") + Vector2(0, -15))
	_box(Vector2(60, 50), Biomes.poi_world("watchtower") + Vector2(0, -10))
	_box(Vector2(110, 40), Biomes.poi_world("old_mine") + Vector2(0, -40))
	queue_redraw()

func _box(size: Vector2, at: Vector2) -> void:
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	shape_node.shape = shape
	shape_node.position = at
	body.add_child(shape_node)

func _process(delta: float) -> void:
	time += delta
	if int(time * 6.0) != int((time - delta) * 6.0): queue_redraw()

func _draw() -> void:
	_draw_cave()
	for rect in ruin_walls: _draw_ruin_wall(rect)
	_draw_cabin(Biomes.poi_world("abandoned_cabin"))
	_draw_tower(Biomes.poi_world("watchtower"))
	_draw_mine(Biomes.poi_world("old_mine"))
	_draw_altar(Biomes.poi_world("ruins_altar"))
	_draw_moonwell(Biomes.poi_world("moonwell"))
	for id in ["rootmaw_lair", "crag_lair", "bog_lair"]: _draw_lair(Biomes.poi_world(id), id)

func _draw_cave() -> void:
	var r := Rect2(Biomes.CAVE_RECT.position * Biomes.WORLD_SCALE, Biomes.CAVE_RECT.size * Biomes.WORLD_SCALE)
	draw_rect(r, Color(0.05, 0.03, 0.1, 0.28))
	for rect in Biomes.cave_wall_rects():
		draw_rect(rect, Color("29283d"))
		draw_rect(rect.grow(-4.0), Color("4a4660"))
		PixelTexture.scatter(self, rect.grow(-8.0), abs(int(rect.position.x * 17.0 + rect.position.y * 31.0)), 8, Color("8982a0", 0.3), Color("29283d", 0.45))
		var step := 28
		if rect.size.x > rect.size.y:
			for x in range(int(rect.position.x), int(rect.end.x) - 10, step):
				draw_rect(Rect2(x + 4, rect.position.y + 6, 14, 8), Color("625d7a"))
				draw_rect(Rect2(x + 10, rect.position.y - 10, 12, 14), Color("3d3a52"))
		else:
			for y in range(int(rect.position.y), int(rect.end.y) - 10, step):
				draw_rect(Rect2(rect.position.x + 6, y + 4, 8, 14), Color("625d7a"))
				draw_rect(Rect2(rect.position.x - 8, y + 8, 12, 12), Color("3d3a52"))
	# Glowing crystal specks inside the cave.
	for i in 18:
		var p := r.position + Vector2(fposmod(i * 137.0, r.size.x - 80) + 40, fposmod(i * 211.0, r.size.y - 80) + 40)
		var glow := 0.4 + 0.3 * sin(time * 2.0 + i)
		draw_rect(Rect2(p, Vector2(4, 4)), Color(0.55, 1.0, 0.95, glow))

func _draw_ruin_wall(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(0, 6), rect.size), Color(0.1, 0.1, 0.15, 0.4))
	draw_rect(rect, Color("6f6e64"))
	PixelTexture.scatter(self, rect.grow(-4.0), abs(int(rect.position.x * 13.0 + rect.position.y * 29.0)), 8, Color("b0a88f", 0.34), Color("41423d", 0.4))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), Color("9c9a8a"))
	var step := 16
	for x in range(int(rect.position.x), int(rect.end.x), step):
		draw_rect(Rect2(x, rect.position.y + 10, 2, rect.size.y - 12), Color("57564f"))
	draw_rect(Rect2(rect.position + Vector2(4, rect.size.y - 8), Vector2(10, 6)), Color("4f7a45"))

func _draw_cabin(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-64, -54), Vector2(128, 78)), Color("2c2230"))
	draw_rect(Rect2(at + Vector2(-60, -50), Vector2(120, 70)), Color("6a5040"))
	PixelTexture.scatter(self, Rect2(at + Vector2(-54, -44), Vector2(108, 54)), abs(int(at.x * 17.0 + at.y * 31.0)), 24, Color("a77a54", 0.35), Color("392f31", 0.4))
	for y in range(-46, 18, 10): draw_rect(Rect2(at + Vector2(-60, y), Vector2(120, 3)), Color("54402f"))
	draw_rect(Rect2(at + Vector2(-70, -76), Vector2(140, 24)), Color("4a3a3a"))
	draw_rect(Rect2(at + Vector2(-40, -90), Vector2(60, 16)), Color("4a3a3a"))
	PixelTexture.scatter(self, Rect2(at + Vector2(-60, -73), Vector2(120, 17)), abs(int(at.x * 19.0 + at.y * 23.0)), 12, Color("896250", 0.35), Color("282333", 0.42))
	draw_rect(Rect2(at + Vector2(-10, -12), Vector2(22, 32)), Color("241c26"))
	draw_rect(Rect2(at + Vector2(24, -36), Vector2(20, 14)), Color("2c2a3a"))
	draw_rect(Rect2(at + Vector2(28, -32), Vector2(5, 6)), Color("6b6a80"))
	draw_rect(Rect2(at + Vector2(-48, -36), Vector2(20, 14)), Color("2c2a3a"))

func _draw_tower(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-30, -110), Vector2(60, 125)), Color("2c2230"))
	draw_rect(Rect2(at + Vector2(-26, -106), Vector2(52, 118)), Color("8a6a4a"))
	PixelTexture.scatter(self, Rect2(at + Vector2(-22, -98), Vector2(44, 104)), abs(int(at.x * 11.0 + at.y * 37.0)), 22, Color("b28a5e", 0.32), Color("45372f", 0.42))
	for y in range(-100, 10, 18): draw_rect(Rect2(at + Vector2(-26, y), Vector2(52, 3)), Color("5e4630"))
	draw_rect(Rect2(at + Vector2(-38, -124), Vector2(76, 20)), Color("6a4430"))
	draw_rect(Rect2(at + Vector2(-34, -140), Vector2(4, 18)), Color("6a4430"))
	draw_rect(Rect2(at + Vector2(30, -140), Vector2(4, 18)), Color("6a4430"))
	draw_rect(Rect2(at + Vector2(-40, -146), Vector2(80, 8)), Color("a74450"))
	draw_rect(Rect2(at + Vector2(-8, -12), Vector2(16, 24)), Color("241c26"))

func _draw_mine(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-60, -80), Vector2(120, 66)), Color("3a3240"))
	PixelTexture.scatter(self, Rect2(at + Vector2(-54, -73), Vector2(108, 49)), abs(int(at.x * 23.0 + at.y * 17.0)), 16, Color("7a7389", 0.34), Color("211d2b", 0.45))
	draw_rect(Rect2(at + Vector2(-40, -64), Vector2(80, 50)), Color("120e18"))
	draw_rect(Rect2(at + Vector2(-48, -72), Vector2(10, 60)), Color("7a5236"))
	draw_rect(Rect2(at + Vector2(38, -72), Vector2(10, 60)), Color("7a5236"))
	draw_rect(Rect2(at + Vector2(-54, -80), Vector2(108, 12)), Color("8a6444"))
	for y in range(-12, 120, 16):
		draw_rect(Rect2(at + Vector2(-22, y), Vector2(44, 4)), Color("6a4430"))
	draw_rect(Rect2(at + Vector2(-18, -12), Vector2(3, 132)), Color("8d8b98"))
	draw_rect(Rect2(at + Vector2(15, -12), Vector2(3, 132)), Color("8d8b98"))
	draw_rect(Rect2(at + Vector2(44, 20), Vector2(36, 20)), Color("5d5f73"))
	draw_rect(Rect2(at + Vector2(46, 14), Vector2(32, 8)), Color("d98a55"))

func _draw_altar(at: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(time * 2.2)
	for ring in [86.0, 70.0]:
		var pts := PackedVector2Array()
		for i in 20:
			var a := TAU * float(i) / 20.0
			pts.append(at + Vector2(cos(a) * ring, sin(a) * ring * 0.7))
		draw_colored_polygon(pts, Color("5f5e56") if ring > 80 else Color("7d7b6c"))
	draw_rect(Rect2(at + Vector2(-26, -18), Vector2(52, 30)), Color("3c3a36"))
	draw_rect(Rect2(at + Vector2(-22, -24), Vector2(44, 10)), Color("9c9a8a"))
	draw_rect(Rect2(at + Vector2(-8, -40), Vector2(16, 18)), Color(1.0, 0.85, 0.35, 0.35 + pulse * 0.4))
	for i in 5:
		var a := TAU * float(i) / 5.0 - PI * 0.5
		draw_rect(Rect2(at + Vector2(cos(a) * 64.0, sin(a) * 44.0) - Vector2(4, 4), Vector2(8, 8)), Color("e7cf7a", 0.4 + pulse * 0.5))

func _draw_moonwell(at: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		pts.append(at + Vector2(cos(a) * 46.0, sin(a) * 32.0))
	draw_colored_polygon(pts, Color("8d8b98"))
	var inner := PackedVector2Array()
	for p in pts: inner.append(at + (p - at) * 0.78)
	draw_colored_polygon(inner, Color(0.55, 0.65, 1.0, 0.7 + 0.2 * sin(time * 1.5)))
	draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 4)), Color("ffffff", 0.8))

func _draw_lair(at: Vector2, id: String) -> void:
	var tint := Color("3d5a2f")
	if id == "crag_lair": tint = Color("5b4a3d")
	elif id == "bog_lair": tint = Color("3f3a52")
	var pts := PackedVector2Array()
	for i in 22:
		var a := TAU * float(i) / 22.0
		var wobble := 1.0 + 0.08 * sin(a * 5.0)
		pts.append(at + Vector2(cos(a) * 150.0 * wobble, sin(a) * 110.0 * wobble))
	draw_colored_polygon(pts, Color(tint, 0.55))
	for i in 8:
		var a := TAU * float(i) / 8.0
		var p := at + Vector2(cos(a) * 140.0, sin(a) * 100.0)
		draw_rect(Rect2(p - Vector2(5, 14), Vector2(10, 18)), Color("e8e0d0"))
		draw_rect(Rect2(p - Vector2(7, 18), Vector2(14, 6)), Color("d8cfc0"))
