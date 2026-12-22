extends Node
const UnhingedPlayer := preload("res://scripts/player.gd")
const WeaponData := preload("res://scripts/weapon_data.gd")

const ProjectileScript := preload("res://scripts/projectile.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")

var weapons: Array[WeaponData] = []
var loaded: Array[int] = []
var reserve: Array[int] = []
var unlocked: Array[bool] = []
var blueprints: Array[bool] = []
var weapon_index := 0
var cooldown := 0.0
var reload_timer := 0.0
var automatic_target_timer := 0.0
var fire_rate_factor := 1.0
var player: UnhingedPlayer

func _ready() -> void:
	player = get_parent() as UnhingedPlayer
	weapons = WeaponCatalog.create_weapons()
	for data in weapons:
		loaded.append(data.magazine_size)
		reserve.append(data.reserve_size)
		unlocked.append(data.id == &"fists")
		blueprints.append(data.id in [&"fists", &"sword", &"cleaver"])
	_notify()

func update_aim_and_fire(mouse_world: Vector2, delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0: _finish_reload()
	if Input.is_action_just_pressed("switch_weapon"):
		_select_next_unlocked()
	for i in weapons.size():
		var weapon_action := "weapon_%d" % (i + 1)
		if unlocked[i] and InputMap.has_action(weapon_action) and Input.is_action_just_pressed(weapon_action):
			_select_weapon(i)
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	var weapon: WeaponData = weapons[weapon_index]
	if weapon.pattern in [&"fist", &"sword"]:
		if Input.is_action_pressed("fire") and cooldown <= 0.0:
			_melee_attack(weapon, mouse_world)
	elif weapon.automatic:
		automatic_target_timer -= delta
		if automatic_target_timer <= 0.0:
			automatic_target_timer = 0.08
			var target := _nearest_enemy(weapon.range)
			if target and cooldown <= 0.0 and reload_timer <= 0.0:
				_fire((target.global_position - player.global_position).normalized(), weapon)
	elif Input.is_action_pressed("fire") and cooldown <= 0.0 and reload_timer <= 0.0:
		_fire((mouse_world - player.global_position).normalized(), weapon)

func _melee_attack(weapon: WeaponData, mouse_world: Vector2) -> void:
	var aim := mouse_world - player.global_position
	if aim.length_squared() < 0.1: aim = Vector2.RIGHT
	aim = aim.normalized()
	cooldown = weapon.cooldown * fire_rate_factor
	player.show_punch(aim, weapon.pattern == &"sword")
	var best: Node2D
	var best_distance := weapon.range + 18.0
	for group in ["enemies", "gatherables", "wildlife"]:
		for candidate in get_tree().get_nodes_in_group(group):
			if not is_instance_valid(candidate): continue
			var offset: Vector2 = candidate.global_position - player.global_position
			var distance := offset.length()
			var reach := weapon.range
			if group == "gatherables" and weapon.pattern == &"fist": reach += 10.0
			# Animals move away when approached, so a slightly longer punch reach keeps
			# hunting responsive without changing the reach against enemies.
			if group == "wildlife": reach += 18.0
			if distance > reach or distance < 1.0 or offset.normalized().dot(aim) < 0.2: continue
			if distance < best_distance:
				best_distance = distance
				best = candidate
	if not best: return
	var power := weapon.damage + player.total_damage_bonus()
	if best.is_in_group("gatherables"):
		best.call("hit", power)
	else:
		var push := 20.0 if weapon.pattern == &"fist" else 42.0
		if best.is_in_group("wildlife"): push = 34.0
		best.call("take_damage", power, (best.global_position - player.global_position).normalized() * push)

func _select_weapon(index: int) -> void:
	if index == weapon_index or not unlocked[index]: return
	weapon_index = index
	cooldown = 0.0
	reload_timer = 0.0
	_notify()

func _select_next_unlocked() -> void:
	for step in range(1, weapons.size() + 1):
		var candidate := (weapon_index + step) % weapons.size()
		if unlocked[candidate]:
			_select_weapon(candidate)
			return

func unlock_wave(_wave: int, _kills: int) -> Array[String]: return []

func find_blueprint(weapon_id: StringName) -> bool:
	for i in weapons.size():
		if weapons[i].id != weapon_id or blueprints[i]: continue
		blueprints[i] = true
		player.weapon_blueprint_found.emit(weapons[i].display_name, weapons[i].rarity)
		return true
	return false

func craft_options(scrap: int, crystals: int) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for i in weapons.size():
		var data := weapons[i]
		if data.pattern not in [&"fist", &"sword"] and blueprints[i] and not unlocked[i] and data.rarity not in ["FORGED", "MYTHIC"]:
			options.append({"id": data.id, "name": data.display_name, "rarity": data.rarity, "scrap": data.craft_scrap, "crystals": data.craft_crystals, "ready": scrap >= data.craft_scrap and crystals >= data.craft_crystals})
	return options

func craft_weapon(weapon_id: StringName, scrap: int, crystals: int) -> Dictionary:
	for i in weapons.size():
		var data := weapons[i]
		if data.id != weapon_id or not blueprints[i] or unlocked[i]: continue
		if scrap < data.craft_scrap or crystals < data.craft_crystals: return {}
		unlocked[i] = true
		_select_weapon(i)
		player.weapon_unlocked.emit(data.display_name, _owned_rank(i))
		return {"scrap": data.craft_scrap, "crystals": data.craft_crystals}
	return {}

func unlock_id(weapon_id: StringName) -> bool:
	for i in weapons.size():
		if weapons[i].id != weapon_id: continue
		if unlocked[i]: return false
		unlocked[i] = true
		player.weapon_unlocked.emit(weapons[i].display_name, _owned_rank(i))
		_select_weapon(i)
		return true
	return false

func add_ammo(amount: int) -> void:
	for i in weapons.size():
		if unlocked[i]:
			if weapons[i].pattern == &"boomerang":
				loaded[i] = 1 if loaded[i] > 0 else 0
				reserve[i] = 1
				continue
			reserve[i] += amount
			loaded[i] = mini(weapons[i].magazine_size, loaded[i] + amount / 2)
	_notify()

func restore_boomerang() -> void:
	for i in weapons.size():
		if weapons[i].pattern == &"boomerang":
			loaded[i] = 1
			if weapon_index == i: _notify()
			return

func next_unlock_text() -> String:
	for i in weapons.size():
		if not unlocked[i]:
			return "FIND CHEST: %s - %s" % [weapons[i].rarity, weapons[i].display_name]
	return "ALL WEAPONS UNLOCKED"

func _owned_rank(index: int) -> int:
	var rank := 0
	for i in index + 1:
		if unlocked[i]: rank += 1
	return rank

func selected_owned_rank() -> int:
	return _owned_rank(weapon_index)

func _fire(direction: Vector2, weapon: WeaponData) -> void:
	if direction.length_squared() < 0.01: return
	if loaded[weapon_index] <= 0:
		if weapon.pattern == &"boomerang": return
		_start_reload()
		return
	loaded[weapon_index] -= 1
	var shot_sound := &"shot"
	match weapon.pattern:
		&"shotgun": shot_sound = &"shotgun"
		&"flame": shot_sound = &"flame"
		&"laser", &"zapper": shot_sound = &"zap"
		&"rocket": shot_sound = &"boom"
	GameAudio.play_sfx(shot_sound)
	player.show_weapon_attack(direction)
	cooldown = weapon.cooldown * fire_rate_factor
	var muzzle := player.global_position + direction * 24.0
	var fx := get_tree().current_scene.get_node_or_null("Effects")
	if fx:
		fx.call("spawn_burst", muzzle, weapon.projectile_color, 4 if weapon.pattern != &"rocket" else 7)
		if weapon.pattern in [&"rocket", &"shotgun", &"laser"]:
			fx.call("spawn_ring", muzzle, weapon.projectile_color, 10.0, 0.12)
	var count := 1 + player.extra_projectiles
	if weapon.pattern == &"shotgun": count = 7 + player.extra_projectiles
	for i in count:
		var shot_dir := direction
		if weapon.pattern == &"shotgun":
			var spread := (float(i) - float(count - 1) * 0.5) * 0.105
			shot_dir = direction.rotated(spread)
		elif count > 1:
			shot_dir = direction.rotated((float(i) - float(count - 1) * 0.5) * 0.09)
		if weapon.pattern == &"flame":
			shot_dir = shot_dir.rotated(randf_range(-0.28, 0.28))
		_spawn_projectile(shot_dir, weapon)
	_notify()

func _spawn_projectile(direction: Vector2, weapon: WeaponData) -> void:
	var projectile := Area2D.new()
	projectile.set_script(ProjectileScript)
	projectile.global_position = player.global_position + direction * 17.0
	projectile.call("setup", direction, weapon.projectile_speed, weapon.damage + player.total_damage_bonus(), weapon.projectile_color, weapon.pattern, &"player", weapon.projectile_radius, player)
	get_tree().current_scene.add_child(projectile)

func _aimed_enemy(max_distance: float, mouse_world: Vector2) -> Node2D:
	var aim := mouse_world - player.global_position
	if aim.length_squared() < 1.0: return null
	aim = aim.normalized()
	var best: Node2D
	var best_score := INF
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate): continue
		var offset: Vector2 = candidate.global_position - player.global_position
		var distance := offset.length()
		if distance > max_distance or distance < 1.0: continue
		var along_aim := offset.dot(aim)
		var across_aim := absf(aim.cross(offset))
		if along_aim <= 0.0 or across_aim > 72.0 or offset.normalized().dot(aim) < 0.82: continue
		var score := across_aim + distance * 0.025
		if score < best_score:
			best_score = score
			best = candidate
	return best

func _nearest_enemy(max_distance: float) -> Node2D:
	var best: Node2D
	var best_distance := max_distance
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate): continue
		var distance: float = player.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _start_reload() -> void:
	var weapon: WeaponData = weapons[weapon_index]
	if reload_timer > 0.0 or loaded[weapon_index] >= weapon.magazine_size or reserve[weapon_index] <= 0: return
	reload_timer = weapon.reload_time * fire_rate_factor
	GameAudio.play_sfx(&"reload")

func _finish_reload() -> void:
	var weapon: WeaponData = weapons[weapon_index]
	var amount: int = mini(weapon.magazine_size - loaded[weapon_index], reserve[weapon_index])
	loaded[weapon_index] += amount
	reserve[weapon_index] -= amount
	_notify()

func add_fire_rate(amount: float) -> void:
	fire_rate_factor = maxf(0.35, fire_rate_factor - amount)

func _notify() -> void:
	if not player or weapons.is_empty(): return
	var weapon: WeaponData = weapons[weapon_index]
	var ammo_label := "MELEE" if weapon.pattern in [&"fist", &"sword"] else "%02d/%03d" % [loaded[weapon_index], reserve[weapon_index]]
	player.notify_ammo(loaded[weapon_index], reserve[weapon_index], weapon.display_name if ammo_label == "MELEE" else ammo_label)
	player.emit_signal("weapon_changed", weapon.display_name, weapon.description, _owned_rank(weapon_index), unlocked.count(true))
