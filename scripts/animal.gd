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
	if animal_type == "chicken":
		draw_rect(Rect2(-9, -5, 18, 15), color)
		draw_rect(Rect2(-5, -11, 11, 8), color)
		draw_rect(Rect2(3, -8, 5, 3), Color("f0a54f"))
		draw_rect(Rect2(-3, 9, 3, 5), Color("dc9c55"))
		draw_rect(Rect2(4, 9, 3, 5), Color("dc9c55"))
	else:
		var size := 15.0 if animal_type == "deer" else 17.0
		draw_rect(Rect2(-size, -5, size * 2.0, 16), color)
		draw_rect(Rect2(size - 3, -13, 10, 12), color.lightened(0.08))
		draw_rect(Rect2(size + 3, -18, 3, 8), Color("d8c18a") if animal_type == "deer" else color.darkened(0.2))
		draw_rect(Rect2(size + 8, -18, 3, 8), Color("d8c18a") if animal_type == "deer" else color.darkened(0.2))
		draw_rect(Rect2(-10, 9, 4, 7), Color("443445"))
		draw_rect(Rect2(7, 9, 4, 7), Color("443445"))
		draw_rect(Rect2(size + 4, -8, 3, 3), Color("241d35"))
	if health < max_health and not dead:
		draw_rect(Rect2(-17, -25, 34, 5), Color("282139"))
		draw_rect(Rect2(-16, -24, 32.0 * float(health) / float(max_health), 3), Color("ff7185"))
