extends Node2D

const PixelTexture := preload("res://scripts/pixel_texture.gd")

var home_level := 1
var extension_body: StaticBody2D
var anim := 0.0

func set_home_level(level: int) -> void:
	home_level = level
	if is_instance_valid(extension_body): extension_body.queue_free()
	extension_body = StaticBody2D.new()
	extension_body.collision_layer = 4
	extension_body.collision_mask = 1
	add_child(extension_body)
	var boxes: Array = []
	if home_level >= 2: boxes.append(Rect2(90, -14, 70, 82))
	if home_level >= 3: boxes.append(Rect2(-162, -6, 70, 74))
	for rect in boxes:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		collider.position = rect.get_center()
		extension_body.add_child(collider)
	queue_redraw()

func _ready() -> void:
	add_to_group("home")
	z_index = 1
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	add_child(body)
	# Accurate footprint matching the solid cottage walls (x: -88..88, y: -42..68).
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(176, 108)
	collider.position = Vector2(0, 14)
	collider.shape = shape
	body.add_child(collider)
	var door := Area2D.new()
	door.position = Vector2(0, 86)
	door.set_meta("kind", &"door")
	door.set_meta("title", "HOME")
	door.add_to_group("stations")
	door.collision_layer = 0
	door.collision_mask = 0
	add_child(door)
	queue_redraw()

func _process(delta: float) -> void:
	anim += delta
	if int(anim * 6.0) != int((anim - delta) * 6.0):
		queue_redraw()

func is_inside_shelter(_world_position: Vector2) -> bool:
	return false

func _draw() -> void:
	# Soft ground contact shadow under the entire cottage (and extensions).
	draw_rect(Rect2(-96, 62, 192, 18), Color(0.08, 0.06, 0.14, 0.42))
	if home_level >= 2:
		draw_rect(Rect2(88, 60, 76, 16), Color(0.08, 0.06, 0.14, 0.38))
	if home_level >= 3:
		draw_rect(Rect2(-166, 60, 76, 16), Color(0.08, 0.06, 0.14, 0.38))

	# Level 2: cozy timber side workshop wing.
	if home_level >= 2:
		draw_rect(Rect2(88, -14, 74, 84), Color("241b2e"))
		draw_rect(Rect2(90, -10, 68, 76), Color("c08b5f"))
		PixelTexture.scatter(self, Rect2(92, -7, 64, 59), 1201, 16, Color("e1b77b", 0.3), Color("684733", 0.28))
		# Horizontal planks
		for py in range(-4, 62, 9):
			draw_rect(Rect2(90, py, 68, 2), Color("a06f47"))
		# Stone foundation
		draw_rect(Rect2(90, 56, 68, 10), Color("5d5e72"))
		draw_rect(Rect2(92, 58, 18, 6), Color("7a7c92"))
		draw_rect(Rect2(114, 58, 20, 6), Color("707286"))
		draw_rect(Rect2(138, 58, 18, 6), Color("7a7c92"))
		# Sloped shingled roof
		for row in 4:
			var ry := -38 + row * 7
			draw_rect(Rect2(82, ry + 2, 84, 8), Color("241b2e"))
			draw_rect(Rect2(84, ry, 80, 7), Color("963b49") if row % 2 == 0 else Color("b44e53"))
			PixelTexture.scatter(self, Rect2(86, ry, 76, 6), 1300 + row, 5, Color("ee9974", 0.38), Color("632d3c", 0.35))
			for cx in range(88, 158, 12):
				draw_rect(Rect2(cx, ry + 2, 8, 2), Color("d87462") if (cx + row) % 3 == 0 else Color("6e2e3d"))
		# Corner timber post & window with flower box
		draw_rect(Rect2(152, -10, 6, 66), Color("5d3e34"))
		draw_rect(Rect2(106, 6, 32, 26), Color("2a263a"))
		draw_rect(Rect2(110, 10, 24, 18), Color("f5cc7d"))
		draw_rect(Rect2(121, 10, 2, 18), Color("3c334a"))
		draw_rect(Rect2(110, 18, 24, 2), Color("3c334a"))
		draw_rect(Rect2(104, 30, 36, 6), Color("68453a"))
		draw_rect(Rect2(108, 27, 6, 4), Color("5da858"))
		draw_rect(Rect2(116, 26, 4, 4), Color("ff7ca3"))
		draw_rect(Rect2(126, 27, 6, 4), Color("5da858"))
		# Small barrel by the wing
		draw_rect(Rect2(138, 44, 14, 16), Color("241b2e"))
		draw_rect(Rect2(140, 46, 10, 12), Color("8f5b3a"))
		draw_rect(Rect2(140, 49, 10, 2), Color("4f5062"))
		draw_rect(Rect2(140, 54, 10, 2), Color("4f5062"))

	# Level 3: stone smithy annex with glowing forge hearth and smoke stack.
	if home_level >= 3:
		draw_rect(Rect2(-164, -8, 76, 78), Color("241b2e"))
		draw_rect(Rect2(-160, -4, 68, 70), Color("797b8c"))
		# Masonry blocks
		for by in range(0, 62, 10):
			for bx in range(-158, -98, 16):
				var off := 6 if (by / 10) % 2 == 0 else 0
				draw_rect(Rect2(bx + off, by, 12, 8), Color("8d90a3") if (bx + by) % 3 == 0 else Color("686a7a"))
		# Sloped slate roof
		for row in 4:
			var ry := -32 + row * 7
			draw_rect(Rect2(-168, ry + 2, 84, 8), Color("241b2e"))
			draw_rect(Rect2(-166, ry, 80, 7), Color("42455a") if row % 2 == 0 else Color("545870"))
		# Tall smithy chimney
		draw_rect(Rect2(-148, -72, 22, 46), Color("241b2e"))
		draw_rect(Rect2(-145, -69, 16, 42), Color("68697a"))
		draw_rect(Rect2(-149, -76, 24, 6), Color("4f5062"))
		_draw_smoke(Vector2(-137, -80), 1.7)
		# Glowing forge hearth opening
		draw_rect(Rect2(-142, 18, 32, 28), Color("241b2e"))
		draw_rect(Rect2(-138, 22, 24, 22), Color("1e1a28"))
		var ember := 0.75 + 0.25 * sin(anim * 8.0)
		draw_rect(Rect2(-134, 30, 16, 12), Color(1.0, 0.48, 0.22, ember))
		draw_rect(Rect2(-130, 34, 8, 8), Color(1.0, 0.85, 0.42, ember))
		# Stone forge lip
		draw_rect(Rect2(-144, 42, 36, 6), Color("515367"))

	# === MAIN COTTAGE ===
	# Chimney rising behind the roof (with animated smoke puffs!)
	draw_rect(Rect2(44, -104, 24, 48), Color("241b2e"))
	draw_rect(Rect2(47, -101, 18, 44), Color("7f6664"))
	for cy in range(-96, -62, 8):
		draw_rect(Rect2(47, cy, 18, 2), Color("5d4a49"))
	draw_rect(Rect2(42, -109, 28, 7), Color("5d4a49"))
	draw_rect(Rect2(44, -107, 24, 3), Color("9d8580"))
	_draw_smoke(Vector2(56, -114), 0.0)

	# Outer wall silhouette & warm plaster/wood siding
	draw_rect(Rect2(-90, -44, 180, 114), Color("241b2e"))
	draw_rect(Rect2(-84, -40, 168, 106), Color("cfa070"))
	PixelTexture.scatter(self, Rect2(-78, -28, 156, 79), 1401, 38, Color("f1c38a", 0.28), Color("805239", 0.28))
	# Horizontal plank lines
	for py in range(-32, 54, 8):
		draw_rect(Rect2(-84, py, 168, 2), Color("b78658"))
	# Subtle upper wall shadow under overhanging eaves
	draw_rect(Rect2(-84, -40, 168, 9), Color(0.18, 0.12, 0.2, 0.25))

	# Corner timber beams
	draw_rect(Rect2(-86, -40, 8, 98), Color("624034"))
	draw_rect(Rect2(-84, -40, 3, 98), Color("7f5542"))
	draw_rect(Rect2(78, -40, 8, 98), Color("624034"))
	draw_rect(Rect2(80, -40, 3, 98), Color("7f5542"))

	# Cobblestone foundation
	draw_rect(Rect2(-88, 54, 176, 16), Color("454457"))
	draw_rect(Rect2(-84, 56, 168, 12), Color("636478"))
	for sx in range(-82, 80, 18):
		draw_rect(Rect2(sx, 57, 14, 5), Color("7e8094"))
		draw_rect(Rect2(sx + 6, 63, 12, 4), Color("525364"))

	# Stepped pitched shingled gable roof
	for row in 11:
		var half_w := 14 + row * 9
		var ry := -98 + row * 7
		draw_rect(Rect2(-half_w - 4, ry + 2, (half_w + 4) * 2, 8), Color("241b2e"))
		var base_roof := Color("a83e4a") if row % 2 == 0 else Color("c45252")
		draw_rect(Rect2(-half_w, ry, half_w * 2, 8), base_roof)
		PixelTexture.scatter(self, Rect2(-half_w + 4, ry, half_w * 2 - 8, 7), 1500 + row, maxi(2, half_w / 7), Color("f28a70", 0.4), Color("642e43", 0.42))
		# Crisp shingle texture
		for col in range(-half_w + 4, half_w - 6, 12):
			var shade := Color("e27b62") if (int(col / 12) + row) % 3 == 0 else Color("7c3244")
			draw_rect(Rect2(col, ry + 2, 8, 3), shade)
		# Bright left-side sunlight highlight along slope
		draw_rect(Rect2(-half_w + 2, ry, 5, 6), Color("e98d70"))
	# Roof ridge cap & decorative crest
	draw_rect(Rect2(-16, -102, 32, 6), Color("4b3242"))
	draw_rect(Rect2(-14, -101, 28, 3), Color("f2cb78"))
	# Heavy overhanging eave fascia beam
	draw_rect(Rect2(-100, -28, 200, 9), Color("241b2e"))
	draw_rect(Rect2(-98, -26, 196, 5), Color("5d3c44"))
	draw_rect(Rect2(-98, -26, 196, 2), Color("84585c"))

	# Cozy round attic dormer window
	draw_rect(Rect2(-14, -64, 28, 24), Color("241b2e"))
	draw_rect(Rect2(-11, -61, 22, 18), Color("4a3a4a"))
	draw_rect(Rect2(-8, -58, 16, 12), Color("f5cc7d"))
	draw_rect(Rect2(-1, -58, 2, 12), Color("3c334a"))
	draw_rect(Rect2(-8, -53, 16, 2), Color("3c334a"))

	# Left & right glowing paned windows with wooden shutters and flower boxes
	for wx in [-64, 24]:
		# Shutters
		draw_rect(Rect2(wx - 7, -14, 7, 30), Color("4d6b56"))
		draw_rect(Rect2(wx + 40, -14, 7, 30), Color("4d6b56"))
		draw_rect(Rect2(wx - 6, -10, 5, 2), Color("6f9276"))
		draw_rect(Rect2(wx + 41, -10, 5, 2), Color("6f9276"))
		# Window frame
		draw_rect(Rect2(wx, -16, 40, 34), Color("241b2e"))
		draw_rect(Rect2(wx + 3, -13, 34, 28), Color("4a3946"))
		# Warm glowing glass panes
		var glow := 0.92 + 0.08 * sin(anim * 3.0 + wx)
		draw_rect(Rect2(wx + 5, -11, 30, 24), Color(0.97, 0.79, 0.44, glow))
		draw_rect(Rect2(wx + 7, -9, 10, 8), Color("fff4c2"))
		# Mullions
		draw_rect(Rect2(wx + 19, -11, 2, 24), Color("3c334a"))
		draw_rect(Rect2(wx + 5, 0, 30, 2), Color("3c334a"))
		# Flower box under window
		draw_rect(Rect2(wx - 2, 17, 44, 8), Color("241b2e"))
		draw_rect(Rect2(wx, 19, 40, 4), Color("805238"))
		draw_rect(Rect2(wx + 3, 14, 8, 5), Color("4f9a52"))
		draw_rect(Rect2(wx + 14, 15, 10, 4), Color("4f9a52"))
		draw_rect(Rect2(wx + 28, 14, 9, 5), Color("4f9a52"))
		draw_rect(Rect2(wx + 6, 12, 4, 4), Color("f280a3"))
		draw_rect(Rect2(wx + 18, 13, 4, 4), Color("ffe47c"))
		draw_rect(Rect2(wx + 31, 12, 4, 4), Color("ff9268"))

	# Arched timber front door frame & planked door
	draw_rect(Rect2(-22, 14, 44, 56), Color("241b2e"))
	draw_rect(Rect2(-19, 17, 38, 51), Color("684336"))
	draw_rect(Rect2(-14, 21, 28, 45), Color("9a6242"))
	# Upper arched peephole window
	draw_rect(Rect2(-6, 25, 12, 10), Color("3c334a"))
	draw_rect(Rect2(-4, 27, 8, 6), Color("f5cc7d"))
	# Door plank lines & iron hinges
	draw_rect(Rect2(-5, 38, 2, 26), Color("704530"))
	draw_rect(Rect2(4, 38, 2, 26), Color("704530"))
	draw_rect(Rect2(-13, 42, 6, 2), Color("3d3c4e"))
	draw_rect(Rect2(-13, 56, 6, 2), Color("3d3c4e"))
	# Brass handle
	draw_rect(Rect2(7, 46, 4, 4), Color("f5cf6e"))
	draw_rect(Rect2(8, 47, 2, 2), Color("fff4c2"))

	# Warm hanging porch lantern beside the door with soft pulse
	var lantern_pulse := 0.25 + 0.12 * sin(anim * 6.0)
	draw_rect(Rect2(20, 24, 14, 14), Color(1.0, 0.85, 0.45, lantern_pulse))
	draw_rect(Rect2(24, 18, 6, 3), Color("3c334a"))
	draw_rect(Rect2(23, 21, 8, 10), Color("241b2e"))
	draw_rect(Rect2(25, 23, 4, 6), Color("ffe894"))

	# Stone doorstep, wooden welcome deck & cozy woven welcome mat
	draw_rect(Rect2(-48, 66, 96, 16), Color("241b2e"))
	draw_rect(Rect2(-45, 68, 90, 12), Color("94929e"))
	draw_rect(Rect2(-45, 68, 90, 3), Color("bab8c4"))
	draw_rect(Rect2(-16, 70, 32, 8), Color("a74450"))
	draw_rect(Rect2(-13, 72, 26, 4), Color("d47c64"))

	# Flanking porch shrubs for extra charm
	for bx in [-72, 54]:
		draw_rect(Rect2(bx, 52, 20, 16), Color("274f38"))
		draw_rect(Rect2(bx + 2, 48, 16, 16), Color("3d7f4b"))
		draw_rect(Rect2(bx + 5, 50, 8, 5), Color("67b25a"))
		draw_rect(Rect2(bx + 4, 55, 3, 3), Color("f280a3"))
		draw_rect(Rect2(bx + 12, 52, 3, 3), Color("ffe47c"))

func _draw_smoke(origin: Vector2, phase_offset: float) -> void:
	for i in 3:
		var t := fposmod(anim * 0.65 + phase_offset + float(i) * 0.33, 1.0)
		var sx := origin.x + sin(t * 5.0 + i) * 6.0 + t * 8.0
		var sy := origin.y - t * 28.0
		var sz := 6.0 + t * 8.0
		draw_rect(Rect2(sx - sz * 0.5, sy - sz * 0.5, sz, sz), Color(0.92, 0.90, 0.96, (1.0 - t) * 0.65))
