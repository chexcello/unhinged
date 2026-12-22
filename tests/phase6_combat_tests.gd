extends SceneTree
## Phase 6 combat variety: shieldbearers must be flanked, drummers buff allies, leeches must be dashed off.

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _frames(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("loading", true)
	game.set("save_timer", 999999.0)
	if bool(game.get("in_main_menu")): game.call("_on_play_requested")
	if bool(game.get("tutorial_open")): game.call("_on_tutorial_closed")
	await process_frame
	game.set("is_night", true)
	for e in get_nodes_in_group("enemies"): e.queue_free()
	await process_frame
	var player: Node2D = game.get("player")
	player.set("max_health", 99)
	player.set("health", 99)
	var p := player.global_position

	# shieldbearer
	var shield: Node2D = game.call("spawn_enemy_type", "shieldbearer", p + Vector2(120, 0), true)
	await _frames(90)
	var hp := int(shield.get("health"))
	shield.call("take_damage", 2, (shield.global_position - player.global_position).normalized() * 40.0)
	check(int(shield.get("health")) == hp, "a shieldbearer blocks hits from the front")
	var facing: Vector2 = shield.get("shield_facing")
	shield.call("take_damage", 2, facing * 40.0)
	check(int(shield.get("health")) == hp - 2, "a hit from behind gets through")
	player.global_position = shield.global_position - facing * 60.0
	await _frames(10)
	var turned: Vector2 = shield.get("shield_facing")
	check(turned.dot(facing) > 0.5, "the shield turns slowly, so flanking works")
	shield.queue_free()
	player.global_position = p

	# drummer
	var drummer: Node2D = game.call("spawn_enemy_type", "drummer", p + Vector2(300, 0), true)
	var ally: Node2D = game.call("spawn_enemy_type", "melee", p + Vector2(330, 20), true)
	drummer.set("special_timer", 0.0)
	await _frames(3)
	check(float(ally.get("drum_timer")) > 0.0, "a war drummer speeds up nearby allies")
	ally.set("drum_timer", 0.0)
	await _frames(2)
	var slow_v: float = (ally.get("velocity") as Vector2).length()
	ally.set("drum_timer", 3.0)
	await _frames(2)
	check((ally.get("velocity") as Vector2).length() > slow_v * 1.2, "buffed allies really move faster")
	check(drummer.global_position.distance_to(player.global_position) > 100.0, "the drummer hangs back instead of charging")
	drummer.queue_free()
	ally.queue_free()
	await process_frame

	# leech
	var leech: Node2D = game.call("spawn_enemy_type", "leech", p + Vector2(60, 0), true)
	var attached := false
	for i in 120:
		await physics_frame
		if bool(leech.get("attached")):
			attached = true
			break
	check(attached, "a bog leech latches onto the player")
	await _frames(3)
	check(float(player.get("leech_timer")) > 0.0, "an attached leech slows the player")
	player.global_position += Vector2(200, 0)
	await _frames(2)
	check(leech.global_position.distance_to(player.global_position) < 20.0, "the leech rides along as you move")
	var leech_hp := int(leech.get("health"))
	player.set("dash_time", 0.2)
	await _frames(2)
	check(not bool(leech.get("attached")) and (int(leech.get("health")) < leech_hp or bool(leech.get("death_started"))), "dashing flings the leech off and hurts it")

	game.queue_free()
	await process_frame
	for fname in ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]:
		DirAccess.remove_absolute("user://" + fname)
	print("PHASE 6 COMBAT RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures: push_error(failure)
	quit(1 if not failures.is_empty() else 0)
