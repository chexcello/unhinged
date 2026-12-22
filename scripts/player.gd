extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died
signal ammo_changed(loaded: int, reserve: int, weapon_name: String)
signal damage_taken(amount: int)
signal weapon_changed(name: String, description: String, number: int, total: int)
signal weapon_unlocked(name: String, number: int)
signal weapon_blueprint_found(name: String, rarity: String)
signal stamina_changed(current: float, maximum: float, dash_ready: bool)

const MAX_HEALTH := 10 # half-heart units
const WALK_SPEED := 175.0
const SPRINT_SPEED := 245.0
const ACCELERATION := 1450.0
const FRICTION := 1750.0
const DASH_SPEED := 510.0
const DASH_TIME := 0.14
const DASH_COOLDOWN := 0.62
const DASH_STAMINA_COST := 40.0
const SPRINT_STAMINA_DRAIN := 24.0
const STAMINA_REGEN_RATE := 24.0
const STAMINA_REGEN_DELAY := 0.18
const SWORD_SWING_DURATION := 0.24

var max_health := MAX_HEALTH
var health := MAX_HEALTH
var invulnerable_time := 0.0
var dash_time := 0.0
var leech_timer := 0.0  # set every frame by an attached bog leech
var dash_cooldown := 0.0
var facing := Vector2.RIGHT
var hit_flash := 0.0
var move_speed_bonus := 0.0
var dash_cooldown_factor := 1.0
var damage_bonus := 0
var damage_reduction := 0
var pickup_radius_bonus := 0.0
var critical_chance := 0.0
var extra_projectiles := 0
var chain_lightning := false
var explosive_bullets := false
var dash_blast := false
var hits_received := 0
var knockback_velocity := Vector2.ZERO
var hurt_stun := 0.0
var stamina := 100.0
var max_stamina := 100.0
var stamina_regen_wait := 0.0
var punch_flash := 0.0
var punch_direction := Vector2.RIGHT
var sword_swing_time := 0.0
var sword_swing_direction := Vector2.RIGHT
# Phase 3: food buffs, armour, tools and new upgrade effects.
var buff_speed := 0.0
var buff_damage := 0
var buff_crit := 0.0
var armor_tier := 0
var busy := false            # Building or fishing: weapons hold fire.
var frost_shots := false
var orbit_blades := 0
var lifesteal := 0.0
var orbit_angle := 0.0
var orbit_hit_cooldowns: Dictionary = {}
var tool_swing_time := 0.0
var tool_swing_direction := Vector2.RIGHT
var tool_swing_kind := ""
var animation_clock := 0.0
var is_sprinting := false
var weapon_recoil_time := 0.0
var dash_trail_timer := 0.0
var death_progress := 0.0:
	set(value):
		death_progress = value
		queue_redraw()
const ARMOR_COLORS := [Color("302d52"), Color("8a5a3a"), Color("c97a45"), Color("9a9cad"), Color("9fb2ff")]

@onready var weapons: Node = $WeaponController

func _notification(what: int) -> void:
	# If the OS switches away before sending a key-up event, stop immediately on return.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		velocity = Vector2.ZERO
		dash_time = 0.0
		for action in ["move_left", "move_right", "move_up", "move_down", "sprint", "dash", "fire", "reload", "switch_weapon"]:
			Input.action_release(action)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	safe_margin = 0.04
	add_to_group("player")
	var camera := $Camera2D as Camera2D
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 7168
	camera.limit_bottom = 5376
	camera.make_current()

func _physics_process(delta: float) -> void:
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	dash_trail_timer = maxf(0.0, dash_trail_timer - delta)
	stamina_regen_wait = maxf(0.0, stamina_regen_wait - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	hurt_stun = maxf(0.0, hurt_stun - delta)
	punch_flash = maxf(0.0, punch_flash - delta)
	sword_swing_time = maxf(0.0, sword_swing_time - delta)
	tool_swing_time = maxf(0.0, tool_swing_time - delta)
	_update_orbit_blades(delta)
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var sprint_requested := Input.is_action_pressed("sprint") and input_dir.length_squared() > 0.01
	is_sprinting = sprint_requested and stamina > 0.0
	animation_clock += delta * (1.0 + (0.45 if is_sprinting else 0.0))
	weapon_recoil_time = maxf(0.0, weapon_recoil_time - delta)
	if sprint_requested and dash_time <= 0.0:
		if stamina > 0.0:
			stamina = maxf(0.0, stamina - SPRINT_STAMINA_DRAIN * delta)
			stamina_regen_wait = STAMINA_REGEN_DELAY
		else:
			# Letting go of sprint is required before an empty meter can refill.
			stamina_regen_wait = maxf(stamina_regen_wait, 0.1)
	elif stamina_regen_wait <= 0.0:
		stamina = minf(max_stamina, stamina + STAMINA_REGEN_RATE * delta)
	if input_dir.length_squared() > 0.01:
		facing = input_dir.normalized()
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0 and stamina >= DASH_STAMINA_COST:
		_start_dash(input_dir)
	if dash_time > 0.0:
		dash_time = maxf(0.0, dash_time - delta)
		velocity = facing * DASH_SPEED
		if dash_trail_timer <= 0.0:
			dash_trail_timer = 0.055
			var scene := get_tree().current_scene
			var fx := scene.get_node_or_null("Effects") if is_instance_valid(scene) else null
			if is_instance_valid(fx):
				fx.call("spawn_trail", global_position - facing * 8.0, Color("a9eaff"), 4, 10.0)
	else:
		var speed := SPRINT_SPEED if sprint_requested and stamina > 0.0 else WALK_SPEED
		speed *= 1.0 + move_speed_bonus + buff_speed
		if leech_timer > 0.0:
			leech_timer = maxf(0.0, leech_timer - delta)
			speed *= 0.55
		var target := input_dir * speed if hurt_stun <= 0.0 else Vector2.ZERO
		velocity = velocity.move_toward(target, (ACCELERATION if input_dir != Vector2.ZERO else FRICTION) * delta)
		velocity += knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1000.0 * delta)
	move_and_slide()
	if not busy:
		weapons.call("update_aim_and_fire", get_global_mouse_position(), delta)
	stamina_changed.emit(stamina, max_stamina, stamina >= DASH_STAMINA_COST and dash_cooldown <= 0.0)
	queue_redraw()

func _start_dash(input_dir: Vector2) -> void:
	if input_dir.length_squared() > 0.01:
		facing = input_dir.normalized()
	dash_time = DASH_TIME
	dash_cooldown = DASH_COOLDOWN
	dash_cooldown *= dash_cooldown_factor
	stamina -= DASH_STAMINA_COST
	stamina_regen_wait = 0.4
	invulnerable_time = DASH_TIME + 0.10
	velocity = facing * DASH_SPEED
	GameAudio.play_sfx(&"dash")
	var scene := get_tree().current_scene
	var fx: Node
	if scene:
		fx = scene.get_node_or_null("Effects")
	if is_instance_valid(fx):
		fx.call("spawn_burst", global_position - facing * 10.0, Color("a9eaff"), 9)
		fx.call("spawn_ring", global_position, Color("bdf1ff"), 34.0, 0.22)
	if dash_blast:
		var dash_hits := 0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < 62.0:
				enemy.call("take_damage", 2, (enemy.global_position - global_position).normalized() * 190.0)
				dash_hits += 1
		if lifesteal > 0.0 and dash_hits >= 2:
			heal(1)
			if is_instance_valid(fx):
				fx.call("spawn_ring", global_position, Color("ff6387"), 42.0, 0.2)

func show_punch(direction: Vector2, is_sword: bool = false) -> void:
	if is_sword:
		sword_swing_direction = direction.normalized()
		sword_swing_time = SWORD_SWING_DURATION
	else:
		punch_direction = direction.normalized()
		punch_flash = 0.12
	queue_redraw()

func show_weapon_attack(_direction: Vector2) -> void:
	weapon_recoil_time = 0.11
	queue_redraw()

func take_damage(amount: int, impulse: Vector2 = Vector2.ZERO) -> void:
	if invulnerable_time > 0.0 or health <= 0:
		return
	hits_received += 1
	var reduced := maxi(0, amount - (1 if damage_reduction > 0 and hits_received % 3 == 0 else 0))
	# Armour: each tier gives a 12% chance to shrug off one point of damage.
	if armor_tier > 0 and reduced > 0 and randf() < 0.12 * armor_tier:
		reduced -= 1
	health = maxi(0, health - reduced)
	invulnerable_time = 0.62
	hit_flash = 0.30
	hurt_stun = 0.12
	knockback_velocity += impulse if impulse.length_squared() > 0.01 else -facing * 65.0
	health_changed.emit(health, max_health)
	damage_taken.emit(reduced)
	GameAudio.play_sfx(&"hit")
	if health == 0:
		GameAudio.play_sfx(&"death")
		var death_tween := create_tween()
		death_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		death_tween.tween_property(self, "death_progress", 1.0, 0.46)
		died.emit()
	queue_redraw()

func total_damage_bonus() -> int:
	return damage_bonus + buff_damage

func armor_max_health_bonus(tier: int) -> int:
	return [0, 0, 1, 2, 4][clampi(tier, 0, 4)]

func set_armor(tier: int) -> void:
	var old_bonus := armor_max_health_bonus(armor_tier)
	armor_tier = clampi(tier, 0, 4)
	var new_bonus := armor_max_health_bonus(armor_tier)
	max_health += new_bonus - old_bonus
	health = clampi(health + maxi(0, new_bonus - old_bonus), 1, max_health)
	health_changed.emit(health, max_health)
	queue_redraw()

func show_tool_swing(direction: Vector2, kind: String) -> void:
	tool_swing_direction = direction.normalized()
	tool_swing_kind = kind
	tool_swing_time = 0.22
	queue_redraw()

func _update_orbit_blades(delta: float) -> void:
	if orbit_blades <= 0: return
	orbit_angle += delta * 4.2
	for key in orbit_hit_cooldowns.keys():
		orbit_hit_cooldowns[key] = float(orbit_hit_cooldowns[key]) - delta
		if orbit_hit_cooldowns[key] <= 0.0: orbit_hit_cooldowns.erase(key)
	for i in orbit_blades:
		var blade := global_position + Vector2.RIGHT.rotated(orbit_angle + TAU * float(i) / float(orbit_blades)) * 46.0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy): continue
			var id: int = enemy.get_instance_id()
			if orbit_hit_cooldowns.has(id): continue
			if enemy.global_position.distance_to(blade) < 22.0:
				orbit_hit_cooldowns[id] = 0.4
				var brittle_bonus := 1 if frost_shots and float(enemy.get("slow_timer")) > 0.0 else 0
				var dmg := 1 + int(total_damage_bonus() / 2) + (1 if frost_shots else 0) + brittle_bonus
				enemy.call("take_damage", dmg, (enemy.global_position - global_position).normalized() * 60.0)
				if frost_shots and enemy.has_method("apply_slow"): enemy.call("apply_slow", 1.2)
				var game := get_tree().current_scene
				if game.has_method("spawn_damage_number"): game.call("spawn_damage_number", enemy.global_position, dmg, false)

func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)

func is_full_health() -> bool:
	return health >= max_health

func apply_upgrade(stat: StringName, amount: float) -> void:
	match stat:
		&"damage": damage_bonus += int(amount)
		&"fire_rate": weapons.call("add_fire_rate", amount)
		&"multishot": extra_projectiles += int(amount)
		&"move_speed": move_speed_bonus += amount
		&"dash_cooldown": dash_cooldown_factor = maxf(0.35, dash_cooldown_factor - amount)
		&"max_health":
			max_health += int(amount)
			health += int(amount)
			health_changed.emit(health, max_health)
		&"damage_reduction": damage_reduction += int(amount)
		&"pickup_radius": pickup_radius_bonus += amount
		&"chain": chain_lightning = true
		&"explosive": explosive_bullets = true
		&"critical": critical_chance = minf(0.8, critical_chance + amount)
		&"dash_blast": dash_blast = true
		&"heal": heal(int(amount))
		&"orbit": orbit_blades = mini(4, orbit_blades + int(amount))
		&"lifesteal": lifesteal = minf(0.4, lifesteal + amount)
		&"frost": frost_shots = true

func notify_ammo(loaded: int, reserve: int, weapon_name: String) -> void:
	ammo_changed.emit(loaded, reserve, weapon_name)

func _draw() -> void:
	# Ground shadow, boots, jacket, hair and bright face details at a consistent 2 px grid.
	draw_rect(Rect2(-12, 8, 24, 7), Color(0.12, 0.12, 0.19, 0.55))
	var flash := hit_flash > 0.0
	var jacket: Color = Color("fff4dc") if flash else ARMOR_COLORS[clampi(armor_tier, 0, 4)]
	var walk := clampf(velocity.length() / (SPRINT_SPEED if is_sprinting else WALK_SPEED), 0.0, 1.0)
	var gait_rate := 13.5 if is_sprinting else 11.5
	var stride := sin(animation_clock * gait_rate) * (3.5 if is_sprinting else 2.5) * walk
	var body_bob := absf(sin(animation_clock * gait_rate)) * (2.0 if is_sprinting else 1.4) * walk
	if walk < 0.05: body_bob = sin(animation_clock * 2.2) * 0.45
	var hurt_shake := sin(animation_clock * 48.0) * 1.5 if hurt_stun > 0.0 else 0.0
	var facing_scale := -1.0 if facing.x < -0.15 else 1.0
	var dash_scale := Vector2(1.12, 0.88) if dash_time > 0.0 else Vector2.ONE
	var fall_scale := 1.0 - death_progress * 0.58
	draw_set_transform(Vector2(hurt_shake, -body_bob + death_progress * 2.0), death_progress * 1.12, Vector2(facing_scale * dash_scale.x, dash_scale.y * fall_scale))
	draw_rect(Rect2(-10, -3 + stride, 7, 15), Color("201e35"))
	draw_rect(Rect2(3, -3 - stride, 7, 15), Color("201e35"))
	draw_rect(Rect2(-8, -2 + stride, 4, 12), Color("493c50"))
	draw_rect(Rect2(4, -2 - stride, 4, 12), Color("493c50"))
	draw_rect(Rect2(-11, -8, 22, 16), Color("201e35"))
	draw_rect(Rect2(-9, -7, 18, 13), jacket)
	draw_rect(Rect2(-7, -6, 4, 8), jacket.lightened(0.18))
	draw_rect(Rect2(4, -5, 3, 8), jacket.darkened(0.16))
	draw_rect(Rect2(-12, -6 - stride * 0.45, 4, 9), Color("201e35"))
	draw_rect(Rect2(8, -6 + stride * 0.45, 4, 9), Color("201e35"))
	draw_rect(Rect2(-11, -5 - stride * 0.45, 3, 7), jacket.darkened(0.1))
	draw_rect(Rect2(8, -5 + stride * 0.45, 3, 7), jacket.lightened(0.1))
	draw_rect(Rect2(-7, -8, 14, 3), jacket.lightened(0.24))
	draw_rect(Rect2(-3, -5, 6, 10), Color("342a43"))
	draw_rect(Rect2(-2, -4, 4, 8), Color("b18c5a"))
	draw_rect(Rect2(-8, -14, 16, 12), Color("34243c"))
	draw_rect(Rect2(-7, -13, 14, 10), Color("f5c7a1"))
	draw_rect(Rect2(-9, -17, 18, 8), Color("171a30"))
	draw_rect(Rect2(-11, -14, 4, 8), Color("171a30"))
	draw_rect(Rect2(7, -13, 4, 7), Color("171a30"))
	draw_rect(Rect2(-7, -17, 14, 3), Color("38324e"))
	var blinking := fposmod(animation_clock, 4.7) > 4.56
	if blinking:
		draw_rect(Rect2(-5, -9, 3, 1), Color("261c35"))
		draw_rect(Rect2(3, -9, 3, 1), Color("261c35"))
	else:
		draw_rect(Rect2(-5, -10, 3, 3), Color("261c35"))
		draw_rect(Rect2(3, -10, 3, 3), Color("261c35"))
	draw_rect(Rect2(-4, -6, 8, 2), Color("a3496d"))
	draw_rect(Rect2(-9, 12 + stride, 8, 3), Color("171a30"))
	draw_rect(Rect2(1, 12 - stride, 8, 3), Color("171a30"))
	if death_progress > 0.0:
		return
	var aim := (get_global_mouse_position() - global_position).normalized()
	if aim.length_squared() < 0.01:
		aim = facing
	var current_weapon: Array = weapons.get("weapons")
	var weapon_index: int = weapons.get("weapon_index")
	var weapon_id := "pistol"
	if weapon_index >= 0 and weapon_index < current_weapon.size():
		weapon_id = str(current_weapon[weapon_index].id)
	var weapon_angle := aim.angle()
	if weapon_id in ["sword", "cleaver"] and sword_swing_time > 0.0:
		var swing_progress := 1.0 - sword_swing_time / SWORD_SWING_DURATION
		weapon_angle = sword_swing_direction.angle() + lerpf(-1.15, 1.15, swing_progress)
	var recoil := clampf(weapon_recoil_time / 0.11, 0.0, 1.0) * 4.0
	var weapon_offset := Vector2(3, -2) - Vector2(recoil, 0).rotated(weapon_angle)
	draw_set_transform(weapon_offset, weapon_angle, Vector2.ONE)
	_draw_weapon_model(weapon_id)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if sword_swing_time > 0.0:
		var swing_progress := 1.0 - sword_swing_time / SWORD_SWING_DURATION
		var start_angle := sword_swing_direction.angle() - 1.15
		var end_angle := start_angle + 2.3 * swing_progress
		var slash_points := PackedVector2Array()
		for i in 7:
			var point_ratio := float(i) / 6.0
			var slash_angle := lerpf(start_angle, end_angle, point_ratio)
			slash_points.append(Vector2(30.0, 0.0).rotated(slash_angle))
		if slash_points.size() > 1:
			draw_polyline(slash_points, Color("ffe7a1", 0.85 - swing_progress * 0.45), 4.0)
	if tool_swing_time > 0.0:
		var p := 1.0 - tool_swing_time / 0.22
		var a := tool_swing_direction.angle() + lerpf(-1.0, 0.9, p)
		draw_set_transform(Vector2(3, -2), a, Vector2.ONE)
		draw_rect(Rect2(0, -2, 20, 4), Color("8a6444"))
		match tool_swing_kind:
			"axe":
				draw_rect(Rect2(14, -8, 8, 9), Color("cbd0d5"))
			"pickaxe":
				draw_rect(Rect2(17, -9, 4, 18), Color("cbd0d5"))
			"hoe":
				draw_rect(Rect2(17, -2, 4, 10), Color("cbd0d5"))
			"can":
				draw_rect(Rect2(10, -6, 12, 10), Color("7fc8e8"))
			_:
				draw_rect(Rect2(16, -4, 6, 6), Color("f1c39f"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if orbit_blades > 0:
		for i in orbit_blades:
			var blade := Vector2.RIGHT.rotated(orbit_angle + TAU * float(i) / float(orbit_blades)) * 46.0
			var saw := Color("bfe6ff") if frost_shots else Color("e2dced")
			draw_rect(Rect2(blade + Vector2(-7, -7), Vector2(14, 14)), Color("242039"))
			draw_rect(Rect2(blade + Vector2(-5, -5), Vector2(10, 10)), saw)
			draw_rect(Rect2(blade + Vector2(-2, -2), Vector2(4, 4)), Color("6b6a80"))
	if invulnerable_time > 0.0 and int(Time.get_ticks_msec() / 70) % 2 == 0:
		draw_rect(Rect2(-14, -18, 28, 37), Color(0.8, 0.7, 1.0, 0.32), false, 2.0)
	if flash:
		draw_rect(Rect2(-16, -20, 32, 39), Color("ff526d"), false, 3.0)
	if punch_flash > 0.0:
		var spark_at := punch_direction * 22.0
		draw_rect(Rect2(spark_at + Vector2(-2,-2),Vector2(4,4)),Color("ffe59a"))
		draw_rect(Rect2(spark_at + Vector2(-6,-1),Vector2(3,2)),Color("fff1c2"))
		draw_rect(Rect2(spark_at + Vector2(3,-1),Vector2(3,2)),Color("fff1c2"))

func _draw_weapon_model(weapon_id: String) -> void:
	var outline := Color("2a2438")
	var metal := Color("9aa7b5")
	var metal_light := Color("d7e1e8")
	var wood := Color("8a5a3a")
	var wood_light := Color("c48752")
	match weapon_id:
		"fists":
			# Bare knuckles / hand wrap - no gun silhouette.
			draw_rect(Rect2(0, -2, 9, 6), outline)
			draw_rect(Rect2(1, -1, 7, 4), Color("f1c39f"))
			draw_rect(Rect2(2, -1, 2, 4), Color("ffd9c2"))
			draw_rect(Rect2(7, -1, 1, 1), Color("e0a88a"))
			draw_rect(Rect2(7, 1, 1, 1), Color("e0a88a"))
			draw_rect(Rect2(-2, 1, 4, 4), Color("6b4b3a"))
			draw_rect(Rect2(-1, 2, 2, 2), Color("8a6444"))
		"pistol":
			# Compact pistol silhouette built from parts (no single big black block).
			draw_rect(Rect2(-2, -5, 18, 5), outline)
			draw_rect(Rect2(-1, -4, 16, 3), metal)
			draw_rect(Rect2(0, -4, 12, 1), metal_light)
			draw_rect(Rect2(14, -4, 4, 3), Color("6f7f90"))
			draw_rect(Rect2(16, -3, 2, 1), Color("3a4252"))
			draw_rect(Rect2(-3, -6, 10, 2), Color("5a6678"))
			draw_rect(Rect2(-2, -6, 8, 1), Color("8b97a8"))
			draw_rect(Rect2(2, -1, 4, 2), Color("5d4a3e"))
			draw_rect(Rect2(-1, 0, 7, 8), outline)
			draw_rect(Rect2(0, 1, 5, 6), wood)
			draw_rect(Rect2(1, 2, 2, 3), wood_light)
			draw_rect(Rect2(3, 5, 2, 2), Color("6d4632"))
			draw_rect(Rect2(-2, -2, 2, 2), Color("d79d61"))
		"sword":
			draw_colored_polygon(PackedVector2Array([Vector2(2, -3), Vector2(18, -3), Vector2(26, 0), Vector2(18, 3), Vector2(2, 3)]), outline)
			draw_colored_polygon(PackedVector2Array([Vector2(4, -2), Vector2(18, -2), Vector2(23, 0), Vector2(18, 2), Vector2(4, 2)]), Color("b8c4d0"))
			draw_rect(Rect2(6, -1, 12, 1), Color("eef5fb"))
			draw_rect(Rect2(-4, -2, 7, 4), outline)
			draw_rect(Rect2(-3, -1, 5, 2), wood)
			draw_rect(Rect2(-7, -4, 3, 8), outline)
			draw_rect(Rect2(-6, -3, 1, 6), Color("e1bb6b"))
			draw_rect(Rect2(0, -3, 2, 6), Color("d3a85a"))
		"zapper":
			draw_rect(Rect2(-2, -5, 18, 8), outline)
			draw_rect(Rect2(-1, -4, 16, 6), Color("2e6488"))
			draw_rect(Rect2(0, -3, 11, 2), Color("7fdcf0"))
			draw_rect(Rect2(15, -3, 4, 4), Color("4f90ad"))
			draw_rect(Rect2(17, -4, 3, 6), Color("8df4ff"))
			draw_rect(Rect2(18, -2, 1, 2), Color("d7ffff"))
			draw_rect(Rect2(0, 2, 10, 5), outline)
			draw_rect(Rect2(1, 3, 8, 3), Color("2a4d6a"))
			draw_rect(Rect2(2, 3, 2, 3), Color("63b8d8"))
			draw_rect(Rect2(-2, -2, 4, 2), Color("cdeff7"))
		"shotgun":
			draw_rect(Rect2(-6, -4, 10, 7), outline)
			draw_rect(Rect2(-5, -3, 8, 5), wood)
			draw_rect(Rect2(-4, -2, 6, 2), wood_light)
			draw_rect(Rect2(4, -5, 20, 5), outline)
			draw_rect(Rect2(5, -4, 18, 3), metal)
			draw_rect(Rect2(5, -4, 14, 1), metal_light)
			draw_rect(Rect2(4, -7, 12, 3), outline)
			draw_rect(Rect2(5, -6, 10, 1), Color("8a97a6"))
			draw_rect(Rect2(22, -4, 4, 3), Color("505a69"))
			draw_rect(Rect2(24, -3, 2, 1), Color("252b38"))
			draw_rect(Rect2(6, 1, 5, 7), outline)
			draw_rect(Rect2(7, 2, 3, 5), wood)
			draw_rect(Rect2(10, 0, 6, 2), Color("7a6652"))
		"rifle":
			draw_rect(Rect2(-7, -4, 11, 6), outline)
			draw_rect(Rect2(-6, -3, 9, 4), Color("5f7258"))
			draw_rect(Rect2(-5, -2, 7, 1), Color("95a77a"))
			draw_rect(Rect2(4, -5, 20, 5), outline)
			draw_rect(Rect2(5, -4, 18, 3), Color("58636e"))
			draw_rect(Rect2(6, -4, 14, 1), Color("a8b6a0"))
			draw_rect(Rect2(22, -4, 5, 3), Color("4a5562"))
			draw_rect(Rect2(25, -3, 2, 1), Color("2f3642"))
			draw_rect(Rect2(7, -8, 10, 3), outline)
			draw_rect(Rect2(8, -7, 8, 1), Color("7d8a74"))
			draw_rect(Rect2(10, 1, 5, 8), outline)
			draw_rect(Rect2(11, 2, 3, 6), Color("3a4b3e"))
			draw_rect(Rect2(16, 1, 4, 3), Color("c0a266"))
		"sniper":
			draw_rect(Rect2(-9, -4, 12, 6), outline)
			draw_rect(Rect2(-8, -3, 10, 4), Color("6a5a70"))
			draw_rect(Rect2(-7, -2, 8, 1), Color("a28769"))
			draw_rect(Rect2(3, -5, 22, 4), outline)
			draw_rect(Rect2(4, -4, 20, 2), metal)
			draw_rect(Rect2(5, -4, 16, 1), metal_light)
			draw_rect(Rect2(24, -5, 7, 4), outline)
			draw_rect(Rect2(25, -4, 5, 2), Color("485062"))
			draw_rect(Rect2(29, -3, 2, 1), Color("d8d3df"))
			draw_rect(Rect2(10, -9, 8, 4), outline)
			draw_rect(Rect2(11, -8, 6, 2), Color("8a7aa0"))
			draw_rect(Rect2(13, -10, 2, 2), Color("d9cbe8"))
			draw_rect(Rect2(8, 0, 4, 7), outline)
			draw_rect(Rect2(9, 1, 2, 5), Color("927952"))
		"rocket":
			draw_rect(Rect2(-5, -6, 22, 12), outline)
			draw_rect(Rect2(-4, -5, 20, 10), Color("a85a45"))
			draw_rect(Rect2(-3, -4, 18, 3), Color("d07a58"))
			draw_rect(Rect2(16, -5, 9, 10), outline)
			draw_rect(Rect2(17, -4, 7, 8), Color("cf8a58"))
			draw_rect(Rect2(23, -3, 4, 6), Color("4a5260"))
			draw_rect(Rect2(25, -2, 2, 4), Color("222833"))
			draw_rect(Rect2(-6, -8, 4, 4), Color("6b7a86"))
			draw_rect(Rect2(-6, 4, 4, 4), Color("6b7a86"))
			draw_rect(Rect2(2, -2, 8, 4), Color("f0c06a"))
			draw_rect(Rect2(3, -1, 6, 2), Color("fff0a8"))
		"laser":
			draw_rect(Rect2(-4, -5, 10, 9), outline)
			draw_rect(Rect2(-3, -4, 8, 7), Color("7a5d95"))
			draw_rect(Rect2(-2, -3, 5, 2), Color("c89ad8"))
			draw_rect(Rect2(6, -5, 16, 8), outline)
			draw_rect(Rect2(7, -4, 14, 6), Color("6b4f86"))
			draw_rect(Rect2(8, -3, 10, 2), Color("ff9fee"))
			draw_rect(Rect2(9, -2, 8, 1), Color("ffe0ff"))
			draw_rect(Rect2(21, -4, 6, 6), outline)
			draw_rect(Rect2(22, -3, 4, 4), Color("4a3563"))
			draw_rect(Rect2(24, -2, 2, 2), Color("ffbaff"))
			draw_rect(Rect2(5, 3, 5, 7), outline)
			draw_rect(Rect2(6, 4, 3, 5), Color("7a5f90"))
		"cleaver":
			draw_colored_polygon(PackedVector2Array([Vector2(2, -2), Vector2(16, -2), Vector2(24, -8), Vector2(30, -4), Vector2(26, 6), Vector2(16, 8), Vector2(2, 3)]), outline)
			draw_colored_polygon(PackedVector2Array([Vector2(4, -1), Vector2(16, -1), Vector2(22, -6), Vector2(27, -3), Vector2(24, 4), Vector2(16, 6), Vector2(4, 2)]), Color("bcc8d6"))
			draw_rect(Rect2(14, -1, 8, 2), Color("f3f7fb"))
			draw_rect(Rect2(-4, -2, 7, 4), outline)
			draw_rect(Rect2(-3, -1, 5, 2), Color("8c5138"))
			draw_rect(Rect2(-7, -4, 3, 8), outline)
			draw_rect(Rect2(-6, -3, 1, 6), Color("dfb966"))
		"crossbow":
			draw_rect(Rect2(-5, -3, 18, 6), outline)
			draw_rect(Rect2(-4, -2, 16, 4), wood)
			draw_rect(Rect2(-3, -1, 12, 1), wood_light)
			draw_rect(Rect2(10, -9, 3, 18), outline)
			draw_rect(Rect2(11, -8, 1, 16), Color("d7dde3"))
			draw_rect(Rect2(13, -1, 14, 2), outline)
			draw_rect(Rect2(14, -1, 12, 1), Color("e8c48a"))
			draw_line(Vector2(11, -8), Vector2(26, 0), Color("f1dfbd"), 1.0)
			draw_line(Vector2(11, 8), Vector2(26, 0), Color("f1dfbd"), 1.0)
			draw_rect(Rect2(2, 3, 5, 6), outline)
			draw_rect(Rect2(3, 4, 3, 4), Color("7a5a45"))
		"flamer":
			draw_rect(Rect2(-5, -5, 10, 10), outline)
			draw_rect(Rect2(-4, -4, 8, 8), Color("c86a4a"))
			draw_rect(Rect2(-3, -3, 4, 3), Color("f0ae6a"))
			draw_rect(Rect2(5, -5, 16, 8), outline)
			draw_rect(Rect2(6, -4, 14, 6), Color("69737f"))
			draw_rect(Rect2(7, -3, 10, 2), Color("b7c3cc"))
			draw_rect(Rect2(20, -4, 7, 6), outline)
			draw_rect(Rect2(21, -3, 5, 4), Color("4a515c"))
			draw_rect(Rect2(24, -2, 3, 2), Color("ff9a4a"))
			draw_rect(Rect2(4, 3, 6, 7), outline)
			draw_rect(Rect2(5, 4, 4, 5), Color("6a4f3d"))
		"wand":
			draw_rect(Rect2(-2, -2, 20, 4), outline)
			draw_rect(Rect2(-1, -1, 18, 2), Color("7a5a8a"))
			draw_rect(Rect2(2, -1, 12, 1), Color("d3b0e8"))
			draw_colored_polygon(PackedVector2Array([Vector2(18, -1), Vector2(23, -7), Vector2(28, -1), Vector2(23, 6)]), outline)
			draw_colored_polygon(PackedVector2Array([Vector2(19, -1), Vector2(23, -5), Vector2(26, -1), Vector2(23, 4)]), Color("c9d4ff"))
			draw_rect(Rect2(22, -2, 2, 2), Color("ffffff"))
			draw_rect(Rect2(24, -7, 2, 2), Color("9ef5ff"))
		"boomerang":
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -6), Vector2(2, -6), Vector2(12, 1), Vector2(18, 6), Vector2(12, 10), Vector2(2, 2), Vector2(-4, 5), Vector2(-8, 0)]), outline)
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -4), Vector2(1, -4), Vector2(10, 2), Vector2(14, 6), Vector2(11, 7), Vector2(1, 1), Vector2(-3, 3), Vector2(-5, 0)]), Color("8da5ed"))
			draw_rect(Rect2(-2, -3, 4, 1), Color("e8eeff"))
			draw_rect(Rect2(7, 3, 4, 1), Color("d6e2ff"))
		_:
			# Generic tool/weapon fallback - small and clear, never a big black box.
			draw_rect(Rect2(-2, -3, 16, 6), outline)
			draw_rect(Rect2(-1, -2, 14, 4), metal)
			draw_rect(Rect2(0, -1, 10, 1), metal_light)
			draw_rect(Rect2(-4, -2, 4, 4), wood)
