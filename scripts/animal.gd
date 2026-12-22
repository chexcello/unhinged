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
	if kind == "deer":
		health = 3
		move_speed = 52.0
		meat_yield = 3
	elif kind == "boar":
		health = 4
		move_speed = 35.0
		meat_yield = 4
	elif kind == "fox":
		health = 2
		move_speed = 68.0
		meat_yield = 2
	elif kind == "rabbit":
		health = 1
		move_speed = 75.0
		meat_yield = 1
	elif kind == "moon_wisp":
		health = 1
		move_speed = 42.0
		meat_yield = 0
	elif animal_type in ["fox", "rabbit", "moon_wisp"]:
		var walk := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
		var rare_color := Color("d08a55") if animal_type == "fox" else (Color("e9e4c8") if animal_type == "rabbit" else Color("9fe8ff"))
		var rare_size := 10.0 if animal_type == "rabbit" else 12.0
		draw_rect(Rect2(-rare_size - 2, 8, rare_size * 2.0 + 4, 6), Color(0.12,0.10,0.19,0.42))
		draw_set_transform(Vector2(0, -absf(sin(animation_clock * 10.0)) * (2.0 if walk > 0.1 else 0.4)), 0.0, Vector2(facing,1.0))
		draw_rect(Rect2(-rare_size, -5, rare_size * 2.0, 13), rare_color)
		draw_rect(Rect2(rare_size - 2, -12, 9, 9), rare_color.lightened(0.08))
		if animal_type == "rabbit":
			draw_rect(Rect2(rare_size + 2, -20, 3, 10), rare_color)
			draw_rect(Rect2(rare_size + 7, -20, 3, 10), rare_color)
		elif animal_type == "fox":
			draw_colored_polygon(PackedVector2Array([Vector2(-rare_size-8,-2),Vector2(-rare_size,-7),Vector2(-rare_size+2,4)]), Color("f3dfbd"))
			draw_rect(Rect2(rare_size+4,-9,2,2),Color("241d35"))
		else:
			draw_rect(Rect2(-4,-10,8,8),Color("dffcff",0.8))
			draw_rect(Rect2(-1,-13,2,2),Color("fff7c7"))
		draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
	else:
		health = 2
		move_speed = 30.0
		meat_yield = 1
	max_health = health

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("wildlife")
	player = get_tree().get_first_node_in_group("player") as Node2D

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
		if from_player.length() < 165.0:
			target_velocity = from_player.normalized() * move_speed * 1.8
	velocity = velocity.move_toward(target_velocity, 160.0 * delta)
	move_and_slide()
	if absf(velocity.x) > 1.0: facing = signf(velocity.x)
	queue_redraw()

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if dead: return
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
	if animal_type == "deer": color = Color("ad7951")
	elif animal_type == "boar": color = Color("806157")
	if flash > 0.0: color = Color("fff7e8")
	draw_rect(Rect2(-13, 7, 26, 7), Color(0.12, 0.10, 0.19, 0.42))
	var walk := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	var stride := sin(animation_clock * 11.0) * 2.0 * walk
	var body_bob := absf(sin(animation_clock * 11.0)) * 1.2 * walk
	draw_set_transform(Vector2(0, -body_bob), 0.0, Vector2(facing, 1.0))
	if animal_type == "chicken":
		var peck := 2.0 if walk < 0.05 and sin(animation_clock * 2.3) > 0.94 else 0.0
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
	else:
		var size := 15.0 if animal_type == "deer" else 17.0
		var tail_wag := sin(animation_clock * 3.4) * 2.0
		draw_rect(Rect2(-size - 2, -7, size * 2.0 + 5, 25), Color("3c3043"))
		draw_rect(Rect2(-size - 7, -1 + tail_wag, 8, 4), color.darkened(0.12))
		draw_rect(Rect2(size - 4, -15, 13, 15), Color("3c3043"))
		draw_rect(Rect2(-size, -5, size * 2.0, 16), color)
		draw_rect(Rect2(-size + 3, -3, size * 1.15, 8), color.lightened(0.14))
		draw_rect(Rect2(-4, 5, size, 4), color.darkened(0.12))
		draw_rect(Rect2(size - 2, -13, 9, 11), color.lightened(0.08))
		draw_rect(Rect2(size + 4, -10, 6, 5), color.lightened(0.14))
		draw_rect(Rect2(size + 3, -18, 3, 8), Color("d8c18a") if animal_type == "deer" else color.darkened(0.2))
		draw_rect(Rect2(size + 8, -18, 3, 8), Color("d8c18a") if animal_type == "deer" else color.darkened(0.2))
		draw_rect(Rect2(size + 3, -20, 2, 5), Color("d8c18a") if animal_type == "deer" else color.darkened(0.2))
		draw_rect(Rect2(size + 8, -21, 2, 6), Color("d8c18a") if animal_type == "deer" else color.darkened(0.2))
		draw_rect(Rect2(-10, 9 + stride, 5, 8), Color("443445"))
		draw_rect(Rect2(7, 9 - stride, 5, 8), Color("443445"))
		draw_rect(Rect2(-10, 9 + stride, 3, 6), Color("735541") if animal_type == "deer" else Color("534044"))
		draw_rect(Rect2(7, 9 - stride, 3, 6), Color("735541") if animal_type == "deer" else Color("534044"))
		draw_rect(Rect2(size + 4, -8, 3, 3), Color("241d35"))
		if animal_type == "boar":
			draw_rect(Rect2(size + 7, -6, 5, 4), Color("bca58b"))
			draw_rect(Rect2(size + 10, -5, 2, 2), Color("302435"))
		else:
			draw_rect(Rect2(size + 2, -4, 3, 4), Color("f4d18b"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if health < max_health and not dead:
		draw_rect(Rect2(-17, -25, 34, 5), Color("282139"))
		draw_rect(Rect2(-16, -24, 32.0 * float(health) / float(max_health), 3), Color("ff7185"))
