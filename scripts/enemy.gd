extends CharacterBody2D

signal died(xp_reward: int, world_position: Vector2)

const ProjectileScript := preload("res://scripts/projectile.gd")
const EnemyCatalog := preload("res://scripts/enemy_catalog.gd")
const MAX_TYPES := ["melee", "ranged", "fast", "heavy", "explosive", "flying", "summoner", "slime", "slimelet", "bat", "golem", "skeleton", "lurker", "wraith", "hound", "warden", "stalker", "ember", "rootmaw", "crag_golem", "bog_mother"]
const RANGED_TYPES := ["ranged", "summoner", "golem", "skeleton"]
const FLYING_TYPES := ["flying", "bat", "wraith"]
const MINIBOSSES := ["rootmaw", "crag_golem", "bog_mother"]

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
var elite := false
var territory := false
var slow_timer := 0.0
var special_timer := 3.0
var lunge_timer := 0.0
var clock := 0.0
var revealed := true
var size_scale := 1.0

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
	if enemy_type == "lurker": revealed = false
	if is_miniboss(): size_scale = 2.4

func make_elite() -> void:
	if elite or is_miniboss(): return
	elite = true
	max_health = int(ceil(max_health * 2.6))
	health = max_health
	attack_damage += 1
	move_speed *= 1.08
	size_scale = 1.35

func is_miniboss() -> bool:
	return enemy_type in MINIBOSSES

func xp_reward() -> int:
	var base: int = data.get("xp_reward")
	return base * 3 if elite else base

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("enemies")
	if data == null: configure(enemy_type, wave_level)
	if enemy_type in FLYING_TYPES:
		collision_mask = 0
	if is_miniboss() or elite:
		var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node and shape_node.shape is CircleShape2D:
			var bigger := (shape_node.shape as CircleShape2D).duplicate() as CircleShape2D
			bigger.radius *= size_scale
			shape_node.shape = bigger
	player = get_tree().get_first_node_in_group("player") as Node2D

func _physics_process(delta: float) -> void:
	if death_started: return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node2D
		return
	clock += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	summon_timer -= delta
	special_timer -= delta
	lunge_timer = maxf(0.0, lunge_timer - delta)
	slow_timer = maxf(0.0, slow_timer - delta)
	flash_timer = maxf(0.0, flash_timer - delta)
	var offset := player.global_position - global_position
	var distance := offset.length()
	var game := get_tree().current_scene
	var safe_at_home: bool = game.has_method("is_player_sheltered") and bool(game.call("is_player_sheltered"))
	var speed := move_speed * (0.55 if slow_timer > 0.0 else 1.0)
	var target_velocity := Vector2.ZERO
	if enemy_type == "lurker" and not revealed and distance < 150.0:
		revealed = true
		lunge_timer = 0.5
	if safe_at_home:
		target_velocity = Vector2.ZERO
	elif is_miniboss():
		if distance > 120.0: target_velocity = offset.normalized() * speed
	elif enemy_type in RANGED_TYPES:
		if distance > attack_range * 0.82: target_velocity = offset.normalized() * speed
		elif distance < attack_range * 0.56: target_velocity = -offset.normalized() * speed * 0.72
	elif enemy_type == "lurker" and not revealed:
		target_velocity = offset.normalized() * speed * 0.25 if distance < 420.0 else Vector2.ZERO
	else:
		if distance > attack_range: target_velocity = offset.normalized() * speed
		if enemy_type in ["slime", "slimelet"]:
			target_velocity *= maxf(0.0, sin(clock * 6.0)) * 1.9
		elif enemy_type == "bat":
			target_velocity += offset.normalized().orthogonal() * sin(clock * 7.0) * speed * 0.7
		elif enemy_type == "hound" and lunge_timer <= 0.0 and special_timer <= 0.0 and distance < 170.0:
			special_timer = 2.4
			lunge_timer = 0.32
		elif enemy_type == "stalker" and lunge_timer <= 0.0 and distance > 170.0 and distance < 360.0:
			special_timer = maxf(special_timer, 0.0)
			if special_timer <= 0.0:
				special_timer = 4.0
				global_position = player.global_position - offset.normalized() * 48.0
				if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, Color("8b6fa6"), 7)
		elif enemy_type == "ember" and attack_timer <= 0.0 and distance < attack_range:
			attack_timer = attack_cooldown
			_shoot(offset.normalized(), 220.0, Color("ff9a55"), 6.0)
			if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, Color("ff9a55"), 4)
		if lunge_timer > 0.0: target_velocity *= 2.2
	velocity = target_velocity + knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 680.0 * delta)
	move_and_slide()
	if safe_at_home:
		queue_redraw()
		return
	if enemy_type == "wraith" and special_timer <= 0.0 and distance > 80.0:
		special_timer = randf_range(3.5, 5.5)
		if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, Color("c9b8ff"), 8)
		global_position = player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(95.0, 140.0)
		if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, Color("c9b8ff"), 8)
	if is_miniboss():
		_miniboss_attacks(offset, distance, game)
	elif distance <= attack_range and attack_timer <= 0.0:
		_attack(offset.normalized())
	if enemy_type == "summoner" and summon_timer <= 0.0 and get_tree().get_nodes_in_group("enemies").size() < 13:
		summon_timer = maxf(3.2, 6.0 - wave_level * 0.07)
		if game.has_method("spawn_enemy_type"):
			game.call("spawn_enemy_type", "melee", global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30)))
	queue_redraw()

func _miniboss_attacks(offset: Vector2, distance: float, game: Node) -> void:
	if distance < 34.0 * size_scale and attack_timer <= 0.0:
		attack_timer = 1.0
		player.call("take_damage", attack_damage, offset.normalized() * 60.0)
	if special_timer <= 0.0 and distance < attack_range:
		special_timer = attack_cooldown * (0.7 if health < max_health / 2 else 1.0)
		match enemy_type:
			"rootmaw": _radial_burst(10, 210.0, Color("8fd77b"), 5.0, clock * 0.7)
			"crag_golem":
				_radial_burst(8, 190.0, Color("a08d78"), 7.0, 0.0)
				_shoot(offset.normalized(), 260.0, Color("d98a55"), 9.0)
			"bog_mother": _radial_burst(12, 170.0, Color("8b6fa6"), 5.0, clock)
	if summon_timer <= 0.0 and game.has_method("spawn_enemy_type"):
		summon_timer = 7.0 if health > max_health / 2 else 5.0
		var minion := "hound"
		if enemy_type == "crag_golem": minion = "golem" if randf() < 0.3 else "bat"
		elif enemy_type == "bog_mother": minion = "lurker"
		for i in 2:
			game.call("spawn_enemy_type", minion, global_position + Vector2(randf_range(-60, 60), randf_range(-60, 60)), true)

func _radial_burst(count: int, speed: float, color: Color, radius: float, spin: float) -> void:
	for i in count:
		_shoot(Vector2.RIGHT.rotated(TAU * float(i) / float(count) + spin), speed, color, radius)

func _shoot(direction: Vector2, speed: float, color: Color, radius: float) -> void:
	var shot := Area2D.new()
	shot.set_script(ProjectileScript)
	shot.global_position = global_position + direction * (16.0 * size_scale)
	shot.call("setup", direction, speed, attack_damage if radius >= 7.0 else 1, color, &"single", &"enemy", radius, self)
	get_tree().current_scene.add_child(shot)

func _attack(direction: Vector2) -> void:
	attack_timer = attack_cooldown
	match enemy_type:
		"ranged", "summoner": _shoot(direction, 250.0, Color("ff789c"), 5.0)
		"skeleton": _shoot(direction, 330.0, Color("f2ead8"), 4.0)
		"golem": _shoot(direction, 200.0, Color("a08d78"), 8.0)
		"explosive":
			_explode(direction * 95.0)
			_die()
		_:
			player.call("take_damage", attack_damage, direction * 28.0)

func apply_slow(seconds: float) -> void:
	slow_timer = maxf(slow_timer, seconds)

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if death_started: return
	GameAudio.play_sfx(&"enemy_hit")
	if enemy_type != "warden":
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(candidate) and candidate.enemy_type == "warden" and candidate != self:
				if candidate.global_position.distance_to(global_position) < 110.0:
					amount = maxi(1, amount - 1)
					break
	health -= amount
	flash_timer = 0.12
	revealed = true
	knockback_velocity += impulse * (0.25 if is_miniboss() else 1.0)
	if health <= 0:
		if enemy_type == "explosive":
			_explode(Vector2.ZERO)
		if enemy_type == "slime":
			var game := get_tree().current_scene
			if game.has_method("spawn_enemy_type"):
				for i in 2: game.call("spawn_enemy_type", "slimelet", global_position + Vector2(randf_range(-18, 18), randf_range(-18, 18)), true)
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
	died.emit(xp_reward(), global_position)
	var game := get_tree().current_scene
	if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, body_death_color(), 10)
	var effects := game.get_node_or_null("Effects") if is_instance_valid(game) else null
	if is_instance_valid(effects): effects.call("spawn_ring", global_position, body_death_color(), 30.0, 0.24)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.4, 0.1), 0.13)
	tween.tween_callback(queue_free)

func body_death_color() -> Color:
	match enemy_type:
		"ranged": return Color("e45aa7")
		"fast": return Color("54cfb0")
		"heavy": return Color("7347ad")
		"explosive": return Color("ff8a59")
		"skeleton": return Color("f2ead8")
		"wraith": return Color("b9a8ff")
		"golem", "crag_golem": return Color("a08d78")
		"slime", "slimelet": return Color("7fd36b")
		_: return Color("9b6bd6")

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
		"slime": body_color = Color("7fd36b"); size = 13.0
		"slimelet": body_color = Color("a6e98e"); size = 7.0
		"bat": body_color = Color("5b4a7a"); size = 8.0
		"golem": body_color = Color("8a7a68"); size = 17.0
		"skeleton": body_color = Color("e8e0d0"); size = 10.0
		"lurker": body_color = Color("4f6a4a"); size = 13.0
		"wraith": body_color = Color("b9a8ff"); size = 12.0
		"hound": body_color = Color("2f2a44"); size = 11.0
		"rootmaw": body_color = Color("5a7a3a"); size = 12.0
		"crag_golem": body_color = Color("7b6c5d"); size = 12.0
		"bog_mother": body_color = Color("5f4a7a"); size = 12.0
		"warden": body_color = Color("8db3a2"); size = 15.0
		"stalker": body_color = Color("76618e"); size = 10.0
		"ember": body_color = Color("db7443"); size = 11.0
	size *= size_scale
	if flash_timer > 0.0: body_color = Color("fff0ca")
	var alpha := 1.0
	if enemy_type == "lurker" and not revealed: alpha = 0.18
	elif enemy_type == "wraith": alpha = 0.7
	body_color.a = alpha
	draw_rect(Rect2(-size - 2.0, size * 0.55, (size + 2.0) * 2.0, 7), Color(0.12, 0.10, 0.19, 0.52 * alpha))
	var locomotion := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	var hover := sin(clock * 3.2) * 1.6 if enemy_type in FLYING_TYPES or enemy_type == "wraith" else absf(sin(clock * 10.0)) * 1.5 * locomotion
	draw_set_transform(Vector2(0, -hover), 0.0, Vector2.ONE)
	if elite:
		draw_rect(Rect2(-size - 3, -size - 3, size * 2.0 + 6, size * 1.7 + 6), Color(1.0, 0.85, 0.35, 0.85))
	match enemy_type:
		"slime", "slimelet":
			var squish := 1.0 + maxf(0.0, sin(clock * 6.0)) * 0.18
			var slime_box := Rect2(-size * squish, -size / squish + size * 0.3, size * 2.0 * squish, size * 1.4 / squish)
			draw_rect(slime_box.grow(2.0), Color("263c3a", alpha))
			draw_rect(slime_box, body_color)
			draw_rect(Rect2(-size * 0.5, -size * 0.4, size * 0.5, size * 0.3), Color(1, 1, 1, 0.5 * alpha))
			draw_rect(Rect2(size * 0.28, size * 0.25, size * 0.55, 3), body_color.darkened(0.18))
		"skeleton":
			draw_rect(Rect2(-size * 0.7 - 2, -size - 2, size * 1.4 + 4, size * 1.1 + 4), Color("40364a"))
			draw_rect(Rect2(-size * 0.7, -size, size * 1.4, size * 1.1), body_color)
			draw_rect(Rect2(-size * 0.5, size * 0.1, size, size * 0.9), Color("40364a"))
			draw_rect(Rect2(-size * 0.35, size * 0.15, size * 0.7, size * 0.78), body_color.darkened(0.08))
			draw_rect(Rect2(-size * 0.48, -size * 0.68, size * 0.96, 3), Color("fff3dc"))
			draw_rect(Rect2(size * 0.6, -size * 0.6, 4, size * 1.6), Color("483746"))
			draw_rect(Rect2(size * 0.6, -size * 0.6, 2, size * 1.6), Color("b18a5c"))
		"golem", "crag_golem":
			draw_rect(Rect2(-size - 2, -size - 2, size * 2.0 + 4, size * 1.7 + 4), Color("292b3d"))
			draw_rect(Rect2(-size, -size, size * 2.0, size * 1.7), body_color)
			draw_rect(Rect2(-size * 1.3, -size * 0.5, size * 0.4, size), body_color.darkened(0.28))
			draw_rect(Rect2(size * 0.9, -size * 0.5, size * 0.4, size), body_color.darkened(0.28))
			draw_rect(Rect2(-size * 0.7, -size * 0.72, size * 0.65, size * 0.3), body_color.lightened(0.18))
			draw_rect(Rect2(size * 0.15, -size * 0.88, size * 0.55, size * 0.25), body_color.lightened(0.1))
			draw_rect(Rect2(-size * 0.6, -size * 0.9, size * 0.5, size * 0.3), Color("d98a55"))
			draw_rect(Rect2(size * 0.18, size * 0.25, size * 0.7, size * 0.3), Color("4a4350"))
		"wraith":
			var wave := sin(clock * 8.0) * 3.0
			var wraith_points := PackedVector2Array([Vector2(-size, -size), Vector2(size, -size), Vector2(size, size * 0.6), Vector2(size * 0.4, size * 0.2 + wave), Vector2(0, size), Vector2(-size * 0.5, size * 0.3), Vector2(-size, size * 0.8)])
			var outline_points := PackedVector2Array()
			for point in wraith_points:
				outline_points.append(point + Vector2(2, 2))
			draw_colored_polygon(outline_points, Color("554b72", alpha))
			draw_colored_polygon(wraith_points, body_color)
			draw_rect(Rect2(-size * 0.55, -size * 0.75, size * 1.1, 3), Color("e4ddff", alpha))
		"rootmaw":
			draw_rect(Rect2(-size - 2, -size - 2, size * 2.0 + 4, size * 1.7 + 4), Color("392d2b"))
			draw_rect(Rect2(-size, -size, size * 2.0, size * 1.7), Color("5a4030"))
			draw_rect(Rect2(-size * 1.2, -size * 1.4, size * 2.4, size * 0.9), body_color)
			draw_rect(Rect2(-size * 0.75, -size * 1.12, size * 1.5, 3), body_color.lightened(0.2))
			for i in 4: draw_rect(Rect2(-size + i * size * 0.6, size * 0.6, 5, size * 0.5), Color("5a4030"))
			draw_rect(Rect2(-size * 0.6, -size * 0.1, size * 1.2, size * 0.3), Color("2a1a14"))
			draw_rect(Rect2(-size * 0.38, -size * 0.04, 4, 3), Color("f5d477"))
			draw_rect(Rect2(size * 0.16, -size * 0.04, 4, 3), Color("f5d477"))
		"bog_mother":
			draw_rect(Rect2(-size - 2, -size - 2, size * 2.0 + 4, size * 1.5 + 4), Color("30283d"))
			draw_rect(Rect2(-size, -size * 0.8, size * 2.0, size * 1.5), body_color)
			draw_rect(Rect2(-size * 1.3, size * 0.2, size * 2.6, size * 0.5), Color("43524a"))
			draw_rect(Rect2(-size * 0.7, -size * 0.65, size * 0.55, size * 0.3), body_color.lightened(0.2))
			for i in 3:
				draw_rect(Rect2(-size * 0.8 + i * size * 0.6, -size * 1.2, size * 0.3, size * 0.5), Color("6f8c58"))
				draw_rect(Rect2(-size * 0.8 + i * size * 0.6, -size * 1.3, size * 0.3, size * 0.15), Color("99c36b"))
		_:
			draw_rect(Rect2(-size - 2, -size - 2, size * 2.0 + 4, size * 1.7 + 4), Color("28253b", alpha))
			draw_rect(Rect2(-size, -size, size * 2.0, size * 1.7), body_color)
			draw_rect(Rect2(-size * 0.7, -size * 0.78, size * 0.65, size * 0.24), body_color.lightened(0.2))
			draw_rect(Rect2(size * 0.22, size * 0.45, size * 0.62, 3), body_color.darkened(0.22))
	if enemy_type in ["flying", "bat"]:
		var flap := sin(Time.get_ticks_msec() * 0.012) * 3.0
		var wing := Color("b3e5ff") if enemy_type == "flying" else Color("3d3352")
		draw_rect(Rect2(-size - 8, -4 - flap, 8, 5), wing)
		draw_rect(Rect2(size, -4 + flap, 8, 5), wing)
	elif enemy_type not in ["slime", "slimelet", "wraith", "skeleton", "rootmaw", "bog_mother"]:
		draw_rect(Rect2(-size - 4, -size - 5, 7, 8), body_color.darkened(0.25))
		draw_rect(Rect2(size - 3, -size - 5, 7, 8), body_color.darkened(0.25))
	var eye := Color("fff2a3", alpha)
	if enemy_type in ["wraith", "hound"]: eye = Color("ff5d7a", alpha)
	draw_rect(Rect2(-size * 0.62, -2, 5, 5), eye)
	draw_rect(Rect2(size * 0.22, -2, 5, 5), eye)
	draw_rect(Rect2(-size * 0.5, -1, 2, 3), Color("27203f", alpha))
	draw_rect(Rect2(size * 0.31, -1, 2, 3), Color("27203f", alpha))
	if elite:
		draw_rect(Rect2(-6, -size - 12, 12, 5), Color("ffd46f"))
		draw_rect(Rect2(-6, -size - 16, 3, 4), Color("ffd46f"))
		draw_rect(Rect2(3, -size - 16, 3, 4), Color("ffd46f"))
	if health < max_health and alpha > 0.5:
		draw_rect(Rect2(-size, -size - 12 - (8 if elite else 0), size * 2.0, 3), Color("281e37"))
		draw_rect(Rect2(-size, -size - 12 - (8 if elite else 0), size * 2.0 * float(health) / float(max_health), 3), Color("ff607a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
