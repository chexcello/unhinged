extends Node2D

const ResourceNodeScript := preload("res://scripts/resource_node.gd")
const Biomes := preload("res://scripts/biomes.gd")

const TILE := 32
const WORLD_SIZE := Vector2i(7168, 5376)
const WORLD_SCALE := Vector2(4096.0 / 2880.0, 3072.0 / 1920.0)
const TREASURE_SITES := [
	Vector2(360, 320), Vector2(2520, 340), Vector2(360, 1580), Vector2(2520, 1580),
	Vector2(1440, 280), Vector2(1440, 1640), Vector2(700, 960), Vector2(2180, 960),
	Vector2(2380, 980), Vector2(1270,400),
	# Phase 3 hidden caches.
	Vector2(2790, 840), Vector2(170, 1840), Vector2(2790, 140), Vector2(150, 130), Vector2(2790, 1850)
]
## Obstacle mix per biome: [kind, weight]. Every kind is a gatherable resource node.
const BIOME_MIX := {
	"grassland": [["tree", 5], ["stone", 3], ["bush", 4], ["crate", 1]],
	"forest": [["tree", 9], ["bush", 4], ["mushroom", 2], ["stone", 1]],
	"mines": [["stone", 4], ["coal", 4], ["copper", 4], ["iron", 2], ["gold", 1]],
	"caves": [["stone", 3], ["iron", 3], ["gold", 2], ["glowcap", 2], ["coal", 2], ["moonstone", 1]],
	"ruins": [["crate", 4], ["relic", 3], ["stone", 3], ["bush", 2]],
	"gloomfen": [["deadtree", 5], ["bush", 3], ["mushroom", 3], ["stone", 1]],
	"desert": [["stone", 4], ["gold", 2], ["crystal", 2], ["deadtree", 3], ["bush", 1]],
	"highlands": [["stone", 5], ["iron", 3], ["gold", 2], ["crystal", 1]],
	"frostlands": [["stone", 3], ["iron", 2], ["moonstone", 2], ["mushroom", 2], ["bush", 1]],
	"mushroom_wilds": [["mushroom", 4], ["glowcap", 4], ["deadtree", 2], ["crystal", 1]],
	"unhinged_reach": [["relic", 3], ["crystal", 3], ["crate", 2], ["deadtree", 1]],
}
const BIOME_FILL := {"grassland": 0.30, "forest": 0.58, "mines": 0.5, "caves": 0.5, "ruins": 0.42, "gloomfen": 0.42, "desert": 0.24, "highlands": 0.34, "frostlands": 0.28, "mushroom_wilds": 0.38, "unhinged_reach": 0.2}

var obstacles: Array[Dictionary] = []
var decoration_seed := 49173

func _ready() -> void:
	z_index = -10
	_build_obstacles()
	_build_collisions()
	_build_gatherables()
	queue_redraw()

func _build_gatherables() -> void:
	for obstacle in obstacles:
		if obstacle.kind in ["shrub"]: continue
		var node := Node2D.new()
		node.set_script(ResourceNodeScript)
		node.call("configure", "stone" if obstacle.kind == "boulder" else obstacle.kind)
		node.position = obstacle.position
		node.z_as_relative = false
		node.z_index = 0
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
			var biome := Biomes.biome_at(center)
			var ground: Array = Biomes.GROUND.get(biome, Biomes.GROUND.grassland)
			var base: Color = ground[0] if hash_value > 2 else ground[1]
			var detail_seed: int = abs((tile_x * 374761393 + tile_y * 668265263 + tile_x * tile_y * 1442695041) % 2147483647)
			if path and biome == "caves":
				base = Color("4c4658") if hash_value > 2 else Color("443f51")
			elif path:
				base = Color("bd8c57") if hash_value > 2 else Color("b08050")
			elif ruin:
				base = Color("646577") if hash_value > 2 else Color("5b5c6e")
			draw_rect(Rect2(x, y, TILE, TILE), base)
			if ruin:
				draw_rect(Rect2(x + 2, y + 2, 28, 3), Color("858393"))
				draw_rect(Rect2(x + 4, y + 26, 20, 2), Color("45495c"))
			elif not path and biome != "grassland":
				_draw_biome_detail(biome, x, y, hash_value)
			elif hash_value == 0:
				draw_rect(Rect2(x + 7, y + 8, 3, 3), Color("74a94f"))
				draw_rect(Rect2(x + 22, y + 20, 3, 3), Color("315f3e"))
			elif hash_value == 4:
				draw_rect(Rect2(x + 13, y + 22, 4, 2), Color("5b9149"))
			elif hash_value == 1:
				draw_rect(Rect2(x + 8, y + 19, 3, 7), Color("6bb457"))
				draw_rect(Rect2(x + 18, y + 13, 3, 8), Color("79bd5c"))
			_draw_surface_speckles(biome, x, y, path, detail_seed)
	# Distant clearings get small flower marks, keeping the grass from becoming a flat carpet.
	for i in 480:
		var flower := Vector2(rng.randi_range(70, WORLD_SIZE.x - 70), rng.randi_range(70, WORLD_SIZE.y - 70))
		if _on_path(flower): continue
		if Biomes.biome_at(flower) in ["caves", "mines", "gloomfen", "desert", "highlands", "frostlands", "unhinged_reach"]: continue
		var color := Color("f280a3") if i % 3 == 0 else (Color("f5e28a") if i % 3 == 1 else Color("d9a5f4"))
		draw_rect(Rect2(flower + Vector2(-3, 0), Vector2(7, 3)), color)
		draw_rect(Rect2(flower + Vector2(0, -3), Vector2(3, 8)), color)
		draw_rect(Rect2(flower + Vector2(0, 0), Vector2(2, 2)), Color("fff1a0"))
	# Chunky original obstacles cast simple pixel shadows and match their colliders.
	for obstacle in obstacles:
		if obstacle.kind in ["shrub"]: _draw_obstacle(obstacle)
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
	var cave_walls: Array[Rect2] = Biomes.cave_wall_rects()
	for y in range(160, WORLD_SIZE.y - 120, 128):
		for x in range(160, WORLD_SIZE.x - 120, 128):
			var jitter := Vector2(rng.randi_range(-30, 30), rng.randi_range(-26, 26))
			var point := Vector2(x, y) + jitter
			var base_point: Vector2 = point / WORLD_SCALE
			var roll := rng.randf()
			var pick_roll := rng.randf()
			if base_point.distance_to(Vector2(1440, 960)) < 420.0 or _on_path(point): continue
			if _blocked_by_feature(base_point, point, cave_walls): continue
			var biome := Biomes.biome_at(point)
			if roll > float(BIOME_FILL.get(biome, 0.3)): continue
			var kind := _pick_kind(biome, pick_roll, base_point)
			obstacles.append({"position": point, "kind": kind, "size": Vector2(50, 38), "collider_offset": Vector2.ZERO})
	# Rare resource locations get guaranteed clusters.
	var grove: Vector2 = Biomes.poi("ancient_grove").at
	for i in 7:
		var angle := TAU * float(i) / 7.0
		obstacles.append({"position": (grove + Vector2.RIGHT.rotated(angle) * 95.0) * WORLD_SCALE, "kind": "elderwood", "size": Vector2(30, 44), "collider_offset": Vector2.ZERO})
	var grotto: Vector2 = Biomes.poi("crystal_grotto").at
	for i in 6:
		var angle := TAU * float(i) / 6.0 + 0.3
		obstacles.append({"position": (grotto + Vector2.RIGHT.rotated(angle) * 70.0) * WORLD_SCALE, "kind": "crystal" if i % 2 == 0 else "moonstone", "size": Vector2(50, 38), "collider_offset": Vector2.ZERO})
	# Guarantee glowcap mushrooms inside the Hollow Caves alongside the crystal grotto.
	for offset in [Vector2(-120, -40), Vector2(-105, 80), Vector2(-60, 155), Vector2(40, 260)]:
		obstacles.append({"position": (grotto + offset) * WORLD_SCALE, "kind": "glowcap", "size": Vector2(30, 30), "collider_offset": Vector2.ZERO})
	var mine: Vector2 = Biomes.poi("old_mine").at
	for offset in [Vector2(-110, 40), Vector2(110, 40), Vector2(-60, 95), Vector2(70, 100)]:
		obstacles.append({"position": (mine + offset) * WORLD_SCALE, "kind": "gold" if offset.x > 0 else "iron", "size": Vector2(50, 38), "collider_offset": Vector2.ZERO})
	for poi_id in ["glass_dunes", "tumblepeak", "snowbell_lake", "bellcap_grove", "skyfall_spire"]:
		var site: Vector2 = Biomes.poi(poi_id).at
		var deposits := ["crystal", "gold"] if poi_id == "glass_dunes" else (["iron", "gold"] if poi_id == "tumblepeak" else (["moonstone", "glowcap"] if poi_id == "snowbell_lake" else (["glowcap", "mushroom"] if poi_id == "bellcap_grove" else ["relic", "crystal"])))
		for i in deposits.size():
			var angle := TAU * float(i) / float(deposits.size())
			obstacles.append({"position": (site + Vector2.RIGHT.rotated(angle) * 92.0) * WORLD_SCALE, "kind": deposits[i], "size": Vector2(42, 34), "collider_offset": Vector2.ZERO})

func _pick_kind(biome: String, roll: float, base_point: Vector2) -> String:
	var mix: Array = BIOME_MIX.get(biome, BIOME_MIX.grassland)
	var total := 0.0
	for entry in mix: total += float(entry[1])
	var pick := roll * total
	for entry in mix:
		pick -= float(entry[1])
		if pick <= 0.0:
			# Deeper into the mines (further north-east) ores get richer.
			if biome == "mines" and str(entry[0]) == "stone" and base_point.x > 2450.0: return "iron"
			return str(entry[0])
	return str(mix[0][0])

func _blocked_by_feature(base_point: Vector2, world_point: Vector2, cave_walls: Array[Rect2]) -> bool:
	for cache_position in TREASURE_SITES:
		if base_point.distance_to(cache_position) < 92.0: return true
	for entry in Biomes.POIS:
		var keep_clear: float = float(entry.radius) * (0.65 if entry.kind in ["lair", "rare"] else 1.0)
		if entry.kind == "lake": continue
		if base_point.distance_to(entry.at) < keep_clear: return true
	for rect in cave_walls:
		if rect.grow(48.0).has_point(world_point): return true
	# Keep the shoreline of the river and ponds walkable (using each pond's real radius + margin).
	if absf(base_point.y - Biomes.river_y(clampf(base_point.x, 220.0, 2710.0))) < 90.0 and base_point.x > 180.0 and base_point.x < 2740.0: return true
	var pond_specs := [
		[Vector2(560, 1180), Vector2(150, 92)],
		[Vector2(2310, 1220), Vector2(180, 112)],
		[Vector2(900, 420), Vector2(104, 72)],
		[Vector2(260, 1220), Vector2(104, 68)],
		[Vector2(940, 1470), Vector2(132, 84)],
		[Vector2(1960, 310), Vector2(126, 76)],
		[Vector2(2690, 1320), Vector2(112, 74)],
		[Vector2(670, 420), Vector2(76, 50)],
		[Vector2(1980, 1510), Vector2(104, 66)],
		[Vector2(2700, 1060), Vector2(64, 44)],
	]
	for spec in pond_specs:
		var delta: Vector2 = base_point - spec[0]
		var rx: float = spec[1].x + 36.0
		var ry: float = spec[1].y + 36.0
		if (delta.x * delta.x) / (rx * rx) + (delta.y * delta.y) / (ry * ry) < 1.0:
			return true
	return false

func _draw_biome_detail(biome: String, x: int, y: int, hash_value: int) -> void:
	match biome:
		"forest":
			if hash_value == 0: draw_rect(Rect2(x + 6, y + 9, 6, 3), Color("244c2f"))
			elif hash_value == 3: draw_rect(Rect2(x + 18, y + 15, 4, 8), Color("4e8546"))
			elif hash_value == 6: draw_rect(Rect2(x + 10, y + 22, 7, 2), Color("6a4b39"))
		"mines":
			if hash_value == 0: draw_rect(Rect2(x + 8, y + 10, 6, 4), Color("5a4e46"))
			elif hash_value == 5: draw_rect(Rect2(x + 19, y + 20, 4, 3), Color("a08d78"))
			elif hash_value == 8: draw_rect(Rect2(x + 4, y + 25, 9, 2), Color("3f3836"))
		"caves":
			if hash_value == 0: draw_rect(Rect2(x + 9, y + 9, 5, 5), Color("2a2738"))
			elif hash_value == 4: draw_rect(Rect2(x + 20, y + 17, 3, 3), Color("6ee7cf", 0.55))
			elif hash_value == 7: draw_rect(Rect2(x + 5, y + 24, 12, 2), Color("514c66"))
		"ruins":
			if hash_value == 0: draw_rect(Rect2(x + 3, y + 3, 26, 3), Color("8a8b76"))
			elif hash_value == 2: draw_rect(Rect2(x + 12, y + 14, 8, 8), Color("7d8770"))
			elif hash_value == 9: draw_rect(Rect2(x + 6, y + 20, 5, 5), Color("4f7a45"))
		"gloomfen":
			if hash_value == 0: draw_rect(Rect2(x + 5, y + 8, 14, 6), Color("2e3f4a"))
			elif hash_value == 3: draw_rect(Rect2(x + 20, y + 18, 3, 6), Color("5b6b45"))
			elif hash_value == 6: draw_rect(Rect2(x + 9, y + 24, 4, 3), Color("8b6fa6", 0.6))
		"desert":
			if hash_value == 0: draw_rect(Rect2(x + 3, y + 8, 18, 3), Color("e2be79"))
			elif hash_value == 4: draw_rect(Rect2(x + 18, y + 20, 7, 3), Color("9b714d"))
			elif hash_value == 7: draw_rect(Rect2(x + 8, y + 25, 4, 2), Color("d9b675"))
		"highlands":
			if hash_value == 0: draw_rect(Rect2(x + 5, y + 4, 20, 4), Color("97929c"))
			elif hash_value == 4: draw_rect(Rect2(x + 10, y + 17, 7, 9), Color("514e5b"))
			elif hash_value == 8: draw_rect(Rect2(x + 22, y + 24, 5, 3), Color("b18c68"))
		"frostlands":
			if hash_value == 0: draw_rect(Rect2(x + 5, y + 5, 20, 3), Color("e0f0f3"))
			elif hash_value == 4: draw_rect(Rect2(x + 11, y + 16, 9, 3), Color("7198ae"))
			elif hash_value == 8: draw_rect(Rect2(x + 6, y + 25, 4, 3), Color("d4e4ea"))
		"mushroom_wilds":
			if hash_value == 0: draw_rect(Rect2(x + 7, y + 5, 7, 5), Color("d17bd2"))
			elif hash_value == 4: draw_rect(Rect2(x + 20, y + 19, 5, 5), Color("86e1c4"))
			elif hash_value == 8: draw_rect(Rect2(x + 4, y + 26, 10, 2), Color("b68b63"))
		"unhinged_reach":
			if hash_value == 0: draw_rect(Rect2(x + 5, y + 6, 5, 16), Color("a99be6"))
			elif hash_value == 4: draw_rect(Rect2(x + 19, y + 14, 7, 7), Color("8df4ff"))
			elif hash_value == 8: draw_rect(Rect2(x + 8, y + 26, 12, 2), Color("c594e5"))

func _draw_surface_speckles(biome: String, x: int, y: int, path: bool, seed_value: int) -> void:
	var mark_count := 1 + seed_value % 2
	for mark in mark_count:
		var n: int = (seed_value + mark * 104729 + x * 31 + y * 17) % 2147483647
		var px: int = x + 3 + n % 26
		var py: int = y + 3 + (n / 17) % 26
		var width: int = 2 + (n / 7) % 5
		var height: int = 2 + (n / 13) % 3
		if path:
			var pebble := Color("d2a66c") if n % 3 == 0 else Color("956b48")
			draw_rect(Rect2(px, py, width + 2, 2), pebble)
			if n % 4 == 0: draw_rect(Rect2(px + 2, py + 2, 3, 2), Color("7b5b43"))
			continue
		match biome:
			"grassland":
				if n % 13 == 0:
					var petal := Color("f5d875") if n % 2 == 0 else Color("f08aab")
					draw_rect(Rect2(px, py + 2, 5, 2), petal)
					draw_rect(Rect2(px + 2, py, 2, 6), petal)
					draw_rect(Rect2(px + 2, py + 2, 2, 2), Color("fff0a0"))
				else:
					draw_rect(Rect2(px, py, width, height), Color("67a953") if n % 2 == 0 else Color("397940"))
					if n % 3 == 0: draw_rect(Rect2(px + 2, py - 2, 2, 5), Color("79bd5c"))
			"forest":
				draw_rect(Rect2(px, py, width + 1, height), Color("284f35") if n % 2 == 0 else Color("4a8246"))
				if n % 3 == 0: draw_rect(Rect2(px + 2, py + 2, 3, 2), Color("b3784d"))
			"mines":
				draw_rect(Rect2(px, py, width + 1, height), Color("5d5148") if n % 2 == 0 else Color("a08c73"))
				if n % 4 == 0: draw_rect(Rect2(px + 1, py + 2, 2, 2), Color("c49b68"))
			"caves":
				draw_rect(Rect2(px, py, width, height), Color("29283d") if n % 2 == 0 else Color("5d5872"))
				if n % 9 == 0: draw_rect(Rect2(px + 2, py, 2, 3), Color("78e6d1"))
			"ruins":
				draw_rect(Rect2(px, py, width, height), Color("4d6848") if n % 2 == 0 else Color("858166"))
				if n % 5 == 0: draw_rect(Rect2(px + 2, py + 2, 3, 2), Color("d0ae68"))
			"gloomfen":
				draw_rect(Rect2(px, py, width + 1, height + 1), Color("2d3f3d") if n % 2 == 0 else Color("596646"))
				if n % 7 == 0: draw_rect(Rect2(px + 2, py, 2, 2), Color("9bd98a"))
			"desert":
				draw_rect(Rect2(px, py, width + 1, height), Color("b48552") if n % 2 == 0 else Color("dfbd7d"))
				if n % 7 == 0: draw_rect(Rect2(px + 2, py, 2, 3), Color("edd28d"))
			"highlands":
				draw_rect(Rect2(px, py, width + 1, height), Color("514e5b") if n % 2 == 0 else Color("96919c"))
				if n % 5 == 0: draw_rect(Rect2(px + 1, py + 1, 3, 2), Color("c18e62"))
			"frostlands":
				draw_rect(Rect2(px, py, width + 1, height), Color("7c9aaa") if n % 2 == 0 else Color("d1e2e8"))
				if n % 4 == 0: draw_rect(Rect2(px + 2, py, 2, 2), Color("f1f8f8"))
			"mushroom_wilds":
				draw_rect(Rect2(px, py, width + 1, height), Color("4a3c55") if n % 2 == 0 else Color("936b8e"))
				if n % 5 == 0: draw_rect(Rect2(px + 2, py + 1, 3, 3), Color("b5e3b2"))
			"unhinged_reach":
				draw_rect(Rect2(px, py, width + 1, height), Color("383253") if n % 2 == 0 else Color("78669d"))
				if n % 3 == 0: draw_rect(Rect2(px + 2, py, 2, 3), Color("d0b4ff"))

func _build_collisions() -> void:
	var walls := get_node("Walls") as StaticBody2D
	_add_collision(walls, Vector2(WORLD_SIZE.x, 32), Vector2(WORLD_SIZE.x * 0.5, 16))
	_add_collision(walls, Vector2(WORLD_SIZE.x, 32), Vector2(WORLD_SIZE.x * 0.5, WORLD_SIZE.y - 16))
	_add_collision(walls, Vector2(32, WORLD_SIZE.y), Vector2(16, WORLD_SIZE.y * 0.5))
	_add_collision(walls, Vector2(32, WORLD_SIZE.y), Vector2(WORLD_SIZE.x - 16, WORLD_SIZE.y * 0.5))
	for obstacle in obstacles:
		if obstacle.kind != "shrub": continue
		_add_collision(walls, obstacle.size, obstacle.position + obstacle.collider_offset)
	for rect in Biomes.cave_wall_rects():
		_add_collision(walls, rect.size, rect.get_center())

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
