extends Node2D
## Hand-placed landmarks layered over the procedural biomes: ruins, abandoned structures,
## the cave ridge, monster lairs, the Hollow Altar and the Moonwell.

const Biomes := preload("res://scripts/biomes.gd")
const PixelTexture := preload("res://scripts/pixel_texture.gd")

var body: StaticBody2D
var time := 0.0
var ruin_walls: Array[Rect2] = []
var season_index := 0
var weather := "clear"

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
	_add_secret_mechanisms()
	queue_redraw()

func _add_secret_mechanisms() -> void:
	var secrets := {
		"forgotten_observatory": Biomes.poi_world("forgotten_observatory"),
		"sunken_vault": Biomes.poi_world("sunken_vault"),
		"witch_garden": Biomes.poi_world("witch_garden"),
		"ranger_camp": Biomes.poi_world("ranger_camp"),
		"skyfall_spire": Biomes.poi_world("skyfall_spire"),
	}
	for id in secrets.keys():
		var station := Area2D.new()
		station.position = secrets[id]
		station.set_meta("kind", &"secret_mechanism")
		station.set_meta("secret_id", id)
		station.set_meta("title", id.replace("_", " ").to_upper())
		station.add_to_group("stations")
		station.collision_layer = 0
		station.collision_mask = 0
		add_child(station)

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
	_draw_ambient_foliage()
	for rect in ruin_walls: _draw_ruin_wall(rect)
	_draw_cabin(Biomes.poi_world("abandoned_cabin"))
	_draw_tower(Biomes.poi_world("watchtower"))
	_draw_mine(Biomes.poi_world("old_mine"))
	_draw_altar(Biomes.poi_world("ruins_altar"))
	_draw_moonwell(Biomes.poi_world("moonwell"))
	for id in ["rootmaw_lair", "crag_lair", "bog_lair"]: _draw_lair(Biomes.poi_world(id), id)
	_draw_secret_sites()
	_draw_frontier_landmarks()

func _draw_frontier_landmarks() -> void:
	var dunes := Biomes.poi_world("glass_dunes")
	for i in 7:
		var x := float(i - 3) * 34.0
		draw_colored_polygon(PackedVector2Array([
			dunes + Vector2(x - 20, 20), dunes + Vector2(x - 2, -24 - float(i % 3) * 8.0),
			dunes + Vector2(x + 5, 18)
		]), Color("86e7d8") if i % 2 == 0 else Color("d8b66d"))
	draw_rect(Rect2(dunes + Vector2(-118, 48), Vector2(236, 5)), Color("e6c982", 0.6))
	draw_rect(Rect2(dunes + Vector2(-84, 62), Vector2(168, 4)), Color("f0d99d", 0.5))

	var peak := Biomes.poi_world("tumblepeak")
	for i in 5:
		var x := float(i - 2) * 54.0
		var height := 82.0 + float((i * 17) % 4) * 16.0
		draw_colored_polygon(PackedVector2Array([
			peak + Vector2(x - 48, 48), peak + Vector2(x, -height),
			peak + Vector2(x + 54, 48)
		]), Color("514e5b") if i % 2 == 0 else Color("686472"))
		draw_colored_polygon(PackedVector2Array([
			peak + Vector2(x - 14, -height + 28), peak + Vector2(x, -height),
			peak + Vector2(x + 16, -height + 29)
		]), Color("d9d4df"))
	draw_rect(Rect2(peak + Vector2(-22, 20), Vector2(44, 30)), Color("8f6c52"))

	var lake := Biomes.poi_world("snowbell_lake")
	var lake_points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		lake_points.append(lake + Vector2(cos(angle) * 142.0, sin(angle) * 82.0))
	draw_colored_polygon(lake_points, Color("dcebf0"))
	var water_points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		water_points.append(lake + Vector2(cos(angle) * 112.0, sin(angle) * 57.0))
	draw_colored_polygon(water_points, Color("7fb2c7"))
	for i in 5:
		draw_rect(Rect2(lake + Vector2(-66.0 + i * 31.0, -8.0 + float(i % 2) * 21.0), Vector2(18, 3)), Color("dffaff", 0.72))

	var grove := Biomes.poi_world("bellcap_grove")
	for i in 9:
		var angle := TAU * float(i) / 9.0
		var p := grove + Vector2(cos(angle) * (65.0 + float(i % 3) * 16.0), sin(angle) * 45.0)
		var size := 18.0 + float(i % 3) * 5.0
		draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 24)), Color("d8c6ae"))
		draw_rect(Rect2(p + Vector2(-size, -10), Vector2(size * 2.0, 15)), Color("412b49"))
		draw_rect(Rect2(p + Vector2(-size + 3, -15), Vector2(size * 2.0 - 6, 12)), Color("dc83bd") if i % 2 == 0 else Color("7de0be"))
		draw_rect(Rect2(p + Vector2(-size * 0.45, -12), Vector2(4, 4)), Color("fff0c1"))
		draw_rect(Rect2(p + Vector2(size * 0.25, -8), Vector2(4, 4)), Color("fff0c1"))

	var spire := Biomes.poi_world("skyfall_spire")
	draw_colored_polygon(PackedVector2Array([
		spire + Vector2(-80, 10), spire + Vector2(-36, -4), spire + Vector2(5, 7),
		spire + Vector2(50, -8), spire + Vector2(88, 14), spire + Vector2(40, 35),
		spire + Vector2(-30, 32)
	]), Color("65568e"))
	draw_colored_polygon(PackedVector2Array([
		spire + Vector2(-34, -4), spire + Vector2(-12, 72), spire + Vector2(0, 104),
		spire + Vector2(17, 64), spire + Vector2(39, 3)
	]), Color("b9a2d8"))
	draw_rect(Rect2(spire + Vector2(-10, 8), Vector2(20, 9)), Color("8df4ff", 0.8 + sin(time * 2.0) * 0.15))

func set_atmosphere(season: int, weather_name: String) -> void:
	season_index = clampi(season, 0, 3)
	weather = weather_name
	queue_redraw()

func _draw_secret_sites() -> void:
	var observatory := Biomes.poi_world("forgotten_observatory")
	draw_rect(Rect2(observatory + Vector2(-48,-38),Vector2(96,76)),Color("29283d"))
	draw_rect(Rect2(observatory + Vector2(-42,-32),Vector2(84,64)),Color("4b4b61"))
	draw_rect(Rect2(observatory + Vector2(-34,-24),Vector2(68,48)),Color("77778c"))
	for i in 5:
		var angle := TAU * float(i) / 5.0
		draw_rect(Rect2(observatory + Vector2(cos(angle)*28.0,sin(angle)*18.0)-Vector2(3,3),Vector2(6,6)),Color("8df4ff",0.8))
	draw_rect(Rect2(observatory + Vector2(-6,-6),Vector2(12,12)),Color("ffe27a"))

	var vault := Biomes.poi_world("sunken_vault")
	draw_rect(Rect2(vault + Vector2(-52,-34),Vector2(104,68)),Color("29283d"))
	draw_rect(Rect2(vault + Vector2(-46,-28),Vector2(92,56)),Color("5f5e56"))
	draw_rect(Rect2(vault + Vector2(-30,-18),Vector2(60,36)),Color("353441"))
	draw_rect(Rect2(vault + Vector2(-10,-10),Vector2(20,20)),Color("e7cf7a"))
	draw_rect(Rect2(vault + Vector2(-4,-4),Vector2(8,8)),Color("2b2033"))

	var garden := Biomes.poi_world("witch_garden")
	draw_rect(Rect2(garden + Vector2(-44,-36),Vector2(88,72)),Color("352f3f"))
	PixelTexture.scatter(self,Rect2(garden + Vector2(-38,-30),Vector2(76,60)),9931,18,Color("b06bd8",0.38),Color("4f3a55",0.42))
	for i in 8:
		var p := garden + Vector2(cos(TAU*float(i)/8.0)*30.0,sin(TAU*float(i)/8.0)*22.0)
		draw_rect(Rect2(p + Vector2(-3,-6),Vector2(6,12)),Color("d37bff"))
		draw_rect(Rect2(p + Vector2(-5,-9),Vector2(10,5)),Color("7ef0d2"))

	var camp := Biomes.poi_world("ranger_camp")
	draw_rect(Rect2(camp + Vector2(-52,-38),Vector2(104,76)),Color("2b2935"))
	draw_colored_polygon(PackedVector2Array([camp+Vector2(-44,-26),camp+Vector2(0,-58),camp+Vector2(44,-26),camp+Vector2(28,24),camp+Vector2(-28,24)]),Color("6f7d55"))
	draw_rect(Rect2(camp + Vector2(-12,-12),Vector2(24,36)),Color("3a302f"))
	draw_rect(Rect2(camp + Vector2(-4,-4),Vector2(8,8)),Color("ffb45d"))

func _draw_ambient_foliage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1904 + season_index * 101
	for i in 72:
		var p := Vector2(rng.randf_range(120.0, Biomes.WORLD_SIZE.x - 120.0), rng.randf_range(100.0, Biomes.WORLD_SIZE.y - 100.0))
		if p.distance_to(Biomes.poi_world("village")) < 260.0: continue
		var biome := Biomes.biome_at(p)
		if biome not in ["forest", "grassland", "ruins", "gloomfen"]: continue
		var sway := sin(time * (1.2 + float(i % 5) * 0.08) + float(i)) * (1.5 if weather == "clear" else 3.0)
		var palette := [Color("78b85a"), Color("6da95a"), Color("e0b45c"), Color("a9c0cf")]
		var grass: Color = palette[season_index]
		if biome == "gloomfen": grass = grass.darkened(0.35)
		draw_rect(Rect2(p + Vector2(sway - 1.0, -5.0), Vector2(2.0, 7.0)), grass.darkened(0.2))
		draw_rect(Rect2(p + Vector2(sway + 2.0, -8.0), Vector2(2.0, 10.0)), grass)
		draw_rect(Rect2(p + Vector2(sway + 5.0, -4.0), Vector2(2.0, 6.0)), grass.darkened(0.1))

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
