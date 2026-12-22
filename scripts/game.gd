extends Node2D
const UnhingedPlayer := preload("res://scripts/player.gd")
const UpgradeData := preload("res://scripts/upgrade_data.gd")

const EnemyScene := preload("res://scenes/enemy.tscn")
const HudScene := preload("res://scenes/hud.tscn")
const TreasureScene := preload("res://scenes/treasure.tscn")
const OrbScript := preload("res://scripts/xp_orb.gd")
const EffectsScript := preload("res://scripts/effects.gd")
const UpgradeCatalog := preload("res://scripts/upgrade_catalog.gd")
const HomeScene := preload("res://scenes/home.tscn")
const WaterScene := preload("res://scenes/water_source.tscn")
const RiverScene := preload("res://scenes/river.tscn")
const RiverScript := preload("res://scripts/river.gd")
const AnimalScene := preload("res://scenes/animal.tscn")
const CropScene := preload("res://scenes/crop.tscn")
const HomeInteriorScene := preload("res://scenes/home_interior.tscn")
# Phase 3 systems
const ItemDB := preload("res://scripts/item_db.gd")
const RecipeDB := preload("res://scripts/recipe_db.gd")
const Biomes := preload("res://scripts/biomes.gd")
const NpcDB := preload("res://scripts/npc_db.gd")
const BuildingScript := preload("res://scripts/building.gd")
const ProgressionScript := preload("res://scripts/progression.gd")
const VillageScript := preload("res://scripts/village.gd")
const FeaturesScript := preload("res://scripts/world_features.gd")
const ServicesScript := preload("res://scripts/village_services.gd")
const BossScript := preload("res://scripts/boss.gd")
const WispScript := preload("res://scripts/wisp.gd")
const WorldDepthScript := preload("res://scripts/world_depth.gd")
const ResourceNodeScript := preload("res://scripts/resource_node.gd")

const DAY_SECONDS := 240.0
const NIGHT_SECONDS := 150.0
const DAYS_PER_SEASON := 7
const DUSK_WARNING := 0.8
const COOKING_SECONDS := 1.65
const CHEST_RESTOCK_DAWNS := 2
const WORLD_SIZE := Vector2(7168, 5376)
const WORLD_SCALE := Vector2(4096.0 / 2880.0, 3072.0 / 1920.0)
const SAVE_PATH := "user://unhinged_progress.json"
const SAVE_VERSION := 5
const WORLD_MODES := ["standard", "relaxed", "veteran"]
const CHARACTER_PROFILES := {
	"wayfarer": {"max_health": 10, "move_speed_bonus": 0.0, "pickup_radius_bonus": 0.0},
	"scout": {"max_health": 8, "move_speed_bonus": 0.16, "pickup_radius_bonus": 24.0},
	"forager": {"max_health": 9, "move_speed_bonus": 0.0, "pickup_radius_bonus": 0.0, "axe": 1, "pickaxe": 1},
	"guardian": {"max_health": 12, "move_speed_bonus": -0.1, "pickup_radius_bonus": 0.0},
}
const TOOL_REACH := 110.0
const TREASURE_DEFINITIONS := [
	{"position": Vector2(360, 320), "kind": "supply", "name": "OLD GARDEN CACHE", "weapon": &"", "rarity": "COMMON", "hold": 0.7},
	{"position": Vector2(1270, 400), "kind": "weapon", "name": "POCKET PISTOL BLUEPRINT", "weapon": &"pistol", "rarity": "COMMON", "hold": 1.1},
	{"position": Vector2(2520, 340), "kind": "weapon", "name": "BUG ZAPPER BLUEPRINT", "weapon": &"zapper", "rarity": "COMMON", "hold": 0.9},
	{"position": Vector2(360, 1580), "kind": "weapon", "name": "DOOR KICKER BLUEPRINT", "weapon": &"shotgun", "rarity": "COMMON", "hold": 1.0},
	{"position": Vector2(2520, 1580), "kind": "weapon", "name": "PANIC SPRAYER BLUEPRINT", "weapon": &"rifle", "rarity": "UNCOMMON", "hold": 1.5},
	{"position": Vector2(1440, 280), "kind": "weapon", "name": "LONG BONK BLUEPRINT", "weapon": &"sniper", "rarity": "RARE", "hold": 2.0},
	{"position": Vector2(1440, 1640), "kind": "weapon", "name": "ANGER TUBE BLUEPRINT", "weapon": &"rocket", "rarity": "EPIC", "hold": 2.7},
	{"position": Vector2(700, 960), "kind": "weapon", "name": "LASER POINTER BLUEPRINT", "weapon": &"laser", "rarity": "LEGENDARY", "hold": 3.6},
	{"position": Vector2(2180, 960), "kind": "weapon", "name": "RETURN TO SENDER BLUEPRINT", "weapon": &"boomerang", "rarity": "EPIC", "hold": 2.8},
	{"position": Vector2(2380, 980), "kind": "xp", "name": "OLD XP RELIC", "weapon": &"", "rarity": "RARE", "hold": 1.5},
	# Phase 3 hidden treasure areas (not shown on the map until found).
	{"position": Vector2(2790, 840), "kind": "hoard", "name": "GROTTO HOARD", "weapon": &"", "rarity": "EPIC", "hold": 2.4, "hidden": true, "loot": {"crystals": 3, "moonstone": 1, "coins": 60}},
	{"position": Vector2(170, 1840), "kind": "hoard", "name": "SUNKEN COFFER", "weapon": &"", "rarity": "RARE", "hold": 2.0, "hidden": true, "loot": {"bog_moss": 4, "glowcap": 2, "coins": 45}},
	{"position": Vector2(2790, 140), "kind": "hoard", "name": "MINER'S LAST STASH", "weapon": &"", "rarity": "RARE", "hold": 2.0, "hidden": true, "loot": {"gold_ore": 4, "iron_bar": 2, "coins": 40}},
	{"position": Vector2(150, 130), "kind": "hoard", "name": "HOLLOW STUMP CACHE", "weapon": &"", "rarity": "UNCOMMON", "hold": 1.6, "hidden": true, "loot": {"elderwood": 2, "glow_seeds": 1, "coins": 30}},
	{"position": Vector2(2790, 1850), "kind": "hoard", "name": "KING'S TITHE", "weapon": &"", "rarity": "LEGENDARY", "hold": 3.0, "hidden": true, "loot": {"relic_shard": 4, "gold_bar": 2, "coins": 120}},
	{"position": Vector2(3340, 420), "kind": "hoard", "name": "WANDERER'S PACK", "weapon": &"", "rarity": "RARE", "hold": 1.8, "hidden": true, "loot": {"coins": 80, "crystals": 2, "wood": 8}},
	{"position": Vector2(3800, 2600), "kind": "hoard", "name": "EDGEWILD STASH", "weapon": &"", "rarity": "EPIC", "hold": 2.2, "hidden": true, "loot": {"moonstone": 2, "gold_ore": 3, "coins": 90}},
	{"position": Vector2(600, 2800), "kind": "xp", "name": "ANCIENT SHRINE", "weapon": &"", "rarity": "RARE", "hold": 1.8},
]
const POND_SPECS := [
	{"at": Vector2(560, 1180), "radius": Vector2(150, 92)},
	{"at": Vector2(2310, 1220), "radius": Vector2(180, 112)},
	{"at": Vector2(900, 420), "radius": Vector2(104, 72)},
	{"at": Vector2(260, 1220), "radius": Vector2(104, 68)},
	{"at": Vector2(940, 1470), "radius": Vector2(132, 84)},
	{"at": Vector2(1960, 310), "radius": Vector2(126, 76)},
	{"at": Vector2(2690, 1320), "radius": Vector2(112, 74)},
	{"at": Vector2(670, 420), "radius": Vector2(76, 50)},
	{"at": Vector2(1980, 1510), "radius": Vector2(104, 66)},
	{"at": Vector2(2700, 1060), "radius": Vector2(64, 44)},
]
const WILDLIFE_SPECS := [
	{"kind":"chicken", "at":Vector2(980, 1120)}, {"kind":"chicken", "at":Vector2(1720, 1170)}, {"kind":"deer", "at":Vector2(700, 720)},
	{"kind":"deer", "at":Vector2(2220, 720)}, {"kind":"boar", "at":Vector2(2040, 1420)}, {"kind":"chicken", "at":Vector2(900, 1370)},
	{"kind":"deer", "at":Vector2(420, 520)}, {"kind":"deer", "at":Vector2(1000, 280)}, {"kind":"boar", "at":Vector2(560, 1560)},
	{"kind":"chicken", "at":Vector2(1250, 1500)}, {"kind":"boar", "at":Vector2(2450, 1500)}, {"kind":"deer", "at":Vector2(1700, 520)},
	{"kind":"chicken", "at":Vector2(300, 900)}, {"kind":"chicken", "at":Vector2(2600, 900)}, {"kind":"deer", "at":Vector2(1500, 300)},
	{"kind":"deer", "at":Vector2(3000, 1600)}, {"kind":"boar", "at":Vector2(1500, 1750)}, {"kind":"chicken", "at":Vector2(3400, 1200)},
	{"kind":"deer", "at":Vector2(3300, 600)}, {"kind":"boar", "at":Vector2(900, 2100)}, {"kind":"deer", "at":Vector2(3600, 2100)},
	{"kind":"chicken", "at":Vector2(2100, 2400)}, {"kind":"boar", "at":Vector2(3200, 2500)}, {"kind":"deer", "at":Vector2(600, 2600)},
	{"kind":"fox", "at":Vector2(1180, 520)}, {"kind":"rabbit", "at":Vector2(1720, 640)},
	{"kind":"moon_wisp", "at":Vector2(2700, 1680)}, {"kind":"storm_stag", "at":Vector2(4420, 760)},
	{"kind":"glassback_tortoise", "at":Vector2(3300, 1020)}, {"kind":"frost_fox", "at":Vector2(1740, 2670)},
	{"kind":"bellcap_bird", "at":Vector2(3330, 2540)},
	{"kind":"rock_mimic", "at":Vector2(2150, 300)}, {"kind":"rock_mimic", "at":Vector2(2620, 340)}, {"kind":"rock_mimic", "at":Vector2(2820, 1010)},
	{"kind":"snatchling", "at":Vector2(1990, 1290)}, {"kind":"snatchling", "at":Vector2(3150, 1450)},
	{"kind":"rabbit", "at":Vector2(1260, 560)}, {"kind":"rabbit", "at":Vector2(1110, 610)}, {"kind":"chicken", "at":Vector2(1230, 470)},
]
const BIOME_ENEMIES := {
	"grassland": ["melee", "fast", "ranged", "slime", "explosive"],
	"forest": ["melee", "hound", "slime", "ranged", "stalker", "drummer"],
	"mines": ["golem", "bat", "heavy", "fast", "ember"],
	"caves": ["bat", "golem", "skeleton", "wraith", "warden", "leech"],
	"ruins": ["skeleton", "summoner", "wraith", "heavy", "warden", "shieldbearer"],
	"gloomfen": ["lurker", "slime", "bat", "explosive", "stalker", "leech"],
	"desert": ["fast", "ember", "golem", "stalker", "drummer"],
	"highlands": ["golem", "warden", "ember", "bat", "shieldbearer"],
	"frostlands": ["wraith", "hound", "skeleton", "slime", "shieldbearer"],
	"mushroom_wilds": ["slime", "lurker", "stalker", "bat", "leech"],
	"unhinged_reach": ["wraith", "warden", "summoner", "stalker", "drummer", "shieldbearer"],
}
const MINI_LOOT := {
	"rootmaw": {"elderwood": 4, "hide": 4, "coins": 80, "crystals": 1},
	"crag_golem": {"gold_ore": 6, "iron_bar": 4, "coins": 100, "crystals": 1},
	"bog_mother": {"bog_moss": 6, "glowcap": 4, "crystals": 2, "coins": 100},
}
const BOSS_LOOT := {
	"gobblegloom": {"gloom_heart": 1, "crystals": 5, "moonstone": 2, "coins": 250},
	"hollow_king": {"hollow_crown": 1, "moonstone": 4, "gold_bar": 4, "coins": 400},
	"ashen_drake": {"drake_scale": 2, "elderwood": 6, "relic_shard": 4, "crystals": 4, "coins": 500},
}

var player: UnhingedPlayer
var hud: CanvasLayer
var hud_view: Control
var effects: Node2D
var upgrades: Array[UpgradeData] = []
var spawn_timer := 0.0
var remaining_to_spawn := 0
var intermission_timer := 0.0
var message_timer := 0.0
var wave := 1
var kills := 0
var xp_total := 0
var level := 1
var level_xp := 0
var next_level_xp := 5
var game_over := false
var in_intermission := false
var level_choice_open := false
var treasure_prompt_timer := 0.0
var is_night := false
var day_clock := 0.0
var inventory: Dictionary = {"wood": 0, "stone": 0, "seeds": 6, "raw_meat": 0, "cooked_meat": 0, "scrap": 0, "crystals": 0, "coins": 20}
var home: Node2D
var interior: Node2D
var arena: Node2D
var outdoor_nodes: Array[Node] = []
var in_home := false
var outside_position := Vector2.ZERO
var atmosphere: CanvasModulate
var craft_panel_open := false
var inventory_open := false
var map_open := false
var cooker_built := false
var cooking_timer := 0.0
var pending_meals := 0
var dawns_since_chest_restock := 0
var save_timer := 0.0
var tutorial_seen := false
var tutorial_open := false
var treasure_nodes: Array[Area2D] = []
# --- Phase 3 state ---
var day_count := 1
var night_wave := 0
var night_waves_total := 2
var night_kind := "normal"
var dusk_warned := false
var weather := "clear"
var buffs: Dictionary = {}
var regen_timer := 0.0
var tools: Dictionary = {"axe": 0, "pickaxe": 0, "hoe": 0, "can": 0, "rod": 0}
var home_level := 1
var selected_seed := "seeds"
var cooking_queue: Dictionary = {}
var progression: Node
var building: Node2D
var village: Node2D
var features: Node2D
var services: Node
var world_depth: Node
var menu_open := ""
var journal_page := 0
var fishing: Dictionary = {}
var tool_cooldown := 0.0
var explore_timer := 0.0
var territory_timer := 0.0
var lair_timer := 0.0
var hud_info_timer := 0.0
var last_walk_position := Vector2.ZERO
var walk_accumulator := 0.0
var night_cache: Area2D
var wildlife_nodes: Dictionary = {}
var crop_root: Node2D
var actors_root: Node2D
var loading := false
var in_main_menu := true
var pause_open := false
var progress_reset := false
var death_restart_delay := 0.0
var world_mode := "standard"
var character_id := "wayfarer"

static var _boot_skip_menu := false
static var _boot_open_tutorial := false
static var _boot_world_mode := "standard"
static var _boot_character_id := "wayfarer"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game")
	get_tree().paused = false
	world_mode = _normalize_world_mode(_boot_world_mode)
	character_id = _normalize_character_id(_boot_character_id)
	_boot_world_mode = "standard"
	_boot_character_id = "wayfarer"
	player = get_node("Player") as UnhingedPlayer
	player.z_index = 2
	arena = get_node("Arena") as Node2D
	hud = HudScene.instantiate() as CanvasLayer
	add_child(hud)
	hud_view = hud.get_node("Display") as Control
	hud_view.call("bind_player", player)
	hud_view.upgrade_selected.connect(_on_upgrade_selected)
	hud_view.craft_selected.connect(_on_craft_selected)
	hud_view.tutorial_closed.connect(_on_tutorial_closed)
	hud_view.menu_selected.connect(_on_menu_selected)
	hud_view.menu_closed.connect(_on_menu_closed)
	hud_view.play_requested.connect(_on_play_requested)
	hud_view.new_game_requested.connect(_on_new_game_requested)
	hud_view.world_setup_selected.connect(_on_world_setup_selected)
	hud_view.pause_requested.connect(_toggle_pause_menu)
	hud_view.resume_requested.connect(_close_pause_menu)
	hud_view.save_requested.connect(_on_manual_save_requested)
	hud_view.keybinds_requested.connect(_toggle_keybinds)
	hud_view.keybinds_closed.connect(_on_keybinds_closed)
	hud_view.reset_requested.connect(_on_reset_requested)
	hud_view.main_menu_requested.connect(_return_to_main_menu)
	hud_view.respawn_requested.connect(_respawn_after_death)
	progression = Node.new()
	progression.name = "Progression"
	progression.set_script(ProgressionScript)
	add_child(progression)
	progression.achievement_unlocked.connect(_on_achievement)
	progression.trial_completed.connect(_on_trial_completed)
	services = Node.new()
	services.name = "Services"
	services.set_script(ServicesScript)
	add_child(services)
	services.call("setup", self)
	world_depth = Node.new()
	world_depth.name = "WorldDepth"
	world_depth.set_script(WorldDepthScript)
	world_depth.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world_depth)
	world_depth.call("setup", self)
	effects = Node2D.new()
	effects.name = "Effects"
	effects.set_script(EffectsScript)
	effects.z_index = 5
	add_child(effects)
	player.died.connect(_on_player_died)
	player.damage_taken.connect(_on_player_damaged)
	player.weapon_unlocked.connect(_on_weapon_unlocked)
	player.weapon_blueprint_found.connect(_on_blueprint_found)
	upgrades = UpgradeCatalog.create_upgrades()
	_spawn_treasures()
	_build_world_life()
	_load_progress()
	last_walk_position = player.global_position
	GameAudio.set_music_state("night" if is_night else "day")
	GameAudio.set_ambience(weather, is_night)
	_update_hud()
	_push_hud_info()
	if _boot_skip_menu:
		_boot_skip_menu = false
		in_main_menu = false
		var want_tut := _boot_open_tutorial
		_boot_open_tutorial = false
		if want_tut and not tutorial_seen:
			tutorial_open = true
			hud_view.call("show_tutorial")
			get_tree().paused = true
		else:
			get_tree().paused = false
	else:
		_open_main_menu()

func _process(delta: float) -> void:
	if death_restart_delay > 0.0:
		death_restart_delay = maxf(0.0, death_restart_delay - delta)
	if get_tree().paused: return
	_tick_cooking(delta)
	_tick_buffs(delta)
	_tick_fishing(delta)
	tool_cooldown = maxf(0.0, tool_cooldown - delta)
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 4.0
		_save_progress()
	_update_day_night(delta)
	_track_exploration(delta)
	_update_territories(delta)
	if map_open: hud_view.call("set_map_player", player.global_position, in_home)
	treasure_prompt_timer -= delta
	if treasure_prompt_timer <= 0.0:
		treasure_prompt_timer = 0.14
		_update_treasure_prompt()
	hud_info_timer -= delta
	if hud_info_timer <= 0.0:
		hud_info_timer = 0.1
		_push_hud_info()
	message_timer = maxf(0.0, message_timer - delta)
	if message_timer <= 0.0 and not in_intermission and not level_choice_open:
		_update_hud()
	if game_over or level_choice_open: return
	if in_intermission:
		intermission_timer -= delta
		if intermission_timer <= 0.0:
			in_intermission = false
			_begin_wave()
		return
	if not is_night or in_home: return
	if remaining_to_spawn > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and _hostile_count() < 10 + mini(6, day_count / 3):
			spawn_timer = maxf(0.22, 0.68 - wave * 0.025)
			_spawn_night_enemy()
			remaining_to_spawn -= 1
	elif _hostile_count() == 0 and night_wave > 0:
		if night_wave < night_waves_total:
			in_intermission = true
			GameAudio.set_music_state("night")
			intermission_timer = 5.0
			message_timer = 4.0
			_update_hud("%s CLEAR! CATCH YOUR BREATH" % _wave_name().to_upper())
		elif night_wave == night_waves_total:
			night_wave += 1
			GameAudio.set_music_state("night")
			message_timer = 4.0
			_update_hud("THE NIGHT GOES QUIET... FOR NOW")

func _hostile_count() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and not enemy.get("territory"): count += 1
	return count

# ---------------------------------------------------------------------------
# Waves, nights and threat
# ---------------------------------------------------------------------------
func _threat() -> int:
	return day_count + maxi(0, night_wave - 1) + (2 if night_kind == "blood" else 0)

func _normalize_world_mode(value: String) -> String:
	return value if value in WORLD_MODES else "standard"

func _normalize_character_id(value: String) -> String:
	return value if CHARACTER_PROFILES.has(value) else "wayfarer"

func _apply_starting_character() -> void:
	var profile: Dictionary = CHARACTER_PROFILES.get(character_id, CHARACTER_PROFILES["wayfarer"])
	player.max_health = int(profile.get("max_health", 10))
	player.health = player.max_health
	player.move_speed_bonus = float(profile.get("move_speed_bonus", 0.0))
	player.pickup_radius_bonus = float(profile.get("pickup_radius_bonus", 0.0))
	for tool in ["axe", "pickaxe", "hoe", "can", "rod"]:
		tools[tool] = int(profile.get(tool, 0))
	player.health_changed.emit(player.health, player.max_health)

func _begin_wave() -> void:
	night_wave += 1
	GameAudio.set_music_state("combat")
	wave = _threat()
	remaining_to_spawn = _wave_spawn_count(wave)
	spawn_timer = 0.15
	message_timer = 2.1
	_update_hud("%s - HERE THEY COME" % _wave_name().to_upper())

func _wave_spawn_count(threat_level: int) -> int:
	var standard_count := 5 + threat_level * 2 + (6 if night_kind == "blood" else 0)
	match world_mode:
		"relaxed":
			return maxi(3, roundi(standard_count * 0.7))
		"veteran":
			return roundi(standard_count * 1.25)
	return standard_count

func _elite_chance_for_night() -> float:
	var chance := minf(0.35, 0.025 * day_count) * (3.0 if night_kind == "blood" else 1.0)
	match world_mode:
		"relaxed":
			return minf(0.2, chance * 0.5)
		"veteran":
			return minf(0.55, chance * 1.25)
	return minf(0.45, chance)

func _start_night() -> void:
	is_night = true
	GameAudio.set_music_state("night")
	GameAudio.set_ambience(weather, true)
	day_clock = 0.0
	night_wave = 0
	night_waves_total = mini(6, 2 + day_count / 3)
	match night_kind:
		"quiet": night_waves_total = 0
		"starfall", "prowler": night_waves_total = 1
	if night_kind != "quiet": _begin_wave()
	match night_kind:
		"quiet":
			_update_hud("A QUIET NIGHT - NOTHING HUNTS. THE FISH ARE RESTLESS")
			message_timer = 4.0
		"starfall":
			for i in 6:
				var shard := Node2D.new()
				shard.set_script(ResourceNodeScript)
				shard.call("configure", "star_shard")
				shard.global_position = _random_open_point(player.global_position, 260.0, 820.0)
				shard.add_to_group("night_temporary")
				add_child(shard)
			_update_hud("STARFALL! CRYSTAL SHARDS LANDED NEARBY - GONE BY DAWN")
			message_timer = 4.0
		"prowler":
			var prowler := spawn_enemy_type("stalker", _random_open_point(player.global_position, 700.0, 1000.0), true)
			if prowler != null:
				prowler.call("make_elite")
				prowler.set_meta("prowler", true)
				prowler.add_to_group("night_temporary")
			_update_hud("SOMETHING BIG IS HUNTING TONIGHT - IT PAYS IN MOONSTONE")
			message_timer = 4.0
		"boss":
			var boss_id := _tonights_boss()
			if not boss_id.is_empty():
				summon_boss(boss_id, player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 460.0)
		"blood":
			_update_hud("BLOOD MOON! ELITES PROWL - DOUBLE REWARDS")
			message_timer = 4.0
		"wisp":
			for i in 7:
				var wisp := Node2D.new()
				wisp.set_script(WispScript)
				wisp.global_position = _random_open_point(player.global_position, 300.0, 900.0)
				actors_root.add_child(wisp)
			_update_hud("LANTERN WISPS DRIFT IN THE DARK - CATCH THEM!")
			message_timer = 4.0
	_spawn_night_cache()
	if is_instance_valid(hud_view): hud_view.call("show_banner", "NIGHT %d" % day_count, _night_description())

func _night_description() -> String:
	match night_kind:
		"boss": return "%s RISES TONIGHT" % BossScript.NAMES.get(_tonights_boss(), "SOMETHING")
		"blood": return "BLOOD MOON - ELITES AND DOUBLE LOOT"
		"wisp": return "WISP NIGHT - CATCH LANTERN WISPS FOR MOONSTONE"
		"quiet": return "A QUIET NIGHT - NO WAVES, RARE FISH BITE"
		"starfall": return "STARFALL - CRYSTALS FALL, ONE WAVE"
		"prowler": return "A PROWLER HUNTS - ONE WAVE AND A BIG ELITE"
	return "SURVIVE %d WAVES - A MOONLIT CACHE APPEARED" % night_waves_total

func _tonights_boss() -> String:
	if day_count % 10 == 0 and not progression.call("is_defeated", "hollow_king"): return "hollow_king"
	if day_count % 5 == 0 and not progression.call("is_defeated", "gobblegloom"): return "gobblegloom"
	if day_count % 10 == 0 and day_count >= 15: return "hollow_king" if (day_count / 10) % 2 == 0 else "gobblegloom"
	return ""

func forecast_night(day: int) -> String:
	var saved := day_count
	day_count = day
	var boss_name := str(BossScript.NAMES.get(_tonights_boss(), "boss"))
	day_count = saved
	var kind := _night_kind_for(day)
	match kind:
		"boss": return "boss: " + boss_name
		"blood": return "blood moon"
		"wisp": return "lantern wisps"
		"quiet": return "peaceful"
		"starfall": return "starfall"
		"prowler": return "prowler"
	return "waves"

func _world_seed() -> int:
	return int(world_depth.get("world_seed")) if is_instance_valid(world_depth) else 0

## Each world rolls its own sequence of nights; a stranger world rolls stranger nights.
func _night_kind_for(day: int) -> String:
	var saved := day_count
	day_count = day
	var boss := _tonights_boss()
	day_count = saved
	if not boss.is_empty(): return "boss"
	if day % 6 == 0: return "blood"
	if day <= 1: return "normal"
	var level := int(world_depth.call("factor_level")) if is_instance_valid(world_depth) else 1
	var weights := {"normal": 5.0, "quiet": maxf(0.6, 2.4 - 0.35 * level), "wisp": 1.6, "starfall": 0.3 + 0.35 * level, "prowler": 0.2 + 0.4 * level}
	var rng := RandomNumberGenerator.new()
	rng.seed = _world_seed() * 7 + day * 7919 + 101
	var total := 0.0
	for k in weights: total += float(weights[k])
	var pick := rng.randf_range(0.0, total)
	for k in weights:
		pick -= float(weights[k])
		if pick <= 0.0: return str(k)
	return "normal"

func _plan_night() -> void:
	night_kind = _night_kind_for(day_count)

func _spawn_night_enemy() -> void:
	var type_name := _pick_enemy_type()
	var enemy := spawn_enemy_type(type_name, _pick_spawn_position())
	if enemy == null: return
	var elite_chance := _elite_chance_for_night()
	if day_count >= 2 and randf() < elite_chance: enemy.call("make_elite")

func _build_world_life() -> void:
	atmosphere = CanvasModulate.new()
	atmosphere.color = Color("fff4d8")
	atmosphere.z_index = -5
	add_child(atmosphere)
	outdoor_nodes.append(atmosphere)
	var river := RiverScene.instantiate()
	river.scale = WORLD_SCALE
	river.z_index = -3
	add_child(river)
	outdoor_nodes.append(river)
	for spec in POND_SPECS:
		var pond := WaterScene.instantiate()
		pond.position = _world_point(spec.at)
		pond.scale = WORLD_SCALE
		pond.call("configure", spec.radius)
		pond.z_index = -2
		add_child(pond)
		outdoor_nodes.append(pond)
	features = Node2D.new()
	features.name = "WorldFeatures"
	features.set_script(FeaturesScript)
	add_child(features)
	outdoor_nodes.append(features)
	features.call("set_atmosphere", _season(), weather)
	village = Node2D.new()
	village.name = "Village"
	village.set_script(VillageScript)
	village.position = Biomes.poi_world("village")
	add_child(village)
	outdoor_nodes.append(village)
	building = Node2D.new()
	building.name = "Building"
	building.set_script(BuildingScript)
	add_child(building)
	outdoor_nodes.append(building)
	crop_root = Node2D.new()
	crop_root.name = "Farm"
	add_child(crop_root)
	outdoor_nodes.append(crop_root)
	home = HomeScene.instantiate()
	home.position = _world_point(Vector2(1440, 960))
	add_child(home)
	outdoor_nodes.append(home)
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	outdoor_nodes.append(actors_root)
	var zones: Array[Rect2] = [Rect2(home.position - Vector2(170, 110), Vector2(340, 240)), Rect2(village.position - Vector2(270, 210), Vector2(540, 400))]
	for id in ["ruins_altar", "moonwell", "abandoned_cabin", "watchtower", "old_mine", "glass_dunes", "tumblepeak", "snowbell_lake", "bellcap_grove", "skyfall_spire"]:
		zones.append(Rect2(Biomes.poi_world(id) - Vector2(90, 110), Vector2(180, 200)))
	building.call("setup", self, zones)
	village.call("spawn_villagers", actors_root)
	hud_view.call("set_inventory", inventory)
	hud_view.call("set_map_player", player.global_position, false)
	player.global_position = _world_point(Vector2(1440, 1010))
	for at in [Vector2(1290, 1190), Vector2(1360, 1190), Vector2(1430, 1190), Vector2(1500, 1190), Vector2(1570, 1190)]:
		_create_plot(BuildingScript.cell_center(BuildingScript.world_to_cell(_world_point(at))))
	_spawn_wildlife()

func _create_plot(at: Vector2) -> Node2D:
	var crop := CropScene.instantiate()
	crop.position = at
	crop_root.add_child(crop)
	crop.set("day_state", self)
	building.call("register_plot", crop)
	return crop

func _spawn_wildlife() -> void:
	for i in WILDLIFE_SPECS.size():
		_spawn_animal(i)

func _spawn_animal(index: int) -> void:
	if wildlife_nodes.has(index) and is_instance_valid(wildlife_nodes[index]): return
	var spec: Dictionary = WILDLIFE_SPECS[index]
	var animal := AnimalScene.instantiate()
	animal.call("configure", spec.kind)
	animal.position = _world_point(spec.at)
	actors_root.add_child(animal)
	animal.meat_dropped.connect(_on_meat_dropped.bind(str(spec.kind), animal))
	wildlife_nodes[index] = animal
	if in_home: animal.visible = false

func _update_day_night(delta: float) -> void:
	day_clock += delta
	var phase_length := NIGHT_SECONDS if is_night else DAY_SECONDS
	var phase := clampf(day_clock / phase_length, 0.0, 1.0)
	var blend := 0.0
	if is_night:
		blend = 1.0 - smoothstep(0.85, 1.0, phase)
	else:
		blend = smoothstep(0.78, 1.0, phase)
	var night_color := Color("777cbd") if night_kind != "blood" else Color("b0667a")
	if is_night and night_kind == "boss": night_color = Color("6a5f9e")
	if is_instance_valid(atmosphere):
		var season_colors := [Color("fff4d8"), Color("fff0cc"), Color("f0d7b4"), Color("dce6f3")]
		var day_color: Color = season_colors[_season()]
		if weather == "rain": day_color = day_color.lerp(Color("bfc8d7"), 0.34)
		elif weather == "snow": day_color = day_color.lerp(Color("e5edf7"), 0.2)
		if weather == "rain": night_color = night_color.lerp(Color("666d85"), 0.16)
		elif weather == "snow": night_color = night_color.lerp(Color("9aaaca"), 0.2)
		atmosphere.color = day_color.lerp(night_color, blend) if not in_home else Color("fff4d8")
	if not is_night and not dusk_warned and phase >= DUSK_WARNING:
		dusk_warned = true
		_update_hud("DUSK - NIGHT FALLS IN %d SECONDS. GET READY!" % int(DAY_SECONDS * (1.0 - DUSK_WARNING)))
		message_timer = 4.5
		if night_kind != "normal" and is_instance_valid(hud_view): hud_view.call("show_banner", "TONIGHT", _night_description())
	if day_clock < phase_length: return
	if is_night:
		_dawn()
	else:
		_start_night()

func _dawn() -> void:
	is_night = false
	GameAudio.set_music_state("day")
	day_clock = 0.0
	dusk_warned = false
	var boss_fled := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_in_group("bosses"): boss_fled = true
		if not enemy.get("territory") or enemy.is_in_group("bosses"): enemy.queue_free()
	for wisp in get_tree().get_nodes_in_group("wisps"): wisp.queue_free()
	for temp in get_tree().get_nodes_in_group("night_temporary"): temp.queue_free()
	var was_quiet := night_kind == "quiet"
	if is_instance_valid(night_cache):
		night_cache.queue_free()
		night_cache = null
	if is_instance_valid(features):
		features.call("set_atmosphere", _season(), weather)
	remaining_to_spawn = 0
	in_intermission = false
	night_wave = 0
	progression.call("add_stat", "nights_survived")
	day_count += 1
	progression.call("add_stat", "days_survived")
	var apiaries: Array = building.call("structures_of_kind", "apiary") if is_instance_valid(building) else []
	if apiaries.size() > 0:
		add_inventory("honey", apiaries.size() * 2, false)
		toast("APIARY HARVEST: +%d HONEY" % (apiaries.size() * 2), 3.0)
	var pens: Array = building.call("structures_of_kind", "animal_pen") if is_instance_valid(building) else []
	if pens.size() > 0:
		add_inventory("hide", pens.size(), false)
	var old_season := _season_for(day_count - 1)
	_roll_weather()
	_regenerate_world()
	_advance_crops()
	if was_quiet:
		for crop in get_tree().get_nodes_in_group("crops"):
			if bool(crop.get("planted")): crop.set("watered", true)
		toast("THE QUIET NIGHT LEFT DEW ON YOUR FIELDS - CROPS WATERED", 3.0)
	for i in WILDLIFE_SPECS.size(): _spawn_animal(i)
	if is_instance_valid(world_depth):
		world_depth.call("on_new_day", day_count)
	services.call("on_new_day", day_count)
	_plan_night()
	wave = day_count
	var status := "SUNRISE - DAY %d. CREATURES FLEE; GATHERABLES REGROWN" % day_count
	if boss_fled: status = "SUNRISE - THE BOSS RETREATS INTO THE DARK"
	if _season() != old_season:
		hud_view.call("show_banner", ItemDB.SEASONS[_season()], "A NEW SEASON - OUT-OF-SEASON CROPS WITHER")
	elif night_kind != "normal":
		hud_view.call("show_banner", "DAY %d" % day_count, "TONIGHT: " + _night_description())
	_update_hud(status)
	message_timer = 4.0
	_save_progress()

func _season() -> int:
	return _season_for(day_count)

func _season_for(day: int) -> int:
	return int((day - 1) / DAYS_PER_SEASON) % 4

func _roll_weather() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = day_count * 92821 + 17 + _world_seed() * 31
	var roll := rng.randf()
	if _season() == 3: weather = "snow" if roll < 0.35 else "clear"
	else: weather = "rain" if roll < (0.3 if _season() == 0 else 0.18) else "clear"
	GameAudio.set_ambience(weather, is_night)
	if is_instance_valid(features):
		features.call("set_atmosphere", _season(), weather)

func get_hour() -> float:
	if is_night: return fposmod(19.0 + day_clock / NIGHT_SECONDS * 11.0, 24.0)
	return 6.0 + day_clock / DAY_SECONDS * 13.0

func _clock_text() -> String:
	var hour := get_hour()
	var h := int(hour)
	var m := int((hour - h) * 60.0) / 10 * 10
	return "%02d:%02d" % [h, m]

func _on_blueprint_found(name: String, rarity: String) -> void:
	_update_hud("%s BLUEPRINT - %s: CRAFT AT HOME" % [rarity, name])
	message_timer = 4.0

func _on_meat_dropped(amount: int, at: Vector2, kind: String = "chicken", animal: Node = null) -> void:
	if kind in ["rock_mimic", "snatchling"]:
		var loot: Dictionary = animal.call("special_loot") if is_instance_valid(animal) else {}
		var parts: Array[String] = []
		for item in loot:
			if int(loot[item]) <= 0: continue
			add_inventory(str(item), int(loot[item]), false)
			parts.append("+%d %s" % [int(loot[item]), ItemDB.item_name(str(item))])
		spawn_burst(at, Color("ffd96b"), 9)
		toast(("CAUGHT IT! " + "  ".join(parts)) if not parts.is_empty() else "CAUGHT IT!", 2.6)
		if is_instance_valid(world_depth): world_depth.call("change_factor", 1.5, "ODD CREATURES TAKE NOTICE", false)
		return
	add_inventory("raw_meat", amount)
	if kind == "chicken": add_inventory("feather", randi_range(1, 2), false)
	else: add_inventory("hide", randi_range(1, 2), false)
	spawn_burst(at, Color("ff986f"), 9)
	_update_hud("RAW MEAT +%d - COOK IT IN A KITCHEN" % amount)

func _near_water(radius: float = 75.0, point: Vector2 = Vector2.INF) -> Node:
	var at := player.global_position if point == Vector2.INF else point
	for water in get_tree().get_nodes_in_group("water_sources"):
		if water.call("distance_to", at) < radius: return water
	return null

func is_player_sheltered() -> bool:
	return in_home

func _wave_name() -> String:
	if is_night:
		return "NIGHT %d WAVE %d" % [day_count, night_wave]
	return "DAY %d" % day_count

func _world_point(base_point: Vector2) -> Vector2:
	return base_point * WORLD_SCALE

func add_inventory(item: String, amount: int, announce: bool = true) -> void:
	if amount <= 0: return
	if item.begins_with("tool:") or item.begins_with("armor:"):
		_grant_output(item, 1)
		return
	inventory[item] = int(inventory.get(item, 0)) + amount
	if is_instance_valid(progression):
		progression.call("mark_seen", item)
		if item == "coins": progression.call("add_stat", "coins_earned", amount)
	if is_instance_valid(hud_view): hud_view.call("set_inventory", inventory)
	if announce:
		_update_hud("+%d %s STORED" % [amount, ItemDB.item_name(item)])
		message_timer = 2.0
	if not loading: _save_progress()

func remove_inventory(item: String, amount: int) -> bool:
	if int(inventory.get(item, 0)) < amount: return false
	inventory[item] = int(inventory.get(item, 0)) - amount
	if int(inventory[item]) <= 0 and item not in ["wood", "stone", "seeds", "raw_meat", "cooked_meat", "scrap", "crystals", "coins"]:
		inventory.erase(item)
	if is_instance_valid(hud_view): hud_view.call("set_inventory", inventory)
	return true

func count(item: String) -> int:
	return int(inventory.get(item, 0))

func toast(text: String, seconds: float = 2.4) -> void:
	_update_hud(text)
	message_timer = seconds

# ---------------------------------------------------------------------------
# Interaction (E) and stations
# ---------------------------------------------------------------------------
func _nearest_station() -> Node2D:
	var nearest: Node2D
	var best := 90.0
	for station in get_tree().get_nodes_in_group("stations"):
		if not station.is_visible_in_tree(): continue
		var distance: float = station.global_position.distance_to(player.global_position)
		if distance < best:
			best = distance
			nearest = station
	return nearest

func _nearest_villager(radius: float = 64.0) -> Node2D:
	var nearest: Node2D
	var best := radius
	for villager in get_tree().get_nodes_in_group("villagers"):
		if not villager.call("can_talk") or in_home: continue
		var distance: float = villager.global_position.distance_to(player.global_position)
		if distance < best:
			best = distance
			nearest = villager
	return nearest

func _nearest_crop(point: Vector2, radius: float) -> Node2D:
	var nearest: Node2D
	var best := radius
	for crop in get_tree().get_nodes_in_group("crops"):
		var distance: float = crop.global_position.distance_to(point)
		if distance < best:
			best = distance
			nearest = crop
	return nearest

func _interact() -> void:
	var villager := _nearest_villager()
	if villager:
		villager.call("play_interaction", player.global_position)
		services.call("open_npc", villager.npc_id)
		return
	if not in_home and player.global_position.distance_to(Biomes.poi_world("ruins_altar")) < 130.0:
		_use_altar()
		return
	var station := _nearest_station()
	if station and station.global_position.distance_to(player.global_position) < 70.0:
		_use_station(station)
		return
	var nearest_crop := _nearest_crop(player.global_position, 62.0)
	if nearest_crop and not in_home:
		_work_crop(nearest_crop)
		return
	if _near_water() and not in_home:
		if player.health < player.max_health:
			player.heal(1)
			_update_hud("FRESH WATER - YOU FEEL RESTORED")
		else:
			_update_hud("FRESH WATER - ALREADY FEELING FINE")
		message_timer = 2.0
		return
	if not station: return
	_use_station(station)

func _use_station(station: Node2D) -> void:
	match station.get_meta("kind"):
		&"door": _toggle_home()
		&"bed": _sleep()
		&"travelling_merchant":
			world_depth.call("open_merchant")
		&"secret_mechanism":
			world_depth.call("try_secret_puzzle", str(station.get_meta("secret_id", "")))
		&"giant_chicken":
			world_depth.call("interact_giant_chicken")
		&"gloop":
			world_depth.call("interact_gloop")
		&"walking_tree":
			world_depth.call("interact_walking_tree")
		&"shop_snail":
			world_depth.call("interact_snail_shop")
		&"oddity_site":
			world_depth.call("interact_oddity")
		&"stove", &"cooker":
			if cooker_built: open_crafting("kitchen")
			else: toast("CRAFT A STONE COOKER AT THE WORKBENCH FIRST")
		&"kitchen": open_crafting("kitchen")
		&"bench": _show_craft_panel()
		&"forge": open_crafting("forge")
		&"anvil": open_crafting("anvil")
		&"chest":
			var structure: Node2D = station.get_meta("structure")
			services.call("open_storage", structure)
		&"home_chest": services.call("open_storage", null)
		&"structure_door":
			var door: Node2D = station.get_meta("structure")
			toast("DOOR OPENED" if door.call("toggle_door") else "DOOR CLOSED", 1.2)
			_save_progress()

func _sleep() -> void:
	if not is_night:
		day_clock = DAY_SECONDS * DUSK_WARNING
		dusk_warned = false
		toast("YOU NAP UNTIL DUSK - NIGHT IS COMING")
	else:
		if not get_tree().get_nodes_in_group("bosses").is_empty():
			toast("YOU CAN'T SLEEP WITH A BOSS ROAMING OUTSIDE!")
			return
		player.heal(player.max_health)
		_dawn()
		_update_hud("YOU WAKE UP RESTED - DAY %d" % day_count)
	_save_progress()

func _use_altar() -> void:
	if not get_tree().get_nodes_in_group("bosses").is_empty():
		toast("A BOSS IS ALREADY AWAKE!")
		return
	if count("relic_shard") < 5:
		toast("THE HOLLOW ALTAR HUNGERS - OFFER 5 RELIC SHARDS (%d/5)" % count("relic_shard"), 3.0)
		return
	remove_inventory("relic_shard", 5)
	summon_boss("hollow_king", Biomes.poi_world("ruins_altar") + Vector2(0, -150))
	toast("THE HOLLOW KING AWAKENS!", 3.5)

func _toggle_home() -> void:
	if not in_home:
		_cancel_fishing()
		_set_build_mode(false)
		outside_position = player.global_position
		in_home = true
		GameAudio.set_ambience("indoor", false)
		for node in outdoor_nodes:
			if is_instance_valid(node): node.visible = false
		arena.visible = false
		for group in ["treasures", "wildlife", "gatherables", "enemies"]:
			for node in get_tree().get_nodes_in_group(group): node.visible = false
		interior = HomeInteriorScene.instantiate()
		interior.position = Vector2(5000,5000)
		add_child(interior)
		interior.call("set_home_level", home_level)
		if cooking_timer > 0.0:
			interior.call("start_cooking", cooking_timer)
		player.z_index = 2
		player.global_position = Vector2(5000,5000)
		var camera := player.get_node("Camera2D") as Camera2D
		camera.limit_left = 4530
		camera.limit_top = 4735
		camera.limit_right = 5470
		camera.limit_bottom = 5265
		camera.position_smoothing_enabled = false
		camera.reset_smoothing()
		camera.position_smoothing_enabled = true
		camera.force_update_scroll()
		_update_hud("HOME - COZY, SAFE, AND ROOMY INSIDE")
	else:
		in_home = false
		GameAudio.set_ambience(weather, is_night)
		if is_instance_valid(interior): interior.queue_free()
		for node in outdoor_nodes:
			if is_instance_valid(node): node.visible = true
		arena.visible = true
		for group in ["treasures", "wildlife", "gatherables", "enemies"]:
			for node in get_tree().get_nodes_in_group(group): node.visible = true
		player.global_position = outside_position
		player.z_index = 2
		var camera := player.get_node("Camera2D") as Camera2D
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(WORLD_SIZE.x)
		camera.limit_bottom = int(WORLD_SIZE.y)
		camera.position_smoothing_enabled = false
		camera.reset_smoothing()
		camera.position_smoothing_enabled = true
		camera.force_update_scroll()
		_update_hud("BACK OUTSIDE - E TO RETURN HOME")
	_save_progress()

# ---------------------------------------------------------------------------
# Crafting
# ---------------------------------------------------------------------------
func _show_craft_panel() -> void:
	open_crafting("workbench")

func recipe_hidden(recipe: Dictionary) -> bool:
	var out := str(recipe.out)
	var parts := out.split(":")
	match parts[0]:
		"tool": return int(tools.get(parts[1], 0)) >= int(parts[2])
		"armor": return player.armor_tier >= int(parts[1])
		"weapon": return _weapon_owned(StringName(parts[1]))
		"home": return home_level >= int(parts[1])
		"special":
			if parts[1] == "cooker": return cooker_built
	return false

func _weapon_owned(weapon_id: StringName) -> bool:
	var list: Array = player.weapons.get("weapons")
	for i in list.size():
		if list[i].id == weapon_id: return bool(player.weapons.get("unlocked")[i])
	return false

func can_afford(costs: Dictionary) -> bool:
	for item in costs.keys():
		if count(str(item)) < int(costs[item]): return false
	return true

func cost_text(costs: Dictionary) -> String:
	var parts: Array = []
	for item in costs.keys():
		parts.append("%d %s (%d)" % [int(costs[item]), ItemDB.item_name(str(item)), count(str(item))])
	return " + ".join(parts)

func _output_name(out: String, qty: int) -> String:
	var parts := out.split(":")
	match parts[0]:
		"tool": return ItemDB.tool_name(parts[1], int(parts[2]))
		"armor": return ItemDB.tool_name("armor", int(parts[1]))
		"weapon":
			var list: Array = player.weapons.get("weapons")
			for data in list:
				if str(data.id) == parts[1]: return data.display_name
			return parts[1].to_upper()
		"home": return "COTTAGE EXTENSION" if parts[1] == "2" else "GRAND HALL"
		"special":
			match parts[1]:
				"cooker": return "STONE COOKER"
				"ammo": return "AMMO PACK (+30 ALL GUNS)"
				"summon_gobblegloom": return "GLOOM BAIT (SUMMON BOSS)"
	return ("%s x%d" % [ItemDB.item_name(out), qty]) if qty > 1 else ItemDB.item_name(out)

func open_crafting(station: String) -> void:
	var rows: Array = []
	if station == "workbench":
		var choices: Array[Dictionary] = player.weapons.call("craft_options", count("scrap"), count("crystals"))
		for choice in choices:
			rows.append({"id": "bp:" + str(choice.id), "name": str(choice.name), "tag": str(choice.rarity), "detail": "%d SCRAP + %d CRYSTALS" % [int(choice.scrap), int(choice.crystals)], "ready": bool(choice.ready)})
	var locked: Array = []
	for recipe in RecipeDB.for_station(station):
		if recipe_hidden(recipe): continue
		var unlocked: bool = progression.call("unlock_met", str(recipe.unlock), home_level, day_count)
		if unlocked:
			rows.append({"id": str(recipe.id), "name": _output_name(str(recipe.out), int(recipe.qty)), "tag": "READY" if can_afford(recipe.in) else "", "detail": cost_text(recipe.in), "ready": can_afford(recipe.in)})
		else:
			locked.append({"id": "locked", "name": "??? LOCKED RECIPE", "tag": "LOCKED", "detail": RecipeDB.describe_unlock(str(recipe.unlock)), "ready": false})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bool(a.ready) and not bool(b.ready))
	rows.append_array(locked.slice(0, 4))
	var title: String = RecipeDB.STATIONS[station]
	if station == "kitchen" and cooking_timer > 0.0: title += "  -  COOKING..."
	_open_menu("craft:" + station, title, "SCRAP %d   CRYSTALS %d   COINS %d" % [count("scrap"), count("crystals"), count("coins")], rows, "CLICK TO CRAFT  -  ESC TO CLOSE")

func craft_recipe(recipe_id: String) -> bool:
	var recipe := RecipeDB.find(recipe_id)
	if recipe.is_empty() or recipe_hidden(recipe): return false
	if not progression.call("unlock_met", str(recipe.unlock), home_level, day_count): return false
	if not can_afford(recipe.in):
		toast("NOT ENOUGH MATERIALS")
		return false
	for item in recipe.in.keys(): remove_inventory(str(item), int(recipe.in[item]))
	progression.call("add_stat", "items_crafted")
	if recipe.station == "kitchen":
		var out_id := str(recipe.out)
		cooking_queue[out_id] = int(cooking_queue.get(out_id, 0)) + int(recipe.qty)
		pending_meals += int(recipe.qty)
		cooking_timer += COOKING_SECONDS
		if is_instance_valid(interior): interior.call("start_cooking", cooking_timer)
		toast("COOKING %s..." % _output_name(out_id, int(recipe.qty)), COOKING_SECONDS)
	else:
		_grant_output(str(recipe.out), int(recipe.qty))
	GameAudio.play_sfx(&"craft")
	_save_progress()
	return true

func _grant_output(out: String, qty: int) -> void:
	var parts := out.split(":")
	match parts[0]:
		"tool":
			tools[parts[1]] = maxi(int(tools.get(parts[1], 0)), int(parts[2]))
			toast("CRAFTED " + ItemDB.tool_name(parts[1], int(parts[2])))
		"armor":
			if int(parts[1]) > player.armor_tier: player.set_armor(int(parts[1]))
			toast("EQUIPPED " + ItemDB.tool_name("armor", int(parts[1])))
		"weapon":
			player.weapons.call("unlock_id", StringName(parts[1]))
		"home":
			home_level = maxi(home_level, int(parts[1]))
			home.call("set_home_level", home_level)
			if is_instance_valid(interior):
				interior.queue_free()
				interior = HomeInteriorScene.instantiate()
				interior.position = Vector2(5000, 5000)
				add_child(interior)
				interior.call("set_home_level", home_level)
			hud_view.call("show_banner", "HOME UPGRADED", _output_name(out, 1))
		"special":
			match parts[1]:
				"cooker":
					cooker_built = true
					toast("COOKER BUILT - USE THE HEARTH TO COOK")
				"ammo":
					player.weapons.call("add_ammo", 30)
					toast("AMMO RESTOCKED")
				"summon_gobblegloom":
					if in_home:
						add_inventory("bog_moss", 5, false)
						toast("USE GLOOM BAIT OUTSIDE")
					else:
						summon_boss("gobblegloom", player.global_position + Vector2(0, -380))
						toast("GOBBLEGLOOM SMELLS THE BAIT!")
		_:
			add_inventory(out, qty, false)
			toast("CRAFTED " + _output_name(out, qty))

func _on_craft_selected(weapon_id: StringName) -> void:
	# Legacy workbench signal path (blueprint weapons, sword, cooker, seeds).
	var id := str(weapon_id)
	match id:
		"craft_sword", "craft_cooker": craft_recipe(id)
		"craft_seeds": craft_recipe("seed_turnip")
		_:
			var result: Dictionary = player.weapons.call("craft_weapon", weapon_id, count("scrap"), count("crystals"))
			if not result.is_empty():
				remove_inventory("scrap", int(result.scrap))
				remove_inventory("crystals", int(result.crystals))
				progression.call("add_stat", "items_crafted")
				_update_hud("CRAFTED %s" % player.weapons.get("weapons")[player.weapons.get("weapon_index")].display_name)
	hud_view.call("set_inventory", inventory)
	_save_progress()

func _tick_cooking(delta: float) -> void:
	if cooking_timer <= 0.0: return
	cooking_timer = maxf(0.0, cooking_timer - delta)
	if cooking_timer > 0.0 or pending_meals <= 0: return
	var cooked := pending_meals
	pending_meals = 0
	for item in cooking_queue.keys():
		add_inventory(str(item), int(cooking_queue[item]), false)
	progression.call("add_stat", "meals_cooked", cooked)
	cooking_queue.clear()
	if is_instance_valid(hud_view): hud_view.call("set_inventory", inventory)
	_update_hud("COOKED %d MEALS - PRESS F TO EAT" % cooked)
	message_timer = 2.5
	_save_progress()

# ---------------------------------------------------------------------------
# Food and buffs
# ---------------------------------------------------------------------------
func open_food_menu() -> void:
	var rows: Array = []
	for id in ItemDB.sorted_ids(inventory):
		if not ItemDB.is_food(id): continue
		var def: Dictionary = ItemDB.ITEMS[id]
		var detail := "HEALS %.1f HEARTS" % (float(def.heal) / 2.0)
		if def.has("buffs"): detail += "  +  " + ", ".join(def.buffs).to_upper() + " %ds" % int(def.time)
		rows.append({"id": id, "name": "%s x%d" % [ItemDB.item_name(id), count(id)], "tag": "FOOD", "detail": detail, "ready": true})
	if rows.is_empty():
		if count("raw_meat") > 0: toast("RAW MEAT ISN'T SAFE TO EAT - COOK IT FIRST")
		else: toast("NO FOOD YET - HUNT, FISH, FORAGE OR GROW CROPS")
		return
	_open_menu("eat", "EAT SOMETHING", "FOOD HEALS AND GIVES TEMPORARY BUFFS", rows, "CLICK TO EAT  -  ESC TO CLOSE")

func eat(id: String) -> bool:
	if not ItemDB.is_food(id) or count(id) <= 0: return false
	remove_inventory(id, 1)
	var def: Dictionary = ItemDB.ITEMS[id]
	player.heal(int(def.heal))
	if def.has("buffs"):
		for buff in def.buffs: add_buff(str(buff), float(def.time))
	toast("THAT HIT THE SPOT - " + ItemDB.item_name(id))
	_save_progress()
	return true

func add_buff(buff: String, seconds: float) -> void:
	buffs[buff] = maxf(float(buffs.get(buff, 0.0)), seconds)
	_apply_buffs()

func _tick_buffs(delta: float) -> void:
	if buffs.is_empty(): return
	for key in buffs.keys():
		buffs[key] = float(buffs[key]) - delta
		if buffs[key] <= 0.0: buffs.erase(key)
	if buffs.has("regen"):
		regen_timer -= delta
		if regen_timer <= 0.0:
			regen_timer = 6.0
			if player.health < player.max_health: player.heal(1)
	_apply_buffs()

func _apply_buffs() -> void:
	player.buff_speed = 0.22 if buffs.has("speed") else 0.0
	player.buff_damage = 1 if buffs.has("combat") else 0
	player.buff_crit = 0.12 if buffs.has("combat") else 0.0

# ---------------------------------------------------------------------------
# Gathering tools, farming and fishing (right mouse)
# ---------------------------------------------------------------------------
func resolve_gather_power(node: Node2D, power: int) -> int:
	var tool: String = node.call("required_tool")
	var tier: int = node.call("required_tier")
	var owned := int(tools.get(tool, 0)) if tool != "hand" else 9
	if owned < tier:
		toast("NEEDS A %s" % ItemDB.tool_name(tool, tier), 1.8)
		return 0
	var final := power
	if tool != "hand" and owned > 0: final = maxi(power, 2 + owned * 2)
	if buffs.has("gather"): final *= 2
	return final

func on_gatherable_broken(node: Node2D) -> void:
	var spec: Dictionary = node.call("spec")
	var bonus := 1 if buffs.has("gather") else 0
	var gained: Array = []
	for item in spec.drops.keys():
		var r: Array = spec.drops[item]
		var qty := randi_range(int(r[0]), int(r[1])) + (bonus if int(r[1]) > 0 else 0)
		if qty > 0:
			add_inventory(str(item), qty, false)
			gained.append("+%d %s" % [qty, ItemDB.item_name(str(item))])
	for item in spec.extra.keys():
		if randf() < float(spec.extra[item]):
			var qty := 1 + bonus
			add_inventory(str(item), qty, false)
			gained.append("+%d %s" % [qty, ItemDB.item_name(str(item))])
	progression.call("add_stat", str(spec.stat))
	toast("  ".join(gained) if not gained.is_empty() else "NOTHING USEFUL", 1.8)

func _use_tool() -> void:
	if tool_cooldown > 0.0 or in_home: return
	var mouse := player.get_global_mouse_position()
	var aim := (mouse - player.global_position)
	if aim.length_squared() < 1.0: aim = player.facing
	# 1. Crops / soil under the cursor.
	var crop := _nearest_crop(mouse, 26.0)
	if crop and crop.global_position.distance_to(player.global_position) < TOOL_REACH:
		tool_cooldown = 0.25
		_work_crop(crop)
		return
	# 2. A gatherable near the cursor.
	var target: Node2D
	var best := 62.0
	for node in get_tree().get_nodes_in_group("gatherables"):
		if node.get("broken"): continue
		var d: float = node.global_position.distance_to(mouse)
		if d < best and node.global_position.distance_to(player.global_position) < TOOL_REACH:
			best = d
			target = node
	if target:
		var tool: String = target.call("required_tool")
		tool_cooldown = 0.3
		player.show_tool_swing(aim, tool if int(tools.get(tool, 0)) > 0 else "hand")
		target.call("hit", 2 + player.total_damage_bonus())
		var gather_sound: StringName = &"chop" if tool == "axe" else (&"mine" if tool == "pickaxe" else &"gather")
		GameAudio.play_sfx(gather_sound)
		return
	# 3. Water: cast a fishing line.
	var water := _near_water(18.0, mouse)
	if water and _near_water(140.0) and mouse.distance_to(player.global_position) < 190.0:
		_start_fishing(mouse, water)
		return
	# 4. Bare ground: till with the hoe.
	if int(tools.hoe) > 0 and mouse.distance_to(player.global_position) < TOOL_REACH:
		var cell := BuildingScript.world_to_cell(mouse)
		var problem: String = building.call("cell_free_for_plot", cell)
		if not problem.is_empty():
			toast(problem, 1.4)
			return
		if Biomes.biome_at(mouse) in ["caves", "mines"]:
			toast("THE GROUND HERE IS TOO ROCKY TO TILL", 1.6)
			return
		tool_cooldown = 0.3
		player.show_tool_swing(aim, "hoe")
		_create_plot(BuildingScript.cell_center(cell))
		spawn_burst(BuildingScript.cell_center(cell), Color("9b7043"), 6)
		toast("TILLED SOIL - RIGHT CLICK OR E TO PLANT", 1.6)
		_save_progress()
		return
	if int(tools.hoe) == 0: toast("RIGHT CLICK USES TOOLS - CRAFT A HOE TO TILL (C)", 1.8)

func _work_crop(crop: Node2D) -> void:
	if crop.call("is_ready_to_harvest") or crop.get("withered"):
		var bonus := 0
		for scarecrow in building.call("structures_of_kind", "scarecrow"):
			if scarecrow.global_position.distance_to(crop.global_position) < 160.0:
				bonus = 1
				break
		var result: Dictionary = crop.call("harvest_yield", bonus)
		if str(result.get("item", "")).is_empty():
			toast("CLEARED THE WITHERED CROP")
		else:
			add_inventory(str(result.item), int(result.qty), false)
			progression.call("add_stat", "crops_harvested", int(result.qty))
			spawn_burst(crop.global_position, ItemDB.item_color(str(result.item)), 10)
			GameAudio.play_sfx(&"collect")
			toast("HARVESTED %d %s" % [int(result.qty), ItemDB.item_name(str(result.item))])
			_try_crop_mutation(str(result.item), crop.global_position)
	elif not crop.get("planted"):
		if count(selected_seed) <= 0 or ItemDB.seed_crop(selected_seed).is_empty(): _cycle_seed(true)
		if count(selected_seed) <= 0:
			toast("NO SEEDS - BUY THEM FROM BERTHA OR CRAFT THEM")
			return
		var crop_id := ItemDB.seed_crop(selected_seed)
		if not (_season() in ItemDB.CROPS[crop_id].seasons):
			toast("%s WON'T GROW IN %s - PRESS T FOR OTHER SEEDS" % [ItemDB.CROPS[crop_id].name, ItemDB.SEASONS[_season()]], 2.6)
			return
		crop.call("plant", self, crop_id)
		remove_inventory(selected_seed, 1)
		GameAudio.play_sfx(&"plant")
		if weather == "rain": crop.call("water")
		toast("PLANTED %s - WATER IT DAILY (%d DAYS)" % [ItemDB.CROPS[crop_id].name, int(ItemDB.CROPS[crop_id].days)])
	elif not crop.get("watered"):
		if int(tools.can) <= 0:
			toast("CRAFT A WATERING CAN (C) TO WATER CROPS")
			return
		player.show_tool_swing(crop.global_position - player.global_position, "can")
		var radius := 20.0 if int(tools.can) < 2 else 50.0
		var watered := 0
		for other in get_tree().get_nodes_in_group("crops"):
			if other.global_position.distance_to(crop.global_position) <= radius and other.call("water"): watered += 1
		spawn_burst(crop.global_position, Color("7fc8e8"), 8)
		GameAudio.play_sfx(&"water")
		toast("WATERED %d PLOT%s" % [watered, "" if watered == 1 else "S"], 1.4)
	else:
		toast(crop.call("describe"), 1.6)
	_save_progress()

## Test hook: a value in [0,1) replaces the random roll for the next mutation / rare fish check.
var cozy_roll_override := -1.0

func _cozy_roll() -> float:
	if cozy_roll_override >= 0.0:
		var forced := cozy_roll_override
		cozy_roll_override = -1.0
		return forced
	return randf()

func _unhinged_value() -> float:
	if is_instance_valid(world_depth): return float(world_depth.get("unhinged_factor"))
	return 0.0

## Chance that a harvest also yields a strange variety. Rain, luck food, a nearby gloop
## and a stranger world all push it up, so farming reacts to the rest of the game.
func crop_mutation_chance(at: Vector2) -> float:
	var chance := 0.04 + minf(_unhinged_value() * 0.0015, 0.15)
	if weather == "rain": chance += 0.03
	if buffs.has("luck"): chance += 0.08
	if is_instance_valid(world_depth):
		var gloop = world_depth.get("gloop_node")
		if is_instance_valid(gloop) and (gloop as Node2D).global_position.distance_to(at) < 220.0: chance += 0.08
	return minf(chance, 0.4)

func _try_crop_mutation(crop_item: String, at: Vector2) -> String:
	var strange := str(ItemDB.STRANGE_CROPS.get(crop_item, ""))
	if strange.is_empty(): return ""
	if _cozy_roll() >= crop_mutation_chance(at): return ""
	var first: bool = not progression.call("has_seen", strange)
	add_inventory(strange, 1, false)
	progression.call("add_stat", "strange_crops")
	spawn_burst(at, ItemDB.item_color(strange), 22)
	if first:
		hud_view.call("show_banner", ItemDB.item_name(strange) + "!", "A STRANGE CROP - TRY IT IN THE KITCHEN")
	toast(str(ItemDB.STRANGE_CROP_LINES.get(strange, "SOMETHING ODD CAME UP WITH THE HARVEST.")), 3.0)
	return strange

func _advance_crops() -> void:
	var sprinkled: Array = []
	for sprinkler in building.call("structures_of_kind", "sprinkler"):
		sprinkled.append(sprinkler.global_position)
	for crop in get_tree().get_nodes_in_group("crops"):
		crop.call("advance_day", _season(), false)
		if weather == "rain": crop.set("watered", true)
		for at in sprinkled:
			if at.distance_to(crop.global_position) < 80.0: crop.set("watered", true)
		crop.queue_redraw()

func _cycle_seed(silent: bool = false) -> void:
	var seeds: Array = []
	for id in ItemDB.sorted_ids(inventory):
		if not ItemDB.seed_crop(id).is_empty(): seeds.append(id)
	if seeds.is_empty():
		if not silent: toast("NO SEEDS IN YOUR BACKPACK")
		return
	var index := seeds.find(selected_seed)
	selected_seed = seeds[(index + 1) % seeds.size()]
	if not silent:
		var crop_id := ItemDB.seed_crop(selected_seed)
		var ok: bool = _season() in ItemDB.CROPS[crop_id].seasons
		toast("SEEDS: %s x%d%s" % [ItemDB.item_name(selected_seed), count(selected_seed), "" if ok else " (OUT OF SEASON)"], 1.6)

func _start_fishing(spot: Vector2, water: Node) -> void:
	if int(tools.rod) <= 0:
		toast("CRAFT A BAMBOO ROD (C) OR BUY ONE FROM CAPTAIN REEL")
		return
	var used_bait := remove_inventory("bait", 1)
	var wait := randf_range(2.0, 5.0) * (0.6 if used_bait else 1.0) * (0.8 if int(tools.rod) >= 2 else 1.0)
	fishing = {"state": "wait", "timer": wait, "spot": spot, "origin": player.global_position, "river": water.get_script() == RiverScript, "needle": 0.0, "dir": 1.0, "fish": "", "zone": 0.5}
	player.busy = true
	GameAudio.play_sfx(&"fish")
	toast("CAST! WAIT FOR A BITE%s" % (" (BAIT USED)" if used_bait else ""), 1.6)

func _roll_fish() -> String:
	var biome := Biomes.biome_at(fishing.spot)
	var luck := 0.06 if buffs.has("luck") else 0.0
	var rare_roll := _cozy_roll()
	if biome == "gloomfen" and rare_roll < 0.22 + luck: return "bog_lantern"
	if is_night and rare_roll < 0.09 + luck + (0.06 if night_kind == "quiet" else 0.0): return "ghost_carp"
	if weather == "rain" and rare_roll < 0.14 + luck: return "storm_pike"
	var roll := randf()
	var koi := 0.03 + (0.06 if is_night else 0.0) + (0.1 if is_night and night_kind == "quiet" else 0.0) + (0.02 if int(tools.rod) >= 2 else 0.0)
	if roll < koi: return "golden_koi"
	if biome == "caves": return "cave_eel" if randf() < 0.75 else "fish"
	if biome == "gloomfen": return "cave_eel" if randf() < 0.3 else "fish"
	if biome == "ruins" and randf() < 0.2: return "relic_shard"
	if bool(fishing.get("river", false)): return "trout" if randf() < 0.55 else "fish"
	return "trout" if randf() < 0.15 else "fish"

func _tick_fishing(delta: float) -> void:
	if fishing.is_empty(): return
	if player.global_position.distance_to(fishing.origin) > 28.0 or in_home:
		_cancel_fishing("YOU REELED IN - MOVED TOO FAR")
		return
	match str(fishing.state):
		"wait":
			fishing.timer = float(fishing.timer) - delta
			if fishing.timer <= 0.0:
				fishing.state = "bite"
				fishing.timer = 0.9
				fishing.fish = _roll_fish()
				toast("! BITE - CLICK NOW !", 0.9)
		"bite":
			fishing.timer = float(fishing.timer) - delta
			if fishing.timer <= 0.0: _cancel_fishing("IT GOT AWAY...")
		"reel":
			var speed := 1.1 + (0.9 if fishing.fish == "golden_koi" else (0.4 if fishing.fish in ["cave_eel", "trout"] else 0.0))
			fishing.t = float(fishing.get("t", 0.0)) + delta
			match str(fishing.fish):
				"storm_pike":
					# Thrashes: the needle jerks back and forth unpredictably.
					speed = 1.7
					if randf() < delta * 1.8: fishing.dir = -float(fishing.dir)
				"ghost_carp":
					# Drifts: the green zone slides around while you reel.
					fishing.zone = clampf(float(fishing.zone_base) + sin(float(fishing.t) * 1.7) * 0.2, 0.15, 0.85)
				"bog_lantern":
					# Glows: the green zone breathes wider and narrower with its light.
					fishing.width = float(fishing.width_base) * (0.55 + 0.75 * absf(sin(float(fishing.t) * 2.2)))
			fishing.needle = float(fishing.needle) + float(fishing.dir) * speed * delta
			if fishing.needle >= 1.0 or fishing.needle <= 0.0:
				fishing.dir = -float(fishing.dir)
				fishing.needle = clampf(float(fishing.needle), 0.0, 1.0)

func _fishing_click() -> void:
	match str(fishing.state):
		"wait": _cancel_fishing("TOO EARLY - THE FISH SWAM OFF")
		"bite":
			fishing.state = "reel"
			fishing.needle = 0.0
			fishing.dir = 1.0
			fishing.zone = randf_range(0.3, 0.7)
			fishing.zone_base = fishing.zone
			fishing.t = 0.0
			fishing.width_base = _fish_zone_width(str(fishing.fish))
			fishing.width = fishing.width_base
			var hint := {"storm_pike": "IT'S THRASHING LIKE LIGHTNING!", "ghost_carp": "THE GREEN KEEPS SLIPPING AWAY...", "bog_lantern": "THE GREEN GLOWS AND FADES - TIME IT!"}
			toast(str(hint.get(str(fishing.fish), "REEL IT IN - CLICK WHEN THE NEEDLE IS IN THE GREEN")), 3.0)
		"reel":
			var width := float(fishing.get("width", _fish_zone_width(str(fishing.fish))))
			if absf(float(fishing.needle) - float(fishing.zone)) <= width:
				var fish := str(fishing.fish)
				add_inventory(fish, 1, false)
				progression.call("add_stat", "fish_caught")
				spawn_burst(fishing.spot, ItemDB.item_color(fish), 12)
				GameAudio.play_sfx(&"collect")
				var line := "CAUGHT A %s!" % ItemDB.item_name(fish)
				_cancel_fishing(line)
				if fish == "golden_koi": hud_view.call("show_banner", "GOLDEN KOI!", "A LEGENDARY CATCH")
				elif fish in ["storm_pike", "ghost_carp", "bog_lantern"]:
					hud_view.call("show_banner", ItemDB.item_name(fish) + "!", "A RARE CATCH - CAPTAIN REEL WILL WANT TO HEAR")
			else:
				_cancel_fishing("THE LINE SNAPPED - SO CLOSE!")

func _fish_zone_width(fish: String) -> float:
	var width := 0.13 + (0.07 if int(tools.rod) >= 2 else 0.0)
	if fish == "golden_koi": width -= 0.04
	elif fish in ["storm_pike", "ghost_carp"]: width -= 0.02
	return width

func _cancel_fishing(message: String = "") -> void:
	if fishing.is_empty(): return
	fishing.clear()
	player.busy = building.get("build_mode") if is_instance_valid(building) else false
	if not message.is_empty(): toast(message, 2.2)

# ---------------------------------------------------------------------------
# Building
# ---------------------------------------------------------------------------
func _set_build_mode(enabled: bool) -> void:
	if not is_instance_valid(building): return
	if enabled and in_home:
		toast("BUILD OUTSIDE YOUR HOME")
		return
	building.call("set_build_mode", enabled)
	player.busy = enabled or not fishing.is_empty()
	if enabled:
		if str(building.get("selected_kind")).is_empty():
			toast("NOTHING TO BUILD - CRAFT WALLS OR FURNITURE FIRST", 3.0)
		else:
			toast("BUILD MODE ON - B TO EXIT", 3.5)

func on_structure_placed(structure: Node2D) -> void:
	progression.call("add_stat", "structures_placed")
	spawn_burst(structure.global_position, Color("ffe6a1"), 8)
	GameAudio.play_sfx(&"build")
	if is_instance_valid(world_depth):
		world_depth.call("update_settlement")
	_save_progress()

# ---------------------------------------------------------------------------
# World: exploration, territories, lairs, treasures, wisps
# ---------------------------------------------------------------------------
func _track_exploration(delta: float) -> void:
	if in_home: return
	explore_timer -= delta
	var moved := player.global_position.distance_to(last_walk_position)
	if moved < 400.0: walk_accumulator += moved
	last_walk_position = player.global_position
	if walk_accumulator >= 32.0:
		progression.call("add_stat", "distance_walked", int(walk_accumulator / 32.0))
		walk_accumulator = fmod(walk_accumulator, 32.0)
	if explore_timer > 0.0: return
	explore_timer = 0.5
	progression.call("explore", player.global_position, WORLD_SIZE)
	var discovered: Dictionary = progression.get("discovered")
	for entry in Biomes.POIS:
		if str(entry.get("kind", "")) == "secret": continue
		if discovered.has(entry.id): continue
		if player.global_position.distance_to(Vector2(entry.at) * WORLD_SCALE) < float(entry.radius) * WORLD_SCALE.x:
			discover(str(entry.id))
	for i in treasure_nodes.size():
		var def: Dictionary = TREASURE_DEFINITIONS[i]
		if bool(def.get("hidden", false)) and not discovered.has("cache_%d" % i) and treasure_nodes[i].global_position.distance_to(player.global_position) < 170.0:
			discovered["cache_%d" % i] = true
			toast("HIDDEN TREASURE SPOTTED: " + str(def.name), 3.0)

func discover(id: String) -> void:
	var discovered: Dictionary = progression.get("discovered")
	var entry := Biomes.poi(id)
	if entry.is_empty() or discovered.has(id): return
	if str(entry.get("kind", "")) == "secret":
		toast("A SEALED MECHANISM WAITS NEARBY")
		return
	discovered[id] = true
	progression.call("add_stat", "discoveries")
	if is_instance_valid(world_depth): world_depth.call("on_landmark_discovered", id)
	hud_view.call("show_banner", "DISCOVERED", str(entry.name))
	_save_progress()

func _on_trial_completed(_id: String, title: String, reward: Dictionary) -> void:
	for item in reward.keys():
		add_inventory(str(item), int(reward[item]), false)
	if is_instance_valid(hud_view):
		hud_view.call("show_banner", "WORLD TRIAL COMPLETE", title + " - REWARD CLAIMED")
	if not loading:
		_save_progress()

func _update_territories(delta: float) -> void:
	if in_home: return
	lair_timer -= delta
	if lair_timer <= 0.0:
		lair_timer = 1.0
		for entry in Biomes.POIS:
			if entry.kind != "lair": continue
			var boss_id := str(entry.boss)
			if progression.call("is_defeated", boss_id): continue
			var at := Vector2(entry.at) * WORLD_SCALE
			var alive := _find_enemy_of_type(boss_id)
			var distance := player.global_position.distance_to(at)
			if alive == null and distance < 430.0:
				var mini := spawn_enemy_type(boss_id, at, true)
				if mini:
					mini.set("territory", true)
					hud_view.call("show_banner", NpcDB.enemy_name(boss_id), "A MINI-BOSS GUARDS " + str(entry.name))
			elif alive and distance > 1200.0:
				alive.queue_free()
	if is_night: return
	territory_timer -= delta
	if territory_timer > 0.0: return
	territory_timer = 2.5
	var biome := Biomes.biome_at(player.global_position)
	var danger := int(Biomes.DANGER.get(biome, 0))
	var roaming: Array = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.get("territory") and not enemy.call("is_miniboss"): roaming.append(enemy)
	for enemy in roaming:
		if enemy.global_position.distance_to(player.global_position) > 1100.0: enemy.queue_free()
	if danger < 2 or roaming.size() >= 1 + danger: return
	var pool: Array = BIOME_ENEMIES.get(biome, ["melee"])
	var at := _pick_spawn_position()
	if Biomes.biome_at(at) != biome: return
	var enemy := spawn_enemy_type(str(pool[randi() % pool.size()]), at, true)
	if enemy: enemy.set("territory", true)

func _find_enemy_of_type(type_name: String) -> Node:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.get("enemy_type") == type_name and not enemy.get("death_started"): return enemy
	return null

func _random_open_point(center: Vector2, min_r: float, max_r: float) -> Vector2:
	for _i in 20:
		var p := center + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(min_r, max_r)
		p = p.clamp(Vector2(120, 120), WORLD_SIZE - Vector2(120, 120))
		if _near_water(40.0, p) == null: return p
	return center + Vector2(min_r, 0)

func _spawn_night_cache() -> void:
	if is_instance_valid(night_cache): night_cache.queue_free()
	night_cache = TreasureScene.instantiate() as Area2D
	night_cache.call("configure", "night", "MOONLIT CACHE", &"", "EPIC", 1.6)
	night_cache.position = _random_open_point(player.global_position, 650.0, 1100.0)
	actors_root.add_child(night_cache)
	night_cache.cache_opened.connect(_on_treasure_opened)

func on_wisp_caught(wisp: Node2D) -> void:
	var item := "moonstone" if randf() < 0.45 else "crystals"
	add_inventory(item, 1, false)
	spawn_burst(wisp.global_position, Color("c9d4ff"), 14)
	toast("CAUGHT A WISP! +1 %s" % ItemDB.item_name(item))

func summon_boss(boss_id: String, at: Vector2) -> Node:
	var boss := CharacterBody2D.new()
	boss.set_script(BossScript)
	boss.call("configure", boss_id, day_count)
	boss.global_position = at.clamp(Vector2(120, 120), WORLD_SIZE - Vector2(120, 120))
	add_child(boss)
	boss.died.connect(_on_boss_died.bind(boss_id))
	hud_view.call("show_banner", boss.call("display_name"), "BOSS FIGHT!")
	return boss

func on_boss_phase(boss: Node, new_phase: int) -> void:
	toast("%s ENTERS PHASE %d!" % [boss.call("display_name"), new_phase], 2.5)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.offset = Vector2(randf_range(-10, 10), randf_range(-8, 8))
	create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.35)

func _on_boss_died(reward: int, at: Vector2, boss_id: String) -> void:
	kills += 1
	var first_time: bool = not progression.call("is_defeated", boss_id)
	progression.get("defeated")[boss_id] = day_count
	if first_time: progression.call("add_stat", "bosses_killed")
	var loot: Dictionary = BOSS_LOOT.get(boss_id, {})
	for item in loot.keys(): add_inventory(str(item), int(loot[item]) if first_time else maxi(1, int(loot[item]) / 2), false)
	_on_xp_collected(reward)
	spawn_burst(at, Color("ffe27a"), 40)
	hud_view.call("show_banner", "%s DEFEATED!" % BossScript.NAMES.get(boss_id, "BOSS"), "NEW RECIPES UNLOCKED AT THE ANVIL" if first_time else "THE TREASURE IS YOURS")
	services.call("on_progress_event")
	_save_progress()

func _regenerate_world() -> void:
	for resource in get_tree().get_nodes_in_group("gatherables"):
		if resource.get("broken") and resource.global_position.distance_to(player.global_position) > 64.0:
			if day_count - int(resource.get("broken_day")) >= int(resource.call("regrow_days")):
				resource.call("regrow")
	dawns_since_chest_restock += 1
	if dawns_since_chest_restock < CHEST_RESTOCK_DAWNS: return
	dawns_since_chest_restock = 0
	for chest in treasure_nodes:
		if chest.opened and chest.global_position.distance_to(player.global_position) > 56.0:
			chest.call("regenerate")

func _on_weapon_unlocked(name: String, _number: int) -> void:
	spawn_burst(player.global_position, Color("ffe47d"), 14)
	_update_hud("WEAPON UNLOCKED: " + name)
	message_timer = 3.0

func _spawn_treasures() -> void:
	for definition in TREASURE_DEFINITIONS:
		var treasure := TreasureScene.instantiate() as Area2D
		treasure.call("configure", definition.kind, definition.name, definition.weapon, definition.rarity, definition.hold)
		treasure.position = _world_point(definition.position)
		treasure_nodes.append(treasure)
		add_child(treasure)
		treasure.cache_opened.connect(_on_treasure_opened)

func _update_treasure_prompt() -> void:
	var prompt := ""
	if not fishing.is_empty():
		hud_view.call("set_nearby_treasure", "")
		return
	if building.get("build_mode"):
		var reason := str(building.get("preview_reason"))
		var kind := str(building.get("selected_kind"))
		prompt = ("LMB PLACE %s (%d)" % [ItemDB.item_name(kind), count(kind)]) if reason.is_empty() and not kind.is_empty() else reason
		hud_view.call("set_nearby_treasure", prompt)
		return
	var nearest: Node2D
	var best_distance := 100.0
	for treasure in get_tree().get_nodes_in_group("treasures"):
		if treasure.opened or not treasure.is_visible_in_tree(): continue
		var distance: float = player.global_position.distance_to(treasure.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = treasure
	var station := _nearest_station()
	var villager := _nearest_villager()
	if villager:
		var role := str(NpcDB.npc(villager.npc_id).role)
		prompt = "E - TALK TO %s (%s)" % [villager.call("display_name"), role]
	elif not in_home and player.global_position.distance_to(Biomes.poi_world("ruins_altar")) < 130.0:
		prompt = "E - HOLLOW ALTAR: OFFER 5 RELIC SHARDS (%d)" % count("relic_shard")
	elif station and station.global_position.distance_to(player.global_position) < 82.0:
		var kind := StringName(station.get_meta("kind", &""))
		if kind == &"cooker" and not cooker_built:
			prompt = "COOKER NEEDS BUILDING - CLICK OR E AT WORKBENCH"
		elif kind == &"bed":
			prompt = "CLICK OR E - REST UNTIL %s" % ("MORNING" if is_night else "DUSK")
		elif kind == &"travelling_merchant":
			prompt = "E - BROWSE THE WANDERING MERCHANT"
		elif kind == &"giant_chicken":
			prompt = "E - OFFER THE GIANT CHICKEN 3 BERRIES"
		elif kind == &"oddity_site":
			prompt = "E - INSPECT THE CROOKED MACHINE"
		elif kind == &"secret_mechanism":
			var secret_id := str(station.get_meta("secret_id", ""))
			prompt = "E - INSPECT " + secret_id.replace("_", " ").to_upper()
		elif kind == &"bench":
			prompt = "CLICK OR E - WORKBENCH (CRAFT/BUILD)"
		elif kind == &"door":
			prompt = "CLICK OR E - %s" % ("LEAVE HOME" if in_home else "ENTER HOME")
		else:
			prompt = "E - %s" % str(station.get_meta("title", "INTERACT"))
	elif nearest:
		var progress_percent := int(roundf(float(nearest.open_progress) / float(nearest.hold_duration) * 100.0))
		prompt = "HOLD E - %s - %d%%" % [str(nearest.display_name), progress_percent]
	elif not in_home:
		prompt = _tool_prompt()
	hud_view.call("set_nearby_treasure", prompt)

func _tool_prompt() -> String:
	var mouse := player.get_global_mouse_position()
	var crop := _nearest_crop(mouse, 26.0)
	if crop == null: crop = _nearest_crop(player.global_position, 50.0)
	if crop and crop.global_position.distance_to(player.global_position) < TOOL_REACH:
		return "RMB/E - " + str(crop.call("describe"))
	for node in get_tree().get_nodes_in_group("gatherables"):
		if node.get("broken"): continue
		if node.global_position.distance_to(mouse) < 62.0 and node.global_position.distance_to(player.global_position) < TOOL_REACH:
			var tool: String = node.call("required_tool")
			var tier: int = node.call("required_tier")
			var name := str(node.get("resource_kind")).replace("_", " ").to_upper()
			if tool != "hand" and int(tools.get(tool, 0)) < tier: return "%s - NEEDS %s" % [name, ItemDB.tool_name(tool, tier)]
			if tool == "hand": return "RMB - PICK %s" % name
			return "RMB - %s (%s)" % [name, ItemDB.tool_name(tool, int(tools.get(tool, 0))) if int(tools.get(tool, 0)) > 0 else "BARE HANDS"]
	if _near_water(18.0, mouse) and _near_water(140.0):
		return "RMB - CAST LINE" if int(tools.rod) > 0 else "WATER - CRAFT A FISHING ROD TO FISH"
	return ""

func _on_treasure_opened(nearest: Area2D) -> void:
	progression.call("add_stat", "chests_opened")
	match nearest.get("kind"):
		"weapon":
			var weapon_id: StringName = nearest.get("weapon_id")
			var found: bool = player.weapons.call("find_blueprint", weapon_id)
			var rarity: String = nearest.get("rarity")
			var scrap_reward := 4 if rarity == "COMMON" else (7 if rarity == "UNCOMMON" else (10 if rarity == "RARE" else (15 if rarity == "EPIC" else 20)))
			var crystal_reward := 0 if rarity in ["COMMON", "UNCOMMON"] else (1 if rarity == "RARE" else (2 if rarity == "EPIC" else 4))
			add_inventory("scrap", scrap_reward)
			add_inventory("crystals", crystal_reward)
			_update_hud("%s - BLUEPRINT +%d SCRAP +%d CRYSTALS" % ["FOUND" if found else "DUPLICATE", scrap_reward, crystal_reward])
		"xp":
			_on_xp_collected(6)
			_update_hud("RELIC FOUND - SIX XP")
		"supply":
			player.heal(2)
			add_inventory("seeds", 4)
			add_inventory("wood", 3)
			_update_hud("SUPPLIES FOUND - FOUR SEEDS, THREE WOOD, HEAL")
		"hoard":
			var index := treasure_nodes.find(nearest)
			var loot: Dictionary = TREASURE_DEFINITIONS[index].get("loot", {}) if index >= 0 else {}
			for item in loot.keys(): add_inventory(str(item), int(loot[item]), false)
			_update_hud("HIDDEN HOARD! " + nearest.get("display_name"))
		"night":
			var night_loot := {"coins": randi_range(25, 45) + day_count * 3, "moonstone": 1 if randf() < 0.4 else 0, "crystals": randi_range(1, 2), "scrap": randi_range(2, 4)}
			for item in night_loot.keys(): add_inventory(str(item), int(night_loot[item]), false)
			_update_hud("MOONLIT CACHE - GLITTERING NIGHT LOOT!")
	spawn_burst(nearest.global_position, Color("ffd46f"), 18)
	message_timer = 2.5
	_save_progress()

# ---------------------------------------------------------------------------
# Enemies
# ---------------------------------------------------------------------------
func _pick_enemy_type() -> String:
	var roll := randi_range(0, 99)
	if day_count == 1 and night_wave <= 1: return "fast" if roll < 20 else "melee"
	if day_count <= 2 and night_wave <= 1:
		if roll < 18: return "fast"
		if roll < 36: return "ranged"
		return "melee"
	# Biome-flavoured enemies where the player stands, plus night-only horrors over time.
	var biome := Biomes.biome_at(player.global_position)
	if roll < 30:
		var pool: Array = BIOME_ENEMIES.get(biome, ["melee"])
		return str(pool[randi() % pool.size()])
	if roll < 42 and day_count >= 2: return "wraith"
	if roll < 52 and day_count >= 3: return "hound"
	if wave >= 5 and roll < 58: return "summoner"
	if wave >= 4 and roll < 66: return "flying"
	if roll < 72: return "heavy"
	if roll < 80: return "explosive"
	if roll < 88: return "ranged"
	if roll < 94: return "fast"
	return "melee"

func _pick_spawn_position() -> Vector2:
	var lights: Array = building.call("light_sources") if is_instance_valid(building) else []
	for _i in 16:
		var angle := randf_range(0.0, TAU)
		var radius := randf_range(360.0, 520.0)
		var point: Vector2 = player.global_position + Vector2.RIGHT.rotated(angle) * radius
		point = point.clamp(Vector2(96, 96), WORLD_SIZE - Vector2(96, 96))
		# Avoid spawning inside home/shelter footprint, the village and torch-lit ground.
		if point.distance_to(home.global_position) < 180.0: continue
		if point.distance_to(village.global_position) < 320.0: continue
		if point.distance_to(player.global_position) < 260.0: continue
		var lit := false
		for light in lights:
			if light.global_position.distance_to(point) < float(light.call("light_radius")) + 60.0:
				lit = true
				break
		if lit: continue
		return point
	return (player.global_position + Vector2(420, 0)).clamp(Vector2(96, 96), WORLD_SIZE - Vector2(96, 96))

func spawn_enemy_type(type_name: String, world_position: Vector2, force: bool = false) -> Node:
	if (not is_night and not force) or in_home: return null
	if get_tree().get_nodes_in_group("enemies").size() >= (24 if force else 18): return null
	var enemy := EnemyScene.instantiate()
	enemy.call("configure", type_name, wave)
	enemy.global_position = world_position.clamp(Vector2(58, 58), WORLD_SIZE - Vector2(58, 58))
	add_child(enemy)
	enemy.died.connect(_on_enemy_died.bind(enemy))
	return enemy

func _on_enemy_died(reward: int, world_position: Vector2, enemy: Node = null) -> void:
	kills += 1
	var type_name := str(enemy.get("enemy_type")) if is_instance_valid(enemy) else "melee"
	var elite := bool(enemy.get("elite")) if is_instance_valid(enemy) else false
	var blood := night_kind == "blood" and is_night
	if is_instance_valid(enemy) and enemy.has_meta("prowler"):
		add_inventory("moonstone", 1, false)
		add_inventory("coins", 40, false)
		toast("THE PROWLER FALLS - +1 MOONSTONE, +40 COINS", 3.0)
		if is_instance_valid(world_depth): world_depth.call("change_factor", -3.0, "THE HUNTER IS GONE")
	progression.call("record_kill", type_name, elite)
	spawn_burst(world_position, Color("e897ff"), 6)
	effects.call("spawn_ring", world_position, Color("e897ff"), 26.0, 0.22)
	var orb := Area2D.new()
	orb.set_script(OrbScript)
	orb.global_position = world_position
	orb.call("setup", reward * (2 if blood else 1))
	add_child(orb)
	orb.collected.connect(_on_xp_collected)
	if randf() < 0.3: add_inventory("coins", randi_range(1, 3) * (2 if blood else 1), false)
	if elite:
		add_inventory("scrap", randi_range(2, 4), false)
		add_inventory("coins", randi_range(5, 10) * (2 if blood else 1), false)
		if randf() < 0.25: add_inventory("crystals", 1, false)
	if player.lifesteal > 0.0 and randf() < player.lifesteal: player.heal(1)
	if is_instance_valid(enemy) and enemy.call("is_miniboss"):
		var first_time: bool = not progression.call("is_defeated", type_name)
		progression.get("defeated")[type_name] = day_count
		if first_time: progression.call("add_stat", "minibosses_killed")
		var loot: Dictionary = MINI_LOOT.get(type_name, {})
		for item in loot.keys(): add_inventory(str(item), int(loot[item]), false)
		hud_view.call("show_banner", "%s DEFEATED" % NpcDB.enemy_name(type_name), "RARE LOOT AND NEW RECIPES!")
		services.call("on_progress_event")
		_save_progress()
	_update_hud()

func _on_xp_collected(amount: int) -> void:
	GameAudio.play_sfx(&"collect")
	xp_total += amount
	level_xp += amount
	message_timer = 0.85
	_update_hud("XP SCOOP +%d" % amount)
	if level_xp >= next_level_xp and not level_choice_open:
		_open_level_choice()
	_save_progress()

func _upgrade_available(upgrade: UpgradeData) -> bool:
	match upgrade.stat:
		&"chain": return not player.chain_lightning
		&"explosive": return not player.explosive_bullets
		&"dash_blast": return not player.dash_blast
		&"frost": return not player.frost_shots
		&"orbit": return player.orbit_blades < 4
	return true

func _open_level_choice() -> void:
	level_choice_open = true
	level_xp -= next_level_xp
	level += 1
	next_level_xp = 5 + level * 3
	GameAudio.play_sfx(&"level_up")
	effects.call("spawn_ring", player.global_position, Color("fff1a5"), 84.0, 0.48)
	spawn_burst(player.global_position, Color("fff1a5"), 22)
	var choices: Array[UpgradeData] = []
	var pool: Array[UpgradeData] = []
	for upgrade in upgrades:
		if _upgrade_available(upgrade): pool.append(upgrade)
	pool.shuffle()
	for i in mini(3, pool.size()): choices.append(pool[i])
	_update_hud("LEVEL UP!")
	get_tree().paused = true
	hud_view.call("show_upgrade_choices", choices)

func _on_upgrade_selected(upgrade: UpgradeData) -> void:
	player.apply_upgrade(upgrade.stat, upgrade.amount)
	level_choice_open = false
	get_tree().paused = false
	GameAudio.play_sfx(&"upgrade")
	spawn_burst(player.global_position, upgrade.icon_color, 16)
	effects.call("spawn_ring", player.global_position, upgrade.icon_color, 58.0, 0.36)
	_update_hud("TAKEN: " + upgrade.display_name)
	message_timer = 2.0
	_check_combos()
	if level_xp >= next_level_xp:
		_open_level_choice()
	_save_progress()

func _check_combos() -> void:
	var combos: Dictionary = progression.get("combos")
	var found := {
		"STORM BOMB": player.chain_lightning and player.explosive_bullets,
		"BLIZZARD BLADES": player.orbit_blades > 0 and player.frost_shots,
		"BLOOD DASH": player.dash_blast and player.lifesteal > 0.0,
	}
	for name in found.keys():
		if found[name] and not combos.has(name):
			combos[name] = true
			progression.call("add_stat", "combos_unlocked")
			hud_view.call("show_banner", "COMBO: " + str(name), {"STORM BOMB": "EXPLOSIONS ARC LIGHTNING", "BLIZZARD BLADES": "SAWS FREEZE AND HIT HARDER", "BLOOD DASH": "DASH BLASTS HEAL ON BIG HITS"}[name])

func _on_player_damaged(_amount: int) -> void:
	var camera := player.get_node("Camera2D") as Camera2D
	var start_offset := camera.offset
	camera.offset += Vector2(randf_range(-8, 8), randf_range(-7, 7))
	var tween := create_tween()
	tween.tween_property(camera, "offset", start_offset, 0.22)
	_update_hud("OUCH!")
	message_timer = 0.7

func _on_player_died() -> void:
	game_over = true
	death_restart_delay = 0.35
	progression.call("add_stat", "deaths")
	_cancel_fishing()
	_set_build_mode(false)
	menu_open = ""
	craft_panel_open = false
	level_choice_open = false
	inventory_open = false
	map_open = false
	journal_page = 0
	pause_open = false
	hud_view.call("close_menu")
	hud_view.call("close_upgrade_choices")
	hud_view.call("close_craft_choices")
	hud_view.call("close_pause_menu")
	hud_view.call("close_keybinds")
	hud_view.call("set_inventory_open", false, inventory)
	hud_view.call("set_map_open", false)
	hud_view.call("set_journal", 0, {})
	_save_progress(true)
	get_tree().paused = true
	hud_view.call("show_game_over", kills, xp_total)

func _on_achievement(title: String, description: String) -> void:
	if is_instance_valid(hud_view): hud_view.call("show_banner", "ACHIEVEMENT: " + title, description.to_upper())

func _update_hud(status: String = "") -> void:
	if is_instance_valid(hud_view):
		if status.is_empty() and is_night and not in_intermission and not level_choice_open:
			status = _wave_name() if night_wave <= night_waves_total else "NIGHT %d - QUIET" % day_count
		hud_view.call("set_run_stats", kills, xp_total, level, level_xp, next_level_xp, day_count, status)
		hud_view.call("set_inventory", inventory)

func _push_hud_info() -> void:
	if not is_instance_valid(hud_view): return
	var boss_info: Dictionary = {}
	for boss in get_tree().get_nodes_in_group("bosses"):
		if is_instance_valid(boss) and not boss.get("death_started"):
			boss_info = {"name": boss.call("display_name"), "hp": int(boss.get("health")), "max": int(boss.get("max_health")), "phase": int(boss.get("phase"))}
	if boss_info.is_empty():
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy) and enemy.has_method("is_miniboss") and enemy.call("is_miniboss") and enemy.global_position.distance_to(player.global_position) < 700.0:
				boss_info = {"name": NpcDB.enemy_name(str(enemy.get("enemy_type"))), "hp": int(enemy.get("health")), "max": int(enemy.get("max_health")), "phase": 0}
	var countdown := -1
	if not is_night and day_clock >= DAY_SECONDS * DUSK_WARNING: countdown = int(ceil(DAY_SECONDS - day_clock))
	var biome := "HOME" if in_home else Biomes.biome_name(Biomes.biome_at(player.global_position))
	var danger := 0 if in_home else int(Biomes.DANGER.get(Biomes.biome_at(player.global_position), 0))
	var seed_label := ""
	if count(selected_seed) > 0: seed_label = "%s x%d" % [ItemDB.item_name(selected_seed), count(selected_seed)]
	hud_view.call("set_world_info", {
		"day": day_count, "season": ItemDB.SEASONS[_season()], "clock": _clock_text(), "night": is_night,
		"weather": weather, "biome": biome, "danger": danger, "countdown": countdown, "night_kind": night_kind,
		"world_mode": world_mode, "character_id": character_id,
		"buffs": buffs, "boss": boss_info, "seed": seed_label, "coins": count("coins"),
		"unhinged": world_depth.call("factor_state") if is_instance_valid(world_depth) else {},
		"build": building.get("build_mode"), "build_kind": str(building.get("selected_kind")), "build_rot": int(building.get("rotation_index")),
		"build_list": building.call("placeable_kinds") if building.get("build_mode") else [],
		"fishing": fishing.duplicate(), "in_home": in_home,
		"tools": tools, "armor": player.armor_tier, "home_level": home_level,
	})

func spawn_damage_number(at: Vector2, amount: int, critical: bool = false) -> void:
	effects.call("spawn_damage_number", at, amount, critical)

func spawn_burst(at: Vector2, color: Color, count_value: int = 8, speed: float = 145.0, size: float = 4.0) -> void:
	if is_instance_valid(effects): effects.call("spawn_burst", at, color, count_value, speed, size)

func spawn_trail(at: Vector2, color: Color, count: int = 3, spread: float = 10.0) -> void:
	if is_instance_valid(effects): effects.call("spawn_trail", at, color, count, spread)

# ---------------------------------------------------------------------------
# Menus, journal and input
# ---------------------------------------------------------------------------
func _open_menu(menu_id: String, title: String, body: String, rows: Array, hint: String) -> void:
	menu_open = menu_id
	craft_panel_open = true
	get_tree().paused = true
	_push_hud_info()
	hud_view.call("show_menu", menu_id, title, body, rows, hint)

func open_menu(menu_id: String, title: String, body: String, rows: Array, hint: String) -> void:
	_open_menu(menu_id, title, body, rows, hint)

func close_menu() -> void:
	menu_open = ""
	craft_panel_open = false
	hud_view.call("close_menu")
	if not in_main_menu and not pause_open and not game_over and not tutorial_open and not level_choice_open:
		get_tree().paused = false

func _on_menu_closed() -> void:
	menu_open = ""
	craft_panel_open = false
	if not in_main_menu and not pause_open and not game_over and not tutorial_open and not level_choice_open:
		get_tree().paused = false

func _on_menu_selected(menu_id: String, row_id: String) -> void:
	if row_id == "close" or row_id == "locked":
		if row_id == "close": close_menu()
		return
	if menu_id.begins_with("craft:"):
		var station := menu_id.substr(6)
		if row_id.begins_with("bp:"):
			_on_craft_selected(StringName(row_id.substr(3)))
		else:
			craft_recipe(row_id)
		open_crafting(station)
	elif menu_id == "eat":
		eat(row_id)
		if ItemDB.sorted_ids(inventory).any(func(id: String) -> bool: return ItemDB.is_food(id)): open_food_menu()
		else: close_menu()
	elif menu_id.begins_with("world_event:"):
		world_depth.call("handle_world_event", menu_id.substr("world_event:".length()), row_id)
	else:
		services.call("handle_menu", menu_id, row_id)

func has_save_file() -> bool:
	return _read_save(SAVE_PATH) != null or _read_save(SAVE_PATH + ".bak") != null

func _save_summary_text() -> String:
	var saved: Variant = _read_save(SAVE_PATH)
	if saved == null: saved = _read_save(SAVE_PATH + ".bak")
	if not (saved is Dictionary): return ""
	var d := int(saved.get("day_count", saved.get("wave", 1)))
	var lv := int(saved.get("level", 1))
	var k := int(saved.get("kills", 0))
	var mode := _normalize_world_mode(str(saved.get("world_mode", "standard"))).to_upper()
	var character := _normalize_character_id(str(saved.get("character_id", "wayfarer"))).to_upper()
	return "DAY %d  |  LEVEL %d  |  %d KILLS\n%s / %s" % [d, lv, k, mode, character]

func _open_main_menu() -> void:
	in_main_menu = true
	GameAudio.set_music_state("menu")
	GameAudio.set_ambience("indoor", false)
	pause_open = false
	inventory_open = false
	map_open = false
	journal_page = 0
	menu_open = ""
	craft_panel_open = false
	hud_view.call("close_menu")
	hud_view.call("close_upgrade_choices")
	hud_view.call("close_craft_choices")
	hud_view.call("clear_game_over")
	hud_view.call("set_inventory_open", false, inventory)
	hud_view.call("set_map_open", false)
	hud_view.call("set_journal", 0, {})
	get_tree().paused = true
	hud_view.call("show_main_menu", has_save_file(), _save_summary_text())

func _on_play_requested() -> void:
	in_main_menu = false
	GameAudio.set_music_state("night" if is_night else "day")
	GameAudio.set_ambience(weather, is_night)
	hud_view.call("close_main_menu")
	if not tutorial_seen:
		tutorial_open = true
		hud_view.call("show_tutorial")
		get_tree().paused = true
	else:
		get_tree().paused = false
	_update_hud()
	_push_hud_info()

func _on_new_game_requested() -> void:
	hud_view.call("show_world_setup", world_mode, character_id)

func _on_world_setup_selected(selected_mode: String, selected_character: String) -> void:
	var mode := _normalize_world_mode(selected_mode)
	var character := _normalize_character_id(selected_character)
	var start_new_world := func(): reset_progress(true, mode, character)
	if has_save_file():
		hud_view.call("show_reset_confirm", "new_game", start_new_world)
	else:
		start_new_world.call()

func _on_reset_requested() -> void:
	hud_view.call("show_reset_confirm", "reset", func(): reset_progress(not in_main_menu))

func reset_progress(start_immediately: bool = false, selected_mode: String = "", selected_character: String = "") -> void:
	progress_reset = true
	var dir := DirAccess.open("user://")
	if dir != null:
		for fname in ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]:
			if dir.file_exists(fname): dir.remove(fname)
	_boot_skip_menu = start_immediately
	_boot_open_tutorial = start_immediately
	_boot_world_mode = _normalize_world_mode(selected_mode if not selected_mode.is_empty() else world_mode)
	_boot_character_id = _normalize_character_id(selected_character if not selected_character.is_empty() else character_id)
	get_tree().paused = false
	get_tree().reload_current_scene()

func _toggle_pause_menu() -> void:
	if in_main_menu or game_over or tutorial_open or level_choice_open: return
	if hud_view.get("keybinds_open"):
		hud_view.call("close_keybinds")
		return
	if hud_view.get("reset_open"):
		hud_view.call("close_reset_confirm")
		return
	if pause_open:
		_close_pause_menu()
	else:
		_cancel_fishing()
		pause_open = true
		get_tree().paused = true
		_push_hud_info()
		hud_view.call("show_pause_menu")

func _close_pause_menu() -> void:
	pause_open = false
	hud_view.call("close_pause_menu")
	if not in_main_menu and not game_over and not tutorial_open and not level_choice_open and menu_open.is_empty():
		get_tree().paused = false

func _on_manual_save_requested() -> void:
	_save_progress()
	_close_pause_menu()
	toast("GAME SAVED!", 2.0)

func _toggle_keybinds() -> void:
	if hud_view.get("keybinds_open"):
		hud_view.call("close_keybinds", true)
	else:
		hud_view.call("show_keybinds")
		get_tree().paused = true

func _on_keybinds_closed() -> void:
	if not in_main_menu and not pause_open and not game_over and not tutorial_open and not level_choice_open and menu_open.is_empty():
		get_tree().paused = false

func _return_to_main_menu() -> void:
	if game_over:
		_save_progress(true)
	else:
		_save_progress()
	_boot_skip_menu = false
	_boot_open_tutorial = false
	get_tree().paused = false
	get_tree().reload_current_scene()

func _respawn_after_death() -> void:
	if not game_over or death_restart_delay > 0.0: return
	_save_progress(true)
	_boot_skip_menu = true
	_boot_open_tutorial = false
	get_tree().paused = false
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	# Always handle Game Over respawn BEFORE checking get_tree().paused!
	if game_over:
		var is_space_or_enter: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
		if is_space_or_enter or (event.is_action_pressed("dash") and not event.is_echo()) or (event.is_action_pressed("ui_accept") and not event.is_echo()):
			if death_restart_delay <= 0.0:
				_respawn_after_death()
			get_viewport().set_input_as_handled()
		return
	if hud_view.get("reset_open"):
		if event.is_action_pressed("ui_cancel") and not event.is_echo():
			hud_view.call("close_reset_confirm")
			get_viewport().set_input_as_handled()
		return
	if hud_view.get("keybinds_open"):
		if (event.is_action_pressed("ui_cancel") or event.is_action_pressed("keybinds")) and not event.is_echo():
			_toggle_keybinds()
			get_viewport().set_input_as_handled()
		return
	if in_main_menu:
		if event.is_action_pressed("keybinds") and not event.is_echo():
			_toggle_keybinds()
			get_viewport().set_input_as_handled()
		return
	if pause_open:
		if event.is_action_pressed("ui_cancel") and not event.is_echo():
			_close_pause_menu()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("keybinds") and not event.is_echo():
			_toggle_keybinds()
			get_viewport().set_input_as_handled()
		return
	if not menu_open.is_empty() and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused: return
	if event.is_action_pressed("keybinds") and not event.is_echo():
		_toggle_keybinds()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if not fishing.is_empty() and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_fishing_click()
			get_viewport().set_input_as_handled()
			return
		if building.get("build_mode"):
			if mb.button_index == MOUSE_BUTTON_LEFT: building.call("try_place")
			elif mb.button_index == MOUSE_BUTTON_RIGHT: building.call("try_remove_at", player.get_global_mouse_position())
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP: building.call("cycle", -1)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN: building.call("cycle", 1)
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and in_home:
			var mouse_world := player.get_global_mouse_position()
			for station in get_tree().get_nodes_in_group("stations"):
				if not is_instance_valid(station) or not station.is_visible_in_tree(): continue
				var station_radius := 112.0 if station.get_meta("kind") == &"cooker" else 92.0
				if station.global_position.distance_to(mouse_world) <= station_radius and station.global_position.distance_to(player.global_position) <= 130.0:
					_use_station(station)
					get_viewport().set_input_as_handled()
					return
	if event.is_action_pressed("use_tool") and not event.is_echo() and not building.get("build_mode"):
		_use_tool()
	if event.is_action_pressed("interact") and not event.is_echo():
		_interact()
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if building.get("build_mode"):
			_set_build_mode(false)
			return
		if inventory_open:
			inventory_open = false
			hud_view.call("set_inventory_open", inventory_open, inventory)
			return
		if map_open:
			map_open = false
			hud_view.call("set_map_open", map_open)
			return
		if journal_page > 0:
			journal_page = 0
			hud_view.call("set_journal", 0, {})
			return
		_toggle_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if building.get("build_mode"):
		if event.is_action_pressed("switch_weapon"): building.call("cycle", 1)
		if event.is_action_pressed("reload"): building.call("rotate_selection")
	if event.is_action_pressed("build_mode") and not event.is_echo():
		_cancel_fishing()
		_set_build_mode(not building.get("build_mode"))
	if event.is_action_pressed("craft_menu") and not event.is_echo():
		open_crafting("hand")
	if event.is_action_pressed("cycle_seed") and not event.is_echo():
		_cycle_seed()
	if event.is_action_pressed("journal") and not event.is_echo():
		inventory_open = false
		map_open = false
		hud_view.call("set_inventory_open", false, inventory)
		hud_view.call("set_map_open", false)
		journal_page = (journal_page + 1) % 5
		hud_view.call("set_journal", journal_page, services.call("journal_data"))
	if event.is_action_pressed("inventory") and not event.is_echo():
		map_open = false
		journal_page = 0
		hud_view.call("set_map_open", false)
		hud_view.call("set_journal", 0, {})
		inventory_open = not inventory_open
		hud_view.call("set_inventory_open", inventory_open, inventory)
	if event.is_action_pressed("map") and not event.is_echo():
		inventory_open = false
		journal_page = 0
		hud_view.call("set_inventory_open", false, inventory)
		hud_view.call("set_journal", 0, {})
		map_open = not map_open
		hud_view.call("set_map_data", _map_data())
		hud_view.call("set_map_open", map_open)
	if event.is_action_pressed("eat") and not event.is_echo():
		open_food_menu()

func _map_data() -> Dictionary:
	var discovered: Dictionary = progression.get("discovered")
	var pois: Array = []
	for entry in Biomes.POIS:
		if discovered.has(entry.id): pois.append({"at": Vector2(entry.at) * WORLD_SCALE, "name": entry.name, "kind": entry.kind, "done": entry.kind == "lair" and progression.call("is_defeated", str(entry.boss))})
	var caches: Array = []
	for i in treasure_nodes.size():
		var hidden := bool(TREASURE_DEFINITIONS[i].get("hidden", false))
		if hidden and not discovered.has("cache_%d" % i) and not treasure_nodes[i].opened: continue
		caches.append({"at": treasure_nodes[i].global_position, "opened": treasure_nodes[i].opened})
	var built: Array = []
	for node in get_tree().get_nodes_in_group("structures"): built.append(node.global_position)
	return {"pois": pois, "caches": caches, "explored": progression.get("explored"), "structures": built, "night_cache": night_cache.global_position if is_instance_valid(night_cache) else Vector2.INF}

func _on_game_over_input() -> void:
	pass

func _on_tutorial_closed() -> void:
	tutorial_open = false
	tutorial_seen = true
	get_tree().paused = false
	_save_progress()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player) and not in_main_menu and not progress_reset:
		_save_progress(game_over)

# ---------------------------------------------------------------------------
# Persistence
# ---------------------------------------------------------------------------
func build_save_state(after_death: bool = false) -> Dictionary:
	var broken_nodes: Array = []
	for node in get_tree().get_nodes_in_group("gatherables"):
		if node.get("broken"):
			broken_nodes.append([roundi(node.position.x), roundi(node.position.y), int(node.get("broken_day"))])
	var crop_data: Array = []
	for crop in get_tree().get_nodes_in_group("crops"):
		if not crop.is_queued_for_deletion(): crop_data.append(crop.call("to_dict"))
	var chest_data: Array = []
	for treasure in treasure_nodes: chest_data.append(treasure.opened)
	var saved_position: Vector2 = _world_point(Vector2(1440,1010)) if after_death else (outside_position if in_home else player.global_position)
	var weapons: Node = player.weapons
	return {
		"version": SAVE_VERSION,
		"world_mode": world_mode,
		"character_id": character_id,
		"inventory": inventory,
		"cooker_built": cooker_built,
		"cooking_timer": cooking_timer,
		"pending_meals": pending_meals,
		"cooking_queue": cooking_queue,
		"dawns_since_chest_restock": dawns_since_chest_restock,
		"tutorial_seen": tutorial_seen,
		"position": [saved_position.x, saved_position.y],
		"health": player.max_health if after_death else player.health,
		"max_health": player.max_health,
		"stamina": player.stamina,
		"move_speed_bonus": player.move_speed_bonus,
		"damage_bonus": player.damage_bonus,
		"damage_reduction": player.damage_reduction,
		"pickup_radius_bonus": player.pickup_radius_bonus,
		"dash_cooldown_factor": player.dash_cooldown_factor,
		"critical_chance": player.critical_chance,
		"extra_projectiles": player.extra_projectiles,
		"chain_lightning": player.chain_lightning,
		"explosive_bullets": player.explosive_bullets,
		"dash_blast": player.dash_blast,
		"frost_shots": player.frost_shots,
		"orbit_blades": player.orbit_blades,
		"lifesteal": player.lifesteal,
		"armor_tier": player.armor_tier,
		"wave": wave,
		"kills": kills,
		"xp_total": xp_total,
		"level": level,
		"level_xp": level_xp,
		"next_level_xp": next_level_xp,
		"day_count": day_count,
		"is_night": false if after_death else is_night,
		"day_clock": 0.0 if after_death else day_clock,
		"night_wave": 0 if after_death else night_wave,
		"night_waves_total": night_waves_total,
		"night_kind": night_kind,
		"dusk_warned": dusk_warned,
		"weather": weather,
		"remaining_to_spawn": 0 if after_death else remaining_to_spawn,
		"in_intermission": false if after_death else in_intermission,
		"intermission_timer": 0.0 if after_death else intermission_timer,
		"buffs": {} if after_death else buffs,
		"tools": tools,
		"home_level": home_level,
		"selected_seed": selected_seed,
		"unlocked": weapons.get("unlocked"),
		"blueprints": weapons.get("blueprints"),
		"loaded": weapons.get("loaded"),
		"reserve": weapons.get("reserve"),
		"weapon_index": weapons.get("weapon_index"),
		"fire_rate_factor": weapons.get("fire_rate_factor"),
		"broken_nodes": broken_nodes,
		"crops": crop_data,
		"chests": chest_data,
		"structures": building.call("serialize"),
		"progression": progression.call("to_dict"),
		"services": services.call("to_dict"),
		"world_depth": world_depth.call("to_dict") if is_instance_valid(world_depth) else {},
	}

func _save_progress(after_death: bool = false) -> void:
	if loading or progress_reset or not is_instance_valid(player) or not is_instance_valid(player.weapons): return
	var json := JSON.stringify(build_save_state(after_death))
	# Write to a temporary file first, keep the previous save as a backup, then swap in.
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(json)
	file.close()
	var dir := DirAccess.open("user://")
	if dir == null: return
	if dir.file_exists("unhinged_progress.json"):
		if dir.file_exists("unhinged_progress.json.bak"):
			dir.remove("unhinged_progress.json.bak")
		dir.rename("unhinged_progress.json", "unhinged_progress.json.bak")
	var err := dir.rename("unhinged_progress.json.tmp", "unhinged_progress.json")
	if err != OK:
		# Fallback direct write if atomic rename fails on a platform filesystem.
		var direct := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct:
			direct.store_string(json)
			direct.close()

func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and int(parsed.get("version", 0)) in [1, 2, 3, 4, SAVE_VERSION]: return parsed
	return null

func _load_progress() -> void:
	var loaded_state: Variant = _read_save(SAVE_PATH)
	if loaded_state == null: loaded_state = _read_save(SAVE_PATH + ".bak")
	if loaded_state == null:
		_apply_starting_character()
		_plan_night()
		_roll_weather()
		services.call("on_new_day", day_count)
		return
	loading = true
	apply_save_state(loaded_state)
	loading = false

func apply_save_state(state: Dictionary) -> void:
	var version := int(state.get("version", 1))
	world_mode = _normalize_world_mode(str(state.get("world_mode", "standard")))
	character_id = _normalize_character_id(str(state.get("character_id", "wayfarer")))
	var saved_inventory: Variant = state.get("inventory", {})
	if saved_inventory is Dictionary:
		inventory.clear()
		for item in saved_inventory.keys(): inventory[str(item)] = int(saved_inventory[item])
		for item in ["wood", "stone", "seeds", "raw_meat", "cooked_meat", "scrap", "crystals", "coins"]:
			if not inventory.has(item): inventory[item] = 0
		# Phase 2 generic produce becomes turnips.
		if inventory.has("produce"):
			inventory["turnip"] = int(inventory.get("turnip", 0)) + int(inventory.produce)
			inventory.erase("produce")
		if version == 1 and int(inventory.get("coins", 0)) == 0: inventory["coins"] = 20
	cooker_built = bool(state.get("cooker_built", false))
	cooking_timer = maxf(0.0, float(state.get("cooking_timer", 0.0)))
	pending_meals = maxi(0, int(state.get("pending_meals", 0)))
	var saved_queue: Variant = state.get("cooking_queue", {})
	cooking_queue = {}
	if saved_queue is Dictionary:
		for item in saved_queue.keys(): cooking_queue[str(item)] = int(saved_queue[item])
	if pending_meals > 0 and cooking_queue.is_empty(): cooking_queue["cooked_meat"] = pending_meals
	dawns_since_chest_restock = clampi(int(state.get("dawns_since_chest_restock", 0)), 0, CHEST_RESTOCK_DAWNS - 1)
	tutorial_seen = bool(state.get("tutorial_seen", false))
	wave = maxi(1, int(state.get("wave", 1)))
	kills = maxi(0, int(state.get("kills", 0)))
	xp_total = maxi(0, int(state.get("xp_total", 0)))
	level = maxi(1, int(state.get("level", 1)))
	level_xp = maxi(0, int(state.get("level_xp", 0)))
	next_level_xp = maxi(1, int(state.get("next_level_xp", 5 + level * 3)))
	day_count = maxi(1, int(state.get("day_count", wave)))
	is_night = bool(state.get("is_night", false))
	day_clock = float(state.get("day_clock", 0.0))
	weather = str(state.get("weather", "clear"))
	dusk_warned = bool(state.get("dusk_warned", false))
	night_kind = str(state.get("night_kind", ""))
	if night_kind.is_empty(): _plan_night()
	night_waves_total = maxi(1, int(state.get("night_waves_total", mini(6, 2 + day_count / 3))))
	# If loading into night, resume a wave instead of silently skipping it.
	if is_night:
		night_wave = maxi(1, int(state.get("night_wave", 1)))
		remaining_to_spawn = maxi(0, int(state.get("remaining_to_spawn", 5 + wave * 2)))
		in_intermission = bool(state.get("in_intermission", false))
		intermission_timer = float(state.get("intermission_timer", 0.0))
	else:
		remaining_to_spawn = 0
		in_intermission = false
		night_wave = 0
	var saved_buffs: Variant = state.get("buffs", {})
	buffs = {}
	if saved_buffs is Dictionary:
		for key in saved_buffs.keys(): buffs[str(key)] = float(saved_buffs[key])
	var saved_tools: Variant = state.get("tools", {})
	if saved_tools is Dictionary:
		for key in tools.keys(): tools[key] = int(saved_tools.get(key, 0))
	home_level = clampi(int(state.get("home_level", 1)), 1, 3)
	home.call("set_home_level", home_level)
	selected_seed = str(state.get("selected_seed", "seeds"))
	var saved_position: Array = state.get("position", [_world_point(Vector2(1440,1092)).x, _world_point(Vector2(1440,1092)).y])
	if saved_position.size() >= 2: player.global_position = Vector2(float(saved_position[0]),float(saved_position[1])).clamp(Vector2(64,64),WORLD_SIZE-Vector2(64,64))
	player.max_health = maxi(10,int(state.get("max_health",10)))
	player.health = clampi(int(state.get("health",player.max_health)),1,player.max_health)
	player.stamina = clampf(float(state.get("stamina",100.0)),0.0,player.max_stamina)
	player.move_speed_bonus = float(state.get("move_speed_bonus",0.0))
	player.damage_bonus = int(state.get("damage_bonus",0))
	player.damage_reduction = int(state.get("damage_reduction",0))
	player.pickup_radius_bonus = float(state.get("pickup_radius_bonus",0.0))
	player.dash_cooldown_factor = float(state.get("dash_cooldown_factor",1.0))
	player.critical_chance = float(state.get("critical_chance",0.0))
	player.extra_projectiles = int(state.get("extra_projectiles",0))
	player.chain_lightning = bool(state.get("chain_lightning",false))
	player.explosive_bullets = bool(state.get("explosive_bullets",false))
	player.dash_blast = bool(state.get("dash_blast",false))
	player.frost_shots = bool(state.get("frost_shots",false))
	player.orbit_blades = int(state.get("orbit_blades",0))
	player.lifesteal = float(state.get("lifesteal",0.0))
	# Armour max-health bonus is already part of the saved max_health.
	player.armor_tier = clampi(int(state.get("armor_tier",0)),0,4)
	player.health_changed.emit(player.health,player.max_health)
	var controller: Node = player.weapons
	for pair in [["unlocked","unlocked"],["blueprints","blueprints"],["loaded","loaded"],["reserve","reserve"]]:
		var saved_array: Variant = state.get(pair[0], [])
		var destination: Array = controller.get(pair[1])
		if saved_array is Array:
			# Older saves have fewer weapons; copy what exists and keep defaults for new ones.
			for i in mini(destination.size(), saved_array.size()):
				destination[i] = bool(saved_array[i]) if pair[1] in ["unlocked","blueprints"] else int(saved_array[i])
			controller.set(pair[1],destination)
	var saved_idx := clampi(int(state.get("weapon_index",0)),0,controller.weapons.size()-1)
	if not bool(controller.unlocked[saved_idx]): saved_idx = 0
	controller.set("weapon_index", saved_idx)
	controller.set("fire_rate_factor",float(state.get("fire_rate_factor",1.0)))
	controller.call("_notify")
	var saved_chests: Array = state.get("chests", [])
	for i in mini(saved_chests.size(),treasure_nodes.size()):
		if bool(saved_chests[i]): treasure_nodes[i].open()
	var saved_broken: Array = state.get("broken_nodes", [])
	var broken_lookup: Dictionary = {}
	for position_data in saved_broken:
		if position_data is Array and position_data.size() >= 2:
			broken_lookup[Vector2i(int(position_data[0]), int(position_data[1]))] = int(position_data[2]) if position_data.size() >= 3 else day_count
	var saved_world_depth: Variant = state.get("world_depth", {})
	if saved_world_depth is Dictionary and is_instance_valid(world_depth):
		world_depth.call("from_dict", saved_world_depth)
	for resource in get_tree().get_nodes_in_group("gatherables"):
		var key := Vector2i(roundi(resource.position.x), roundi(resource.position.y))
		if broken_lookup.has(key): resource.call("restore_broken", int(broken_lookup[key]))
	var saved_crops: Array = state.get("crops", [])
	if version >= 2:
		for crop in crop_root.get_children():
			crop.remove_from_group("crops")
			crop_root.remove_child(crop)
			crop.queue_free()
		building.set("cells", {})
		for saved_crop in saved_crops:
			if not saved_crop is Dictionary: continue
			var plot := _create_plot(Vector2(float(saved_crop.get("x", 0.0)), float(saved_crop.get("y", 0.0))))
			plot.call("restore_crop", bool(saved_crop.get("planted", false)), float(saved_crop.get("growth", 0.0)), self, str(saved_crop.get("crop", "turnip")), bool(saved_crop.get("watered", false)), bool(saved_crop.get("withered", false)))
	else:
		# Phase 2 saves stored seconds of growth on the five starter plots.
		for crop in get_tree().get_nodes_in_group("crops"):
			for saved_crop in saved_crops:
				if absf(crop.position.x-float(saved_crop.get("x",0.0))) < 40.0 and absf(crop.position.y-float(saved_crop.get("y",0.0))) < 40.0:
					var planted := bool(saved_crop.get("planted",false))
					var ready := float(saved_crop.get("growth",0.0)) >= 90.0
					crop.call("restore_crop", planted, 2.0 if ready else 0.0, self, "turnip")
	var saved_structures: Variant = state.get("structures", [])
	if saved_structures is Array: building.call("restore", saved_structures)
	var saved_progression: Variant = state.get("progression", {})
	if saved_progression is Dictionary: progression.call("from_dict", saved_progression)
	for item in inventory.keys(): progression.call("mark_seen", str(item))
	var saved_services: Variant = state.get("services", {})
	if saved_services is Dictionary: services.call("from_dict", saved_services)
	progression.call("check_trials")
	if version == 1: services.call("on_new_day", day_count)
	_apply_buffs()
	if is_instance_valid(hud_view): hud_view.call("set_inventory",inventory)
