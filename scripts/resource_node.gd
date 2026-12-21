extends Node2D
## A gatherable world object: trees, rocks, ores, bushes, crates, mushrooms and rare nodes.
## Hits are resolved by the game so tool tiers, food buffs and statistics apply in one place.

const SPECS := {
	"tree": {"hp": 4, "tool": "axe", "tier": 0, "regrow": 1, "solid": "trunk", "drops": {"wood": [2, 4]}, "extra": {"fiber": 0.25}, "stat": "trees_chopped"},
	"elderwood": {"hp": 10, "tool": "axe", "tier": 2, "regrow": 3, "solid": "trunk", "drops": {"wood": [3, 5], "elderwood": [1, 2]}, "extra": {}, "stat": "trees_chopped"},
	"deadtree": {"hp": 5, "tool": "axe", "tier": 0, "regrow": 2, "solid": "trunk", "drops": {"wood": [1, 3]}, "extra": {"bog_moss": 0.55}, "stat": "trees_chopped"},
	"stone": {"hp": 6, "tool": "pickaxe", "tier": 0, "regrow": 2, "solid": "rock", "drops": {"stone": [2, 3]}, "extra": {"coal": 0.15}, "stat": "rocks_mined"},
	"coal": {"hp": 8, "tool": "pickaxe", "tier": 1, "regrow": 3, "solid": "rock", "drops": {"coal": [2, 3], "stone": [0, 1]}, "extra": {}, "stat": "ores_mined"},
	"copper": {"hp": 9, "tool": "pickaxe", "tier": 1, "regrow": 3, "solid": "rock", "drops": {"copper_ore": [2, 3]}, "extra": {"stone": 0.5}, "stat": "ores_mined"},
	"iron": {"hp": 11, "tool": "pickaxe", "tier": 2, "regrow": 3, "solid": "rock", "drops": {"iron_ore": [2, 3]}, "extra": {"stone": 0.4}, "stat": "ores_mined"},
	"gold": {"hp": 13, "tool": "pickaxe", "tier": 3, "regrow": 4, "solid": "rock", "drops": {"gold_ore": [1, 3]}, "extra": {"crystals": 0.08}, "stat": "ores_mined"},
	"crystal": {"hp": 14, "tool": "pickaxe", "tier": 3, "regrow": 4, "solid": "rock", "drops": {"crystals": [1, 2]}, "extra": {"glowcap": 0.3}, "stat": "ores_mined"},
	"moonstone": {"hp": 16, "tool": "pickaxe", "tier": 3, "regrow": 5, "solid": "rock", "drops": {"moonstone": [1, 1]}, "extra": {"crystals": 0.3}, "stat": "ores_mined"},
	"relic": {"hp": 7, "tool": "pickaxe", "tier": 1, "regrow": 4, "solid": "rock", "drops": {"relic_shard": [1, 2], "stone": [1, 2]}, "extra": {"scrap": 0.5}, "stat": "relics_dug"},
	"crate": {"hp": 3, "tool": "axe", "tier": 0, "regrow": 3, "solid": "crate", "drops": {"wood": [1, 2], "scrap": [1, 2]}, "extra": {"coins": 0.4}, "stat": "crates_smashed"},
	"bush": {"hp": 2, "tool": "hand", "tier": 0, "regrow": 1, "solid": "", "drops": {"fiber": [1, 3]}, "extra": {"berries": 0.5, "seeds": 0.12}, "stat": "bushes_picked"},
	"mushroom": {"hp": 1, "tool": "hand", "tier": 0, "regrow": 1, "solid": "", "drops": {"mushroom": [1, 2]}, "extra": {}, "stat": "bushes_picked"},
	"glowcap": {"hp": 1, "tool": "hand", "tier": 0, "regrow": 2, "solid": "", "drops": {"glowcap": [1, 1]}, "extra": {"mushroom": 0.5}, "stat": "bushes_picked"},
}
const ORE_COLORS := {"coal": Color("2c2935"), "copper": Color("e9935a"), "iron": Color("d6cfc7"), "gold": Color("ffd96b"), "crystal": Color("8df4ff"), "moonstone": Color("c9d4ff"), "relic": Color("e7cf7a")}

@export var resource_kind := "tree"
var health := 4
var max_health := 4
var broken := false
var broken_day := 0
var shake := 0.0

func configure(kind: String) -> void:
	resource_kind = kind if SPECS.has(kind) else "stone"
	health = int(SPECS[resource_kind].hp)
	max_health = health

func spec() -> Dictionary:
	return SPECS[resource_kind]

func required_tool() -> String:
	return str(spec().tool)

func required_tier() -> int:
	return int(spec().tier)

func regrow_days() -> int:
	return int(spec().regrow)

func _ready() -> void:
	add_to_group("gatherables")
	var solid := str(spec().solid)
	if solid.is_empty(): return
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	if solid == "trunk": body.position = Vector2(0, 17)
	add_child(body)
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	# Tree collision follows the narrow trunk, not its much wider canopy.
	match solid:
		"trunk": shape.size = Vector2(16, 44)
		"crate": shape.size = Vector2(58, 28)
		_: shape.size = Vector2(50, 34)
	shape_node.shape = shape
	body.add_child(shape_node)

func _process(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		queue_redraw()

func hit(power: int) -> void:
	if broken: return
	var game := get_tree().get_first_node_in_group("game")
	if not is_instance_valid(game): game = get_tree().current_scene
	var final_power := power
	if is_instance_valid(game) and game.has_method("resolve_gather_power"):
		final_power = int(game.call("resolve_gather_power", self, power))
	if final_power <= 0:
		shake = 0.15
		queue_redraw()
		return
	health = maxi(0, health - maxi(1, final_power))
	shake = 0.12
	if health == 0:
		_break_and_drop()
	else:
		queue_redraw()

func restore_broken(day: int = 0) -> void:
	# Restore a previously harvested node without granting its loot again.
	broken = true
	broken_day = day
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
	var game := get_tree().get_first_node_in_group("game")
	if not is_instance_valid(game): game = get_tree().current_scene
	broken_day = int(game.get("day_count")) if "day_count" in game else 0
	for child in get_children():
		if child is StaticBody2D: child.collision_layer = 0
	if game.has_method("on_gatherable_broken"):
		game.call("on_gatherable_broken", self)
	else:
		if resource_kind == "tree": game.call("add_inventory", "wood", randi_range(2, 4))
		else: game.call("add_inventory", "stone", randi_range(2, 3))
	var burst := Color("8fd77b")
	if ORE_COLORS.has(resource_kind): burst = ORE_COLORS[resource_kind]
	elif resource_kind in ["stone"]: burst = Color("aab6c6")
	elif resource_kind == "crate": burst = Color("d39a55")
	game.call("spawn_burst", global_position, burst, 12)
	queue_redraw()

func _draw() -> void:
	var wobble := Vector2(sin(shake * 90.0) * 2.0, 0.0) if shake > 0.0 else Vector2.ZERO
	draw_set_transform(wobble, 0.0, Vector2.ONE)
	match resource_kind:
		"tree", "elderwood", "deadtree": _draw_tree()
		"bush": _draw_bush()
		"mushroom", "glowcap": _draw_mushroom()
		"crate": _draw_crate()
		_: _draw_rock()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if health < max_health and not broken:
		draw_rect(Rect2(-18, -53, 36, 4), Color("282139"))
		draw_rect(Rect2(-17, -52, 34.0 * float(health) / max_health, 2), Color("8ee28b"))

func _draw_tree() -> void:
	var trunk := Color("704b3d")
	if resource_kind == "deadtree": trunk = Color("5a4a4a")
	elif resource_kind == "elderwood": trunk = Color("6d4f7a")
	draw_rect(Rect2(-18, 2, 36, 48), Color("28263d"))
	draw_rect(Rect2(-7, -5, 14, 44), trunk)
	if broken:
		draw_rect(Rect2(-18, 22, 36, 28), trunk)
		draw_rect(Rect2(-14, 20, 28, 4), Color("d4aa68") if resource_kind != "elderwood" else Color("e3c4ff"))
		return
	match resource_kind:
		"deadtree":
			draw_rect(Rect2(-24, -30, 6, 26), trunk)
			draw_rect(Rect2(-24, -30, 18, 5), trunk)
			draw_rect(Rect2(14, -38, 6, 30), trunk)
			draw_rect(Rect2(6, -38, 14, 5), trunk)
			draw_rect(Rect2(-14, -12, 10, 6), Color("6f8c58"))
			draw_rect(Rect2(8, -22, 8, 5), Color("6f8c58"))
		"elderwood":
			draw_rect(Rect2(-38, -44, 76, 50), Color("3b2b58"))
			draw_rect(Rect2(-33, -52, 66, 43), Color("6a4fa0"))
			draw_rect(Rect2(-18, -47, 30, 12), Color("a98aea"))
			draw_rect(Rect2(-24, -28, 9, 7), Color("c9a0ff"))
			draw_rect(Rect2(14, -36, 5, 5), Color("fff1a0"))
		_:
			draw_rect(Rect2(-34, -37, 68, 44), Color("28563e"))
			draw_rect(Rect2(-29, -44, 58, 37), Color("3d7946"))
			draw_rect(Rect2(-15, -39, 26, 11), Color("65a34c"))
			draw_rect(Rect2(-22, -24, 9, 7), Color("4b9048"))

func _draw_rock() -> void:
	var base := Color("666a79")
	var light := Color("9695a0")
	if resource_kind in ["crystal", "moonstone"]:
		base = Color("3e4262")
		light = Color("6d74a0")
	elif resource_kind == "relic":
		base = Color("7d7a62")
		light = Color("b8b38f")
	if broken:
		draw_rect(Rect2(-25, 10, 50, 13), base.darkened(0.3))
		draw_rect(Rect2(-18, 4, 16, 12), base.lightened(0.1))
		draw_rect(Rect2(7, 2, 13, 10), light)
		return
	draw_rect(Rect2(-28, -11, 56, 37), Color("29283d"))
	draw_rect(Rect2(-25, -18, 50, 33), base)
	draw_rect(Rect2(-16, -15, 25, 6), light)
	draw_rect(Rect2(13, -4, 9, 7), base.darkened(0.25))
	if ORE_COLORS.has(resource_kind):
		var ore: Color = ORE_COLORS[resource_kind]
		if resource_kind in ["crystal", "moonstone"]:
			draw_rect(Rect2(-14, -34, 9, 22), ore)
			draw_rect(Rect2(-2, -42, 10, 30), ore.lightened(0.2))
			draw_rect(Rect2(11, -30, 8, 18), ore)
			draw_rect(Rect2(0, -38, 3, 10), Color("ffffff", 0.8))
		elif resource_kind == "relic":
			draw_rect(Rect2(-10, -8, 20, 14), Color("504a3c"))
			draw_rect(Rect2(-6, -5, 12, 8), ore)
			draw_rect(Rect2(-2, -3, 4, 4), Color("fff1c1"))
		else:
			for spot in [Vector2(-18, -6), Vector2(-4, 2), Vector2(8, -12), Vector2(14, 6), Vector2(-12, 8)]:
				draw_rect(Rect2(spot, Vector2(6, 5)), ore)
				draw_rect(Rect2(spot, Vector2(2, 2)), ore.lightened(0.35))

func _draw_bush() -> void:
	if broken:
		draw_rect(Rect2(-14, 4, 28, 8), Color("2b573d"))
		draw_rect(Rect2(-8, 0, 4, 6), Color("4e8c4c"))
		return
	draw_rect(Rect2(-25, -12, 50, 28), Color("2b573d"))
	draw_rect(Rect2(-21, -20, 31, 32), Color("3c7545"))
	draw_rect(Rect2(0, -17, 28, 28), Color("4e8c4c"))
	draw_rect(Rect2(-9, -12, 7, 5), Color("75a954"))
	draw_rect(Rect2(-14, -4, 4, 4), Color("c94f7c"))
	draw_rect(Rect2(10, -8, 4, 4), Color("c94f7c"))
	draw_rect(Rect2(4, 4, 4, 4), Color("c94f7c"))

func _draw_mushroom() -> void:
	if broken:
		draw_rect(Rect2(-6, 6, 12, 3), Color("3b3446"))
		return
	var cap := Color("d86e5f") if resource_kind == "mushroom" else Color("4fd8b8")
	draw_rect(Rect2(-12, 8, 24, 5), Color(0.1, 0.1, 0.15, 0.4))
	draw_rect(Rect2(-3, -2, 6, 12), Color("efe2c8"))
	draw_rect(Rect2(-11, -10, 22, 9), cap)
	draw_rect(Rect2(-7, -8, 3, 3), Color("fff3dc"))
	draw_rect(Rect2(3, -7, 3, 3), Color("fff3dc"))
	draw_rect(Rect2(8, 2, 3, 6), Color("efe2c8"))
	draw_rect(Rect2(5, -2, 9, 5), cap.darkened(0.15))
	if resource_kind == "glowcap":
		draw_rect(Rect2(-14, -14, 28, 26), Color(0.4, 1.0, 0.85, 0.12))

func _draw_crate() -> void:
	if broken:
		draw_rect(Rect2(-26, 8, 22, 6), Color("5d4241"))
		draw_rect(Rect2(2, 10, 24, 5), Color("875738"))
		return
	var pos := Vector2(-32, -16)
	draw_rect(Rect2(pos + Vector2(0, 5), Vector2(64, 30)), Color("27283a"))
	draw_rect(Rect2(pos + Vector2(3, 0), Vector2(58, 29)), Color("875738"))
	draw_rect(Rect2(pos + Vector2(6, 3), Vector2(52, 4)), Color("b77c4c"))
	draw_rect(Rect2(pos + Vector2(28, 3), Vector2(6, 23)), Color("593c3e"))
	draw_rect(Rect2(pos + Vector2(4, 24), Vector2(56, 5)), Color("5d4241"))
	draw_rect(Rect2(pos + Vector2(24, 10), Vector2(16, 7)), Color("d39a55"))
