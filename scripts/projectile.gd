extends Area2D

var direction := Vector2.RIGHT
var speed := 560.0
var damage := 1
var lifetime := 1.25
var tint := Color("ffe77c")
var radius := 4.0
var pattern := &"single"
var owner_team := &"player"
var player_ref: Node2D
var origin := Vector2.ZERO
var hit_ids: Dictionary = {}
var pierces_left := 0
var orbit_time := 0.0
var exploded := false

func setup(shot_direction: Vector2, shot_speed: float, shot_damage: int, shot_tint: Color, shot_pattern: StringName = &"single", team: StringName = &"player", shot_radius: float = 4.0, owner: Node2D = null) -> void:
	direction = shot_direction.normalized()
	speed = shot_speed
	damage = shot_damage
	tint = shot_tint
	pattern = shot_pattern
	owner_team = team
	radius = shot_radius
	player_ref = owner

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 8 if owner_team == &"enemy" else 4
	# Player shots hit enemies + world; enemy shots hit player + world.
	collision_mask = 5 if owner_team == &"enemy" else 6
	origin = global_position
	pierces_left = 5 if pattern in [&"laser", &"pierce"] else (3 if pattern == &"flame" else 0)
	if pattern == &"flame": lifetime = 0.34
	if pattern == &"homing": lifetime = 2.2
	var shape_node := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	shape_node.shape = shape
	add_child(shape_node)
	body_entered.connect(_on_body_entered)
	if pattern == &"boomerang":
		lifetime = 1.4

func _physics_process(delta: float) -> void:
	lifetime -= delta
	orbit_time += delta
	if pattern == &"boomerang" and is_instance_valid(player_ref) and orbit_time > 0.32:
		var home := player_ref.global_position - global_position
		if home.length() < 16.0:
			player_ref.weapons.call("restore_boomerang")
			queue_free()
			return
		direction = home.normalized()
		speed = 520.0
	if pattern == &"homing" and owner_team == &"player":
		var target := _nearest_target(360.0)
		if target: direction = direction.lerp((target.global_position - global_position).normalized(), minf(1.0, delta * 6.0)).normalized()
	if pattern == &"flame": radius = minf(radius + delta * 22.0, 12.0)
	global_position += direction * speed * delta
	if lifetime <= 0.0:
		if pattern == &"boomerang" and is_instance_valid(player_ref):
			player_ref.weapons.call("restore_boomerang")
		queue_free()
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if owner_team == &"enemy" and body.is_in_group("player"):
		body.call("take_damage", damage, direction * 55.0)
		queue_free()
		return
	if owner_team == &"player" and body.is_in_group("wildlife"):
		var wildlife_id := body.get_instance_id()
		if hit_ids.has(wildlife_id): return
		hit_ids[wildlife_id] = true
		body.call("take_damage", damage, direction * 42.0)
		_hit_number(body.global_position, damage, false)
		if pattern != &"boomerang" and pierces_left <= 0: queue_free()
		return
	if owner_team != &"player" or not body.is_in_group("enemies"):
		if body is StaticBody2D:
			if pattern == &"rocket": _explode()
			elif pattern == &"boomerang":
				orbit_time = maxf(orbit_time, 0.33)
			else: queue_free()
		return
	var id := body.get_instance_id()
	if hit_ids.has(id):
		return
	hit_ids[id] = true
	var actual_damage := damage
	if is_instance_valid(player_ref) and player_ref.get("frost_shots") and body.has_method("apply_slow"):
		body.call("apply_slow", 1.6)
	if is_instance_valid(player_ref) and randf() < player_ref.critical_chance + float(player_ref.get("buff_crit")):
		actual_damage *= 2
		_hit_number(body.global_position, actual_damage, true)
	else:
		_hit_number(body.global_position, actual_damage, false)
	body.call("take_damage", actual_damage, direction * (72.0 if pattern == &"rocket" else 28.0))
	if pattern == &"rocket" or (is_instance_valid(player_ref) and player_ref.explosive_bullets and pattern == &"single"):
		_explode()
	elif pattern == &"boomerang":
		lifetime = maxf(lifetime, 0.5)
	elif pierces_left > 0:
		pierces_left -= 1
	else:
		if is_instance_valid(player_ref) and player_ref.chain_lightning:
			_chain_from(body)
		queue_free()

func _chain_from(first: Node2D) -> void:
	var nearest: Node2D
	var distance := 112.0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == first or hit_ids.has(enemy.get_instance_id()): continue
		var d: float = first.global_position.distance_to(enemy.global_position)
		if d < distance:
			distance = d
			nearest = enemy
	if nearest:
		nearest.call("take_damage", maxi(1, damage / 2), Vector2.ZERO)
		_hit_number(nearest.global_position, maxi(1, damage / 2), false)

func _explode() -> void:
	if exploded: return
	exploded = true
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.global_position.distance_to(global_position) <= 70.0:
			var blast_dir: Vector2 = (enemy.global_position - global_position).normalized()
			enemy.call("take_damage", maxi(1, damage / 2), blast_dir * 75.0)
			_hit_number(enemy.global_position, maxi(1, damage / 2), false)
	if is_instance_valid(player_ref) and player_ref.get("chain_lightning") and player_ref.get("explosive_bullets"):
		# STORM BOMB synergy: explosions arc lightning to two more foes.
		var zapped := 0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if zapped >= 2: break
			var d: float = enemy.global_position.distance_to(global_position)
			if d > 70.0 and d < 190.0:
				enemy.call("take_damage", maxi(1, damage / 2), Vector2.ZERO)
				_hit_number(enemy.global_position, maxi(1, damage / 2), false)
				zapped += 1
	var burst := get_tree().current_scene.get_node_or_null("Effects")
	if burst: burst.call("spawn_burst", global_position, tint, 12)
	queue_free()

func _nearest_target(max_distance: float) -> Node2D:
	var best: Node2D
	var best_distance := max_distance
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or hit_ids.has(candidate.get_instance_id()): continue
		var d: float = global_position.distance_to(candidate.global_position)
		if d < best_distance:
			best_distance = d
			best = candidate
	return best

func _hit_number(at: Vector2, amount: int, critical: bool) -> void:
	var game := get_tree().current_scene
	if game.has_method("spawn_damage_number"):
		game.call("spawn_damage_number", at, amount, critical)

func _draw() -> void:
	if pattern == &"rocket":
		draw_rect(Rect2(-radius, -radius, radius * 2.0, radius * 2.0), tint)
		draw_rect(Rect2(-2, -2, 4, 4), Color("fff1a6"))
	elif pattern == &"boomerang":
		draw_arc(Vector2.ZERO, radius, 0.0, PI * 1.5, 8, tint, 4.0)
	elif pattern == &"flame":
		draw_rect(Rect2(-radius, -radius, radius * 2.0, radius * 2.0), Color(tint, 0.45))
		draw_rect(Rect2(-radius * 0.5, -radius * 0.5, radius, radius), Color("fff0a3", 0.8))
	elif pattern == &"homing":
		draw_rect(Rect2(-radius, -radius, radius * 2.0, radius * 2.0), Color(tint, 0.35))
		draw_rect(Rect2(-radius * 0.5, -radius * 0.5, radius, radius), tint)
	else:
		draw_rect(Rect2(-radius, -radius * 0.5, radius * 2.0, radius), Color(tint, 0.32))
		draw_rect(Rect2(-radius * 0.55, -radius * 0.5, radius * 1.1, radius), tint)
