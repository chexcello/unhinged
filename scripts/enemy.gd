extends CharacterBody2D

signal died(xp_reward: int, world_position: Vector2)

const ProjectileScript := preload("res://scripts/projectile.gd")
const EnemyCatalog := preload("res://scripts/enemy_catalog.gd")
const MAX_TYPES := ["melee", "ranged", "fast", "heavy", "explosive", "flying", "summoner"]

var enemy_type := "melee"
var health := 3
var max_health := 3
var move_speed := 62.0
var attack_damage := 1
var attack_range := 27.0
var attack_cooldown := 1.0
var attack_timer := 0.0
var summon_timer := 5.0
var flash_timer := 0.0
var player: Node2D
var death_started := false
var knockback_velocity := Vector2.ZERO
var wave_level := 1
var data: Resource

func configure(type_name: String, wave: int) -> void:
	enemy_type = type_name if type_name in MAX_TYPES else "melee"
	wave_level = wave
	data = EnemyCatalog.create_for_wave(enemy_type, wave_level)
	max_health = data.get("max_health")
	health = data.get("max_health")
	move_speed = data.get("move_speed")
	attack_damage = data.get("attack_damage")
	attack_range = data.get("attack_range")
	attack_cooldown = data.get("attack_cooldown")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("enemies")
	if data == null: configure(enemy_type, wave_level)
	if enemy_type == "flying":
		collision_mask = 0
	player = get_tree().get_first_node_in_group("player") as Node2D

func _physics_process(delta: float) -> void:
	if death_started: return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node2D
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	summon_timer -= delta
	flash_timer = maxf(0.0, flash_timer - delta)
	var offset := player.global_position - global_position
	var distance := offset.length()
	var game := get_tree().current_scene
	var safe_at_home: bool = game.has_method("is_player_sheltered") and bool(game.call("is_player_sheltered"))
	var target_velocity := Vector2.ZERO
	if safe_at_home:
		target_velocity = Vector2.ZERO
	elif enemy_type == "ranged" or enemy_type == "summoner":
		if distance > attack_range * 0.82: target_velocity = offset.normalized() * move_speed
		elif distance < attack_range * 0.56: target_velocity = -offset.normalized() * move_speed * 0.72
	else:
		if distance > attack_range: target_velocity = offset.normalized() * move_speed
	velocity = target_velocity + knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 680.0 * delta)
	move_and_slide()
	if not safe_at_home and distance <= attack_range and attack_timer <= 0.0:
		_attack(offset.normalized())
	if not safe_at_home and enemy_type == "summoner" and summon_timer <= 0.0 and get_tree().get_nodes_in_group("enemies").size() < 13:
		summon_timer = maxf(3.2, 6.0 - wave_level * 0.07)
		if game.has_method("spawn_enemy_type"):
			game.call("spawn_enemy_type", "melee", global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
	queue_redraw()

func _attack(direction: Vector2) -> void:
	attack_timer = attack_cooldown
	if enemy_type == "ranged" or enemy_type == "summoner":
		var shot := Area2D.new()
		shot.set_script(ProjectileScript)
		shot.global_position = global_position + direction * 16.0
		shot.call("setup", direction, 250.0, 1, Color("ff789c"), &"single", &"enemy", 5.0, self)
		get_tree().current_scene.add_child(shot)
	elif enemy_type == "explosive":
		_explode(direction * 95.0)
		_die()
	else:
		player.call("take_damage", 1, direction * 28.0)

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if death_started: return
	health -= amount
	flash_timer = 0.12
	knockback_velocity += impulse
	if health <= 0:
		if enemy_type == "explosive":
			_explode(Vector2.ZERO)
		_die()
	queue_redraw()

func _explode(impulse: Vector2 = Vector2.ZERO) -> void:
	var game := get_tree().current_scene
	var safe_at_home: bool = game.has_method("is_player_sheltered") and bool(game.call("is_player_sheltered"))
	if not safe_at_home and is_instance_valid(player) and player.global_position.distance_to(global_position) < 72.0:
		var push := impulse
		if push.length_squared() < 0.01:
			push = (player.global_position - global_position).normalized() * 48.0
		player.call("take_damage", 1, push)
	if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, Color("ff8a59"), 14)

func _die() -> void:
	if death_started: return
	death_started = true
	collision_layer = 0
	collision_mask = 0
	died.emit(data.get("xp_reward"), global_position)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.4, 0.1), 0.13)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var size := 12.0
	var body_color := Color("934de0")
	match enemy_type:
		"ranged": body_color = Color("e45aa7")
		"fast": body_color = Color("54cfb0"); size = 9.0
		"heavy": body_color = Color("7347ad"); size = 17.0
		"explosive": body_color = Color("f07842")
		"flying": body_color = Color("54aeea")
		"summoner": body_color = Color("b26ad8"); size = 14.0
	if flash_timer > 0.0: body_color = Color("fff0ca")
	draw_rect(Rect2(-size - 2.0, size * 0.55, (size + 2.0) * 2.0, 7), Color(0.12, 0.10, 0.19, 0.52))
	draw_rect(Rect2(-size, -size, size * 2.0, size * 1.7), body_color)
	if enemy_type == "flying":
		var flap := sin(Time.get_ticks_msec() * 0.012) * 3.0
		draw_rect(Rect2(-size - 8, -4 - flap, 8, 5), Color("b3e5ff"))
		draw_rect(Rect2(size, -4 + flap, 8, 5), Color("b3e5ff"))
	else:
		draw_rect(Rect2(-size - 4, -size - 5, 7, 8), body_color.darkened(0.25))
		draw_rect(Rect2(size - 3, -size - 5, 7, 8), body_color.darkened(0.25))
	draw_rect(Rect2(-size * 0.62, -2, 5, 5), Color("fff2a3"))
	draw_rect(Rect2(size * 0.22, -2, 5, 5), Color("fff2a3"))
	draw_rect(Rect2(-size * 0.5, -1, 2, 3), Color("27203f"))
	draw_rect(Rect2(size * 0.31, -1, 2, 3), Color("27203f"))
	if health < max_health:
		draw_rect(Rect2(-size, -size - 12, size * 2.0, 3), Color("281e37"))
		draw_rect(Rect2(-size, -size - 12, size * 2.0 * float(health) / float(max_health), 3), Color("ff607a"))
