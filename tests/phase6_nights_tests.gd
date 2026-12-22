extends SceneTree
## Phase 6 night variety: each world rolls its own nights; quiet, starfall and prowler nights play differently.

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("loading", true)
	game.set("save_timer", 999999.0)
	var depth: Node = game.get("world_depth")

	var sequences := {}
	var weathers := {}
	for world_seed in [11, 2222, 987654]:
		depth.set("world_seed", world_seed)
		var nights: Array[String] = []
		var weather_list: Array[String] = []
		for day in range(2, 26):
			nights.append(str(game.call("_night_kind_for", day)))
			game.set("day_count", day)
			game.call("_roll_weather")
			weather_list.append(str(game.get("weather")))
		sequences[world_seed] = ",".join(nights)
		weathers[world_seed] = ",".join(weather_list)
	check(sequences[11] != sequences[2222] and sequences[2222] != sequences[987654], "three worlds roll three different night sequences")
	check(weathers[11] != weathers[2222] or weathers[2222] != weathers[987654], "weather depends on the world, not only the day number")
	var all_nights := ",".join(sequences.values())
	for kind in ["quiet", "starfall", "prowler", "wisp", "normal"]:
		check(all_nights.contains(kind), "night kind '%s' occurs across playthroughs" % kind)
	depth.set("world_seed", 2222)
	check(str(game.call("_night_kind_for", 6)) == "blood" and str(game.call("_night_kind_for", 5)) == "boss", "blood moons and boss nights stay on their schedule")
	depth.set("unhinged_factor", 0.0)
	var calm_quiet := 0
	var calm_prowl := 0
	for day in range(2, 200):
		var k := str(game.call("_night_kind_for", day))
		if k == "quiet": calm_quiet += 1
		if k == "prowler": calm_prowl += 1
	depth.set("unhinged_factor", 95.0)
	var wild_quiet := 0
	var wild_prowl := 0
	for day in range(2, 200):
		var k := str(game.call("_night_kind_for", day))
		if k == "quiet": wild_quiet += 1
		if k == "prowler": wild_prowl += 1
	check(calm_quiet > wild_quiet and wild_prowl > calm_prowl, "a stranger world has fewer quiet nights and more prowlers")
	depth.set("unhinged_factor", 0.0)

	var player: Node2D = game.get("player")
	game.set("day_count", 3)
	game.set("night_kind", "quiet")
	game.call("_start_night")
	await process_frame
	check(int(game.get("remaining_to_spawn")) == 0 and int(game.call("_hostile_count")) == 0, "a quiet night sends no waves")
	game.call("_dawn")
	await process_frame

	game.set("night_kind", "starfall")
	game.call("_start_night")
	await process_frame
	var shards := 0
	for node in get_nodes_in_group("night_temporary"):
		if str(node.get("resource_kind")) == "star_shard": shards += 1
	check(shards == 6, "starfall drops six star shards")
	var shard: Node = null
	for node in get_nodes_in_group("night_temporary"):
		if str(node.get("resource_kind")) == "star_shard": shard = node
	var crystals_before := int(game.call("count", "crystals"))
	check(str(shard.call("required_tool")) == "hand" and int(shard.call("required_tier")) == 0, "star shards can be picked by hand on any save")
	game.call("on_gatherable_broken", shard)
	check(int(game.call("count", "crystals")) > crystals_before, "picking a star shard yields crystals")
	for e in get_nodes_in_group("enemies"): e.free()
	game.call("_dawn")
	await process_frame
	var left := 0
	for node in get_nodes_in_group("night_temporary"):
		if not node.is_queued_for_deletion(): left += 1
	check(left == 0, "starfall shards fade at dawn")

	game.set("night_kind", "prowler")
	game.call("_start_night")
	await process_frame
	var prowler: Node = null
	for e in get_nodes_in_group("enemies"):
		if e.has_meta("prowler"): prowler = e
	check(prowler != null and bool(prowler.get("elite")), "a prowler night spawns one elite hunter")
	var moon_before := int(game.call("count", "moonstone"))
	game.call("_on_enemy_died", 1, player.global_position, prowler)
	check(int(game.call("count", "moonstone")) == moon_before + 1, "the prowler pays out moonstone")
	check(str(game.call("forecast_night", 6)) == "blood moon", "forecast matches the night planner")

	for e in get_nodes_in_group("enemies"): e.free()
	game.queue_free()
	await process_frame
	for fname in ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]:
		DirAccess.remove_absolute("user://" + fname)  # keep test runs independent
	print("PHASE 6 NIGHTS RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures: push_error(failure)
	quit(1 if not failures.is_empty() else 0)
