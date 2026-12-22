extends SceneTree

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _run() -> void:
	var biomes = load("res://scripts/biomes.gd")
	check(biomes.WORLD_SIZE == Vector2(7168, 5376), "expanded world preserves the original scale and spans over three times the area")
	for pair in [
		["glass_dunes", "desert"],
		["tumblepeak", "highlands"],
		["snowbell_lake", "frostlands"],
		["bellcap_grove", "mushroom_wilds"],
		["skyfall_spire", "unhinged_reach"],
	]:
		check(biomes.biome_at(biomes.poi_world(str(pair[0]))) == str(pair[1]), "%s landmark is inside its intended biome" % pair[0])

	var progression := Node.new()
	progression.set_script(load("res://scripts/progression.gd"))
	var old_fog := PackedByteArray()
	old_fog.resize(64 * 48)
	old_fog.fill(0)
	old_fog[0] = 1
	old_fog[63] = 1
	old_fog[64] = 1
	old_fog[old_fog.size() - 1] = 1
	progression.call("from_dict", {"explored": Marshalls.raw_to_base64(old_fog)})
	var migrated_fog: PackedByteArray = Marshalls.base64_to_raw(str(progression.call("to_dict").get("explored", "")))
	check(migrated_fog.size() == 112 * 84, "legacy exploration data migrates into the expanded fog grid")
	check(migrated_fog[0] == 1 and migrated_fog[63] == 1 and migrated_fog[112] == 1 and migrated_fog[47 * 112 + 63] == 1, "legacy fog retains discovered cells at their original coordinates")
	progression.free()

	var depth := Node.new()
	depth.set_script(load("res://scripts/world_depth.gd"))
	check(int(depth.call("factor_level")) == 1, "world starts at its calm Unhinged Factor level")
	depth.call("change_factor", 45.0, "test", false)
	check(int(depth.call("factor_level")) == 3 and bool(depth.call("factor_state").get("revealed", false)), "factor rises through levels and becomes discoverable")
	depth.call("change_factor", -30.0, "test", false)
	check(int(depth.call("factor_level")) == 1, "factor can recede rather than acting as a one-way difficulty ramp")
	depth.call("change_factor", 45.0, "test", false)
	var saved_depth: Dictionary = depth.call("to_dict")
	var restored_depth := Node.new()
	restored_depth.set_script(load("res://scripts/world_depth.gd"))
	restored_depth.call("from_dict", saved_depth)
	check(is_equal_approx(float(restored_depth.get("unhinged_factor")), 60.0) and int(restored_depth.call("factor_level")) == 4, "Unhinged Factor persists and restores")
	check(str(restored_depth.get("world_seed")) == str(depth.get("world_seed")), "event seed persists with world-depth state")
	depth.free()
	restored_depth.free()

	var animal_script = load("res://scripts/animal.gd")
	var chicken: Node = animal_script.new()
	chicken.call("configure", "giant_chicken")
	chicken.call("take_damage", 5)
	check(int(chicken.get("health")) == 12 and not bool(chicken.get("dead")), "giant chicken is a non-hostile encounter, not a reskinned enemy")
	check(chicken.has_meta("kind") and str(chicken.get_meta("title")) == "THE BIG PECK", "giant chicken exposes its station identity")
	chicken.free()

	var scene: PackedScene = load("res://scenes/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("loading", true)
	var hud: Control = game.get("hud_view")
	var pause_button: Control = hud.get("hud_pause_btn")
	var world_panel := Rect2(720, 12, 228, 88)
	check(not world_panel.intersects(pause_button.get_global_rect()), "Unhinged Factor HUD panel clears pause controls")
	hud.call("set_world_info", {"countdown": 20, "in_home": false})
	hud.call("_update_hud_button_visibility")
	var dusk_panel := Rect2(720, 104, 228, 24)
	check(pause_button.position.y >= 138.0 and not dusk_panel.intersects(pause_button.get_global_rect()), "dusk warning clears pause controls")
	game.inventory["berries"] = 3
	var world_depth: Node = game.get("world_depth")
	world_depth.set("active_event", {"id": "giant_chicken", "resolved": false, "reward": ""})
	var factor_before_watch := float(world_depth.get("unhinged_factor"))
	world_depth.call("handle_world_event", "giant_chicken", "watch_chicken")
	var watched_factor := float(world_depth.get("unhinged_factor"))
	world_depth.call("handle_world_event", "giant_chicken", "watch_chicken")
	check(bool(world_depth.get("active_event").get("watched", false)) and watched_factor > factor_before_watch and is_equal_approx(float(world_depth.get("unhinged_factor")), watched_factor), "watching the giant chicken is a one-time event choice")
	world_depth.call("handle_world_event", "giant_chicken", "feed_chicken")
	check(int(game.inventory.get("odd_egg", 0)) == 2 and world_depth.get("active_event").is_empty(), "feeding the giant chicken resolves its event and yields a new food ingredient")
	check(load("res://scripts/recipe_db.gd").find("upside_down_omelette").get("out", "") == "upside_down_omelette", "odd eggs unlock a usable cooking recipe")

	game.inventory["moonstone"] = 2
	game.inventory["relic_shard"] = 2
	world_depth.call("try_secret_puzzle", "skyfall_spire")
	check(bool(world_depth.get("discovered_secrets").has("skyfall_spire")), "the upside-down spire has a functioning puzzle and persistent discovery")
	check(int(game.inventory.get("moonstone", 0)) == 2 and int(game.inventory.get("relic_shard", 0)) == 2, "spire consumes its key materials before granting matching discovery rewards")
	var depth_after: Dictionary = world_depth.call("to_dict")
	world_depth.call("from_dict", depth_after)
	check(bool(world_depth.get("discovered_secrets").has("skyfall_spire")), "frontier secret remains discovered after world-depth restore")
	game.queue_free()
	await process_frame

	print("PHASE 6 RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures: push_error(failure)
	quit(1 if not failures.is_empty() else 0)
