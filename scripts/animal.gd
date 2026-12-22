extends CharacterBody2D

signal meat_dropped(amount: int, at: Vector2)

var animal_type := "chicken"
var health := 2
var max_health := 2
var move_speed := 28.0
var meat_yield := 1
var player: Node2D
var wander_timer := 0.0
var wander_direction := Vector2.ZERO
var flash := 0.0
var dead := false
var animation_clock := 0.0
var facing := 1.0
# Phase 6 personalities
var awake := false            # rock mimic: false while it pretends to be a rock
var stolen: Dictionary = {}   # snatchling loot, returned double if caught
var steal_cooldown := 0.0
var prey: Node2D               # fox hunting target
var hunt_timer := 0.0
var silent_death := false

func configure(kind: String) -> void:
	animal_type = kind
	match kind:
		"deer":
			health = 3
			move_speed = 52.0
			meat_yield = 3
		"boar":
			health = 4
			move_speed = 35.0
			meat_yield = 4
		"fox":
			health = 2
			move_speed = 68.0
			meat_yield = 2
		"rabbit", "bellcap_bird":
			health = 1
			move_speed = 75.0 if kind == "rabbit" else 84.0
			meat_yield = 1
		"moon_wisp":
			health = 1
			move_speed = 42.0
			meat_yield = 0
		"frost_fox":
			health = 2
			move_speed = 72.0
			meat_yield = 1
		"storm_stag":
			health = 5
			move_speed = 66.0
			meat_yield = 2
		"glassback_tortoise":
			health = 5
			move_speed = 16.0
			meat_yield = 2
		"giant_chicken":
			health = 12
			move_speed = 18.0
			meat_yield = 0
		"rock_mimic":
			health = 3
			move_speed = 96.0
			meat_yield = 0
		"snatchling":
			health = 2
			move_speed = 92.0
			meat_yield = 0
		"runaway_chicken":
			health = 99
			move_speed = 150.0
			meat_yield = 0
		"walking_tree":
			health = 4
			move_speed = 22.0
			meat_yield = 0
		"shop_snail":
			health = 99
			move_speed = 9.0
			meat_yield = 0
		"gloop":
			health = 99
			move_speed = 58.0
			meat_yield = 0
		_:
			health = 2
			move_speed = 30.0
			meat_yield = 1
	max_health = health
	if kind == "giant_chicken":
		set_meta("kind", &"giant_chicken")
		set_meta("title", "THE BIG PECK")
	elif kind == "walking_tree":
		set_meta("kind", &"walking_tree")
		set_meta("title", "WALKING TREE")
	elif kind == "shop_snail":
		set_meta("kind", &"shop_snail")
		set_meta("title", "SHELLBY'S SLOW EMPORIUM")
	elif kind == "gloop":
		set_meta("kind", &"gloop")
		set_meta("title", "GLOOP")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("wildlife")
	player = get_tree().get_first_node_in_group("player") as Node2D
	if animal_type in ["giant_chicken", "gloop", "walking_tree", "shop_snail"]: add_to_group("stations")
	if animal_type in ["rabbit", "chicken"]: add_to_group("prey")

func _physics_process(delta: float) -> void:
	if dead: return
	animation_clock += delta
	flash = maxf(0.0, flash - delta)
	wander_timer -= delta
	if wander_timer <= 0.0:
		wander_timer = randf_range(1.0, 2.6)
		wander_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	steal_cooldown = maxf(0.0, steal_cooldown - delta)
	var target_velocity := wander_direction * move_speed * 0.42
	var special := _personality_velocity(delta)
	if special != Vector2.INF:
		velocity = velocity.move_toward(special, 220.0 * delta)
		move_and_slide()
		if absf(velocity.x) > 1.0: facing = signf(velocity.x)
		queue_redraw()
		return
	if is_instance_valid(player):
		var from_player := global_position - player.global_position
		if animal_type not in ["giant_chicken", "glassback_tortoise"] and from_player.length() < 165.0:
			target_velocity = from_player.normalized() * move_speed * 1.8
	if animal_type == "storm_stag":
		target_velocity = wander_direction * move_speed * (0.7 if _is_bad_weather() else 0.42)
	velocity = velocity.move_toward(target_velocity, 160.0 * delta)
	move_and_slide()
	if absf(velocity.x) > 1.0: facing = signf(velocity.x)
	queue_redraw()

## Returns a velocity for creatures with their own behaviour, or Vector2.INF for ordinary wandering.
func _personality_velocity(delta: float) -> Vector2:
	var to_player := (player.global_position - global_position) if is_instance_valid(player) else Vector2(9999, 0)
	match animal_type:
		"rock_mimic":
			if not awake:
				if to_player.length() < 96.0:
					awake = true
					_toast("THAT ROCK JUST GREW LEGS!")
				return Vector2.ZERO
			if to_player.length() > 520.0:
				awake = false   # far enough away: it settles down and pretends again
				return Vector2.ZERO
			return -to_player.normalized() * move_speed
		"snatchling":
			if not stolen.is_empty():
				if to_player.length() > 900.0: return Vector2.ZERO
				return -to_player.normalized() * move_speed * 1.15
			var game := _game()
			if steal_cooldown <= 0.0 and is_instance_valid(game) and int(game.call("count", "coins")) > 0 and to_player.length() < 260.0:
				if to_player.length() < 36.0:
					_steal(game)
					return -to_player.normalized() * move_speed
				return to_player.normalized() * move_speed * 0.8
			return Vector2.INF
		"runaway_chicken":
			if to_player.length() < 38.0:
				dead = true
				var depth: Node = _game().get("world_depth") if is_instance_valid(_game()) else null
				if is_instance_valid(depth): depth.call("on_chicken_caught", self)
				queue_free()
				return Vector2.ZERO
			if to_player.length() < 200.0:
				# zig-zag: fast but erratic, so a sprinting player can corner it
				var away := -to_player.normalized()
				return away.rotated(sin(animation_clock * 5.0) * 0.9) * move_speed
			return wander_direction * move_speed * 0.3
		"walking_tree":
			# the whole group shares one heading derived from the day, so they walk in single file
			var game := _game()
			var day := int(game.get("day_count")) if is_instance_valid(game) else 1
			var heading := Vector2.RIGHT.rotated(float(day) * 2.39996)
			return heading * move_speed + Vector2(0, sin(animation_clock * 2.0 + global_position.x * 0.01) * 6.0)
		"shop_snail":
			return wander_direction * move_speed
		"gloop":
			if to_player.length() > 2000.0 or to_player.length() < 54.0: return Vector2.ZERO
			return to_player.normalized() * move_speed * clampf((to_player.length() - 54.0) / 80.0, 0.2, 1.6)
		"fox", "frost_fox":
			hunt_timer -= delta
			if hunt_timer <= 0.0:
				hunt_timer = 1.2
				prey = _find_prey()
			if is_instance_valid(prey) and not bool(prey.get("dead")):
				var to_prey := prey.global_position - global_position
				if to_prey.length() < 28.0:
					prey.call("caught_by_predator")
					prey = null
					hunt_timer = 8.0   # well fed, rests a while
					return Vector2.ZERO
				return to_prey.normalized() * move_speed * 1.6
		"rabbit", "chicken":
			var hunter := _nearest_in_group("predators", 150.0)
			if is_instance_valid(hunter):
				return (global_position - hunter.global_position).normalized() * move_speed * 0.95
	return Vector2.INF

func _find_prey() -> Node2D:
	if not is_in_group("predators"): add_to_group("predators")
	return _nearest_in_group("prey", 240.0)

func _nearest_in_group(group: String, radius: float) -> Node2D:
	var best: Node2D
	var best_d := radius
	for node in get_tree().get_nodes_in_group(group):
		if node == self or not is_instance_valid(node) or not (node is Node2D) or not node.is_visible_in_tree(): continue
		var d := global_position.distance_to((node as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = node
	return best

func caught_by_predator() -> void:
	if dead: return
	dead = true
	silent_death = true
	var game := _game()
	if is_instance_valid(game) and is_instance_valid(player) and player.global_position.distance_to(global_position) < 360.0:
		game.call("spawn_burst", global_position, Color("f6e9c8"), 6)
		_toast("A FOX CAUGHT ITS DINNER")
	queue_free()

func _steal(game: Node) -> void:
	var take := mini(int(game.call("count", "coins")), randi_range(3, 8))
	if take <= 0 or not game.call("remove_inventory", "coins", take): return
	stolen["coins"] = int(stolen.get("coins", 0)) + take
	steal_cooldown = 20.0
	if is_instance_valid(player): velocity = (global_position - player.global_position).normalized() * move_speed * 1.4
	_toast("A SNATCHLING GRABBED %d COINS! CATCH IT FOR DOUBLE" % take)

## Called by the game when this creature is defeated; returns what the player gets back.
func special_loot() -> Dictionary:
	match animal_type:
		"rock_mimic": return {"stone": 3, "copper_ore": 2, "crystals": 1 if randf() < 0.35 else 0}
		"snatchling":
			var loot := {}
			for k in stolen: loot[k] = int(stolen[k]) * 2
			if loot.is_empty(): loot["scrap"] = 1
			return loot
	return {}

func _game() -> Node:
	return get_tree().get_first_node_in_group("game")

func _toast(text: String) -> void:
	var game := _game()
	if is_instance_valid(game) and is_instance_valid(player) and player.global_position.distance_to(global_position) < 420.0:
		game.call("toast", text, 2.6)

func _is_bad_weather() -> bool:
	var game := get_tree().get_first_node_in_group("game")
	return is_instance_valid(game) and str(game.get("weather")) in ["rain", "snow"]

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if dead: return
	if animal_type in ["giant_chicken", "gloop", "runaway_chicken", "shop_snail"]:
		velocity += impulse
		return
	if animal_type == "rock_mimic": awake = true
	health -= amount
	flash = 0.15
	velocity += impulse
	if health <= 0:
		dead = true
		meat_dropped.emit(meat_yield, global_position)
		queue_free()
	queue_redraw()

func _draw() -> void:
	var color := Color("f6e9c8")
	match animal_type:
		"deer": color = Color("ad7951")
		"boar": color = Color("806157")
		"storm_stag": color = Color("8ba69a")
		"frost_fox": color = Color("d8e6e9")
		"glassback_tortoise": color = Color("9caa78")
		"bellcap_bird": color = Color("bd8dce")
		"giant_chicken": color = Color("fff0bd")
	if flash > 0.0: color = Color("fff7e8")
	var walk := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	if animal_type in ["fox", "rabbit", "frost_fox", "moon_wisp"]:
		_draw_small_creature(color, walk)
		return
	if animal_type == "glassback_tortoise":
		_draw_tortoise(color, walk)
		return
	if animal_type == "bellcap_bird":
		_draw_bellcap_bird(color)
		return
	if animal_type == "rock_mimic":
		_draw_rock_mimic(walk)
		return
	if animal_type == "snatchling":
		_draw_snatchling(walk)
		return
	if animal_type == "gloop":
		_draw_gloop(walk)
		return
	if animal_type == "walking_tree":
		_draw_walking_tree(walk)
		return
	if animal_type == "shop_snail":
		_draw_shop_snail()
		return
	var body_scale := Vector2(1.65, 1.65) if animal_type == "giant_chicken" else Vector2.ONE
	draw_set_transform(Vector2(0, -absf(sin(animation_clock * 11.0)) * 1.2 * walk), 0.0, body_scale * Vector2(facing, 1.0))
	if animal_type in ["chicken", "giant_chicken", "runaway_chicken"]:
		_draw_chicken(color, walk)
	else:
		_draw_quadruped(color, walk)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if health < max_health and not dead:
		draw_rect(Rect2(-17, -25, 34, 5), Color("282139"))
		draw_rect(Rect2(-16, -24, 32.0 * float(health) / float(max_health), 3), Color("ff7185"))

func _draw_small_creature(color: Color, walk: float) -> void:
	var size := 10.0 if animal_type == "rabbit" else 12.0
	if animal_type == "fox": color = Color("d08a55")
	elif animal_type == "rabbit": color = Color("e9e4c8")
	elif animal_type == "moon_wisp": color = Color("9fe8ff")
	draw_rect(Rect2(-size - 2, 8, size * 2.0 + 4, 6), Color(0.12, 0.10, 0.19, 0.42))
	draw_set_transform(Vector2(0, -absf(sin(animation_clock * 10.0)) * (2.0 if walk > 0.1 else 0.4)), 0.0, Vector2(facing, 1.0))
	draw_rect(Rect2(-size, -5, size * 2.0, 13), color)
	draw_rect(Rect2(size - 2, -12, 9, 9), color.lightened(0.08))
	if animal_type == "rabbit":
		draw_rect(Rect2(size + 2, -20, 3, 10), color)
		draw_rect(Rect2(size + 7, -20, 3, 10), color)
	elif animal_type in ["fox", "frost_fox"]:
		draw_colored_polygon(PackedVector2Array([Vector2(-size - 8, -2), Vector2(-size, -7), Vector2(-size + 2, 4)]), Color("f3dfbd"))
		draw_rect(Rect2(size + 4, -9, 2, 2), Color("241d35"))
	else:
		draw_rect(Rect2(-4, -10, 8, 8), Color("dffcff", 0.8))
		draw_rect(Rect2(-1, -13, 2, 2), Color("fff7c7"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_chicken(color: Color, walk: float) -> void:
	var stride := sin(animation_clock * 11.0) * 2.0 * walk
	var peck := 2.0 if walk < 0.05 and sin(animation_clock * 2.3) > 0.94 else 0.0
	draw_rect(Rect2(-13, 7, 26, 7), Color(0.12, 0.10, 0.19, 0.42))
	draw_rect(Rect2(-11, -7, 23, 19), Color("3c3043"))
	draw_rect(Rect2(-9, -5, 19, 15), color)
	draw_rect(Rect2(-6, -11 + peck, 13, 9), Color("3c3043"))
	draw_rect(Rect2(-4, -10 + peck, 10, 7), color.lightened(0.06))
	draw_rect(Rect2(-7, -3, 10, 7), color.lightened(0.2))
	draw_rect(Rect2(2, 1, 7, 5), color.darkened(0.12))
	draw_rect(Rect2(3, -7 + peck, 6, 3), Color("f0a54f"))
	draw_rect(Rect2(6, -8 + peck, 3, 2), Color("a94255"))
	draw_rect(Rect2(2, -8, 2, 2), Color("241d35"))
	draw_rect(Rect2(-3, 9 + stride, 4, 6), Color("443445"))
	draw_rect(Rect2(4, 9 - stride, 4, 6), Color("443445"))
	draw_rect(Rect2(-4, 13 + stride, 6, 2), Color("dc9c55"))
	draw_rect(Rect2(3, 13 - stride, 6, 2), Color("dc9c55"))

func _draw_quadruped(color: Color, walk: float) -> void:
	var size := 15.0 if animal_type in ["deer", "storm_stag"] else 17.0
	var stride := sin(animation_clock * 11.0) * 2.0 * walk
	var tail_wag := sin(animation_clock * 3.4) * 2.0
	draw_rect(Rect2(-size - 2, -7, size * 2.0 + 5, 25), Color("3c3043"))
	draw_rect(Rect2(-size - 7, -1 + tail_wag, 8, 4), color.darkened(0.12))
	draw_rect(Rect2(size - 4, -15, 13, 15), Color("3c3043"))
	draw_rect(Rect2(-size, -5, size * 2.0, 16), color)
	draw_rect(Rect2(-size + 3, -3, size * 1.15, 8), color.lightened(0.14))
	draw_rect(Rect2(-4, 5, size, 4), color.darkened(0.12))
	draw_rect(Rect2(size - 2, -13, 9, 11), color.lightened(0.08))
	draw_rect(Rect2(size + 4, -10, 6, 5), color.lightened(0.14))
	draw_rect(Rect2(-10, 9 + stride, 5, 8), Color("443445"))
	draw_rect(Rect2(7, 9 - stride, 5, 8), Color("443445"))
	draw_rect(Rect2(size + 4, -8, 3, 3), Color("241d35"))
	if animal_type == "boar":
		draw_rect(Rect2(size + 7, -6, 5, 4), Color("bca58b"))
		draw_rect(Rect2(size + 10, -5, 2, 2), Color("302435"))
	elif animal_type == "storm_stag":
		draw_rect(Rect2(size + 6, -28, 3, 14), Color("e6e3c9"))
		draw_rect(Rect2(size + 6, -28, 11, 3), Color("e6e3c9"))
		draw_rect(Rect2(size + 14, -31, 3, 7), Color("e6e3c9"))
	else:
		draw_rect(Rect2(size + 2, -4, 3, 4), Color("f4d18b"))

func _draw_tortoise(color: Color, walk: float) -> void:
	var stride := sin(animation_clock * 6.0) * 1.0 * walk
	draw_rect(Rect2(-22, 7, 44, 18), Color(0.12, 0.10, 0.19, 0.42))
	draw_rect(Rect2(-22, 3, 44, 21), Color("39433f"))
	draw_rect(Rect2(-19, -10, 38, 21), Color("546b62"))
	draw_rect(Rect2(-14, -15, 28, 17), Color("a9d8bd"))
	draw_rect(Rect2(-11, -11, 6, 5), Color("d9fff0"))
	draw_rect(Rect2(10, -5, 13, 11), color)
	for x in [-15, 8]: draw_rect(Rect2(x, 17 + stride, 7, 8), Color("6a5548"))

func _draw_bellcap_bird(color: Color) -> void:
	draw_rect(Rect2(-13, 8, 26, 6), Color(0.12, 0.10, 0.19, 0.42))
	draw_colored_polygon(PackedVector2Array([Vector2(-13, 0), Vector2(-3, -8), Vector2(12, -2), Vector2(14, 8), Vector2(-8, 10)]), color)
	draw_colored_polygon(PackedVector2Array([Vector2(3, -2), Vector2(15, -7), Vector2(11, 2)]), Color("f0bb58"))
	draw_rect(Rect2(-3, -10, 3, 3), Color("241d35"))
	draw_rect(Rect2(-5, 8, 3, 8), Color("63503f"))
	draw_rect(Rect2(3, 8, 3, 8), Color("63503f"))

func _draw_rock_mimic(walk: float) -> void:
	var bob := -absf(sin(animation_clock * 14.0)) * 2.0 * walk if awake else 0.0
	draw_rect(Rect2(-20, 12, 40, 7), Color(0.09, 0.08, 0.14, 0.45))
	if awake:
		var step := 3.0 if sin(animation_clock * 18.0) > 0.0 else -3.0
		for x in [-12.0, -4.0, 6.0, 13.0]:
			draw_rect(Rect2(x + (step if int(x) % 2 == 0 else -step), 8, 3, 8), Color("3a3240"))
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(facing, 1.0))
	draw_rect(Rect2(-18, -14, 36, 26), Color("2c2935"))
	draw_rect(Rect2(-16, -12, 32, 22), Color("8a8796"))
	draw_rect(Rect2(-12, -12, 14, 6), Color("a9a6b4"))
	draw_rect(Rect2(4, 2, 10, 6), Color("6d6a79"))
	draw_rect(Rect2(-6, -4, 5, 4), Color("e9935a"))
	if awake:
		draw_rect(Rect2(6, -8, 4, 4), Color("fff7e8"))
		draw_rect(Rect2(12, -8, 4, 4), Color("fff7e8"))
		draw_rect(Rect2(8, -7, 2, 2), Color("10151d"))
		draw_rect(Rect2(14, -7, 2, 2), Color("10151d"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_snatchling(walk: float) -> void:
	var bob := -absf(sin(animation_clock * 16.0)) * 2.5 * walk
	draw_rect(Rect2(-10, 9, 20, 5), Color(0.09, 0.08, 0.14, 0.45))
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(facing, 1.0))
	draw_rect(Rect2(-9, -10, 18, 19), Color("1d2a24"))
	draw_rect(Rect2(-7, -8, 14, 15), Color("5f8f4e"))
	draw_rect(Rect2(-11, -12, 5, 6), Color("5f8f4e"))
	draw_rect(Rect2(6, -12, 5, 6), Color("5f8f4e"))
	draw_rect(Rect2(-4, -5, 3, 3), Color("ffd96b"))
	draw_rect(Rect2(2, -5, 3, 3), Color("ffd96b"))
	draw_rect(Rect2(-3, 1, 7, 2), Color("1d2a24"))
	if not stolen.is_empty():
		draw_rect(Rect2(-14, -2, 8, 9), Color("806157"))
		draw_rect(Rect2(-12, -4, 4, 3), Color("ffd96b"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_gloop(walk: float) -> void:
	var squash := 1.0 + sin(animation_clock * 6.0) * 0.08 + walk * 0.1
	draw_rect(Rect2(-13, 8, 26, 5), Color(0.09, 0.08, 0.14, 0.4))
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(squash * facing, 2.0 - squash))
	draw_rect(Rect2(-13, -10, 26, 19), Color("3b2f5c"))
	draw_rect(Rect2(-11, -12, 22, 20), Color("b48cff"))
	draw_rect(Rect2(-8, -10, 8, 4), Color("e3d2ff"))
	draw_rect(Rect2(-5, -4, 3, 4), Color("10151d"))
	draw_rect(Rect2(3, -4, 3, 4), Color("10151d"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_walking_tree(walk: float) -> void:
	var step := sin(animation_clock * 6.0)
	draw_rect(Rect2(-22, 26, 44, 9), Color(0.09, 0.14, 0.16, 0.5))
	draw_rect(Rect2(-9 + step * 3.0, 14, 5, 14), Color("4d3730"))
	draw_rect(Rect2(4 - step * 3.0, 14, 5, 14), Color("4d3730"))
	draw_rect(Rect2(-8, -8, 16, 26), Color("382d37"))
	draw_rect(Rect2(-6, -7, 12, 24), Color("704b3d"))
	draw_rect(Rect2(-3, 0, 2, 3), Color("10151d"))
	draw_rect(Rect2(2, 0, 2, 3), Color("10151d"))
	var sway := sin(animation_clock * 3.0) * 2.0
	draw_rect(Rect2(-26 + sway, -40, 52, 34), Color("1f3b2c"))
	draw_rect(Rect2(-23 + sway, -38, 46, 30), Color("4f8a4b"))
	draw_rect(Rect2(-16 + sway, -36, 18, 8), Color("78b35c"))
	draw_rect(Rect2(-30 + sway, -22, 8, 4), Color("704b3d"))
	if health < max_health:
		draw_rect(Rect2(-17, -48, 34, 5), Color("282139"))
		draw_rect(Rect2(-16, -47, 32.0 * float(health) / float(max_health), 3), Color("8ee28b"))

func _draw_shop_snail() -> void:
	var ooze := sin(animation_clock * 2.0) * 1.5
	draw_rect(Rect2(-40, 14, 84, 8), Color(0.55, 0.85, 0.9, 0.25))
	draw_rect(Rect2(-38, 4, 74, 12), Color("2c2935"))
	draw_rect(Rect2(-36, 5, 70, 10), Color("c9b08a"))
	draw_rect(Rect2(28 + ooze, -10, 10, 18), Color("c9b08a"))
	draw_rect(Rect2(30 + ooze, -20, 2, 10), Color("c9b08a"))
	draw_rect(Rect2(35 + ooze, -20, 2, 10), Color("c9b08a"))
	draw_rect(Rect2(29 + ooze, -23, 4, 4), Color("10151d"))
	draw_rect(Rect2(34 + ooze, -23, 4, 4), Color("10151d"))
	draw_rect(Rect2(-30, -30, 50, 36), Color("3b2f5c"))
	draw_rect(Rect2(-28, -28, 46, 32), Color("e98a6b"))
	draw_rect(Rect2(-18, -18, 26, 14), Color("c96a55"))
	draw_rect(Rect2(-10, -12, 10, 6), Color("e98a6b"))
	for i in 6:
		draw_rect(Rect2(-32 + i * 9, -40, 9, 8), Color("fff0bd") if i % 2 == 0 else Color("5fa0c9"))
	draw_rect(Rect2(-30, -44, 54, 4), Color("3b2f5c"))
