extends CharacterBody2D
## Major bosses with multi-phase attack patterns.
## GOBBLEGLOOM: slam shockwaves -> aimed spit + slime summons -> enraged spiral bullet storm.
## THE HOLLOW KING: aimed volleys + teleports -> skeleton court + rotating lances -> charge dashes.

signal died(xp_reward: int, world_position: Vector2)

const ProjectileScript := preload("res://scripts/projectile.gd")
const NAMES := {"gobblegloom": "GOBBLEGLOOM", "hollow_king": "THE HOLLOW KING", "ashen_drake": "ASHEN DRAKE"}

var boss_id := "gobblegloom"
var health := 300
var max_health := 300
var move_speed := 48.0
var phase := 1
var player: Node2D
var flash_timer := 0.0
var death_started := false
var knockback_velocity := Vector2.ZERO
var clock := 0.0
var attack_timer := 2.0
var secondary_timer := 4.0
var summon_timer := 8.0
var contact_timer := 0.0
var telegraph := 0.0          # Seconds until the telegraphed attack fires.
var telegraph_kind := ""
var telegraph_at := Vector2.ZERO
var charge_dir := Vector2.ZERO
var charge_time := 0.0
var charges_left := 0
var spiral_angle := 0.0
var slow_timer := 0.0

func configure(id: String, difficulty: int) -> void:
	boss_id = id if NAMES.has(id) else "gobblegloom"
	var scale_hp := 1.0 + maxf(0.0, float(difficulty - 5)) * 0.08
	if boss_id == "gobblegloom":
		max_health = int(320 * scale_hp)
		move_speed = 50.0
	elif boss_id == "ashen_drake":
		max_health = int(460 * scale_hp)
		move_speed = 70.0
	else:
		max_health = int(520 * scale_hp)
		move_speed = 62.0
	health = max_health

func display_name() -> String:
	return str(NAMES.get(boss_id, "BOSS"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("enemies")
	add_to_group("bosses")
	collision_layer = 2
	collision_mask = 0 if boss_id == "hollow_king" else 4
	var shape_node := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 34.0 if boss_id == "gobblegloom" else 26.0
	shape_node.shape = shape
	add_child(shape_node)
	z_index = 2
	player = get_tree().get_first_node_in_group("player") as Node2D

func apply_slow(seconds: float) -> void:
	slow_timer = maxf(slow_timer, seconds * 0.4)

func _physics_process(delta: float) -> void:
	if death_started: return
	if not is_instance_valid(player): return
	clock += delta
	flash_timer = maxf(0.0, flash_timer - delta)
	contact_timer = maxf(0.0, contact_timer - delta)
	slow_timer = maxf(0.0, slow_timer - delta)
	attack_timer -= delta
	secondary_timer -= delta
	summon_timer -= delta
	var ratio := float(health) / float(max_health)
	var new_phase := 1
	if boss_id == "gobblegloom":
		new_phase = 3 if ratio < 0.25 else (2 if ratio < 0.6 else 1)
	else:
		new_phase = 3 if ratio < 0.33 else (2 if ratio < 0.66 else 1)
	if new_phase != phase:
		phase = new_phase
		var game := get_tree().current_scene
		if game.has_method("on_boss_phase"): game.call("on_boss_phase", self, phase)
		_radial(16, 200.0, Color("ffffff"), 6.0, 0.0)
		_burst(Color("ffe27a"), 18)
		GameAudio.play_sfx(&"boss")
	var game_node := get_tree().current_scene
	var sheltered: bool = game_node.has_method("is_player_sheltered") and bool(game_node.call("is_player_sheltered"))
	var offset := player.global_position - global_position
	var distance := offset.length()
	var speed := move_speed * (0.7 if slow_timer > 0.0 else 1.0)
	if sheltered:
		velocity = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		return
	if boss_id == "gobblegloom": _gobble(delta, offset, distance, speed)
	elif boss_id == "ashen_drake": _ashen(delta, offset, distance, speed)
	else: _hollow(delta, offset, distance, speed)
	velocity += knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	if distance < 46.0 and contact_timer <= 0.0:
		contact_timer = 0.9
		player.call("take_damage", 2, offset.normalized() * 90.0)
	queue_redraw()

func _ashen(delta: float, offset: Vector2, distance: float, speed: float) -> void:
	var dir := offset.normalized()
	var orbit := dir.orthogonal() * sin(clock * 1.8) * speed
	velocity = (dir * clampf((distance - 150.0) * 1.2, -speed, speed) + orbit).limit_length(speed * 1.6)
	if attack_timer <= 0.0:
		attack_timer = 1.6 if phase == 1 else 1.15
		spiral_angle += 0.38
		var shots := 7 if phase >= 2 else 5
		for i in shots:
			_shoot(dir.rotated(spiral_angle + TAU * float(i) / float(shots)), 250.0 if phase < 3 else 310.0, Color("ff9a55"), 5.0, 1)
	if secondary_timer <= 0.0:
		secondary_timer = 5.0
		telegraph = 0.75
		telegraph_kind = "drake_dive"
	if telegraph > 0.0:
		telegraph -= delta
		velocity = Vector2.ZERO
		if telegraph <= 0.0:
			var dive_dir := (player.global_position - global_position).normalized()
			charge_dir = dive_dir
			charge_time = 0.55
			charges_left = 1 if phase == 1 else 2
	if charge_time > 0.0:
		charge_time -= delta
		velocity = charge_dir * 560.0
		if charge_time <= 0.0:
			_radial(10, 180.0, Color("ffb45d"), 6.0, clock)

func _gobble(delta: float, offset: Vector2, distance: float, speed: float) -> void:
	var dir := offset.normalized()
	velocity = dir * speed * (1.6 if phase == 3 else 1.0) if telegraph <= 0.0 else Vector2.ZERO
	if telegraph > 0.0:
		telegraph -= delta
		if telegraph <= 0.0:
			# SLAM: damage inside the warning ring and send out a shockwave of goo.
			if player.global_position.distance_to(global_position) < 120.0:
				player.call("take_damage", 2, (player.global_position - global_position).normalized() * 160.0)
			_radial(14 if phase < 3 else 20, 210.0, Color("9b6bff"), 6.0, clock)
			_burst(Color("9b6bff"), 20)
		return
	if attack_timer <= 0.0:
		attack_timer = 4.2 if phase == 1 else 3.4
		telegraph = 0.85
		telegraph_kind = "slam"
	if phase >= 2 and secondary_timer <= 0.0:
		secondary_timer = 2.0
		for i in 5: _shoot(dir.rotated((float(i) - 2.0) * 0.18), 260.0, Color("b6f07a"), 5.0, 1)
	if phase >= 2 and summon_timer <= 0.0:
		summon_timer = 8.0
		_summon("slime", 2)
	if phase == 3:
		spiral_angle += delta * 3.4
		if int(clock * 8.0) != int((clock - delta) * 8.0):
			for k in 2: _shoot(Vector2.RIGHT.rotated(spiral_angle + k * PI), 180.0, Color("ff7ad9"), 5.0, 1)

func _hollow(delta: float, offset: Vector2, distance: float, speed: float) -> void:
	var dir := offset.normalized()
	if charge_time > 0.0:
		charge_time -= delta
		velocity = charge_dir * 520.0
		if charge_time <= 0.0:
			_radial(10, 190.0, Color("ffe27a"), 6.0, clock)
			if charges_left > 0:
				charges_left -= 1
				telegraph = 0.55
				telegraph_kind = "charge"
		return
	if telegraph > 0.0:
		telegraph -= delta
		velocity = Vector2.ZERO
		if telegraph_kind == "charge": charge_dir = (player.global_position - global_position).normalized()
		if telegraph <= 0.0:
			match telegraph_kind:
				"teleport":
					_burst(Color("ffe27a"), 14)
					global_position = telegraph_at
					_burst(Color("ffe27a"), 14)
					for i in 3: _shoot(dir.rotated((float(i) - 1.0) * 0.22), 300.0, Color("ffe27a"), 5.0, 1)
				"charge":
					charge_time = 0.42
		return
	# Keep a duelling distance and orbit the player.
	var desired := 210.0
	velocity = (dir * (distance - desired) * 1.4 + dir.orthogonal() * speed).limit_length(speed * 1.6)
	if attack_timer <= 0.0:
		attack_timer = 1.8 if phase == 1 else 1.4
		for i in 3: _shoot(dir.rotated((float(i) - 1.0) * 0.14), 320.0, Color("ffe27a"), 5.0, 1)
	if secondary_timer <= 0.0:
		if phase == 3:
			secondary_timer = 5.5
			charges_left = 2
			telegraph = 0.7
			telegraph_kind = "charge"
		else:
			secondary_timer = 6.0
			telegraph = 0.7
			telegraph_kind = "teleport"
			telegraph_at = player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 220.0
			telegraph_at = telegraph_at.clamp(Vector2(80, 80), Vector2(4016, 2992))
	if phase >= 2:
		spiral_angle += delta * 1.3
		if int(clock * 5.0) != int((clock - delta) * 5.0):
			for k in 4: _shoot(Vector2.RIGHT.rotated(spiral_angle + k * PI * 0.5), 210.0, Color("d6c6ff"), 4.0, 1)
		if summon_timer <= 0.0:
			summon_timer = 10.0
			_summon("skeleton", 3)

func _summon(kind: String, count: int) -> void:
	var game := get_tree().current_scene
	if not game.has_method("spawn_enemy_type"): return
	for i in count:
		game.call("spawn_enemy_type", kind, global_position + Vector2.RIGHT.rotated(TAU * i / count) * 70.0, true)

func _radial(count: int, speed: float, color: Color, radius: float, spin: float) -> void:
	for i in count: _shoot(Vector2.RIGHT.rotated(TAU * float(i) / float(count) + spin), speed, color, radius, 1)

func _shoot(direction: Vector2, speed: float, color: Color, radius: float, damage: int) -> void:
	var shot := Area2D.new()
	shot.set_script(ProjectileScript)
	shot.global_position = global_position + direction * 30.0
	shot.call("setup", direction, speed, damage, color, &"single", &"enemy", radius, self)
	get_tree().current_scene.add_child(shot)

func _burst(color: Color, count: int) -> void:
	var game := get_tree().current_scene
	if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, color, count)
	var effects := game.get_node_or_null("Effects")
	if effects: effects.call("spawn_ring", global_position, color, 58.0, 0.3)

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if death_started: return
	GameAudio.play_sfx(&"boss_hit")
	health -= amount
	flash_timer = 0.1
	knockback_velocity += impulse * 0.15
	if health <= 0:
		death_started = true
		collision_layer = 0
		died.emit(150 if boss_id == "gobblegloom" else 260, global_position)
		_burst(Color("ffe27a"), 40)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2(1.8, 0.05), 0.4)
		tween.tween_callback(queue_free)
	queue_redraw()

func _draw() -> void:
	if telegraph > 0.0:
		match telegraph_kind:
			"slam":
				draw_arc(Vector2.ZERO, 120.0, 0.0, TAU, 40, Color(1.0, 0.3, 0.4, 0.8), 3.0)
				draw_circle(Vector2.ZERO, 120.0 * (1.0 - telegraph / 0.85), Color(1.0, 0.3, 0.4, 0.18))
			"teleport":
				draw_arc(telegraph_at - global_position, 34.0, 0.0, TAU, 24, Color(1.0, 0.9, 0.4, 0.8), 3.0)
			"charge":
				draw_line(Vector2.ZERO, charge_dir * 260.0, Color(1.0, 0.3, 0.4, 0.7), 6.0)
			"drake_dive":
				draw_line(Vector2.ZERO, charge_dir * 300.0 if charge_dir.length_squared() > 0.01 else (player.global_position-global_position).normalized()*300.0, Color(1.0,0.45,0.2,0.85), 5.0)
	var flash := flash_timer > 0.0
	if boss_id == "ashen_drake":
		var wing := sin(clock * 4.0) * 8.0
		var body := Color("fff0ca") if flash else Color("6e3f3f")
		draw_rect(Rect2(-38,22,76,12),Color(0.1,0.08,0.15,0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(-22,-20),Vector2(-54,-28-wing),Vector2(-44,10),Vector2(-18,16)]),body.darkened(0.12))
		draw_colored_polygon(PackedVector2Array([Vector2(22,-20),Vector2(54,-28+wing),Vector2(44,10),Vector2(18,16)]),body.darkened(0.12))
		draw_rect(Rect2(-24,-28,48,50),body)
		draw_rect(Rect2(-14,-38,28,18),body.lightened(0.12))
		draw_rect(Rect2(-8,-30,5,5),Color("ffb45d"))
		draw_rect(Rect2(3,-30,5,5),Color("ffb45d"))
		draw_rect(Rect2(-10,-10,20,5),Color("2b2033"))
		for i in 4: draw_rect(Rect2(-20+i*11,12,7,5),Color("ffd06b"))
	elif boss_id == "gobblegloom":
		var wob := sin(clock * 5.0) * 4.0
		var body := Color("fff0ca") if flash else (Color("8a5bd6") if phase < 3 else Color("c2408f"))
		draw_rect(Rect2(-48, 22, 96, 14), Color(0.1, 0.08, 0.15, 0.5))
		draw_rect(Rect2(-44 - wob, -36 + wob, 88 + wob * 2.0, 64 - wob), body)
		draw_rect(Rect2(-36, -46 + wob, 72, 14), body.lightened(0.15))
		draw_rect(Rect2(-26, -20, 14, 12), Color("fff2a3"))
		draw_rect(Rect2(12, -20, 14, 12), Color("fff2a3"))
		draw_rect(Rect2(-20, -16, 5, 6), Color("27203f"))
		draw_rect(Rect2(18, -16, 5, 6), Color("27203f"))
		draw_rect(Rect2(-24, 4, 48, 10), Color("3a1a3a"))
		for i in 5: draw_rect(Rect2(-22 + i * 10, 4, 5, 5), Color("f6e9c8"))
		draw_rect(Rect2(-30, -30, 12, 6), Color(1, 1, 1, 0.35))
	else:
		var hover := sin(clock * 3.0) * 4.0
		var robe := Color("fff0ca") if flash else Color("3a2f4f")
		draw_rect(Rect2(-30, 26, 60, 10), Color(0.1, 0.08, 0.15, 0.5))
		draw_colored_polygon(PackedVector2Array([Vector2(-26, -10 + hover), Vector2(26, -10 + hover), Vector2(34, 26 + hover), Vector2(-34, 26 + hover)]), robe)
		draw_rect(Rect2(-14, -34 + hover, 28, 26), Color("e8e0d0"))
		draw_rect(Rect2(-9, -26 + hover, 6, 6), Color("ff5d7a") if phase == 3 else Color("ffe27a"))
		draw_rect(Rect2(3, -26 + hover, 6, 6), Color("ff5d7a") if phase == 3 else Color("ffe27a"))
		draw_rect(Rect2(-6, -16 + hover, 12, 3), Color("27203f"))
		draw_rect(Rect2(-18, -46 + hover, 36, 10), Color("ffd46f"))
		for i in 4: draw_rect(Rect2(-18 + i * 11, -54 + hover, 5, 9), Color("ffd46f"))
		draw_rect(Rect2(30, -40 + hover, 4, 64), Color("8a6444"))
		draw_rect(Rect2(26, -48 + hover, 12, 10), Color("8df4ff"))
