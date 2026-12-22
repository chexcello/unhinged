extends SceneTree
## Phase 6 creatures: rock mimics, snatchlings, the gloop companion and foxes that hunt.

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
	var player: Node2D = game.get("player")
	var actors: Node = game.get("actors_root")
	var depth: Node = game.get("world_depth")
	var AnimalScene: PackedScene = load("res://scenes/animal.tscn")

	var kinds := {}
	for a in get_nodes_in_group("wildlife"): kinds[str(a.get("animal_type"))] = true
	check(kinds.has("rock_mimic") and kinds.has("snatchling"), "rock mimics and snatchlings live in the world")

	var far := player.global_position + Vector2(3000, 0)
	var mimic: Node2D = AnimalScene.instantiate()
	mimic.call("configure", "rock_mimic")
	actors.add_child(mimic)
	mimic.global_position = player.global_position + Vector2(300, 0)
	await _frames(10)
	check(not bool(mimic.get("awake")) and mimic.velocity.length() < 1.0, "a mimic sits perfectly still while you are away")
	mimic.global_position = player.global_position + Vector2(60, 0)
	await _frames(20)
	check(bool(mimic.get("awake")) and mimic.global_position.x > player.global_position.x + 60.0, "a mimic wakes and runs when you get close")
	mimic.meat_dropped.connect(game._on_meat_dropped.bind("rock_mimic", mimic))
	var stone_before := int(game.call("count", "stone"))
	for i in 3: mimic.call("take_damage", 1)
	check(int(game.call("count", "stone")) >= stone_before + 3, "catching a mimic yields stone and ore, not meat")

	game.inventory["coins"] = 50
	var thief: Node2D = AnimalScene.instantiate()
	thief.call("configure", "snatchling")
	actors.add_child(thief)
	thief.global_position = player.global_position + Vector2(120, 0)
	thief.meat_dropped.connect(game._on_meat_dropped.bind("snatchling", thief))
	await _frames(90)
	var taken := int((thief.get("stolen") as Dictionary).get("coins", 0))
	check(taken > 0 and int(game.call("count", "coins")) == 50 - taken, "a snatchling runs up and steals coins")
	await _frames(20)
	check(thief.global_position.distance_to(player.global_position) > 40.0, "the snatchling flees with its loot")
	var coins_mid := int(game.call("count", "coins"))
	for i in 2: thief.call("take_damage", 1)
	check(int(game.call("count", "coins")) == coins_mid + taken * 2, "catching the snatchling returns double the coins")

	for a in get_nodes_in_group("wildlife"):
		if str(a.get("animal_type")) in ["rabbit", "chicken", "fox", "frost_fox"]: a.queue_free()
	await process_frame
	var fox: Node2D = AnimalScene.instantiate()
	fox.call("configure", "fox")
	actors.add_child(fox)
	fox.global_position = far
	var rabbit: Node2D = AnimalScene.instantiate()
	rabbit.call("configure", "rabbit")
	actors.add_child(rabbit)
	rabbit.global_position = far + Vector2(120, 0)
	var meat_before := int(game.call("count", "raw_meat"))
	var caught := false
	for i in 600:
		await physics_frame
		if not is_instance_valid(rabbit) or rabbit.is_queued_for_deletion():
			caught = true
			break
	check(caught, "a fox hunts down a nearby rabbit")
	check(int(game.call("count", "raw_meat")) == meat_before, "prey caught by a predator gives the player nothing")

	depth.set("unhinged_factor", 30.0)
	var found_gloop := false
	for day in range(3, 12):
		depth.call("on_new_day", day)
		if depth.get("world_flags").has("gloop"):
			found_gloop = true
			break
	check(found_gloop, "the gloop eventually chooses you once the world is unusual")
	await process_frame
	var gloop: Node2D = depth.get("gloop_node")
	check(is_instance_valid(gloop) and gloop.is_in_group("stations"), "the gloop exists in the world and can be talked to")
	gloop.global_position = player.global_position + Vector2(400, 0)
	await _frames(40)
	check(gloop.global_position.distance_to(player.global_position) < 380.0, "the gloop follows the player")
	var inv_before: Dictionary = game.inventory.duplicate()
	game.set("day_count", 7)
	depth.call("interact_gloop")
	var gained := false
	for k in game.inventory: if int(game.inventory[k]) > int(inv_before.get(k, 0)): gained = true
	check(gained, "the gloop gives one gift per day")
	var inv_after: Dictionary = game.inventory.duplicate()
	depth.call("interact_gloop")
	check(game.inventory == inv_after, "a second chat that day is only a remark")
	var saved: Dictionary = depth.call("to_dict")
	gloop.queue_free()
	await process_frame
	depth.call("from_dict", JSON.parse_string(JSON.stringify(saved)))
	await process_frame
	check(is_instance_valid(depth.get("gloop_node")), "the gloop returns after save and reload")

	game.queue_free()
	await process_frame
	for fname in ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]:
		DirAccess.remove_absolute("user://" + fname)  # keep test runs independent
	print("PHASE 6 CREATURES RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures: push_error(failure)
	quit(1 if not failures.is_empty() else 0)
