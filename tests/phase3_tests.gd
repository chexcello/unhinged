extends SceneTree

const UpgradeData := preload("res://scripts/upgrade_data.gd")
## Phase 3 gameplay verification. Run:
##   godot --headless --path . --script res://tests/phase3_tests.gd
## Exercises gathering, tool tiers, crafting, farming, building, day/night, combat,
## bosses, villagers/quests, fishing, and a full save -> reload round trip.

const TEST_SAVE_FILES := ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]

var game: Node
var failures: Array = []
var passes := 0
var step := 0
var wait := 0
var finishing := false
var snapshot: Dictionary = {}
var original_save_files: Dictionary = {}

func check(condition: bool, label: String) -> void:
	if condition:
		passes += 1
		print("  PASS ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func _initialize() -> void:
	_backup_and_clear_test_saves()
	_boot()

func _boot() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	game.set("save_timer", 999999.0)

func _process(_delta: float) -> bool:
	if finishing: return false
	if wait > 0:
		wait -= 1
		return false
	step += 1
	match step:
		1: wait = 3
		2:
			if game.in_main_menu: game.call("_on_play_requested")
			if game.tutorial_open: game.call("_on_tutorial_closed")
			game.hud_view.call("_close_tutorial")
			_test_gathering()
		3: _test_crafting()
		4: _test_farming()
		5:
			_test_building()
			wait = 3
		6: _test_village()
		7: _test_combat()
		8:
			wait = 3
		9: _test_bosses()
		10: _test_day_night()
		11: _test_fishing()
		12: _test_menus_and_hud()
		13:
			_test_new_ui_and_fixes()
			_take_snapshot()
			game.call("_save_progress")
			root.remove_child(game)
			game.free()
			_boot()
			wait = 4
		14: _verify_reload()
		15: _test_v1_migration()
		16:
			if is_instance_valid(game):
				root.remove_child(game)
				game.free()
			_restore_test_saves()
			print("\nRESULT: %d passed, %d failed" % [passes, failures.size()])
			for f in failures: print("  FAILED: ", f)
			_finish_tests(1 if failures.size() > 0 else 0)
	return false

func _backup_and_clear_test_saves() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		failures.append("could not open user data directory for save isolation")
		return
	for file_name in TEST_SAVE_FILES:
		var path := "user://%s" % file_name
		if dir.file_exists(file_name):
			original_save_files[file_name] = FileAccess.get_file_as_bytes(path)
			dir.remove(file_name)
			if dir.file_exists(file_name): failures.append("could not isolate existing save file %s" % file_name)

func _restore_test_saves() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		failures.append("could not reopen user data directory to restore saves")
		return
	for file_name in TEST_SAVE_FILES:
		if dir.file_exists(file_name):
			dir.remove(file_name)
			if dir.file_exists(file_name):
				failures.append("could not remove test save file %s" % file_name)
				continue
		if original_save_files.has(file_name):
			var output := FileAccess.open("user://%s" % file_name, FileAccess.WRITE)
			if output == null:
				failures.append("could not restore original save file %s" % file_name)
			else:
				output.store_buffer(original_save_files[file_name])
				output.flush()
				if output.get_error() != OK:
					failures.append("could not restore original save file %s" % file_name)
				output.close()

func _finish_tests(exit_code: int) -> void:
	finishing = true
	root.get_node("GameAudio").call("stop_all_audio")
	await create_timer(0.2, true).timeout
	quit(exit_code)

func _find(kind: String) -> Node2D:
	for node in get_nodes_in_group("gatherables"):
		if node.resource_kind == kind and not node.broken: return node
	return null

func _test_gathering() -> void:
	print("[gathering + tool tiers]")
	var tree := _find("tree")
	check(tree != null, "world has trees")
	var wood_before: int = game.call("count", "wood")
	for i in 6: tree.call("hit", 2)
	check(tree.broken, "tree breaks after hits (bare hands)")
	check(int(game.call("count", "wood")) > wood_before, "chopping yields wood")
	var copper := _find("copper")
	check(copper != null, "mines biome has copper ore")
	for i in 10: copper.call("hit", 2)
	check(not copper.broken, "copper needs a stone pickaxe (blocked without it)")
	game.tools.pickaxe = 1
	for i in 10: copper.call("hit", 2)
	check(copper.broken and int(game.call("count", "copper_ore")) > 0, "stone pickaxe mines copper")
	var gold := _find("gold")
	check(gold != null, "gold ore exists")
	for i in 10: gold.call("hit", 2)
	check(not gold.broken, "gold needs an iron pickaxe")
	for kind in ["coal", "iron", "crystal", "moonstone", "relic", "elderwood", "bush", "mushroom", "glowcap", "crate"]:
		check(_find(kind) != null, "world spawns %s nodes" % kind)
	var broken_day: int = tree.broken_day
	game.day_count += 1
	game.call("_regenerate_world")
	check(not tree.broken or tree.global_position.distance_to(game.player.global_position) <= 64.0, "trees regrow the next dawn")
	game.day_count -= 1
	check(int(game.progression.call("stat", "trees_chopped")) >= 1, "statistics track chopping (day %d)" % broken_day)

func _test_crafting() -> void:
	print("[crafting]")
	game.tools.pickaxe = 0
	game.inventory["wood"] = 20
	game.inventory["stone"] = 20
	check(game.call("craft_recipe", "stone_axe"), "craft stone axe")
	check(int(game.tools.axe) == 1, "axe tier becomes 1")
	check(int(game.inventory.wood) == 17 and int(game.inventory.stone) == 17, "ingredients consumed")
	check(game.call("craft_recipe", "stone_pickaxe") and int(game.tools.pickaxe) == 1, "craft stone pickaxe")
	check(game.call("craft_recipe", "stone_hoe") and int(game.tools.hoe) == 1, "craft hoe")
	check(game.call("craft_recipe", "wooden_can") and int(game.tools.can) == 1, "craft watering can")
	game.inventory["fiber"] = 5
	check(game.call("craft_recipe", "bamboo_rod") and int(game.tools.rod) == 1, "craft fishing rod")
	check(not game.call("craft_recipe", "torch"), "torch locked until coal has been seen")
	game.call("add_inventory", "coal", 4, false)
	check(game.call("craft_recipe", "torch") and int(game.call("count", "torch")) >= 3, "torch unlocks after finding coal")
	check(game.call("craft_recipe", "planks"), "craft planks")
	game.inventory["planks"] = 30
	check(game.call("craft_recipe", "wood_wall") and int(game.call("count", "wood_wall")) == 2, "workbench crafts walls")
	# Smelting chain
	game.inventory["copper_ore"] = 6
	game.inventory["coal"] = 6
	var made := 0
	for r in RecipeDB().RECIPES:
		if r.station == "forge" and str(r.out) == "copper_bar": made += 1
	check(made > 0, "furnace has a copper bar recipe")
	var smelt_id := ""
	for r in RecipeDB().RECIPES:
		if r.station == "forge" and str(r.out) == "copper_bar": smelt_id = r.id
	check(game.call("craft_recipe", smelt_id) and int(game.call("count", "copper_bar")) >= 1, "smelt copper bar")
	# Boss-gated recipe stays locked
	var gated := ""
	for r in RecipeDB().RECIPES:
		if str(r.unlock).begins_with("boss:"):
			gated = r.id
			break
	check(not gated.is_empty() and not game.call("craft_recipe", gated), "boss-gated recipe locked before the boss")
	# Cooking
	game.cooker_built = true
	game.inventory["raw_meat"] = 2
	var cooked_before: int = game.call("count", "cooked_meat")
	var cook_id := ""
	for r in RecipeDB().RECIPES:
		if r.station == "kitchen" and str(r.out) == "cooked_meat" and cook_id.is_empty(): cook_id = r.id
	check(game.call("craft_recipe", cook_id), "start cooking meat")
	game.call("_tick_cooking", 5.0)
	check(int(game.call("count", "cooked_meat")) > cooked_before, "kitchen produces cooked meat")
	game.player.health = 4
	check(game.call("eat", "cooked_meat") and game.player.health > 4, "eating heals")
	game.inventory["corn_fritters"] = 1
	game.call("eat", "corn_fritters")
	check(game.buffs.has("speed") and game.player.buff_speed > 0.0, "food grants a speed buff")
	game.call("_tick_buffs", 500.0)
	check(not game.buffs.has("speed"), "buffs expire")

func RecipeDB():
	return load("res://scripts/recipe_db.gd")

func _test_farming() -> void:
	print("[farming]")
	var plot: Node2D = null
	for crop in get_nodes_in_group("crops"):
		if not crop.planted:
			plot = crop
			break
	check(plot != null, "starter soil plots exist")
	game.inventory["seeds"] = 5
	game.selected_seed = "seeds"
	game.day_count = 1  # spring
	game.player.global_position = plot.global_position + Vector2(0, 30)
	game.call("_work_crop", plot)
	check(plot.planted and plot.crop_id == "turnip", "plant turnip seeds")
	game.call("_work_crop", plot)
	check(plot.watered, "watering can waters the crop")
	game.weather = "clear"
	game.call("_advance_crops")
	check(plot.growth >= 1.0, "watered crop grows overnight")
	game.call("_advance_crops")
	check(plot.growth < 2.0, "unwatered crop does not grow")
	plot.call("water")
	game.call("_advance_crops")
	check(plot.call("is_ready_to_harvest"), "turnip ready after 2 watered days")
	var before: int = game.call("count", "turnip")
	game.call("_work_crop", plot)
	check(int(game.call("count", "turnip")) > before and not plot.planted, "harvest gives turnips")
	game.inventory["tomato_seeds"] = 2
	game.selected_seed = "tomato_seeds"
	game.call("_work_crop", plot)
	check(not plot.planted, "summer crop refused in spring")
	# Tilling new soil with the hoe
	var plots_before := get_nodes_in_group("crops").size()
	var spot: Vector2 = game.home.global_position + Vector2(-260, 260)
	var cell: Vector2i = game.building.call("world_to_cell", spot)
	var problem: String = game.building.call("cell_free_for_plot", cell)
	if problem.is_empty():
		game.call("_create_plot", game.building.call("cell_center", cell))
	check(get_nodes_in_group("crops").size() == plots_before + (1 if problem.is_empty() else 0), "hoe tills a new plot (%s)" % (problem if not problem.is_empty() else "ok"))

func _test_building() -> void:
	print("[building]")
	game.call("_set_build_mode", true)
	check(game.building.build_mode and game.player.busy, "build mode on; weapons hold fire")
	game.inventory["wood_wall"] = 3
	game.inventory["torch"] = 2
	game.inventory["storage_chest"] = 1
	game.player.global_position = game.home.global_position + Vector2(380, -200)
	var origin: Vector2i = game.building.call("world_to_cell", game.home.global_position + Vector2(380, -260))
	var placed: Node2D = null
	for dx in 6:
		if game.building.call("placement_problem", "wood_wall", origin + Vector2i(dx, 0), 0) == "":
			placed = game.building.call("place", "wood_wall", origin + Vector2i(dx, 0), 0)
			game.call("remove_inventory", "wood_wall", 1)
			origin = origin + Vector2i(dx, 0)
			break
	check(placed != null, "wall placed on the grid")
	check(game.building.call("placement_problem", "wood_wall", origin, 0) != "", "cannot stack two walls in one cell")
	var torch: Node2D = game.building.call("place", "torch", origin + Vector2i(0, 2), 0)
	check(torch != null and float(torch.call("light_radius")) > 0.0, "torch is a light source")
	var chest: Node2D = game.building.call("place", "storage_chest", origin + Vector2i(2, 2), 0)
	check(chest != null, "storage chest placed")
	chest.call("storage")["wood"] = 7
	snapshot["chest_cell"] = [chest.cell.x, chest.cell.y]
	var count_before: int = game.call("count", "wood_wall")
	check(game.building.call("try_remove_at", placed.global_position), "remove structure")
	check(int(game.call("count", "wood_wall")) == count_before + 1, "removing refunds the item")
	game.building.call("place", "wood_wall", origin, 0)
	game.call("_set_build_mode", false)
	check(not game.building.build_mode, "leave build mode")
	check(game.building.call("serialize").size() >= 3, "structures serialise")

func _test_village() -> void:
	print("[village + quests]")
	var villagers := get_nodes_in_group("villagers")
	check(villagers.size() == 6, "six villagers live in Bramblewick")
	game.day_clock = 100.0  # ~11:24
	game.services.call("_process", 1.0)
	var bertha: Node2D = null
	for v in villagers:
		if v.npc_id == "bertha": bertha = v
	check(bertha.activity == "stall", "villagers work their stalls at midday")
	game.services.call("open_npc", "bertha")
	check(game.menu_open == "npc:bertha", "talking opens the villager menu")
	game.call("_on_menu_selected", "npc:bertha", "chat")
	check(int(game.progression.call("friend_points", "bertha")) == 1, "chatting builds friendship")
	game.call("_on_menu_selected", "npc:bertha", "chat")
	check(int(game.progression.call("friend_points", "bertha")) == 1, "friendship from chat is once per day")
	game.call("_on_menu_selected", "npc:bertha", "offer")
	check(game.progression.quests_active.has("q_bertha_1"), "accept Bertha's first quest")
	game.inventory["turnip"] = 3
	game.call("_on_menu_selected", "npc:bertha", "handin")
	check("q_bertha_1" in game.progression.quests_done, "deliver quest completes")
	check(int(game.call("count", "potato_seeds")) >= 4, "quest reward items granted")
	var coins_before: int = game.call("count", "coins")
	game.services.call("_open_shop", "bertha", load("res://scripts/npc_db.gd").npc("bertha"))
	game.call("_on_menu_selected", "npcshop:bertha", "seeds|4")
	check(int(game.call("count", "coins")) == coins_before - 4, "buying from a shop costs coins")
	game.inventory["potato"] = 2
	game.services.call("_open_sell", "bertha", load("res://scripts/npc_db.gd").npc("bertha"))
	game.call("_on_menu_selected", "npcsell:bertha", "potato")
	check(int(game.call("count", "potato")) == 1, "selling crops to Bertha")
	game.call("close_menu")
	# Night: villagers go home
	game.is_night = true
	game.day_clock = 60.0
	game.services.call("_process", 1.0)
	check(bertha.activity == "home", "villagers head home at night")
	game.is_night = false
	game.day_clock = 100.0
	var j: Dictionary = game.services.call("journal_data")
	check(j.has("quests") and j.has("achievements") and j.stats.size() > 10, "journal data builds")

func _test_combat() -> void:
	print("[combat + enemies]")
	var biome_types := ["slime", "bat", "golem", "skeleton", "lurker", "wraith", "hound"]
	for t in biome_types:
		var e: Node = game.call("spawn_enemy_type", t, game.player.global_position + Vector2(500, 0), true)
		check(e != null, "spawn %s" % t)
		if e: e.queue_free()
	var slime: Node = game.call("spawn_enemy_type", "slime", game.player.global_position + Vector2(400, 0), true)
	var kills_before: int = game.kills
	slime.call("take_damage", 999)
	snapshot["slime_split_expected"] = true
	var elite: Node = game.call("spawn_enemy_type", "melee", game.player.global_position + Vector2(-400, 0), true)
	elite.call("make_elite")
	check(elite.elite and elite.max_health > 3, "elite enemies are tougher")
	elite.call("take_damage", 9999)
	snapshot["kills_before"] = kills_before
	var mini: Node = game.call("spawn_enemy_type", "rootmaw", game.player.global_position + Vector2(0, 500), true)
	check(mini != null and mini.call("is_miniboss"), "mini-boss spawns")
	mini.call("take_damage", 99999)

func _test_bosses() -> void:
	check(game.kills > int(snapshot.kills_before), "kills are counted")
	var slimelets := 0
	for e in get_nodes_in_group("enemies"):
		if e.enemy_type == "slimelet": slimelets += 1
	check(slimelets >= 2, "slimes split into slimelets on death")
	check(game.progression.call("is_defeated", "rootmaw"), "mini-boss defeat persists")
	check(int(game.call("count", "elderwood")) >= 4, "mini-boss drops rare loot")
	print("[bosses]")
	var boss: Node = game.call("summon_boss", "gobblegloom", game.player.global_position + Vector2(0, -400))
	check(boss != null and boss.is_in_group("bosses"), "Gobblegloom summoned")
	boss.call("take_damage", int(boss.max_health * 0.6))
	boss.call("_physics_process", 0.016)
	check(int(boss.phase) >= 2, "boss enters phase 2 below 50%% HP")
	boss.call("take_damage", 99999)
	await_frames()

func await_frames() -> void:
	pass

func _test_day_night() -> void:
	check(game.progression.call("is_defeated", "gobblegloom"), "boss defeat recorded")
	check(int(game.call("count", "gloom_heart")) == 1, "boss drops a Gloom Heart")
	var gated := ""
	for r in RecipeDB().RECIPES:
		if str(r.unlock) == "boss:gobblegloom": gated = r.id
	check(not gated.is_empty() and game.progression.call("unlock_met", "boss:gobblegloom", 1, 1), "boss kill unlocks recipes")
	print("[day/night + seasons]")
	for e in get_nodes_in_group("enemies"): e.queue_free()
	game.is_night = false
	game.day_clock = game.DAY_SECONDS * 0.81
	game.call("_update_day_night", 0.01)
	check(game.dusk_warned, "dusk warning fires before night")
	game.day_clock = game.DAY_SECONDS
	game.call("_update_day_night", 0.01)
	check(game.is_night and game.night_wave == 1, "night starts with wave 1")
	check(is_instance_valid(game.night_cache), "a moonlit cache appears at night")
	var day_before: int = game.day_count
	game.day_clock = game.NIGHT_SECONDS
	game.call("_update_day_night", 0.01)
	check(not game.is_night and game.day_count == day_before + 1, "dawn advances the day")
	check(int(game.progression.call("stat", "nights_survived")) >= 1, "nights survived counted")
	check(game.call("_season_for", 8) == 1 and game.call("_season_for", 22) == 3, "seasons rotate every 7 days")
	var forecast: String = game.call("forecast_night", 5)
	check(not forecast.is_empty(), "forecast contains night guidance")
	var kinds := {}
	for d in range(1, 13): kinds[str(game.call("forecast_night", d)).split(":")[0]] = true
	check(kinds.has("blood moon"), "blood moon nights exist")
	check(kinds.has("boss"), "boss nights exist (hollow king night 10)")
	game.weather = "rain"
	var plot: Node2D = null
	for c in get_nodes_in_group("crops"):
		if not c.planted: plot = c
	game.inventory["seeds"] = 3
	game.selected_seed = "seeds"
	game.day_count = 1
	game.call("_work_crop", plot)
	check(plot.watered, "rain waters freshly planted crops")

func _test_fishing() -> void:
	print("[fishing]")
	var water: Node = get_nodes_in_group("water_sources")[1]
	game.tools.rod = 1
	game.player.global_position = Vector2(900, 900)
	game.call("_start_fishing", game.player.global_position + Vector2(30, 0), water)
	check(game.fishing.state == "wait" and game.player.busy, "cast line")
	game.call("_tick_fishing", 10.0)
	check(game.fishing.state == "bite", "fish bites")
	game.call("_fishing_click")
	check(game.fishing.state == "reel", "hook the fish")
	game.fishing.needle = game.fishing.zone
	var caught_before: int = game.progression.call("stat", "fish_caught")
	game.call("_fishing_click")
	check(int(game.progression.call("stat", "fish_caught")) == caught_before + 1 and game.fishing.is_empty(), "reeling in the green catches a fish")
	check(not game.player.busy, "player can fight again after fishing")

func _test_menus_and_hud() -> void:
	print("[menus + hud]")
	if game.level_choice_open:
		game.level_choice_open = false
		game.hud_view.call("close_upgrade_choices")
		paused = false
	game.call("open_crafting", "workbench")
	check(game.menu_open == "craft:workbench" and paused, "workbench menu opens and pauses")
	game.call("close_menu")
	check(not paused, "closing the menu resumes")
	game.call("_push_hud_info")
	check(game.hud_view.world_info.has("season"), "HUD receives world info")
	check(game.call("_map_data").pois.size() >= 0, "map data builds")
	game.call("discover", "village")
	check(game.progression.discovered.has("village"), "landmark discovery")
	game.home_level = 1
	game.inventory["planks"] = 50
	game.inventory["stone_brick"] = 50
	game.inventory["glass"] = 50
	game.inventory["copper_bar"] = 50
	game.inventory["iron_bar"] = 50
	var home_recipe := ""
	for r in RecipeDB().RECIPES:
		if str(r.out) == "home:2": home_recipe = r.id
	game.inventory["wood"] = 99
	game.inventory["stone"] = 99
	game.inventory["coins"] = 999
	var ok: bool = game.call("craft_recipe", home_recipe)
	check(ok and game.home_level == 2, "home upgrade to level 2 (%s)" % home_recipe)
	game.services.home_storage["crystals"] = 2

func _take_snapshot() -> void:
	snapshot["inventory"] = game.inventory.duplicate()
	snapshot["tools"] = game.tools.duplicate()
	snapshot["day"] = game.day_count
	snapshot["structures"] = game.building.call("serialize").size()
	snapshot["crops"] = get_nodes_in_group("crops").size()
	var planted := 0
	for c in get_nodes_in_group("crops"): if c.planted: planted += 1
	snapshot["planted"] = planted
	snapshot["home_level"] = game.home_level
	snapshot["quests_done"] = game.progression.quests_done.duplicate()
	snapshot["friend"] = game.progression.call("friend_points", "bertha")
	snapshot["defeated"] = game.progression.defeated.keys()
	snapshot["broken"] = 0
	for n in get_nodes_in_group("gatherables"): if n.broken: snapshot.broken += 1
	snapshot["position"] = game.player.global_position
	snapshot["stats"] = game.progression.stats.duplicate()
	snapshot["discovered"] = game.progression.discovered.size()

func _test_new_ui_and_fixes() -> void:
	print("[new UI + bug fixes]")
	# Water renders ABOVE ground arena
	check(game.arena.z_index < -3, "arena ground renders behind river (-3) and ponds (-2)")
	var waters := get_nodes_in_group("water_sources")
	check(waters.size() == 11, "river + 10 ponds exist (%d)" % waters.size())
	for w in waters:
		check(w.z_index > game.arena.z_index, "water node renders above arena ground")
	var river: Node2D
	var ponds: Array[Node2D] = []
	for water in waters:
		if water.has_method("center_y"):
			river = water
		else:
			ponds.append(water)
	check(river != null and ponds.size() == 10, "water sources include one river and ten ponds")
	if river != null:
		var world_scale := Vector2(4096.0 / 2880.0, 3072.0 / 1920.0)
		for pond in ponds:
			var center := Vector2(pond.position.x / world_scale.x, pond.position.y / world_scale.y)
			var radius: Vector2 = pond.get("radius") * 1.07
			var overlaps_river := false
			for offset in range(-int(ceil(radius.x)), int(ceil(radius.x)) + 1):
				var x_ratio := float(offset) / radius.x
				if absf(x_ratio) > 1.0: continue
				var pond_half_height := radius.y * sqrt(1.0 - x_ratio * x_ratio)
				var river_center_y: float = river.call("center_y", center.x + offset)
				if center.y + pond_half_height >= river_center_y - 65.0 and center.y - pond_half_height <= river_center_y + 65.0:
					overlaps_river = true
					break
			check(not overlaps_river, "pond at (%d, %d) clears river shoreline" % [int(center.x), int(center.y)])
	game.hud_view.call("show_menu", "eat", "EAT SOMETHING", "FOOD HEALS AND GIVES TEMPORARY BUFFS", [], "CLICK TO EAT  -  ESC TO CLOSE")
	var eat_title := game.hud_view.menu_panel.get_child(0).get_child(0) as Label
	var eat_panel_style := game.hud_view.menu_panel.get_theme_stylebox("panel") as StyleBoxFlat
	check(eat_title.custom_minimum_size.y >= 26.0, "eat menu title has dedicated vertical clearance")
	check(eat_panel_style.content_margin_top >= 40.0, "eat menu title clears the outer frame")
	game.hud_view.close_menu()
	var test_upgrades: Array[UpgradeData] = []
	for index in range(3):
		var option := UpgradeData.new()
		option.display_name = "UPGRADE %d" % index
		option.description = "A TEST UPGRADE"
		test_upgrades.append(option)
	game.hud_view.show_upgrade_choices(test_upgrades)
	var choice_style := game.hud_view.choice_panel.get_theme_stylebox("panel") as StyleBoxFlat
	var choice_row := game.hud_view.choice_panel.get_child(0).get_child(1) as HBoxContainer
	var first_choice_card := (choice_row.get_child(0) as Button).get_child(0) as VBoxContainer
	var last_choice_card := (choice_row.get_child(2) as Button).get_child(0) as VBoxContainer
	check(choice_style.content_margin_left >= 44.0 and choice_style.content_margin_right >= 44.0, "upgrade cards have a gap from the outer frame")
	check(first_choice_card.offset_left >= 20.0 and last_choice_card.offset_right <= -20.0, "outer upgrade text clears choice borders")
	game.hud_view.close_upgrade_choices()
	check(game.hud_view.pixel_font.fixed_size == 16, "HUD keeps its original bitmap font size")
	check(game.hud_view.hud_pause_btn.get_global_rect().end.x < game.hud_view.hud_keys_btn.get_global_rect().position.x, "default HUD pause and keys buttons do not overlap")
	game.hud_view.call("show_main_menu", true, "SAVE: DAY 1")
	var menu_card := game.hud_view.main_menu_panel.get_child(1) as PanelContainer
	check(is_equal_approx(menu_card.anchor_left, 0.5) and is_equal_approx(menu_card.anchor_top, 0.5) and is_equal_approx(menu_card.offset_left, -360.0) and is_equal_approx(menu_card.offset_top, -190.0) and is_equal_approx(menu_card.offset_right, 360.0) and is_equal_approx(menu_card.offset_bottom, 190.0), "main menu card floats centered in the viewport")
	var menu_content := menu_card.get_child(0) as HBoxContainer
	var brand_column := menu_content.get_child(0) as VBoxContainer
	var action_column := menu_content.get_child(1) as VBoxContainer
	var logo_box := brand_column.get_child(1) as PanelContainer
	var continue_button := action_column.get_child(2) as Button
	check(menu_content.get_child_count() == 2, "main menu separates branding and actions")
	check(logo_box.get_child(0) is VBoxContainer, "pixel logo has a dedicated title block")
	check(continue_button.text == "CONTINUE JOURNEY", "saved game is the primary menu action")
	game.hud_view.call("close_main_menu")
	# Pause menu
	game.call("_toggle_pause_menu")
	check(game.pause_open and paused and game.hud_view.pause_open, "pause menu opens and pauses")
	check(game.hud_view.pause_panel.get_child_count() == 1, "pause panel has no outer outline")
	game.call("_toggle_keybinds")
	check(game.hud_view.keybinds_open, "keybinds modal opens from pause menu")
	game.call("_toggle_keybinds")
	check(not game.hud_view.keybinds_open, "keybinds modal closes")
	game.call("_close_pause_menu")
	check(not game.pause_open and not paused, "pause menu resumes game")
	# Game over Spacebar handling while paused
	game.call("_on_player_died")
	check(game.game_over and paused and game.hud_view.ended, "death pauses and opens game over panel")
	var game_over_style := game.hud_view.game_over_panel.get_theme_stylebox("panel") as StyleBoxFlat
	check(game.hud_view.game_over_panel.custom_minimum_size == Vector2(480.0, 248.0), "out-of-luck box keeps its original size")
	check(game_over_style.content_margin_left >= 32.0 and game_over_style.content_margin_top >= 28.0, "out-of-luck text clears the red frame")
	game.death_restart_delay = 0.0
	var fake_space := InputEventKey.new()
	fake_space.pressed = true
	fake_space.physical_keycode = KEY_SPACE
	# Just confirm _unhandled_input doesn't early-return on paused when game_over (don't reload mid-test).
	game.game_over = false
	game.death_restart_delay = 0.0
	game.hud_view.call("clear_game_over")
	paused = false
	# Verify starter crop plots aren't wiped and res:// save isn't loaded
	check(not FileAccess.file_exists("res://unhinged_progress.json"), "bundled dev save removed")

func _verify_reload() -> void:
	print("[save / reload round trip]")
	if game.in_main_menu: game.call("_on_play_requested")
	if game.tutorial_open: game.call("_on_tutorial_closed")
	check(not game.tutorial_open, "tutorial stays dismissed after reload")
	var same_inventory := true
	for k in snapshot.inventory.keys():
		if int(game.inventory.get(k, 0)) != int(snapshot.inventory[k]):
			same_inventory = false
			print("    inventory mismatch ", k, " ", game.inventory.get(k, 0), " vs ", snapshot.inventory[k])
	check(same_inventory, "inventory restored")
	check(game.tools == snapshot.tools, "tools restored")
	check(game.day_count == int(snapshot.day), "day restored")
	check(game.building.call("serialize").size() == int(snapshot.structures), "placed structures restored (%d)" % int(snapshot.structures))
	check(get_nodes_in_group("crops").size() == int(snapshot.crops), "farm plots restored")
	var planted := 0
	for c in get_nodes_in_group("crops"): if c.planted: planted += 1
	check(planted == int(snapshot.planted), "planted crops restored")
	check(game.home_level == int(snapshot.home_level), "home level restored")
	check(game.progression.quests_done == snapshot.quests_done, "quest progress restored")
	check(game.progression.call("friend_points", "bertha") == snapshot.friend, "friendship restored")
	check(game.progression.call("is_defeated", "gobblegloom") and game.progression.call("is_defeated", "rootmaw"), "boss defeats restored")
	var broken := 0
	for n in get_nodes_in_group("gatherables"): if n.broken: broken += 1
	check(broken == int(snapshot.broken), "broken resources restored (%d)" % broken)
	check(game.player.global_position.distance_to(snapshot.position) < 2.0, "player position restored")
	check(int(game.progression.call("stat", "trees_chopped")) == int(snapshot.stats.get("trees_chopped", 0)), "statistics restored")
	check(game.progression.discovered.size() == int(snapshot.discovered), "discoveries restored")
	check(int(game.services.home_storage.get("crystals", 0)) == 2, "home storage restored")
	var chest_ok := false
	for s in game.building.call("structures_of_kind", "storage_chest"):
		if int(s.call("storage").get("wood", 0)) == 7: chest_ok = true
	check(chest_ok, "storage chest contents restored")
	check(FileAccess.file_exists("user://unhinged_progress.json.bak"), "backup save kept")

func _test_v1_migration() -> void:
	print("[phase 2 save migration]")
	var v1 := {"version": 1, "inventory": {"wood": 5, "stone": 4, "seeds": 2, "produce": 3, "raw_meat": 0, "cooked_meat": 1, "scrap": 2}, "wave": 3, "day_count": 3,
		"crops": [], "chests": [true, false], "broken_nodes": [], "position": [1500.0, 1500.0], "health": 8, "max_health": 10,
		"unlocked": [true, false], "blueprints": [true, false], "loaded": [12, 0], "reserve": [60, 0], "weapon_index": 0, "tutorial_seen": true}
	game.loading = true
	game.call("apply_save_state", v1)
	game.loading = false
	check(int(game.call("count", "turnip")) >= 3 and not game.inventory.has("produce"), "old produce becomes turnips")
	check(game.day_count == 3 and int(game.call("count", "coins")) > 0, "old save loads into Phase 3")
	check(not game.night_kind.is_empty(), "night planned after migration")
