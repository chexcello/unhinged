extends Node2D

@export var resource_kind := "tree"
var health := 4
var max_health := 4
var broken := false

func configure(kind: String) -> void:
	resource_kind = kind
	health = 4 if kind == "tree" else 6
	max_health = health

func _ready() -> void:
	add_to_group("gatherables")
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	if resource_kind == "tree": body.position = Vector2(0, 17)
	add_child(body)
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	# Tree collision follows the narrow trunk, not its much wider canopy.
	shape.size = Vector2(16, 44) if resource_kind == "tree" else Vector2(50, 34)
	shape_node.shape = shape
	body.add_child(shape_node)

func hit(power: int) -> void:
	if broken: return
	health = maxi(0, health - maxi(1, power))
	if health == 0:
		_break_and_drop()
	else:
		queue_redraw()

func restore_broken() -> void:
	# Restore a previously harvested node without granting its loot again.
	broken = true
	health = 0
	for child in get_children():
		if child is StaticBody2D: child.collision_layer = 0
	queue_redraw()

func regrow() -> void:
	if not broken: return
	broken = false
	health = max_health
	for child in get_children():
		if child is StaticBody2D:
			child.collision_layer = 4
			child.collision_mask = 1
	queue_redraw()

func _break_and_drop() -> void:
	if broken: return
	broken = true
	for child in get_children():
		if child is StaticBody2D: child.collision_layer = 0
	var game := get_tree().get_first_node_in_group("game")
	if not is_instance_valid(game): game = get_tree().current_scene
	if resource_kind == "tree": game.call("add_inventory", "wood", randi_range(2, 4))
	else: game.call("add_inventory", "stone", randi_range(2, 3))
	game.call("spawn_burst", global_position, Color("8fd77b") if resource_kind == "tree" else Color("aab6c6"), 12)
	queue_redraw()

func _draw() -> void:
	if resource_kind == "tree":
		draw_rect(Rect2(-18, 2, 36, 48), Color("28263d"))
		draw_rect(Rect2(-7, -5, 14, 44), Color("704b3d"))
		if broken:
			draw_rect(Rect2(-18, 22, 36, 28), Color("704b3d"))
			draw_rect(Rect2(-14, 20, 28, 4), Color("d4aa68"))
		else:
			draw_rect(Rect2(-34, -37, 68, 44), Color("28563e"))
			draw_rect(Rect2(-29, -44, 58, 37), Color("3d7946"))
			draw_rect(Rect2(-15, -39, 26, 11), Color("65a34c"))
			draw_rect(Rect2(-22, -24, 9, 7), Color("4b9048"))
	else:
		if broken:
			draw_rect(Rect2(-25, 10, 50, 13), Color("484b5e"))
			draw_rect(Rect2(-18, 4, 16, 12), Color("777d8d"))
			draw_rect(Rect2(7, 2, 13, 10), Color("9095a0"))
		else:
			draw_rect(Rect2(-28, -11, 56, 37), Color("29283d"))
			draw_rect(Rect2(-25, -18, 50, 33), Color("666a79"))
			draw_rect(Rect2(-16, -15, 25, 6), Color("9695a0"))
			draw_rect(Rect2(13, -4, 9, 7), Color("505468"))
	if health < max_health and not broken:
		draw_rect(Rect2(-18, -53, 36, 4), Color("282139"))
		draw_rect(Rect2(-17, -52, 34.0 * float(health) / max_health, 2), Color("8ee28b"))
