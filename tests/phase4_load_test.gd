extends SceneTree

const ProjectileScript := preload("res://scripts/projectile.gd")
const MAX_PROJECTILES := 320
const PROFILE_FRAMES := 48

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("save_timer", 999999.0)
	game.set("tutorial_seen", true)
	game.call("_on_play_requested")

	var player := game.get("player") as Node2D
	player.set("invulnerable_time", 999999.0)
	await _measure("baseline", PROFILE_FRAMES)

	var origin := player.global_position + Vector2(1100, 900)
	for index in 24:
		game.call("spawn_enemy_type", "melee", origin + Vector2(float(index % 6) * 34.0, float(index / 6) * 34.0), true)
	await _measure("24 enemies", PROFILE_FRAMES)

	for index in MAX_PROJECTILES:
		_spawn_projectile(Vector2(3500, 2500) + Vector2(float(index % 20), float(index / 20)))
	await _measure("24 enemies + 320 projectiles", PROFILE_FRAMES, null, player, true)

	var effects: Node = game.get("effects")
	effects.call("spawn_burst", player.global_position, Color("8ce0b4"), 1000)
	for index in 40:
		effects.call("spawn_ring", player.global_position, Color("ffc66d"), 80.0)
	for index in 100:
		effects.call("spawn_damage_number", player.global_position, index)
	await process_frame
	await _measure("24 enemies + capped projectiles + capped effects", PROFILE_FRAMES, effects, player, true)

	var active_projectiles := get_nodes_in_group("projectiles").size()
	var active_particles: Array = effects.get("particles")
	var damage_labels := effects.get_child_count()
	if active_projectiles > MAX_PROJECTILES:
		failures.append("projectile load exceeded its cap: %d" % active_projectiles)
	if active_particles.size() > 700:
		failures.append("particle load exceeded its cap: %d" % active_particles.size())
	if damage_labels > 80:
		failures.append("damage-label load exceeded its cap: %d" % damage_labels)

	print("LOAD PEAK: enemies=%d projectiles=%d particles=%d labels=%d" % [get_nodes_in_group("enemies").size(), MAX_PROJECTILES, 700, 80])
	print("LOAD FINAL: projectiles=%d particles=%d labels=%d" % [active_projectiles, active_particles.size(), damage_labels])
	for failure in failures:
		push_error(failure)

	root.get_node("GameAudio").call("stop_all_audio")
	await process_frame
	await create_timer(0.2, true).timeout
	quit(1 if not failures.is_empty() else 0)

func _measure(label: String, frame_count: int, effects: Node = null, player: Node2D = null, refresh_projectiles: bool = false) -> void:
	var wall_samples: Array[float] = []
	for frame in frame_count:
		var started := Time.get_ticks_usec()
		await process_frame
		if frame >= 8:
			wall_samples.append(float(Time.get_ticks_usec() - started) / 1000.0)
		if refresh_projectiles and frame % 12 == 0:
			for index in 24:
				_spawn_projectile(Vector2(3500, 2500) + Vector2(float(index), float(frame)))
		if is_instance_valid(effects) and is_instance_valid(player) and frame % 12 == 0:
			effects.call("spawn_burst", player.global_position, Color("ff8a6f"), 120)
			for index in 20:
				effects.call("spawn_damage_number", player.global_position, index)
	wall_samples.sort()
	var over_budget := 0
	for sample in wall_samples:
		if sample > 16.67:
			over_budget += 1
	print("%s (ms): wall avg=%.2f p95=%.2f max=%.2f | frames >16.67ms=%d/%d" % [
		label,
		_average(wall_samples),
		_percentile(wall_samples, 0.95),
		wall_samples[wall_samples.size() - 1] if not wall_samples.is_empty() else 0.0,
		over_budget,
		wall_samples.size(),
	])

func _spawn_projectile(at: Vector2) -> void:
	var projectile := Area2D.new()
	projectile.set_script(ProjectileScript)
	projectile.call("setup", Vector2.RIGHT, 85.0, 1, Color("ffe77c"))
	projectile.set("lifetime", 10.0)
	projectile.global_position = at
	current_scene.add_child(projectile)

func _average(values: Array[float]) -> float:
	if values.is_empty(): return 0.0
	var total := 0.0
	for value in values:
		total += value
	return total / values.size()

func _percentile(values: Array[float], percentile: float) -> float:
	if values.is_empty(): return 0.0
	return values[clampi(int(ceil(float(values.size()) * percentile)) - 1, 0, values.size() - 1)]
