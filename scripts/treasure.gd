extends Area2D

signal cache_opened(treasure: Area2D)

var kind := "supply"
var weapon_id: StringName = &""
var display_name := "SUPPLY CACHE"
var rarity := "COMMON"
var hold_duration := 1.0
var open_progress := 0.0
var opened := false
var bob := 0.0

func configure(cache_kind: String, cache_name: String, cache_weapon: StringName = &"", cache_rarity: String = "COMMON", duration: float = 1.0) -> void:
	kind = cache_kind
	display_name = cache_name
	weapon_id = cache_weapon
	rarity = cache_rarity
	hold_duration = duration

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("treasures")
	collision_layer = 0
	collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 30.0
	shape_node.shape = shape
	add_child(shape_node)
	var blocker := StaticBody2D.new()
	blocker.collision_layer = 4
	blocker.collision_mask = 1
	var blocker_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(44, 28)
	blocker_shape.shape = rectangle
	blocker.add_child(blocker_shape)
	add_child(blocker)

func _process(delta: float) -> void:
	bob += delta
	if opened:
		queue_redraw()
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and player.global_position.distance_to(global_position) <= 72.0 and Input.is_action_pressed("interact"):
		open_progress = minf(hold_duration, open_progress + delta)
	else:
		open_progress = maxf(0.0, open_progress - delta * 1.1)
	if open_progress >= hold_duration:
		open()
		cache_opened.emit(self)
	queue_redraw()

func open() -> bool:
	if opened: return false
	opened = true
	open_progress = hold_duration
	# Once opened the chest is an empty prop and must not keep blocking the player.
	for child in get_children():
		if child is StaticBody2D:
			child.collision_layer = 0
			child.collision_mask = 0
	queue_redraw()
	return true

func regenerate() -> void:
	if not opened: return
	opened = false
	open_progress = 0.0
	bob = 0.0
	for child in get_children():
		if child is StaticBody2D:
			child.collision_layer = 4
			child.collision_mask = 1
	queue_redraw()

func _draw() -> void:
	var bob_offset := sin(bob * 3.2) * 1.5 if not opened else 0.0
	var accent := Color("88df9c")
	if rarity == "COMMON": accent = Color("83eaff")
	elif rarity == "UNCOMMON": accent = Color("8de197")
	elif rarity == "RARE": accent = Color("bc8cff")
	elif rarity == "EPIC": accent = Color("ff9a62")
	elif rarity == "LEGENDARY": accent = Color("ffdc6b")
	if kind == "xp": accent = Color("db8dff")
	draw_rect(Rect2(-26, 12, 52, 10), Color(0.12, 0.08, 0.16, 0.55))
	if opened:
		draw_rect(Rect2(-22, -4 + bob_offset, 44, 20), Color("543348"))
		draw_rect(Rect2(-20, -2 + bob_offset, 40, 16), Color("95613d"))
		draw_rect(Rect2(-22, -15 + bob_offset, 44, 13), Color("302440"))
		draw_rect(Rect2(-20, -13 + bob_offset, 40, 10), Color("b17845"))
	else:
		draw_rect(Rect2(-24, -13 + bob_offset, 48, 30), Color("302440"))
		draw_rect(Rect2(-21, -11 + bob_offset, 42, 25), Color("a76a3f"))
		draw_rect(Rect2(-21, -10 + bob_offset, 42, 6), Color("e3a74f"))
		draw_rect(Rect2(-4, -10 + bob_offset, 8, 23), Color("f5d178"))
		draw_rect(Rect2(-18, 9 + bob_offset, 36, 5), Color("684244"))
		# Warm pixel glint makes the chest read against grass and stone.
		draw_rect(Rect2(-4, -7 + bob_offset, 8, 8), accent)
		draw_rect(Rect2(-2, -5 + bob_offset, 4, 4), Color("fff1c1"))
	if not opened and open_progress > 0.0:
		draw_rect(Rect2(-22, -24, 44, 4), Color("2a233f"))
		draw_rect(Rect2(-21, -23, 42.0 * open_progress / hold_duration, 2), accent)
