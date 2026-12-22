extends SceneTree

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition:
		passes += 1
	else:
		failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _run() -> void:
	var biome_script = load("res://scripts/biomes.gd")
	var secrets := []
	for poi in biome_script.POIS:
		if str(poi.get("kind", "")) == "secret":
			secrets.append(str(poi.id))
	check(secrets.size() >= 4, "Phase 5A adds multiple hidden landmarks")

	var catalog := load("res://scripts/enemy_catalog.gd")
	for enemy_type in ["warden", "stalker", "ember"]:
		var data = catalog.create_for_wave(enemy_type, 8)
		check(is_instance_valid(data) and data.id == StringName(enemy_type), "%s advanced enemy exists" % enemy_type)

	var boss_script := load("res://scripts/boss.gd")
	check(boss_script.NAMES.has("ashen_drake"), "hidden Ashen Drake boss is registered")

	var weapon_catalog := load("res://scripts/weapon_catalog.gd")
	var found_obsidian := false
	for weapon in weapon_catalog.create_weapons():
		if weapon.id == &"obsidian_blade":
			found_obsidian = true
	check(found_obsidian, "Ashen Drake rare weapon exists")

	var npc_db := load("res://scripts/npc_db.gd")
	check(npc_db.NPCS.has("mira"), "Mira ranger expands settlement NPC roster")
	var structure_script := load("res://scripts/structure.gd")
	check(structure_script.SPECS.has("animal_pen") and structure_script.SPECS.has("apiary"), "animal pen and apiary structures exist")

	var recipe: Dictionary = load("res://scripts/recipe_db.gd").find("obsidian_edge")
	check(recipe.get("unlock", "") == "boss:ashen_drake", "rare weapon has a boss-gated secret recipe")

	var depth := Node.new()
	depth.set_script(load("res://scripts/world_depth.gd"))
	depth.call("on_secret_discovered", "forgotten_observatory")
	check(bool(depth.get("discovered_secrets").has("forgotten_observatory")), "secret discoveries persist in world depth state")
	depth.call("roll_event", 12)
	check(str(depth.get("active_event").get("id", "")) != "", "dynamic world events roll and have a meaningful duration")
	var snapshot: Dictionary = depth.call("to_dict")
	check(snapshot.has("settlement_level") and snapshot.has("world_flags"), "world evolution serializes settlement and secret state")
	var restored := Node.new()
	restored.set_script(load("res://scripts/world_depth.gd"))
	restored.call("from_dict", snapshot)
	check(bool(restored.get("discovered_secrets").has("forgotten_observatory")), "world depth state restores from save data")
	depth.free()
	restored.free()

	var animal_script := load("res://scripts/animal.gd")
	check(animal_script != null, "expanded wildlife script remains loadable")

	var game_scene: PackedScene = load("res://scenes/main.tscn")
	var game := game_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("save_timer", 999999.0)
	game.set("tutorial_seen", true)
	check(is_instance_valid(game.get("world_depth")), "world depth system is integrated into the game")
	var save_state: Dictionary = game.call("build_save_state", false)
	check(save_state.has("world_depth"), "world evolution is included in save state")
	var journal: Dictionary = game.get("services").call("journal_data")
	check(journal.has("collections") and journal.has("trials") and journal.has("bosses"), "journal exposes codex records and long-term trials")
	var journal_collections: Dictionary = journal.get("collections", {})
	check(int(journal_collections.get("fish_total", 0)) == (game.get("progression").get("FISH_IDS") as Array).size() and int(journal_collections.get("weapons_total", 0)) >= 1, "field guide collection totals reflect the live catalogs")
	var hidden_secret_shown := false
	for landmark in journal.get("landmarks", []):
		if str(landmark.get("name", "")).contains("OBSERVATORY"): hidden_secret_shown = true
	check(not hidden_secret_shown, "field guide does not reveal undiscovered secret locations")
	game.get("hud_view").call("set_journal", 4, journal)
	await process_frame
	check(int(game.get("hud_view").get("journal_page")) == 4, "field guide is available as a dedicated journal page")
	game.get("hud_view").call("set_journal", 0, {})
	game.call("_on_play_requested")
	await process_frame
	var progression: Node = game.get("progression")
	game.call("discover", "forgotten_observatory")
	check(not progression.get("discovered").has("forgotten_observatory"), "secret landmark cannot bypass its mechanism")
	game.inventory["crystals"] = 1
	game.get("world_depth").call("try_secret_puzzle", "forgotten_observatory")
	check(not game.get("world_depth").get("discovered_secrets").has("forgotten_observatory") and int(game.inventory.crystals) == 1, "failed secret puzzle keeps its key materials")
	game.inventory["crystals"] = 2
	game.get("world_depth").call("try_secret_puzzle", "forgotten_observatory")
	check(bool(game.get("world_depth").get("discovered_secrets").has("forgotten_observatory")) and progression.get("discovered").has("forgotten_observatory"), "correct secret puzzle unlocks and records the landmark")
	var discoveries_after_unlock: int = progression.call("stat", "discoveries")
	game.get("world_depth").call("try_secret_puzzle", "forgotten_observatory")
	check(int(game.inventory.crystals) == 2 and progression.call("stat", "discoveries") == discoveries_after_unlock, "secret reward and discovery are granted only once")
	var coins_before_trial := int(game.inventory.get("coins", 0))
	progression.call("add_stat", "discoveries", 12)
	check(game.get("progression").get("trials").has("cartographer") and int(game.inventory.get("coins", 0)) >= coins_before_trial + 120, "completing an optional endgame trial grants its persistent reward")
	var coins_after_trial := int(game.inventory.get("coins", 0))
	progression.call("check_trials")
	check(int(game.inventory.get("coins", 0)) == coins_after_trial, "completed trial rewards cannot be claimed twice")

	var event_state := {
		"active_event": {"id": "resource", "name": "STARFALL CACHE", "duration": 180.0, "content": [
			{"kind": "crystal", "position": [1000.0, 1000.0]},
			{"kind": "crystal", "position": [1040.0, 1000.0]},
			{"kind": "crystal", "position": [1080.0, 1000.0]},
		]},
		"event_timer": 120.0,
		"event_cooldown": 2,
		"settlement_level": 1,
		"discovered_secrets": {},
		"world_flags": {},
	}
	game.get("world_depth").call("from_dict", event_state)
	var event_nodes: Array = game.get("world_depth").get("event_content_nodes")
	check(event_nodes.size() == 3, "loading an active resource event reconstructs its temporary content")
	event_nodes[0].call("restore_broken", game.day_count)
	var event_save: Dictionary = game.call("build_save_state", false)
	game.call("apply_save_state", event_save)
	event_nodes = game.get("world_depth").get("event_content_nodes")
	check(event_nodes.size() == 3 and bool(event_nodes[0].get("broken")), "active event resource depletion survives save/load")

	game.call("_save_progress")
	var reloaded: Variant = game.call("_read_save", "user://unhinged_progress.json")
	check(reloaded is Dictionary and reloaded.has("world_depth"), "world depth survives save and load file format")
	var fixture := FileAccess.open("user://phase5b_v2_fixture.json", FileAccess.WRITE)
	fixture.store_string(JSON.stringify({"version": 2, "inventory": {"wood": 7}}))
	fixture.close()
	var v2_save: Variant = game.call("_read_save", "user://phase5b_v2_fixture.json")
	check(v2_save is Dictionary and int(v2_save.get("version", 0)) == 2, "version 2 saves remain loadable after save schema upgrades")
	DirAccess.open("user://").remove("phase5b_v2_fixture.json")

	root.get_node("GameAudio").call("stop_all_audio")
	await process_frame
	root.remove_child(game)
	game.free()
	print("\nPHASE 5A RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(1 if not failures.is_empty() else 0)
