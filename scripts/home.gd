extends Node2D

var home_level := 1

var extension_body: StaticBody2D

func set_home_level(level: int) -> void:
	home_level = level
	if is_instance_valid(extension_body): extension_body.queue_free()
	extension_body = StaticBody2D.new()
	extension_body.collision_layer = 4
	extension_body.collision_mask = 1
	add_child(extension_body)
	var boxes: Array = []
	if home_level >= 2: boxes.append(Rect2(88, -14, 70, 84))
	if home_level >= 3: boxes.append(Rect2(-160, -6, 70, 76))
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
	for spec in [{"size":Vector2(184,16),"at":Vector2(0,-58)},{"size":Vector2(16,124),"at":Vector2(-92,0)},{"size":Vector2(16,124),"at":Vector2(92,0)},{"size":Vector2(184,16),"at":Vector2(0,58)}]:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = spec.size
		collider.position = spec.at
		collider.shape = shape
		body.add_child(collider)
	var door := Area2D.new()
	door.position = Vector2(0,86)
	door.set_meta("kind", &"door")
	door.set_meta("title", "HOME")
	door.add_to_group("stations")
	door.collision_layer = 0
	door.collision_mask = 0
	add_child(door)
	queue_redraw()

func is_inside_shelter(world_position: Vector2) -> bool:
	return false

func _draw() -> void:
	if home_level >= 2:
		# Side extension wing with its own little roof.
		draw_rect(Rect2(88,-14,70,84),Color("30243a"))
		draw_rect(Rect2(90,-10,64,74),Color("b98256"))
		draw_rect(Rect2(84,-30,78,20),Color("8a3a46"))
		draw_rect(Rect2(108,6,26,22),Color("343148"))
		draw_rect(Rect2(111,9,20,16),Color("f0c477"))
	if home_level >= 3:
		draw_rect(Rect2(-160,-6,70,76),Color("30243a"))
		draw_rect(Rect2(-156,-2,62,68),Color("8d8b98"))
		draw_rect(Rect2(-162,-22,76,20),Color("515367"))
		draw_rect(Rect2(-140,-60,16,40),Color("515367"))
		draw_rect(Rect2(-138,12,24,20),Color("28283a"))
		draw_rect(Rect2(-134,20,16,10),Color("ff874d"))
	# Small, ordinary cottage viewed from the yard.
	draw_rect(Rect2(-88,-42,176,112),Color("30243a"))
	draw_rect(Rect2(-82,-38,164,102),Color("c59062"))
	# Stepped rows make a triangular roof from chunky pixel shingles.
	for row in 10:
		var half_width := 10 + row * 9
		var roof_y := -92 + row * 7
		draw_rect(Rect2(-half_width-4,roof_y+2,(half_width+4)*2,8),Color("30243a"))
		draw_rect(Rect2(-half_width,roof_y,(half_width)*2,8),Color("a74450") if row%2==0 else Color("c45a54"))
		for column in range(-half_width+3,half_width-2,14):
			var shingle := Color("e07b63") if (int(column/14)+row)%3==0 else Color("783f50")
			draw_rect(Rect2(column,roof_y+2,10,3),shingle)
	draw_rect(Rect2(-96,-27,192,8),Color("50374a"))
	draw_rect(Rect2(-88,57,176,12),Color("63463e"))
	draw_rect(Rect2(-82,-34,164,9),Color("ead0a2"))
	draw_rect(Rect2(-66,-18,42,35),Color("343148"))
	draw_rect(Rect2(-61,-14,32,27),Color("f0c477"))
	draw_rect(Rect2(-47,-14,4,27),Color("343148"))
	draw_rect(Rect2(29,-14,4,27),Color("343148"))
	draw_rect(Rect2(-61,-2,32,4),Color("343148"))
	draw_rect(Rect2(29,-2,32,4),Color("343148"))
	draw_rect(Rect2(24,-18,42,35),Color("343148"))
	draw_rect(Rect2(29,-14,32,27),Color("f0c477"))
	draw_rect(Rect2(-18,18,36,53),Color("68453e"))
	draw_rect(Rect2(-11,25,22,43),Color("9b6548"))
	draw_rect(Rect2(-8,27,16,4),Color("bc8054"))
	draw_rect(Rect2(-8,37,16,3),Color("754a3d"))
	draw_rect(Rect2(-8,49,16,3),Color("754a3d"))
	draw_rect(Rect2(-5,46,10,4),Color("f2cb78"))
	draw_rect(Rect2(-52,70,104,12),Color("b2815c"))
	draw_rect(Rect2(-44,74,88,4),Color("ebc989"))
