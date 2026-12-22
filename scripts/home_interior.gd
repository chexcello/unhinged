extends Node2D

const PixelTexture := preload("res://scripts/pixel_texture.gd")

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
	PixelTexture.scatter(self, Rect2(-350,-230,700,460), 3001, 170, Color("e2b984",0.16), Color("61443a",0.22))
	for row in 10:
		var plank_y := -234 + row * 48
		draw_rect(Rect2(-354,plank_y,708,2),Color("795440"))
		draw_rect(Rect2(-354,plank_y+2,708,1),Color("c39462",0.7))
		var seam_offset := 24 if row % 2 == 0 else 0
		for x in range(-330 + seam_offset, 354, 48):
			draw_rect(Rect2(x,plank_y+3,2,21),Color("795440",0.8))
			draw_rect(Rect2(x+2,plank_y+5,1,17),Color("d4a36a",0.35))
	draw_rect(Rect2(-366,-246,732,8),Color("5a3f3d"))
	draw_rect(Rect2(-358,-240,716,3),Color("d2a16b"))
	draw_rect(Rect2(-366,238,732,8),Color("563b3b"))
	draw_rect(Rect2(-358,238,716,3),Color("d2a16b"))
	for x in [-366,354]:
		draw_rect(Rect2(x,-238,12,476),Color("61413d"))
		for y in range(-222,222,48):
			draw_rect(Rect2(x+2,y,8,2),Color("966448"))
	# Warm rugs, bed, shelves, plants, dining table and a large hearth make the inside read as a full room.
	draw_rect(Rect2(-344,-222,212,150),Color("3c2a43"))
	draw_rect(Rect2(-338,-216,200,138),Color("a74462"))
	draw_rect(Rect2(-330,-208,184,122),Color("d17684"))
	for x in range(-322,-154,24):
		draw_rect(Rect2(x,-204,12,4),Color("f0b879"))
		draw_rect(Rect2(x,-94,12,4),Color("f0b879"))
	for y in range(-196,-94,24):
		draw_rect(Rect2(-326,y,4,12),Color("f0b879"))
		draw_rect(Rect2(-158,y,4,12),Color("f0b879"))
	PixelTexture.scatter(self, Rect2(-312,-190,148,88), 3002, 20, Color("ffb3a5",0.42), Color("7a3d5a",0.4))
	# Hand-built bed with a stitched quilt and a folded blanket.
	draw_rect(Rect2(-332,-208,104,132),Color("392a39"))
	draw_rect(Rect2(-328,-204,96,124),Color("76513c"))
	draw_rect(Rect2(-324,-200,88,116),Color("d4b99b"))
	draw_rect(Rect2(-322,-198,84,20),Color("543a3b"))
	draw_rect(Rect2(-320,-196,80,16),Color("8b5e46"))
	draw_rect(Rect2(-316,-192,72,12),Color("f0dfc7"))
	draw_rect(Rect2(-313,-190,64,8),Color("88a5ad"))
	draw_rect(Rect2(-320,-174,80,84),Color("3b4361"))
	draw_rect(Rect2(-316,-170,72,76),Color("627b94"))
	PixelTexture.scatter(self, Rect2(-312,-164,64,62), 3003, 18, Color("b0c6c3",0.42), Color("394b70",0.48))
	for y in range(-158,-100,16):
		draw_rect(Rect2(-312,y,64,2),Color("d5bd85"))
	for x in [-298,-274,-250]:
		draw_rect(Rect2(x,-154,4,4),Color("f4d893"))
		draw_rect(Rect2(x+8,-138,4,4),Color("f4d893"))
	draw_rect(Rect2(-240,-180,10,12),Color("e6c77e"))
	draw_rect(Rect2(-238,-178,6,8),Color("fff0b0"))
	# Dresser and folded linens.
	draw_rect(Rect2(-350,78,100,112),Color("392a39"))
	draw_rect(Rect2(-346,82,92,104),Color("8a583e"))
	draw_rect(Rect2(-342,86,84,96),Color("b5794e"))
	for i in 4:
		var drawer_y := 92 + i * 21
		draw_rect(Rect2(-338,drawer_y,76,17),Color("80503d"))
		draw_rect(Rect2(-336,drawer_y+2,72,12),Color("c18a57"))
		draw_rect(Rect2(-302,drawer_y+6,6,4),Color("f2cb78"))
	PixelTexture.scatter(self, Rect2(-332,96,64,76), 3004, 12, Color("e5ad68",0.34), Color("684335",0.4))
	# Workbench and tool wall.
	draw_rect(Rect2(126,-212,202,118),Color("543a3b"))
	draw_rect(Rect2(116,-222,222,16),Color("bd8551"))
	PixelTexture.scatter(self, Rect2(120,-218,214,8), 3010, 26, Color("f0c77e",0.38), Color("71483c",0.42))
	draw_rect(Rect2(132,-208,10,102),Color("855338"))
	draw_rect(Rect2(308,-208,10,102),Color("855338"))
	draw_rect(Rect2(138,-126,176,25),Color("754a3b"))
	for x in [146,198,252,304]:
		draw_rect(Rect2(x,-122,5,21),Color("51363a"))
		draw_rect(Rect2(x+1,-120,2,16),Color("a7734b"))
	# Framed pegboard with an axe, mallet and a little oil lamp.
	draw_rect(Rect2(140,-250,170,31),Color("30283a"))
	draw_rect(Rect2(144,-246,162,25),Color("8b654c"))
	draw_rect(Rect2(148,-242,154,17),Color("62483f"))
	for x in range(154,302,12):
		draw_rect(Rect2(x,-239,2,2),Color("d4a36a",0.65))
	draw_rect(Rect2(143,-246,165,24),Color("473542"))
	draw_rect(Rect2(164,-239,3,14),Color("8a583e"))
	draw_rect(Rect2(158,-242,16,5),Color("d5bd85"))
	draw_rect(Rect2(218,-241,3,16),Color("bd8551"))
	draw_rect(Rect2(210,-244,18,5),Color("9fb5bd"))
	draw_rect(Rect2(272,-241,3,16),Color("68483b"))
	draw_rect(Rect2(266,-244,17,5),Color("d9a762"))
	draw_rect(Rect2(290,-237,9,10),Color("3b3040"))
	draw_rect(Rect2(292,-235,5,6),Color("ffe39a"))
	# Cooker hearth, warm fire, kettle and chimney.
	draw_rect(Rect2(202,42,158,130),Color("514250"))
	draw_rect(Rect2(218,58,126,98),Color("77747d"))
	PixelTexture.scatter(self, Rect2(224,64,114,82), 3020, 22, Color("b0aebb",0.36), Color("383746",0.4))
	for row in 4:
		for x in range(224 + (12 if row % 2 == 0 else 0), 336, 28):
			draw_rect(Rect2(x,66 + row * 20,2,16),Color("555565"))
		draw_rect(Rect2(220,76 + row * 20,122,2),Color("5a5868"))
	draw_rect(Rect2(208,38,146,10),Color("35303d"))
	draw_rect(Rect2(212,40,138,4),Color("b3a5a0"))
	draw_rect(Rect2(304,-26,34,70),Color("514250"))
	draw_rect(Rect2(310,-22,22,66),Color("77747d"))
	for y in range(-16,36,16):
		draw_rect(Rect2(310,y,22,2),Color("515160"))
	draw_rect(Rect2(240,78,83,62),Color("28283a"))
	var flame_height := 13.0 + absf(sin(cooking_clock * 14.0)) * (15.0 if cooking_time > 0.0 else 5.0)
	draw_rect(Rect2(254,132-flame_height,54,flame_height),Color("ff874d"))
	draw_rect(Rect2(265,130-flame_height*0.7,32,flame_height*0.68),Color("ffd06b"))
	draw_rect(Rect2(274,128-flame_height*0.45,16,flame_height*0.42),Color("fff0a3"))
	draw_rect(Rect2(268,86,28,21),Color("ffe19a"))
	draw_rect(Rect2(264,82,36,5),Color("34333f"))
	draw_rect(Rect2(270,84,24,2),Color("f4dba3"))
	draw_rect(Rect2(273,91,3,10),Color("fff1bf"))
	draw_rect(Rect2(248,156,56,8),Color("382d37"))
	draw_rect(Rect2(252,158,18,4),Color("9b6548"))
	draw_rect(Rect2(274,158,26,4),Color("b77c4c"))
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
	PixelTexture.scatter(self, Rect2(-46,-22,104,7), 3030, 10, Color("f0c77e",0.4), Color("71483c",0.4))
	draw_rect(Rect2(-46,36,104,9),Color("593b37"))
	draw_rect(Rect2(-38,50,6,18),Color("75503c"))
	draw_rect(Rect2(28,50,6,18),Color("75503c"))
	draw_rect(Rect2(-30,-6,74,28),Color("e4bc79"))
	draw_rect(Rect2(-20,-16,54,11),Color("f5dfac"))
	draw_rect(Rect2(48,-17,17,35),Color("f0eee3"))
	draw_rect(Rect2(54,-12,5,24),Color("78a9bb"))
	draw_rect(Rect2(-22,-7,44,3),Color("936145"))
	draw_rect(Rect2(-4,-10,8,7),Color("b04454"))
	draw_rect(Rect2(-2,-10,4,3),Color("f27d72"))
	draw_rect(Rect2(9,-10,7,5),Color("6d9055"))
	draw_rect(Rect2(-46,-4,4,18),Color("514250"))
	draw_rect(Rect2(-44,-2,2,14),Color("bbc7c0"))
	# Deep-set windows, divided into small glass panes.
	for window_x in [-352,276]:
		draw_rect(Rect2(window_x-2,-204,82,52),Color("30283a"))
		draw_rect(Rect2(window_x+2,-200,74,44),Color("815b45"))
		draw_rect(Rect2(window_x+6,-196,66,36),Color("3e4655"))
		draw_rect(Rect2(window_x+9,-193,60,30),Color("edc873"))
		draw_rect(Rect2(window_x+12,-190,23,11),Color("fff0b0"))
		draw_rect(Rect2(window_x+43,-190,22,11),Color("f6dc94"))
		draw_rect(Rect2(window_x+12,-174,23,8),Color("dcae67"))
		draw_rect(Rect2(window_x+43,-174,22,8),Color("e7bf74"))
		draw_rect(Rect2(window_x+38,-193,3,30),Color("493b48"))
		draw_rect(Rect2(window_x+9,-177,60,3),Color("493b48"))
		draw_rect(Rect2(window_x-5,-198,5,35),Color("a34f58"))
		draw_rect(Rect2(window_x+77,-198,5,35),Color("a34f58"))
		draw_rect(Rect2(window_x-6,-164,86,5),Color("76503f"))
		draw_rect(Rect2(window_x-2,-162,78,2),Color("d1a26a"))
	for at in [Vector2(-318,208),Vector2(-170,194),Vector2(116,208),Vector2(326,-82)]:
		draw_rect(Rect2(at+Vector2(-20,4),Vector2(40,24)),Color("392a39"))
		draw_rect(Rect2(at+Vector2(-18,2),Vector2(36,22)),Color("985f4d"))
		draw_rect(Rect2(at+Vector2(-22,-19),Vector2(44,25)),Color("27533e"))
		draw_rect(Rect2(at+Vector2(-19,-24),Vector2(36,25)),Color("438657"))
		draw_rect(Rect2(at+Vector2(-13,-31),Vector2(25,15)),Color("70ad65"))
		draw_rect(Rect2(at+Vector2(-8,-27),Vector2(8,4)),Color("96c66a"))
		draw_rect(Rect2(at+Vector2(2,-17),Vector2(7,4)),Color("65a950"))
		draw_rect(Rect2(at+Vector2(-4,-35),Vector2(4,4)),Color("f280a3"))
		draw_rect(Rect2(at+Vector2(12,-23),Vector2(4,4)),Color("ffe47c"))
		PixelTexture.scatter(self, Rect2(at+Vector2(-15,-18),Vector2(30,18)), int(absf(at.x*17.0+at.y*31.0)), 5, Color("9bce68",0.4), Color("244937",0.4))
	# Open doorway and a worn pixel-mosaic threshold.
	draw_rect(Rect2(-48,208,96,58),Color("30283a"))
	draw_rect(Rect2(-42,212,84,48),Color("84543e"))
	draw_rect(Rect2(-36,216,72,44),Color("4b3439"))
	draw_rect(Rect2(-31,220,62,40),Color("a36b47"))
	draw_rect(Rect2(-27,224,54,32),Color("704638"))
	draw_rect(Rect2(16,230,4,5),Color("f5d178"))
	draw_rect(Rect2(-68,258,136,15),Color("d9ae72"))
	draw_rect(Rect2(-62,261,124,5),Color("f0cc8a"))
	for x in range(-54,56,12):
		draw_rect(Rect2(x,263,6,3),Color("a47753"))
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
