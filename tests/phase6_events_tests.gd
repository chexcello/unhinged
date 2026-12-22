extends SceneTree
## Phase 6 events: chicken roundup, walking woods and the snail barter shop.

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _start(depth: Node, id: String, duration: float) -> void:
	depth.set("active_event", {"id": id, "name": id.to_upper(), "detail": "", "duration": duration, "reward": ""})
	depth.set("event_timer", duration)
	depth.call("_prepare_event_content")
	depth.call("_spawn_event_content")

func _event_nodes(kind: String) -> Array:
	var out := []
	for a in get_nodes_in_group("wildlife"):
		if str(a.get("animal_type")) == kind and not a.is_queued_for_deletion(): out.append(a)
	return out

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
	var player: Node2D = game.get("player")
	var depth: Node = game.get("world_depth")

	# event pool reacts to the factor
	var seen := {}
	for f in [0.0, 45.0]:
		depth.set("unhinged_factor", f)
		for day in range(2, 40):
			depth.set("active_event", {})
			depth.set("event_history", [] as Array[String])
			depth.call("roll_event", day)
			seen["%d:%s" % [int(f), depth.call("get_active_event_id")]] = true
			depth.call("_clear_event_content")
	depth.set("active_event", {})
	check(seen.has("0:chicken_roundup"), "the chicken roundup can happen in a calm world")
	check(not seen.has("0:snail_shop") and not seen.has("0:walking_woods"), "a calm world has no walking trees or snail shops")
	check(seen.has("45:snail_shop"), "a stranger world brings the snail shop")

	# chicken roundup: catch all four
	_start(depth, "chicken_roundup", 120.0)
	await process_frame
	var chickens := _event_nodes("runaway_chicken")
	check(chickens.size() == 4, "four runaway chickens appear near the village")
	var coins_before := int(game.call("count", "coins"))
	for c in chickens:
		player.global_position = (c as Node2D).global_position + Vector2(20, 0)
		for i in 6: await physics_frame
	check(depth.get("active_event").is_empty() and int(game.call("count", "coins")) == coins_before + 45, "catching all four wins the roundup and pays out")
	check(int(depth.get("world_flags").get("roundup_wins", 0)) == 1, "the roundup win is remembered")

	# failed roundup: time out
	_start(depth, "chicken_roundup", 0.5)
	var factor_before := float(depth.get("unhinged_factor"))
	player.global_position += Vector2(4000, 0)
	await create_timer(1.0).timeout
	check(depth.get("active_event").is_empty() and float(depth.get("unhinged_factor")) > factor_before, "letting the chickens escape makes the world stranger")
	player.global_position -= Vector2(4000, 0)

	# walking woods: trees move; befriending gives seeds
	depth.set("unhinged_factor", 30.0)
	_start(depth, "walking_woods", 200.0)
	await process_frame
	var trees := _event_nodes("walking_tree")
	check(trees.size() == 5, "five walking trees appear")
	var start_pos: Vector2 = (trees[0] as Node2D).global_position
	for i in 60: await physics_frame
	check((trees[0] as Node2D).global_position.distance_to(start_pos) > 10.0, "the trees actually walk")
	var seeds_before := int(game.call("count", "glow_seeds"))
	depth.call("handle_world_event", "walking_woods", "ask_trees")
	check(int(game.call("count", "glow_seeds")) == seeds_before + 2 and depth.get("active_event").is_empty(), "asking the trees where they are going is a peaceful outcome")

	# walking woods: chopping instead
	_start(depth, "walking_woods", 200.0)
	await process_frame
	trees = _event_nodes("walking_tree")
	var elder_before := int(game.call("count", "elderwood"))
	for t in trees:
		for i in 4: t.call("take_damage", 1)
	await process_frame
	check(int(game.call("count", "elderwood")) == elder_before + 5 and depth.get("active_event").is_empty(), "chopping every walker gives elderwood and ends the event")
	check(int(depth.get("world_flags").get("trees_felled_walking", 0)) == 5, "the world remembers felled walkers")

	# snail shop barter
	_start(depth, "snail_shop", 260.0)
	await process_frame
	check(_event_nodes("shop_snail").size() == 1, "Shellby the shop snail crawls in")
	game.inventory["fish"] = 4
	var moon_before := int(game.call("count", "moonstone"))
	depth.call("handle_world_event", "snail_shop", "snail:fish_moon")
	check(int(game.call("count", "moonstone")) == moon_before + 1 and int(game.call("count", "fish")) == 0, "the snail barters fish for moonstone")
	depth.call("handle_world_event", "snail_shop", "snail:fish_moon")
	check(int(game.call("count", "moonstone")) == moon_before + 1, "the snail refuses a trade you cannot afford")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(depth.call("to_dict")))
	depth.call("_clear_event_content")
	depth.call("from_dict", saved)
	await process_frame
	check(_event_nodes("shop_snail").size() == 1, "the snail shop survives save and reload")

	# villagers react to what is happening and remember what you did
	game.set("day_count", 20)
	_start(depth, "snail_shop", 260.0)
	check(str(depth.call("npc_reaction", "reel")).contains("SHELLBY"), "villagers talk about the event that is happening")
	check(str(depth.call("npc_reaction", "reel")) == "", "a villager reacts only once per day")
	depth.call("_clear_event_content")
	depth.set("active_event", {})
	check(str(depth.call("npc_reaction", "bertha")).contains("CHAMPION"), "Bertha remembers you won her chicken roundup")
	game.set("day_count", 21)
	check(str(depth.call("npc_reaction", "bertha")) != str("MY CHAMPION CHICKEN-CATCHER! YOU'LL ALWAYS GET THE BIG SLICE."), "a remembered moment is only brought up once")
	var vex_line := str(depth.call("npc_reaction", "vex"))
	check(vex_line.contains("CHOPPED"), "Vex remembers you chopped a walking tree")
	game.get("services").call("_handle_npc", "mira", preload("res://scripts/npc_db.gd").npc("mira"), "chat")
	check(int((depth.get("world_flags").get("reacted", {}) as Dictionary).get("mira", -1)) == 21, "chatting with a villager in game uses their reaction")

	game.queue_free()
	await process_frame
	for fname in ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]:
		DirAccess.remove_absolute("user://" + fname)
	print("PHASE 6 EVENTS RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures: push_error(failure)
	quit(1 if not failures.is_empty() else 0)
