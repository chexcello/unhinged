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
		_:
			health = 2
			move_speed = 30.0
			meat_yield = 1
	max_health = health
	if kind == "giant_chicken":
		set_meta("kind", &"giant_chicken")
		set_meta("title", "THE BIG PECK")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("wildlife")
	player = get_tree().get_first_node_in_group("player") as Node2D
	if animal_type == "giant_chicken": add_to_group("stations")

func _physics_process(delta: float) -> void:
	if dead: return
	animation_clock += delta
	flash = maxf(0.0, flash - delta)
	wander_timer -= delta
	if wander_timer <= 0.0:
		wander_timer = randf_range(1.0, 2.6)
		wander_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	var target_velocity := wander_direction * move_speed * 0.42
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

func _is_bad_weather() -> bool:
	var game := get_tree().get_first_node_in_group("game")
	return is_instance_valid(game) and str(game.get("weather")) in ["rain", "snow"]

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if dead: return
	if animal_type == "giant_chicken":
		velocity += impulse
		return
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
	var body_scale := Vector2(1.65, 1.65) if animal_type == "giant_chicken" else Vector2.ONE
	draw_set_transform(Vector2(0, -absf(sin(animation_clock * 11.0)) * 1.2 * walk), 0.0, body_scale * Vector2(facing, 1.0))
	if animal_type in ["chicken", "giant_chicken"]:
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
