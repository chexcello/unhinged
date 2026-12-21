extends CharacterBody2D
class_name UnhingedPlayer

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
	camera.limit_right = 4096
	camera.limit_bottom = 3072
	camera.make_current()

func _physics_process(delta: float) -> void:
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	stamina_regen_wait = maxf(0.0, stamina_regen_wait - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	hurt_stun = maxf(0.0, hurt_stun - delta)
	punch_flash = maxf(0.0, punch_flash - delta)
	sword_swing_time = maxf(0.0, sword_swing_time - delta)
	tool_swing_time = maxf(0.0, tool_swing_time - delta)
	_update_orbit_blades(delta)
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var sprint_requested := Input.is_action_pressed("sprint") and input_dir.length_squared() > 0.01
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
	else:
		var speed := SPRINT_SPEED if sprint_requested and stamina > 0.0 else WALK_SPEED
		speed *= 1.0 + move_speed_bonus + buff_speed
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
	if dash_blast:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < 62.0:
				enemy.call("take_damage", 2, (enemy.global_position - global_position).normalized() * 190.0)

func show_punch(direction: Vector2, is_sword: bool = false) -> void:
	if is_sword:
		sword_swing_direction = direction.normalized()
		sword_swing_time = SWORD_SWING_DURATION
	else:
		punch_direction = direction.normalized()
		punch_flash = 0.12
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
	if health == 0:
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
				var dmg := 1 + int(total_damage_bonus() / 2) + (1 if frost_shots else 0)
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
	draw_rect(Rect2(-9, -3, 6, 15), Color("28263e"))
	draw_rect(Rect2(3, -3, 6, 15), Color("28263e"))
	draw_rect(Rect2(-10, -7, 20, 13), jacket)
	draw_rect(Rect2(-7, -13, 14, 10), Color("f5c7a1"))
	draw_rect(Rect2(-9, -16, 18, 7), Color("171a30"))
	draw_rect(Rect2(-10, -12, 4, 7), Color("171a30"))
	draw_rect(Rect2(6, -11, 3, 5), Color("171a30"))
	draw_rect(Rect2(-5, -10, 3, 3), Color("261c35"))
	draw_rect(Rect2(3, -10, 3, 3), Color("261c35"))
	draw_rect(Rect2(-3, -3, 6, 3), Color("a3496d"))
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
	draw_set_transform(Vector2(3, -2), weapon_angle, Vector2.ONE)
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
	var outline := Color("242039")
	match weapon_id:
		"fists":
			draw_rect(Rect2(-1,-3,10,7),outline)
			draw_rect(Rect2(1,-2,6,5),Color("f1c39f"))
			draw_rect(Rect2(6,-3,2,2),Color("ffe0c5"))
			draw_rect(Rect2(-3,1,4,3),Color("302d52"))
		"sword":
			draw_rect(Rect2(-2,-4,23,8),outline)
			draw_rect(Rect2(2,-2,14,4),Color("cbd0d5"))
			draw_rect(Rect2(14,-3,7,6),Color("f0eee2"))
			draw_rect(Rect2(-2,-5,4,10),Color("ab794c"))
		"zapper":
			draw_rect(Rect2(-2, -5, 20, 11), outline)
			draw_rect(Rect2(0, -4, 14, 8), Color("317ca4"))
			draw_rect(Rect2(13, -3, 7, 2), Color("8df4ff"))
			draw_rect(Rect2(13, 2, 7, 2), Color("8df4ff"))
			draw_rect(Rect2(4, -2, 5, 4), Color("d4fcff"))
			draw_rect(Rect2(4, 4, 5, 5), Color("1e3551"))
		"shotgun":
			draw_rect(Rect2(-5, -5, 23, 12), outline)
			draw_rect(Rect2(-3, -3, 9, 8), Color("986045"))
			draw_rect(Rect2(5, -4, 17, 6), Color("d9b27a"))
			draw_rect(Rect2(19, -3, 5, 4), Color("f6d397"))
			draw_rect(Rect2(4, 4, 5, 6), Color("50394a"))
		"rifle":
			draw_rect(Rect2(-6, -4, 27, 10), outline)
			draw_rect(Rect2(-4, -3, 9, 7), Color("527852"))
			draw_rect(Rect2(4, -4, 19, 5), Color("9bb77c"))
			draw_rect(Rect2(20, -2, 7, 2), Color("b9d59a"))
			draw_rect(Rect2(6, 4, 4, 7), Color("344b43"))
		"sniper":
			draw_rect(Rect2(-7, -4, 34, 9), outline)
			draw_rect(Rect2(-5, -3, 10, 7), Color("5a4b65"))
			draw_rect(Rect2(5, -3, 24, 4), Color("d8d3df"))
			draw_rect(Rect2(25, -2, 8, 2), Color("f7f0ff"))
			draw_rect(Rect2(11, -7, 8, 4), Color("9d8aad"))
			draw_rect(Rect2(7, 4, 5, 6), Color("44354e"))
		"rocket":
			draw_rect(Rect2(-6, -6, 26, 13), outline)
			draw_rect(Rect2(-4, -4, 18, 9), Color("b65d42"))
			draw_rect(Rect2(12, -5, 8, 11), Color("e18954"))
			draw_rect(Rect2(18, -3, 7, 7), Color("ffcc7d"))
			draw_rect(Rect2(-2, 5, 5, 5), Color("574157"))
		"laser":
			draw_rect(Rect2(-5, -4, 29, 9), outline)
			draw_rect(Rect2(-3, -2, 12, 5), Color("734f93"))
			draw_rect(Rect2(9, -3, 17, 3), Color("ed7fe8"))
			draw_rect(Rect2(24, -2, 7, 2), Color("ffd9ff"))
			draw_rect(Rect2(3, 4, 4, 6), Color("49375a"))
		"cleaver":
			draw_rect(Rect2(-2,-6,26,12),outline)
			draw_rect(Rect2(2,-4,18,8),Color("d6d3de"))
			draw_rect(Rect2(16,-5,8,10),Color("f4f2fa"))
			draw_rect(Rect2(-2,-6,4,12),Color("6a4430"))
		"crossbow":
			draw_rect(Rect2(-4,-6,24,12),outline)
			draw_rect(Rect2(-2,-2,20,4),Color("8a6444"))
			draw_rect(Rect2(12,-6,3,12),Color("d6d3de"))
			draw_rect(Rect2(16,-1,8,2),Color("e8c48a"))
		"flamer":
			draw_rect(Rect2(-5,-5,26,11),outline)
			draw_rect(Rect2(-3,-3,12,8),Color("c97a45"))
			draw_rect(Rect2(8,-2,12,4),Color("5d5f73"))
			draw_rect(Rect2(19,-3,4,6),Color("ff8a3c"))
		"wand":
			draw_rect(Rect2(-2,-3,24,6),outline)
			draw_rect(Rect2(0,-1,18,2),Color("6d4f7a"))
			draw_rect(Rect2(17,-5,7,8),Color("c9d4ff"))
			draw_rect(Rect2(19,-3,3,3),Color("ffffff"))
		"boomerang":
			draw_rect(Rect2(-5, -5, 20, 10), outline)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, -3), Vector2(5, -4), Vector2(14, 2), Vector2(12, 5), Vector2(4, 1), Vector2(-1, 4)]), Color("a9bbff"))
			draw_rect(Rect2(5, -2, 4, 3), Color("e3eaff"))
		_:
			draw_rect(Rect2(-4, -5, 18, 10), outline)
			draw_rect(Rect2(-2, -4, 10, 7), Color("aca3bd"))
			draw_rect(Rect2(7, -3, 8, 5), Color("e2dced"))
			draw_rect(Rect2(1, 3, 4, 6), Color("51465f"))
