extends Node2D

var cooking_time := 0.0
var cooking_duration := 1.0
var cooking_clock := 0.0
var home_level := 1
var upgrade_stations: Array[Node] = []

func set_home_level(level: int) -> void:
	home_level = level
	for node in upgrade_stations:
		if is_instance_valid(node):
			node.remove_from_group("stations")
			node.queue_free()
	upgrade_stations.clear()
	if home_level >= 2: upgrade_stations.append(_add_station(&"home_chest", Vector2(-150, 150), "PANTRY CHEST"))
	if home_level >= 3:
		upgrade_stations.append(_add_station(&"forge", Vector2(110, 150), "HOME FURNACE"))
		upgrade_stations.append(_add_station(&"anvil", Vector2(-40, 200), "HOME ANVIL"))
	queue_redraw()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	add_to_group("home_interior")
	_add_station(&"bed", Vector2(-280, -112), "BED")
	_add_station(&"bench", Vector2(190, -150), "WORKBENCH")
	_add_station(&"cooker", Vector2(280, 90), "COOKER")
	_add_station(&"door", Vector2(0, 236), "FRONT DOOR")
	var walls := StaticBody2D.new()
	walls.collision_layer = 4
	walls.collision_mask = 1
	add_child(walls)
	for spec in [{"size":Vector2(780,24),"at":Vector2(0,-270)},{"size":Vector2(24,540),"at":Vector2(-390,0)},{"size":Vector2(24,540),"at":Vector2(390,0)},{"size":Vector2(780,24),"at":Vector2(0,270)}]:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = spec.size
		collider.position = spec.at
		collider.shape = shape
		walls.add_child(collider)
	queue_redraw()

func start_cooking(duration: float) -> void:
	cooking_duration = maxf(duration, 0.1)
	cooking_time = cooking_duration
	cooking_clock = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if cooking_time <= 0.0: return
	cooking_time = maxf(0.0, cooking_time - delta)
	cooking_clock += delta
	queue_redraw()

func _add_station(kind: StringName, at: Vector2, title: String) -> Area2D:
	var station := Area2D.new()
	station.position = at
	station.set_meta("kind", kind)
	station.set_meta("title", title)
	station.add_to_group("stations")
	station.collision_layer = 0
	station.collision_mask = 0
	add_child(station)
	return station

func _draw() -> void:
	draw_rect(Rect2(-390,-270,780,540),Color("392d3a"))
	draw_rect(Rect2(-366,-246,732,492),Color("a37b58"))
	for y in range(-230,240,24):
		draw_rect(Rect2(-354,y,708,3),Color("bc9365"))
	for x in range(-336,360,72):
		draw_rect(Rect2(x,-234,3,468),Color("866044"))
	# Warm rugs, bed, shelves, plants, dining table and a large hearth make the inside read as a full room.
	draw_rect(Rect2(-344,-222,212,150),Color("563e55"))
	draw_rect(Rect2(-334,-212,192,130),Color("b6697d"))
	draw_rect(Rect2(-318,-194,160,94),Color("d89a9a"))
	draw_rect(Rect2(-312,-186,68,44),Color("f1d8bd"))
	draw_rect(Rect2(-306,-178,55,31),Color("718c9a"))
	draw_rect(Rect2(-350,78,100,112),Color("4e3a3d"))
	draw_rect(Rect2(-342,88,84,95),Color("704a3c"))
	for i in 4:
		draw_rect(Rect2(-334+i*20,102,12,14),[Color("e9bf67"),Color("78af77"),Color("cf7e8d"),Color("7f9ed1")][i])
	# Workbench and tool wall.
	draw_rect(Rect2(126,-212,202,118),Color("543a3b"))
	draw_rect(Rect2(116,-222,222,16),Color("bd8551"))
	draw_rect(Rect2(143,-246,165,24),Color("473542"))
	draw_rect(Rect2(158,-240,34,14),Color("d5bd85"))
	draw_rect(Rect2(210,-240,35,14),Color("819aa3"))
	draw_rect(Rect2(263,-240,29,14),Color("db8852"))
	# Cooker hearth, warm fire, kettle and chimney.
	draw_rect(Rect2(202,42,158,130),Color("514250"))
	draw_rect(Rect2(218,58,126,98),Color("77747d"))
	draw_rect(Rect2(240,78,83,62),Color("28283a"))
	var flame_height := 13.0 + absf(sin(cooking_clock * 14.0)) * (15.0 if cooking_time > 0.0 else 5.0)
	draw_rect(Rect2(254,132-flame_height,54,flame_height),Color("ff874d"))
	draw_rect(Rect2(265,130-flame_height*0.7,32,flame_height*0.68),Color("ffd06b"))
	draw_rect(Rect2(274,128-flame_height*0.45,16,flame_height*0.42),Color("fff0a3"))
	draw_rect(Rect2(268,86,28,21),Color("ffe19a"))
	if cooking_time > 0.0:
		var steam_y := 75.0 - fposmod(cooking_clock * 17.0, 24.0)
		draw_rect(Rect2(278,steam_y,5,5),Color("e9f3df",0.75))
		draw_rect(Rect2(290,steam_y+8.0,4,4),Color("e9f3df",0.55))
		var progress := 1.0 - cooking_time / cooking_duration
		draw_rect(Rect2(248,148,52,4),Color("30283b"))
		draw_rect(Rect2(249,149,50.0*progress,2),Color("ffe19a"))
	# Dining nook, shelves, windows and houseplants.
	draw_rect(Rect2(-62,-36,136,86),Color("5c413a"))
	draw_rect(Rect2(-52,-26,116,66),Color("ba8553"))
	draw_rect(Rect2(-30,-6,74,28),Color("e4bc79"))
	draw_rect(Rect2(-20,-16,54,11),Color("f5dfac"))
	draw_rect(Rect2(48,-17,17,35),Color("f0eee3"))
	draw_rect(Rect2(54,-12,5,24),Color("78a9bb"))
	draw_rect(Rect2(-352,-202,78,48),Color("343248"))
	draw_rect(Rect2(-346,-196,66,36),Color("f0c477"))
	draw_rect(Rect2(276,-202,74,48),Color("343248"))
	draw_rect(Rect2(282,-196,62,36),Color("f0c477"))
	for at in [Vector2(-318,208),Vector2(-170,194),Vector2(116,208),Vector2(326,-82)]:
		draw_rect(Rect2(at+Vector2(-19,2),Vector2(38,25)),Color("985f4d"))
		draw_rect(Rect2(at+Vector2(-24,-21),Vector2(48,29)),Color("438657"))
		draw_rect(Rect2(at+Vector2(-14,-30),Vector2(26,15)),Color("70ad65"))
	draw_rect(Rect2(-68,258,136,15),Color("d9ae72"))
	if home_level >= 2:
		# Pantry chest and bookshelf from the cottage extension.
		draw_rect(Rect2(-172,136,44,30),Color("302440"))
		draw_rect(Rect2(-170,132,40,28),Color("a76a3f"))
		draw_rect(Rect2(-170,133,40,6),Color("e3a74f"))
		draw_rect(Rect2(-154,133,8,20),Color("f5d178"))
		draw_rect(Rect2(-250,-60,70,100),Color("4e3a3d"))
		for i in 3:
			for j in 4: draw_rect(Rect2(-244+j*16,-52+i*32,12,24),[Color("e9bf67"),Color("78af77"),Color("cf7e8d"),Color("7f9ed1")][(i+j)%4])
	if home_level >= 3:
		draw_rect(Rect2(84,124,56,52),Color("514250"))
		draw_rect(Rect2(94,140,36,26),Color("28283a"))
		draw_rect(Rect2(100,150,24,14),Color("ff874d"))
		draw_rect(Rect2(-64,192,48,14),Color("5d5f73"))
		draw_rect(Rect2(-64,190,48,4),Color("9a9cad"))
		draw_rect(Rect2(-48,204,16,10),Color("44465a"))
	draw_rect(Rect2(-52,263,104,4),Color("ffe3a4"))
