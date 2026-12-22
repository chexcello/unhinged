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
	"star_shard": {"hp": 2, "tool": "hand", "tier": 0, "regrow": 99, "solid": "", "drops": {"crystals": [1, 1]}, "extra": {"moonstone": 0.12}, "stat": "ores_mined"},
	"glowcap": {"hp": 1, "tool": "hand", "tier": 0, "regrow": 2, "solid": "", "drops": {"glowcap": [1, 1]}, "extra": {"mushroom": 0.5}, "stat": "bushes_picked"},
}
const ORE_COLORS := {"coal": Color("2c2935"), "copper": Color("e9935a"), "iron": Color("d6cfc7"), "gold": Color("ffd96b"), "crystal": Color("8df4ff"), "moonstone": Color("c9d4ff"), "relic": Color("e7cf7a")}
const PixelTexture := preload("res://scripts/pixel_texture.gd")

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
	if resource_kind == "star_shard": queue_redraw()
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
		"star_shard": _draw_star_shard()
		_: _draw_rock()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if health < max_health and not broken:
		draw_rect(Rect2(-18, -53, 36, 4), Color("282139"))
		draw_rect(Rect2(-17, -52, 34.0 * float(health) / max_health, 2), Color("8ee28b"))

func _draw_tree() -> void:
	var trunk := Color("704b3d")
	if resource_kind == "deadtree": trunk = Color("5a4a4a")
	elif resource_kind == "elderwood": trunk = Color("6d4f7a")
	draw_rect(Rect2(-22, 30, 44, 13), Color("172b30", 0.62))
	draw_rect(Rect2(-10, -8, 20, 52), Color("382d37"))
	draw_rect(Rect2(-7, -7, 14, 48), trunk)
	draw_rect(Rect2(-3, -5, 3, 43), trunk.lightened(0.24))
	draw_rect(Rect2(4, 4, 3, 22), trunk.darkened(0.2))
	draw_rect(Rect2(-19, -10, 7, 15), trunk.darkened(0.16))
	draw_rect(Rect2(12, -16, 8, 17), trunk.darkened(0.16))
	if broken:
		draw_rect(Rect2(-18, 22, 36, 25), Color("382d37"))
		draw_rect(Rect2(-15, 23, 30, 22), trunk)
		draw_rect(Rect2(-11, 22, 22, 4), Color("e0bd79") if resource_kind != "elderwood" else Color("e3c4ff"))
		draw_rect(Rect2(-5, 25, 10, 2), Color("61443b"))
		return
	match resource_kind:
		"deadtree":
			draw_rect(Rect2(-27, -31, 7, 28), Color("352e39"))
			draw_rect(Rect2(-24, -30, 4, 27), trunk.lightened(0.08))
			draw_rect(Rect2(-24, -30, 20, 5), trunk)
			draw_rect(Rect2(-21, -32, 6, 5), trunk.lightened(0.12))
			draw_rect(Rect2(14, -39, 7, 34), Color("352e39"))
			draw_rect(Rect2(16, -38, 4, 31), trunk.lightened(0.08))
			draw_rect(Rect2(5, -39, 16, 5), trunk)
			draw_rect(Rect2(-12, -18, 5, 5), Color("718a56"))
			draw_rect(Rect2(8, -25, 7, 4), Color("718a56"))
			draw_rect(Rect2(-21, -5, 5, 4), Color("806e58"))
		"elderwood":
			draw_rect(Rect2(-42, -42, 84, 48), Color("2a2344"))
			draw_rect(Rect2(-38, -48, 76, 43), Color("513e83"))
			draw_rect(Rect2(-31, -56, 61, 31), Color("7055a5"))
			draw_rect(Rect2(-22, -51, 37, 15), Color("9b80d1"))
			draw_rect(Rect2(-33, -35, 22, 13), Color("614c9b"))
			draw_rect(Rect2(10, -43, 26, 13), Color("604b98"))
			PixelTexture.scatter(self, Rect2(-25, -44, 50, 20), _texture_seed(4), 8, Color("c4a0ed", 0.3), Color("30254d", 0.35))
			draw_rect(Rect2(-26, -48, 11, 7), Color("c2a3ed"))
			draw_rect(Rect2(2, -54, 18, 6), Color("b696e8"))
			draw_rect(Rect2(17, -31, 7, 5), Color("e7d884"))
			draw_rect(Rect2(-16, -28, 5, 5), Color("c6afff"))
			draw_rect(Rect2(28, -45, 4, 4), Color("fff1a0"))
		_:
			# Layered, stepped foliage keeps each crown readable at game scale.
			draw_rect(Rect2(-40, -39, 80, 43), Color("203e35"))
			draw_rect(Rect2(-36, -47, 72, 43), Color("28563e"))
			draw_rect(Rect2(-30, -54, 60, 38), Color("347748"))
			draw_rect(Rect2(-24, -59, 48, 26), Color("3f884b"))
			draw_rect(Rect2(-44, -33, 23, 20), Color("306b42"))
			draw_rect(Rect2(19, -37, 25, 21), Color("2d633d"))
			PixelTexture.scatter(self, Rect2(-27, -47, 54, 28), _texture_seed(8), 12, Color("8fc45c", 0.3), Color("1e4935", 0.35))
			draw_rect(Rect2(-26, -50, 23, 10), Color("69ad51"))
			draw_rect(Rect2(1, -56, 20, 8), Color("5ba34c"))
			draw_rect(Rect2(-33, -30, 16, 8), Color("478b47"))
			draw_rect(Rect2(13, -28, 19, 7), Color("438746"))
			draw_rect(Rect2(-13, -41, 5, 4), Color("f1c96e"))
			draw_rect(Rect2(25, -45, 4, 4), Color("f08aab"))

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
		draw_rect(Rect2(-17, 7, 8, 3), light.lightened(0.18))
		return
	draw_rect(Rect2(-30, -13, 60, 39), Color("27283a"))
	draw_rect(Rect2(-26, -20, 52, 36), base.darkened(0.18))
	draw_rect(Rect2(-23, -18, 46, 31), base)
	draw_rect(Rect2(-18, -16, 26, 7), light)
	draw_rect(Rect2(-21, -7, 15, 5), base.lightened(0.12))
	draw_rect(Rect2(5, -12, 13, 7), light.darkened(0.08))
	draw_rect(Rect2(13, -5, 10, 9), base.darkened(0.28))
	draw_rect(Rect2(-13, 8, 29, 4), base.darkened(0.18))
	draw_rect(Rect2(-9, -11, 3, 4), Color("d1d0d2"))
	PixelTexture.scatter(self, Rect2(-20, -12, 40, 22), _texture_seed(16), 10, light.lightened(0.2), base.darkened(0.3))
	if ORE_COLORS.has(resource_kind):
		var ore: Color = ORE_COLORS[resource_kind]
		if resource_kind in ["crystal", "moonstone"]:
			draw_rect(Rect2(-18, -14, 40, 4), Color("29283d"))
			draw_rect(Rect2(-14, -34, 9, 22), ore)
			draw_rect(Rect2(-2, -42, 10, 30), ore.lightened(0.2))
			draw_rect(Rect2(11, -30, 8, 18), ore)
			draw_rect(Rect2(-11, -30, 3, 14), ore.lightened(0.26))
			draw_rect(Rect2(-2, -39, 3, 17), Color("ffffff", 0.85))
			draw_rect(Rect2(4, -26, 3, 11), ore.darkened(0.25))
		elif resource_kind == "relic":
			draw_rect(Rect2(-10, -8, 20, 14), Color("504a3c"))
			draw_rect(Rect2(-6, -5, 12, 8), ore)
			draw_rect(Rect2(-2, -3, 4, 4), Color("fff1c1"))
		else:
			for spot in [Vector2(-18, -7), Vector2(-4, 2), Vector2(8, -12), Vector2(14, 6), Vector2(-12, 8)]:
				draw_rect(Rect2(spot, Vector2(7, 6)), ore.darkened(0.16))
				draw_rect(Rect2(spot + Vector2(1, 1), Vector2(5, 4)), ore)
				draw_rect(Rect2(spot + Vector2(1, 1), Vector2(2, 2)), ore.lightened(0.35))

func _draw_bush() -> void:
	if broken:
		draw_rect(Rect2(-14, 4, 28, 8), Color("2b573d"))
		draw_rect(Rect2(-8, 0, 4, 6), Color("4e8c4c"))
		return
	draw_rect(Rect2(-26, 9, 52, 9), Color("172b30", 0.58))
	draw_rect(Rect2(-25, -10, 50, 28), Color("203e35"))
	draw_rect(Rect2(-22, -18, 32, 29), Color("306b42"))
	draw_rect(Rect2(-17, -23, 23, 27), Color("3c8048"))
	draw_rect(Rect2(1, -17, 27, 30), Color("2d633d"))
	draw_rect(Rect2(7, -12, 19, 23), Color("438746"))
	PixelTexture.scatter(self, Rect2(-15, -12, 30, 20), _texture_seed(24), 7, Color("86bb58", 0.32), Color("234a36", 0.35))
	draw_rect(Rect2(-13, -15, 8, 5), Color("73b357"))
	draw_rect(Rect2(4, -11, 9, 5), Color("66a950"))
	draw_rect(Rect2(-20, -3, 7, 4), Color("4d964a"))
	for berry in [Vector2(-12, -5), Vector2(12, -8), Vector2(4, 4)]:
		draw_rect(Rect2(berry, Vector2(6, 6)), Color("632b50"))
		draw_rect(Rect2(berry + Vector2(1, 1), Vector2(3, 3)), Color("e85f8d"))
		draw_rect(Rect2(berry + Vector2(1, 1), Vector2(2, 1)), Color("ff9db3"))

func _draw_mushroom() -> void:
	if broken:
		draw_rect(Rect2(-6, 6, 12, 3), Color("3b3446"))
		return
	var cap := Color("d86e5f") if resource_kind == "mushroom" else Color("4fd8b8")
	draw_rect(Rect2(-14, 8, 28, 6), Color(0.1, 0.1, 0.15, 0.4))
	draw_rect(Rect2(-4, -1, 8, 14), Color("513b49"))
	draw_rect(Rect2(-2, 0, 5, 11), Color("efe2c8"))
	draw_rect(Rect2(-14, -9, 28, 12), Color("422b3f"))
	draw_rect(Rect2(-12, -12, 24, 11), cap.darkened(0.2))
	draw_rect(Rect2(-8, -14, 16, 7), cap)
	draw_rect(Rect2(-8, -10, 4, 3), Color("fff3dc"))
	draw_rect(Rect2(3, -8, 4, 3), Color("fff3dc"))
	draw_rect(Rect2(-2, -5, 3, 2), Color("fff3dc"))
	draw_rect(Rect2(8, 2, 4, 7), Color("efe2c8"))
	if resource_kind == "glowcap":
		draw_rect(Rect2(-14, -14, 28, 26), Color(0.4, 1.0, 0.85, 0.12))
		draw_rect(Rect2(-1, -12, 3, 3), Color("fff6b0"))

func _draw_crate() -> void:
	if broken:
		draw_rect(Rect2(-26, 8, 22, 6), Color("5d4241"))
		draw_rect(Rect2(2, 10, 24, 5), Color("875738"))
		return
	var pos := Vector2(-32, -16)
	draw_rect(Rect2(pos + Vector2(-1, 5), Vector2(66, 32)), Color("27283a"))
	draw_rect(Rect2(pos + Vector2(2, 0), Vector2(60, 30)), Color("533b3a"))
	draw_rect(Rect2(pos + Vector2(4, 1), Vector2(56, 27)), Color("875738"))
	PixelTexture.scatter(self, Rect2(pos + Vector2(8, 9), Vector2(48, 12)), _texture_seed(32), 9, Color("d69b60", 0.3), Color("573b36", 0.35))
	draw_rect(Rect2(pos + Vector2(7, 3), Vector2(50, 5)), Color("c08a57"))
	for seam_y in [10, 20]:
		draw_rect(Rect2(pos + Vector2(5, seam_y), Vector2(54, 2)), Color("6c4838"))
	draw_rect(Rect2(pos + Vector2(28, 3), Vector2(7, 24)), Color("593c3e"))
	draw_rect(Rect2(pos + Vector2(4, 24), Vector2(56, 5)), Color("5d4241"))
	draw_rect(Rect2(pos + Vector2(22, 9), Vector2(20, 9)), Color("d39a55"))
	draw_rect(Rect2(pos + Vector2(26, 11), Vector2(12, 5)), Color("f2c76f"))

func _texture_seed(salt: int) -> int:
	return abs(int(position.x * 17.0 + position.y * 31.0)) + salt

func _draw_star_shard() -> void:
	if broken: return
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006 + global_position.x)
	draw_rect(Rect2(-10, 8, 20, 5), Color("172b30", 0.5))
	draw_rect(Rect2(-3, -16, 6, 24), Color("2a2344"))
	draw_rect(Rect2(-8, -8, 16, 8), Color("2a2344"))
	draw_rect(Rect2(-2, -15, 4, 22), Color("8df4ff"))
	draw_rect(Rect2(-7, -7, 14, 6), Color("8df4ff"))
	draw_rect(Rect2(-1, -13, 2, 6), Color("ffffff"))
	draw_rect(Rect2(-14, -22, 28, 34), Color(0.55, 0.95, 1.0, 0.10 + 0.12 * pulse))
