extends SceneTree

class DummyEnemy extends Node2D:
	var slow_timer := 0.0
	var damage_taken := 0

	func take_damage(amount: int, _impulse: Vector2 = Vector2.ZERO) -> void:
		damage_taken += amount

	func apply_slow(seconds: float) -> void:
		slow_timer = maxf(slow_timer, seconds)

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _find_option_buttons(node: Node) -> Array[OptionButton]:
	var found: Array[OptionButton] = []
	for child in node.get_children():
		if child is OptionButton: found.append(child as OptionButton)
		found.append_array(_find_option_buttons(child))
	return found

func _find_button(node: Node, target: String) -> Button:
	for child in node.get_children():
		if child is Button and (child as Button).text == target: return child as Button
		var nested := _find_button(child, target)
		if is_instance_valid(nested): return nested
	return null

func _run() -> void:
	var progression := Node.new()
	progression.set_script(load("res://scripts/progression.gd"))
	progression.call("add_stat", "discoveries", 12)
	check(progression.get("trials").has("cartographer"), "cartography trial tracks landmark progress")
	for fish_id in progression.get("FISH_IDS"):
		progression.call("mark_seen", str(fish_id))
	check(progression.get("trials").has("angler"), "angler trial tracks distinct fish discoveries")
	for boss_id in progression.get("APEX_BOSSES"):
		progression.get("defeated")[boss_id] = 4
	progression.call("check_trials")
	check(progression.get("trials").has("apex_hunter"), "apex trial requires the full named boss roster")
	var saved_progression: Dictionary = progression.call("to_dict")
	var loaded_progression := Node.new()
	loaded_progression.set_script(load("res://scripts/progression.gd"))
	loaded_progression.call("from_dict", saved_progression)
	check(loaded_progression.get("trials").size() == 3, "trial completion persists through progression saves")

	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var player_scene: PackedScene = load("res://scenes/player.tscn")
	var player: Node = player_scene.instantiate()
	scene.add_child(player)
	await process_frame
	player.set("dash_blast", true)
	player.set("lifesteal", 0.1)
	player.set("health", 5)
	var first := DummyEnemy.new()
	first.add_to_group("enemies")
	first.position = Vector2(24, 0)
	scene.add_child(first)
	player.call("_start_dash", Vector2.RIGHT)
	check(int(player.get("health")) == 5, "blood-dash synergy does not heal from a single target")
	var second := DummyEnemy.new()
	second.add_to_group("enemies")
	second.position = Vector2(30, 0)
	scene.add_child(second)
	player.call("_start_dash", Vector2.RIGHT)
	check(int(player.get("health")) == 6, "blood-dash synergy rewards a multi-enemy dash")
	first.position = Vector2(300, 0)
	second.position = Vector2(320, 0)

	player.set("orbit_blades", 1)
	player.set("frost_shots", true)
	player.set("orbit_angle", 0.0)
	var chilled := DummyEnemy.new()
	chilled.add_to_group("enemies")
	chilled.position = Vector2(46, 0)
	chilled.slow_timer = 1.0
	scene.add_child(chilled)
	player.call("_update_orbit_blades", 0.01)
	check(chilled.damage_taken == 3, "frosted orbit blades shatter already-slowed targets for bonus damage")

	root.remove_child(scene)
	scene.free()

	var game_scene: PackedScene = load("res://scenes/main.tscn")
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("save_timer", 999999.0)
	game.set("world_mode", "standard")
	game.set("night_kind", "normal")
	check(int(game.call("_wave_spawn_count", 10)) == 25, "standard mode preserves the baseline enemy wave count")
	game.set("world_mode", "relaxed")
	check(int(game.call("_wave_spawn_count", 10)) < 25, "relaxed mode reduces encounter volume without weakening enemies")
	game.set("world_mode", "veteran")
	check(int(game.call("_wave_spawn_count", 10)) > 25, "veteran mode increases encounter volume without inflating enemy stats")
	game.set("world_mode", "standard")
	game.set("day_count", 100)
	game.set("night_kind", "blood")
	check(is_equal_approx(float(game.call("_elite_chance_for_night")), 0.45), "standard blood-moon elite chance is capped")
	game.set("world_mode", "relaxed")
	check(float(game.call("_elite_chance_for_night")) <= 0.2, "relaxed elite chance remains limited on late blood moons")
	game.set("world_mode", "veteran")
	check(float(game.call("_elite_chance_for_night")) <= 0.55, "veteran elite chance has a fair upper bound")
	game.set("character_id", "scout")
	game.call("_apply_starting_character")
	check(int(game.get("player").get("max_health")) == 8 and is_equal_approx(float(game.get("player").get("move_speed_bonus")), 0.16), "scout trades health for exploration mobility")
	game.set("character_id", "forager")
	game.call("_apply_starting_character")
	check(int(game.get("player").get("max_health")) == 9 and int(game.get("tools").get("axe")) == 1 and int(game.get("tools").get("pickaxe")) == 1, "forager trades health for early gathering tools")
	game.set("character_id", "guardian")
	game.call("_apply_starting_character")
	check(int(game.get("player").get("max_health")) == 12 and is_equal_approx(float(game.get("player").get("move_speed_bonus")), -0.1), "guardian trades movement speed for survivability")
	game.set("world_mode", "veteran")
	game.set("character_id", "scout")
	var configured_save: Dictionary = game.call("build_save_state", false)
	check(str(configured_save.get("world_mode", "")) == "veteran" and str(configured_save.get("character_id", "")) == "scout", "world rules and character are persisted")
	game.call("apply_save_state", configured_save)
	check(str(game.get("world_mode")) == "veteran" and str(game.get("character_id")) == "scout", "world rules and character restore from the save")
	var legacy_state := configured_save.duplicate(true)
	legacy_state.erase("world_mode")
	legacy_state.erase("character_id")
	game.call("apply_save_state", legacy_state)
	check(str(game.get("world_mode")) == "standard" and str(game.get("character_id")) == "wayfarer", "legacy saves receive Standard and Wayfarer defaults")
	game.call("apply_save_state", configured_save)
	var legacy_fixture := FileAccess.open("user://phase5b_v4_fixture.json", FileAccess.WRITE)
	legacy_fixture.store_string(JSON.stringify({"version": 4, "inventory": {"wood": 7}}))
	legacy_fixture.close()
	var v4_save: Variant = game.call("_read_save", "user://phase5b_v4_fixture.json")
	check(v4_save is Dictionary and int(v4_save.get("version", 0)) == 4, "version 4 saves remain loadable after save schema upgrades")
	DirAccess.open("user://").remove("phase5b_v4_fixture.json")

	var test_hud_layer: CanvasLayer = load("res://scenes/hud.tscn").instantiate()
	root.add_child(test_hud_layer)
	var test_hud: Control = test_hud_layer.get_node("Display")
	test_hud.call("show_world_setup", "standard", "wayfarer")
	await process_frame
	var selectors := _find_option_buttons(test_hud)
	check(selectors.size() == 2, "new-world setup exposes separate rules and character selectors")
	var setup_rect: Rect2 = test_hud.get("world_setup_panel").get_global_rect()
	check(setup_rect.position.x >= 0.0 and setup_rect.position.y >= 0.0 and setup_rect.end.x <= 960.0 and setup_rect.end.y <= 540.0, "new-world setup panel fits within the viewport")
	if selectors.size() == 2:
		selectors[0].select(2)
		selectors[0].item_selected.emit(2)
		selectors[1].select(3)
		selectors[1].item_selected.emit(3)
	var selected_setup: Array[String] = []
	test_hud.world_setup_selected.connect(func(mode: String, character_id: String):
		selected_setup.append(mode)
		selected_setup.append(character_id)
	)
	var continue_button := _find_button(test_hud, "CONTINUE")
	check(is_instance_valid(continue_button), "new-world setup provides an explicit continue action")
	if is_instance_valid(continue_button): continue_button.pressed.emit()
	check(selected_setup == ["veteran", "guardian"], "world setup emits the chosen mode and starting character")
	test_hud_layer.queue_free()

	root.remove_child(game)
	game.free()
	progression.free()
	loaded_progression.free()
	print("\nPHASE 5B RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures: push_error(failure)
	quit(1 if not failures.is_empty() else 0)
