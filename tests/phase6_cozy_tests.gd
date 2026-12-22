extends SceneTree
## Phase 6 cozy gameplay: strange crop mutations, rare fish with their own reel behaviour,
## kitchen discoveries, the luck buff, and villagers who care about all of it.

const ItemDB := preload("res://scripts/item_db.gd")
const RecipeDB := preload("res://scripts/recipe_db.gd")
const NpcDB := preload("res://scripts/npc_db.gd")

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _frames(n: int) -> void:
	for i in n: await process_frame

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
	var progression: Node = game.get("progression")
	var player: Node2D = game.get("player")

	# --- Mutation chance reacts to other systems
	game.set("weather", "clear")
	game.get("buffs").clear()
	var far := player.global_position + Vector2(5000, 5000)
	var base: float = game.call("crop_mutation_chance", far)
	check(base > 0.0 and base < 0.1, "strange crops are rare on a plain clear day (%.3f)" % base)
	game.set("weather", "rain")
	var rainy: float = game.call("crop_mutation_chance", far)
	check(rainy > base, "rain makes mutations more likely")
	game.call("add_buff", "luck", 60.0)
	var lucky: float = game.call("crop_mutation_chance", far)
	check(lucky > rainy, "the luck buff makes mutations more likely")
	game.get("buffs").clear()
	game.set("weather", "clear")
	game.get("world_depth").set("unhinged_factor", 80.0)
	check(float(game.call("crop_mutation_chance", far)) > base, "a stranger world grows stranger crops")
	game.get("world_depth").set("unhinged_factor", 0.0)

	# --- Mutation on harvest
	game.set("cozy_roll_override", 0.0)
	var got: String = game.call("_try_crop_mutation", "turnip", far)
	check(got == "screaming_turnip", "a turnip can come up screaming")
	check(int(game.call("count", "screaming_turnip")) == 1, "the strange crop lands in the bag")
	check(int(progression.call("stat", "strange_crops")) == 1, "strange crops are tracked in the journal stats")
	game.set("cozy_roll_override", 0.99)
	check(str(game.call("_try_crop_mutation", "turnip", far)).is_empty(), "most harvests stay ordinary")
	for crop_id in ItemDB.CROPS.keys():
		check(ItemDB.STRANGE_CROPS.has(crop_id) and ItemDB.ITEMS.has(str(ItemDB.STRANGE_CROPS[crop_id])), "every crop has a strange variety: " + crop_id)

	# --- Real harvest path calls the mutation
	var crop: Node2D = null
	for c in get_nodes_in_group("crops"):
		crop = c
		break
	if crop != null:
		crop.call("plant", game, "corn")
		crop.set("growth", float(crop.get("growth_required")))
		game.set("cozy_roll_override", 0.0)
		var before := int(game.call("count", "twin_corn"))
		game.call("_work_crop", crop)
		check(int(game.call("count", "twin_corn")) == before + 1, "harvesting corn in the field can yield two-headed corn")
	else:
		check(false, "found a farm plot to harvest")

	# --- Rare fish appear only in the right conditions
	game.set("fishing", {"spot": player.global_position, "river": true})
	game.set("is_night", false)
	game.set("weather", "rain")
	game.set("cozy_roll_override", 0.05)
	check(str(game.call("_roll_fish")) == "storm_pike", "storm pike bite in the rain")
	game.set("weather", "clear")
	game.set("cozy_roll_override", 0.05)
	check(str(game.call("_roll_fish")) != "storm_pike", "no storm pike on a clear day")
	game.set("is_night", true)
	game.set("cozy_roll_override", 0.05)
	check(str(game.call("_roll_fish")) == "ghost_carp", "ghost carp bite at night")
	game.set("is_night", false)
	game.set("cozy_roll_override", 0.05)
	check(str(game.call("_roll_fish")) != "ghost_carp", "no ghost carp by day")

	# --- Each rare fish fights differently
	game.get("tools")["rod"] = 1
	var fishing: Dictionary = {"state": "reel", "spot": player.global_position, "origin": player.global_position, "fish": "ghost_carp", "needle": 0.0, "dir": 1.0, "zone": 0.5, "zone_base": 0.5, "t": 0.0, "width": 0.11, "width_base": 0.11}
	game.set("fishing", fishing)
	var zones: Array = []
	for i in 30:
		game.call("_tick_fishing", 0.05)
		zones.append(float(game.get("fishing").zone))
	check(float(zones.max()) - float(zones.min()) > 0.1, "ghost carp: the green zone drifts while reeling")
	fishing = {"state": "reel", "spot": player.global_position, "origin": player.global_position, "fish": "bog_lantern", "needle": 0.0, "dir": 1.0, "zone": 0.5, "zone_base": 0.5, "t": 0.0, "width": 0.13, "width_base": 0.13}
	game.set("fishing", fishing)
	var widths: Array = []
	for i in 30:
		game.call("_tick_fishing", 0.05)
		widths.append(float(game.get("fishing").width))
	check(float(widths.max()) - float(widths.min()) > 0.04, "bog lanternfish: the green zone pulses wider and narrower")
	fishing = {"state": "reel", "spot": player.global_position, "origin": player.global_position, "fish": "storm_pike", "needle": 0.5, "dir": 1.0, "zone": 0.5, "zone_base": 0.5, "t": 0.0, "width": 0.11, "width_base": 0.11}
	game.set("fishing", fishing)
	var flips := 0
	var last_dir := 1.0
	seed(7)
	for i in 400:
		game.get("fishing").needle = 0.5
		game.call("_tick_fishing", 0.05)
		var d := float(game.get("fishing").dir)
		if d != last_dir: flips += 1
		last_dir = d
	check(flips >= 5, "storm pike: the needle thrashes and changes direction unpredictably (%d flips)" % flips)
	# landing one
	game.get("fishing").needle = 0.5
	game.get("fishing").zone = 0.5
	game.call("_fishing_click")
	check(int(game.call("count", "storm_pike")) == 1, "a well-timed click lands the storm pike")
	check(bool(progression.call("has_seen", "storm_pike")), "rare fish count toward the field guide")
	player.set("busy", false)

	# --- Kitchen discoveries
	check(bool(progression.call("unlock_met", "seen:storm_pike", 1, 1)), "catching a storm pike reveals the storm skewer recipe")
	for r in ["storm_skewer", "phantom_chowder", "lantern_stew", "screaming_soup", "mutant_medley", "wise_hash", "starberry_jam", "everfrost_sorbet"]:
		var rec: Dictionary = RecipeDB.find(r)
		check(not rec.is_empty() and str(rec.station) == "kitchen" and ItemDB.is_food(str(rec.out)), "kitchen discovery recipe exists: " + r)
	game.call("add_inventory", "corn", 1, false)
	check(bool(game.call("craft_recipe", "storm_skewer")), "cooking a storm skewer works")
	game.call("add_inventory", "phantom_chowder", 1, false)
	game.get("buffs").clear()
	game.call("eat", "phantom_chowder")
	check(game.get("buffs").has("luck"), "phantom chowder grants the luck buff")

	# --- Angler trial and villagers
	check(progression.get("FISH_IDS").size() == 7, "the field guide now lists seven fish")
	var angler: Dictionary = {}
	for t in progression.get("LONG_TRIALS"):
		if str(t.id) == "angler": angler = t
	check(int(angler.goal) == 7, "master angler needs every fish, including the rare ones")
	check("q_bertha_4" in NpcDB.npc("bertha").quests and str(NpcDB.quest("q_bertha_4").target) == "screaming_turnip", "Bertha wants a screaming turnip")
	check("q_reel_4" in NpcDB.npc("reel").quests and str(NpcDB.quest("q_reel_4").target) == "ghost_carp", "Captain Reel wants proof of the ghost carp")
	check("crop" in NpcDB.npc("bertha").buys and ItemDB.item_price("starberry") > ItemDB.item_price("glowberry"), "strange crops sell for more than ordinary ones")

	print("PHASE 6 COZY RESULT: %d passed, %d failed" % [passes, failures.size()])
	var dir := DirAccess.open("user://")
	if dir:
		for f in dir.get_files():
			if f.ends_with(".json"): dir.remove(f)
	quit(0 if failures.is_empty() else 1)
