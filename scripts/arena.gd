extends Node2D

const ResourceNodeScript := preload("res://scripts/resource_node.gd")

const TILE := 32
const WORLD_SIZE := Vector2i(4096, 3072)
const WORLD_SCALE := Vector2(4096.0 / 2880.0, 3072.0 / 1920.0)
const TREASURE_SITES := [
	Vector2(360, 320), Vector2(2520, 340), Vector2(360, 1580), Vector2(2520, 1580),
	Vector2(1440, 280), Vector2(1440, 1640), Vector2(700, 960), Vector2(2180, 960),
	Vector2(2380, 980), Vector2(1270,400)
]

var obstacles: Array[Dictionary] = []
var decoration_seed := 49173

func _ready() -> void:
	_build_obstacles()
	_build_collisions()
	_build_gatherables()
	queue_redraw()

func _build_gatherables() -> void:
	for obstacle in obstacles:
		if obstacle.kind not in ["tree", "boulder"]: continue
		var node := Node2D.new()
		node.set_script(ResourceNodeScript)
		node.call("configure", "tree" if obstacle.kind == "tree" else "stone")
		node.position = obstacle.position
		add_child(node)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = decoration_seed
	for y in range(0, WORLD_SIZE.y, TILE):
		for x in range(0, WORLD_SIZE.x, TILE):
			var tile_x := x / TILE
			var tile_y := y / TILE
			var hash_value := (tile_x * 13 + tile_y * 7 + tile_x * tile_y * 3) % 11
			var center := Vector2(x + TILE * 0.5, y + TILE * 0.5)
			var path := _on_path(center)
			var base_center: Vector2 = center / WORLD_SCALE
			var ruin := absf(base_center.x - 1440.0) < 208.0 and absf(base_center.y - 960.0) < 144.0
			var base := Color("4b9148") if hash_value > 2 else Color("3e8045")
			if path:
				base = Color("bc8954") if hash_value > 2 else Color("a7774b")
			elif ruin:
				base = Color("636274") if hash_value > 2 else Color("58596a")
			draw_rect(Rect2(x, y, TILE, TILE), base)
			if ruin:
				draw_rect(Rect2(x + 2, y + 2, 28, 3), Color("858393"))
				draw_rect(Rect2(x + 4, y + 26, 20, 2), Color("45495c"))
			elif hash_value == 0:
				draw_rect(Rect2(x + 7, y + 8, 3, 3), Color("74a94f"))
				draw_rect(Rect2(x + 22, y + 20, 3, 3), Color("315f3e"))
			elif hash_value == 4:
				draw_rect(Rect2(x + 13, y + 22, 4, 2), Color("5b9149"))
			elif hash_value == 1:
				draw_rect(Rect2(x + 8, y + 19, 3, 7), Color("6bb457"))
				draw_rect(Rect2(x + 18, y + 13, 3, 8), Color("79bd5c"))
	# Distant clearings get small flower marks, keeping the grass from becoming a flat carpet.
	for i in 480:
		var flower := Vector2(rng.randi_range(70, WORLD_SIZE.x - 70), rng.randi_range(70, WORLD_SIZE.y - 70))
		if _on_path(flower): continue
		var color := Color("f280a3") if i % 3 == 0 else (Color("f5e28a") if i % 3 == 1 else Color("d9a5f4"))
		draw_rect(Rect2(flower + Vector2(-3, 0), Vector2(7, 3)), color)
		draw_rect(Rect2(flower + Vector2(0, -3), Vector2(3, 8)), color)
		draw_rect(Rect2(flower + Vector2(0, 0), Vector2(2, 2)), Color("fff1a0"))
	# Chunky original obstacles cast simple pixel shadows and match their colliders.
	for obstacle in obstacles:
		if obstacle.kind not in ["tree", "boulder"]: _draw_obstacle(obstacle)
	# Stone edging stays inside the true world boundary.
	for x in range(0, WORLD_SIZE.x, TILE):
		_draw_wall_tile(Vector2(x, 0), x / TILE)
		_draw_wall_tile(Vector2(x, WORLD_SIZE.y - TILE), x / TILE + 1)
	for y in range(TILE, WORLD_SIZE.y - TILE, TILE):
		_draw_wall_tile(Vector2(0, y), y / TILE)
		_draw_wall_tile(Vector2(WORLD_SIZE.x - TILE, y), y / TILE + 2)

func _on_path(point: Vector2) -> bool:
	var base_point: Vector2 = point / WORLD_SCALE
	var winding_north_south := 1440.0 + sin(base_point.y / 310.0) * 220.0 + sin(base_point.y / 820.0) * 140.0
	var winding_east_west := 960.0 + sin(base_point.x / 350.0) * 210.0 + cos(base_point.x / 650.0) * 100.0
	return absf(base_point.x - winding_north_south) < 54.0 or absf(base_point.y - winding_east_west) < 54.0

func _build_obstacles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for y in range(176, WORLD_SIZE.y - 140, 160):
		for x in range(176, WORLD_SIZE.x - 140, 160):
			var point := Vector2(x, y)
			if (point / WORLD_SCALE).distance_to(Vector2(1440, 960)) < 420.0 or _on_path(point): continue
			var near_cache := false
			for cache_position in TREASURE_SITES:
				if (point / WORLD_SCALE).distance_to(cache_position) < 92.0:
					near_cache = true
					break
			if near_cache or rng.randf() > 0.32: continue
			var kind: String = ["tree", "boulder", "crate", "shrub"][rng.randi_range(0, 3)]
			var shape_size := Vector2(50, 38)
			var collider_offset := Vector2.ZERO
			match kind:
				"tree":
					shape_size = Vector2(30, 44)
					collider_offset = Vector2(0, 17)
				"crate":
					shape_size = Vector2(62, 30)
				"shrub":
					shape_size = Vector2(50, 36)
					collider_offset = Vector2(0, -2)
			obstacles.append({"position": point, "kind": kind, "size": shape_size, "collider_offset": collider_offset})

func _build_collisions() -> void:
	var walls := get_node("Walls") as StaticBody2D
	_add_collision(walls, Vector2(WORLD_SIZE.x, 32), Vector2(WORLD_SIZE.x * 0.5, 16))
	_add_collision(walls, Vector2(WORLD_SIZE.x, 32), Vector2(WORLD_SIZE.x * 0.5, WORLD_SIZE.y - 16))
	_add_collision(walls, Vector2(32, WORLD_SIZE.y), Vector2(16, WORLD_SIZE.y * 0.5))
	_add_collision(walls, Vector2(32, WORLD_SIZE.y), Vector2(WORLD_SIZE.x - 16, WORLD_SIZE.y * 0.5))
	for obstacle in obstacles:
		if obstacle.kind in ["tree", "boulder"]: continue
		_add_collision(walls, obstacle.size, obstacle.position + obstacle.collider_offset)

func _add_collision(parent_body: StaticBody2D, shape_size: Vector2, center: Vector2) -> void:
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = shape_size
	shape_node.shape = shape
	shape_node.position = center
	parent_body.add_child(shape_node)

func _draw_obstacle(obstacle: Dictionary) -> void:
	var pos: Vector2 = obstacle.position
	match obstacle.kind:
		"tree":
			draw_rect(Rect2(pos + Vector2(-18, 2), Vector2(36, 48)), Color("28263d"))
			draw_rect(Rect2(pos + Vector2(-7, -5), Vector2(14, 44)), Color("704b3d"))
			draw_rect(Rect2(pos + Vector2(-34, -37), Vector2(68, 44)), Color("28563e"))
			draw_rect(Rect2(pos + Vector2(-29, -44), Vector2(58, 37)), Color("3d7946"))
			draw_rect(Rect2(pos + Vector2(-15, -39), Vector2(26, 11)), Color("65a34c"))
			draw_rect(Rect2(pos + Vector2(-22, -24), Vector2(9, 7)), Color("4b9048"))
		"boulder":
			draw_rect(Rect2(pos + Vector2(-28, -11), Vector2(56, 37)), Color("29283d"))
			draw_rect(Rect2(pos + Vector2(-25, -18), Vector2(50, 33)), Color("666a79"))
			draw_rect(Rect2(pos + Vector2(-16, -15), Vector2(25, 6)), Color("9695a0"))
			draw_rect(Rect2(pos + Vector2(13, -4), Vector2(9, 7)), Color("505468"))
		"crate":
			_draw_crate(pos - Vector2(32, 16))
		_:
			draw_rect(Rect2(pos + Vector2(-25, -12), Vector2(50, 28)), Color("2b573d"))
			draw_rect(Rect2(pos + Vector2(-21, -20), Vector2(31, 32)), Color("3c7545"))
			draw_rect(Rect2(pos + Vector2(0, -17), Vector2(28, 28)), Color("4e8c4c"))
			draw_rect(Rect2(pos + Vector2(-9, -12), Vector2(7, 5)), Color("75a954"))

func _draw_crate(pos: Vector2) -> void:
	draw_rect(Rect2(pos + Vector2(0, 5), Vector2(64, 30)), Color("27283a"))
	draw_rect(Rect2(pos + Vector2(3, 0), Vector2(58, 29)), Color("875738"))
	draw_rect(Rect2(pos + Vector2(6, 3), Vector2(52, 4)), Color("b77c4c"))
	draw_rect(Rect2(pos + Vector2(28, 3), Vector2(6, 23)), Color("593c3e"))
	draw_rect(Rect2(pos + Vector2(4, 24), Vector2(56, 5)), Color("5d4241"))
	draw_rect(Rect2(pos + Vector2(24, 10), Vector2(16, 7)), Color("d39a55"))

func _draw_wall_tile(pos: Vector2, seed_value: float) -> void:
	draw_rect(Rect2(pos, Vector2(32, 32)), Color("29283f"))
	draw_rect(Rect2(pos + Vector2(2, 2), Vector2(28, 27)), Color("515367"))
	draw_rect(Rect2(pos + Vector2(4, 4), Vector2(24, 4)), Color("797d8d"))
	draw_rect(Rect2(pos + Vector2(5 + int(seed_value) % 12, 12), Vector2(8, 3)), Color("666b7b"))
	draw_rect(Rect2(pos + Vector2(3, 25), Vector2(26, 3)), Color("33334c"))
	if int(seed_value) % 3 == 0:
		draw_rect(Rect2(pos + Vector2(7, 19), Vector2(7, 4)), Color("598c4a"))
