extends Node2D

const EnemyScene := preload("res://scenes/enemy.tscn")
const HudScene := preload("res://scenes/hud.tscn")
const TreasureScene := preload("res://scenes/treasure.tscn")
const OrbScript := preload("res://scripts/xp_orb.gd")
const EffectsScript := preload("res://scripts/effects.gd")
const UpgradeCatalog := preload("res://scripts/upgrade_catalog.gd")
const HomeScene := preload("res://scenes/home.tscn")
const WaterScene := preload("res://scenes/water_source.tscn")
const RiverScene := preload("res://scenes/river.tscn")
const AnimalScene := preload("res://scenes/animal.tscn")
const CropScene := preload("res://scenes/crop.tscn")
const HomeInteriorScene := preload("res://scenes/home_interior.tscn")
const DAY_SECONDS := 105.0
const NIGHT_SECONDS := 80.0
const COOKING_SECONDS := 1.65
const CHEST_RESTOCK_DAWNS := 2
const WORLD_SIZE := Vector2(4096, 3072)
const WORLD_SCALE := Vector2(4096.0 / 2880.0, 3072.0 / 1920.0)
const SAVE_PATH := "user://unhinged_progress.json"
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
	{"position": Vector2(2380, 980), "kind": "xp", "name": "OLD XP RELIC", "weapon": &"", "rarity": "RARE", "hold": 1.5}
]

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
var inventory: Dictionary = {"wood": 0, "stone": 0, "seeds": 6, "produce": 0, "raw_meat": 0, "cooked_meat": 0, "scrap": 0, "crystals": 0}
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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game")
	get_tree().paused = false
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
	if not tutorial_seen:
		tutorial_open = true
		hud_view.call("show_tutorial")
		get_tree().paused = true
	_update_hud()

func _process(delta: float) -> void:
	if get_tree().paused: return
	_tick_cooking(delta)
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 4.0
		_save_progress()
	_update_day_night(delta)
	if map_open: hud_view.call("set_map_player", player.global_position, in_home)
	treasure_prompt_timer -= delta
	if treasure_prompt_timer <= 0.0:
		treasure_prompt_timer = 0.14
		_update_treasure_prompt()
	message_timer = maxf(0.0, message_timer - delta)
	if message_timer <= 0.0 and not in_intermission and not level_choice_open:
		_update_hud()
	if game_over or level_choice_open: return
	if in_intermission:
		intermission_timer -= delta
		if intermission_timer <= 0.0:
			in_intermission = false
			wave += 1
			_begin_wave()
		return
	if not is_night or in_home: return
	if remaining_to_spawn > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and get_tree().get_nodes_in_group("enemies").size() < 10:
			spawn_timer = maxf(0.24, 0.68 - wave * 0.025)
			spawn_enemy_type(_pick_enemy_type(), _pick_spawn_position())
			remaining_to_spawn -= 1
	elif get_tree().get_nodes_in_group("enemies").is_empty():
		in_intermission = true
		intermission_timer = 3.5
		message_timer = 3.5
		_update_hud("%s CLEAR! CATCH YOUR BREATH" % _wave_name().to_upper())

func _begin_wave() -> void:
	remaining_to_spawn = 5 + wave * 2
	spawn_timer = 0.15
	message_timer = 2.1
	_update_hud("%s - HERE THEY COME" % _wave_name().to_upper())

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
	for spec in [
		{"at": Vector2(560, 1180), "radius": Vector2(150, 92)},
		{"at": Vector2(2310, 1220), "radius": Vector2(180, 112)},
		{"at": Vector2(900, 420), "radius": Vector2(104, 72)},
		{"at": Vector2(260, 1220), "radius": Vector2(104, 68)},
		{"at": Vector2(940, 1470), "radius": Vector2(132, 84)},
		{"at": Vector2(1960, 390), "radius": Vector2(126, 76)},
		{"at": Vector2(2690, 1320), "radius": Vector2(112, 74)},
		{"at": Vector2(740, 420), "radius": Vector2(84, 56)},
		{"at": Vector2(1980, 1510), "radius": Vector2(104, 66)}
	]:
		var pond := WaterScene.instantiate()
		pond.position = _world_point(spec.at)
		pond.scale = WORLD_SCALE
		pond.call("configure", spec.radius)
		pond.z_index = -2
		add_child(pond)
		outdoor_nodes.append(pond)
	home = HomeScene.instantiate()
	home.position = _world_point(Vector2(1440, 960))
	add_child(home)
	outdoor_nodes.append(home)
	hud_view.call("set_inventory", inventory)
	hud_view.call("set_map_player", player.global_position, false)
	player.global_position = _world_point(Vector2(1440, 1010))
	for at in [Vector2(1290, 1190), Vector2(1360, 1190), Vector2(1430, 1190), Vector2(1500, 1190), Vector2(1570, 1190)]:
		var crop := CropScene.instantiate()
		crop.position = _world_point(at)
		add_child(crop)
		outdoor_nodes.append(crop)
	_spawn_wildlife()

func _spawn_wildlife() -> void:
	for spec in [{"kind":"chicken", "at":Vector2(980, 1120)}, {"kind":"chicken", "at":Vector2(1720, 1170)}, {"kind":"deer", "at":Vector2(700, 720)}, {"kind":"deer", "at":Vector2(2220, 720)}, {"kind":"boar", "at":Vector2(2040, 1420)}, {"kind":"chicken", "at":Vector2(900, 1370)}]:
		var animal := AnimalScene.instantiate()
		animal.call("configure", spec.kind)
		animal.position = _world_point(spec.at)
		add_child(animal)
		outdoor_nodes.append(animal)
		animal.meat_dropped.connect(_on_meat_dropped)

func _update_day_night(delta: float) -> void:
	day_clock += delta
	var phase_length := NIGHT_SECONDS if is_night else DAY_SECONDS
	var phase := clampf(day_clock / phase_length, 0.0, 1.0)
	var blend := 0.0
	if is_night:
		blend = 1.0 - smoothstep(0.78, 1.0, phase)
	else:
		blend = smoothstep(0.78, 1.0, phase)
	if is_instance_valid(atmosphere): atmosphere.color = Color("fff4d8").lerp(Color("777cbd"), blend) if not in_home else Color("fff4d8")
	if day_clock < phase_length: return
	day_clock = 0.0
	if is_night:
		is_night = false
		for enemy in get_tree().get_nodes_in_group("enemies"): enemy.queue_free()
		remaining_to_spawn = 0
		wave += 1
		_regenerate_world()
		_update_hud("SUNRISE - CREATURES FLEE; GATHERABLES REGROWN")
	else:
		is_night = true
		_begin_wave()

func _on_blueprint_found(name: String, rarity: String) -> void:
	_update_hud("%s BLUEPRINT - %s: CRAFT AT HOME" % [rarity, name])
	message_timer = 4.0

func _on_meat_dropped(amount: int, at: Vector2) -> void:
	add_inventory("raw_meat", amount)
	spawn_burst(at, Color("ff986f"), 9)
	_update_hud("RAW MEAT +%d - COOK AT HOME" % amount)

func _near_water() -> bool:
	for water in get_tree().get_nodes_in_group("water_sources"):
		if water.call("distance_to", player.global_position) < 75.0: return true
	return false

func is_player_sheltered() -> bool:
	return in_home

func _wave_name() -> String:
	if is_night:
		return "NIGHT %d" % wave
	return "WAVE %d" % wave

func _world_point(base_point: Vector2) -> Vector2:
	return base_point * WORLD_SCALE

func add_inventory(item: String, amount: int) -> void:
	if amount <= 0: return
	inventory[item] = int(inventory.get(item, 0)) + amount
	if is_instance_valid(hud_view): hud_view.call("set_inventory", inventory)
	var item_names := {"wood":"WOOD", "stone":"STONE", "raw_meat":"RAW MEAT", "cooked_meat":"COOKED MEAT", "seeds":"SEEDS", "produce":"PRODUCE", "scrap":"SCRAP", "crystals":"CRYSTALS"}
	_update_hud("+%d %s STORED" % [amount, str(item_names.get(item, item.to_upper()))])
	message_timer = 2.0
	_save_progress()

func _nearest_station() -> Node2D:
	var nearest: Node2D
	var best := 90.0
	for station in get_tree().get_nodes_in_group("stations"):
		var distance: float = station.global_position.distance_to(player.global_position)
		if distance < best:
			best = distance
			nearest = station
	return nearest

func _interact() -> void:
	if _near_water():
		if player.health < player.max_health:
			player.heal(1)
			_update_hud("FRESH WATER - YOU FEEL RESTORED")
		else:
			_update_hud("FRESH WATER - ALREADY FEELING FINE")
		message_timer = 2.0
		return
	var nearest_crop: Node2D
	var crop_distance := 62.0
	for crop in get_tree().get_nodes_in_group("crops"):
		var distance: float = crop.global_position.distance_to(player.global_position)
		if distance < crop_distance:
			crop_distance = distance
			nearest_crop = crop
	if nearest_crop:
		if nearest_crop.call("is_ready_to_harvest"):
			nearest_crop.call("harvest")
			add_inventory("produce", 1)
			_update_hud("HARVESTED PRODUCE +1")
		elif not nearest_crop.get("planted") and int(inventory.seeds) > 0:
			nearest_crop.call("plant", self)
			inventory.seeds = int(inventory.seeds) - 1
			hud_view.call("set_inventory", inventory)
			_save_progress()
			_update_hud("PLANTED A SEED - GROWS DURING THE DAY")
		else: _update_hud("CROP NEEDS DAYLIGHT" if nearest_crop.get("planted") else "NO SEEDS LEFT")
		message_timer = 2.0
		return
	var station := _nearest_station()
	if not station: return
	_use_station(station)

func _use_station(station: Node2D) -> void:
	match station.get_meta("kind"):
		&"door": _toggle_home()
		&"bed":
			day_clock = 0.0
			is_night = not is_night
			if is_night:
				_begin_wave()
			else:
				for enemy in get_tree().get_nodes_in_group("enemies"): enemy.queue_free()
				remaining_to_spawn = 0
				_regenerate_world()
				_update_hud("YOU WAKE UP - GATHERABLES REGROWN")
			_save_progress()
		&"stove":
			_cook_food()
		&"cooker":
			if cooker_built: _cook_food()
			else: _update_hud("CRAFT A COOKER AT THE WORKBENCH FIRST")
		&"bench": _show_craft_panel()

func _toggle_home() -> void:
	if not in_home:
		outside_position = player.global_position
		in_home = true
		for node in outdoor_nodes:
			if is_instance_valid(node): node.visible = false
		arena.visible = false
		for group in ["treasures", "wildlife", "gatherables", "enemies"]:
			for node in get_tree().get_nodes_in_group(group): node.visible = false
		interior = HomeInteriorScene.instantiate()
		interior.position = Vector2(5000,5000)
		add_child(interior)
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

func _cook_food() -> void:
	if not cooker_built:
		_update_hud("BUILD A COOKER AT THE WORKBENCH")
		return
	if cooking_timer > 0.0:
		_update_hud("COOKER IS BUSY - %d MEALS COOKING" % pending_meals)
		return
	var meat := int(inventory.raw_meat)
	var produce := int(inventory.produce)
	var cooked := meat + produce
	if cooked <= 0:
		_update_hud("COOKER: NO RAW MEAT OR PRODUCE")
		return
	inventory.raw_meat = 0
	inventory.produce = 0
	pending_meals = cooked
	cooking_timer = COOKING_SECONDS
	if is_instance_valid(interior): interior.call("start_cooking", cooking_timer)
	hud_view.call("set_inventory", inventory)
	_update_hud("COOKING %d MEALS - WATCH THE HEARTH" % cooked)
	message_timer = COOKING_SECONDS
	_save_progress()

func _tick_cooking(delta: float) -> void:
	if cooking_timer <= 0.0: return
	cooking_timer = maxf(0.0, cooking_timer - delta)
	if cooking_timer > 0.0 or pending_meals <= 0: return
	var cooked := pending_meals
	pending_meals = 0
	inventory.cooked_meat = int(inventory.cooked_meat) + cooked
	if is_instance_valid(hud_view): hud_view.call("set_inventory", inventory)
	_update_hud("COOKED %d MEALS - PRESS F TO EAT" % cooked)
	message_timer = 2.5
	_save_progress()

func _regenerate_world() -> void:
	for resource in get_tree().get_nodes_in_group("gatherables"):
		if resource.get("broken") and resource.global_position.distance_to(player.global_position) > 64.0:
			resource.call("regrow")
	dawns_since_chest_restock += 1
	if dawns_since_chest_restock < CHEST_RESTOCK_DAWNS: return
	dawns_since_chest_restock = 0
	for chest in treasure_nodes:
		if chest.opened and chest.global_position.distance_to(player.global_position) > 56.0:
			chest.call("regenerate")

func _show_craft_panel() -> void:
	if craft_panel_open: return
	var choices: Array[Dictionary] = player.weapons.call("craft_options", int(inventory.scrap), int(inventory.crystals))
	var sword_index: int = player.weapons.get("weapons").find_custom(func(data: WeaponData) -> bool: return data.id == &"sword")
	var is_sword_owned: bool = sword_index >= 0 and bool(player.weapons.get("unlocked")[sword_index])
	if not is_sword_owned: choices.append({"id": &"craft_sword", "name": "ROUGH SWORD", "rarity": "HANDMADE", "recipe": "3 WOOD + 2 STONE", "ready": int(inventory.wood) >= 3 and int(inventory.stone) >= 2})
	if not cooker_built: choices.append({"id": &"craft_cooker", "name": "STONE COOKER", "rarity": "HOME", "recipe": "8 WOOD + 10 STONE", "ready": int(inventory.wood) >= 8 and int(inventory.stone) >= 10})
	choices.append({"id": &"craft_seeds", "name": "SEED PACK x3", "rarity": "FARMING", "recipe": "2 PRODUCE", "ready": int(inventory.produce) >= 2})
	craft_panel_open = true
	get_tree().paused = true
	hud_view.call("show_craft_choices", choices, int(inventory.scrap), int(inventory.crystals))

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
	var nearest: Node2D
	var best_distance := 100.0
	for treasure in get_tree().get_nodes_in_group("treasures"):
		if treasure.opened: continue
		var distance: float = player.global_position.distance_to(treasure.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = treasure
	var prompt := ""
	var station := _nearest_station()
	if station and station.global_position.distance_to(player.global_position) < 82.0:
		var kind := StringName(station.get_meta("kind", &""))
		if kind == &"cooker" and not cooker_built:
			prompt = "COOKER NEEDS BUILDING - CLICK OR E AT WORKBENCH"
		elif kind == &"bed":
			prompt = "CLICK OR E - REST UNTIL %s" % ("MORNING" if is_night else "NIGHT")
		elif kind == &"bench":
			prompt = "CLICK OR E - WORKBENCH (CRAFT/BUILD)"
		elif kind == &"door":
			prompt = "CLICK OR E - %s" % ("LEAVE HOME" if in_home else "ENTER HOME")
		else:
			prompt = "CLICK OR E - %s" % str(station.get_meta("title", "INTERACT"))
	elif nearest:
		var progress_percent := int(roundf(float(nearest.open_progress) / float(nearest.hold_duration) * 100.0))
		prompt = "HOLD E - %s - %d%%" % [str(nearest.display_name), progress_percent]
	hud_view.call("set_nearby_treasure", prompt)

func _on_treasure_opened(nearest: Area2D) -> void:
	var cache_name: String = nearest.get("display_name")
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
	spawn_burst(nearest.global_position, Color("ffd46f"), 18)
	message_timer = 2.5
	_save_progress()

func _pick_enemy_type() -> String:
	var roll := randi_range(0, 99)
	if wave == 1: return "fast" if roll < 20 else "melee"
	if wave == 2:
		if roll < 18: return "fast"
		if roll < 36: return "ranged"
		return "melee"
	if wave >= 5 and roll < 12: return "summoner"
	if wave >= 4 and roll < 24: return "flying"
	if roll < 36: return "heavy"
	if roll < 51: return "explosive"
	if roll < 68: return "ranged"
	if roll < 83: return "fast"
	return "melee"

func _pick_spawn_position() -> Vector2:
	for _i in 12:
		var angle := randf_range(0.0, TAU)
		var radius := randf_range(360.0, 520.0)
		var point: Vector2 = player.global_position + Vector2.RIGHT.rotated(angle) * radius
		point = point.clamp(Vector2(96, 96), WORLD_SIZE - Vector2(96, 96))
		# Avoid spawning inside home/shelter footprint and keep some distance from player.
		if point.distance_to(home.global_position) < 180.0:
			continue
		if point.distance_to(player.global_position) < 260.0:
			continue
		return point
	return (player.global_position + Vector2(420, 0)).clamp(Vector2(96, 96), WORLD_SIZE - Vector2(96, 96))

func spawn_enemy_type(type_name: String, world_position: Vector2) -> void:
	if not is_night or in_home: return
	if get_tree().get_nodes_in_group("enemies").size() >= 15: return
	var enemy := EnemyScene.instantiate()
	enemy.call("configure", type_name, wave)
	enemy.global_position = world_position.clamp(Vector2(58, 58), WORLD_SIZE - Vector2(58, 58))
	add_child(enemy)
	enemy.died.connect(_on_enemy_died)

func _on_enemy_died(reward: int, world_position: Vector2) -> void:
	kills += 1
	spawn_burst(world_position, Color("e897ff"), 6)
	var orb := Area2D.new()
	orb.set_script(OrbScript)
	orb.global_position = world_position
	orb.call("setup", reward)
	add_child(orb)
	orb.collected.connect(_on_xp_collected)
	_update_hud()

func _on_xp_collected(amount: int) -> void:
	xp_total += amount
	level_xp += amount
	message_timer = 0.85
	_update_hud("XP SCOOP +%d" % amount)
	if level_xp >= next_level_xp and not level_choice_open:
		_open_level_choice()
	_save_progress()

func _open_level_choice() -> void:
	level_choice_open = true
	level_xp -= next_level_xp
	level += 1
	next_level_xp = 5 + level * 3
	var choices: Array[UpgradeData] = []
	var pool := upgrades.duplicate()
	pool.shuffle()
	for i in mini(3, pool.size()): choices.append(pool[i])
	_update_hud("LEVEL UP!")
	get_tree().paused = true
	hud_view.call("show_upgrade_choices", choices)

func _on_upgrade_selected(upgrade: UpgradeData) -> void:
	player.apply_upgrade(upgrade.stat, upgrade.amount)
	level_choice_open = false
	get_tree().paused = false
	spawn_burst(player.global_position, upgrade.icon_color, 16)
	_update_hud("TAKEN: " + upgrade.display_name)
	message_timer = 2.0
	if level_xp >= next_level_xp:
		_open_level_choice()
	_save_progress()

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
	_save_progress(true)
	get_tree().paused = true
	hud_view.call("show_game_over", kills, xp_total)

func _update_hud(status: String = "") -> void:
	if is_instance_valid(hud_view):
		var phase_label := ("NIGHT %d" % wave) if is_night else ("DAY %d" % wave)
		if status.is_empty() and is_night and not in_intermission and not level_choice_open:
			status = phase_label
		hud_view.call("set_run_stats", kills, xp_total, level, level_xp, next_level_xp, wave, status)
		hud_view.call("set_inventory", inventory)

func spawn_damage_number(at: Vector2, amount: int, critical: bool = false) -> void:
	effects.call("spawn_damage_number", at, amount, critical)

func spawn_burst(at: Vector2, color: Color, count: int = 8) -> void:
	if is_instance_valid(effects): effects.call("spawn_burst", at, color, count)

func _unhandled_input(event: InputEvent) -> void:
	if craft_panel_open and event.is_action_pressed("ui_cancel"):
		craft_panel_open = false
		hud_view.call("close_craft_choices")
		get_tree().paused = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not get_tree().paused and in_home:
		var mouse_world := player.get_global_mouse_position()
		for station in get_tree().get_nodes_in_group("stations"):
			if not is_instance_valid(station): continue
			var station_radius := 112.0 if station.get_meta("kind") == &"cooker" else 92.0
			if station.global_position.distance_to(mouse_world) <= station_radius and station.global_position.distance_to(player.global_position) <= 130.0:
				_use_station(station)
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("interact") and not event.is_echo() and not get_tree().paused:
		_interact()
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if inventory_open:
			inventory_open = false
			hud_view.call("set_inventory_open", inventory_open, inventory)
			return
		if map_open:
			map_open = false
			hud_view.call("set_map_open", map_open)
			return
	if event.is_action_pressed("inventory") and not event.is_echo():
		inventory_open = not inventory_open
		hud_view.call("set_inventory_open", inventory_open, inventory)
	if event.is_action_pressed("map") and not event.is_echo():
		map_open = not map_open
		hud_view.call("set_map_open", map_open)
	if event.is_action_pressed("eat") and not event.is_echo():
		if int(inventory.cooked_meat) > 0:
			inventory.cooked_meat = int(inventory.cooked_meat) - 1
			player.heal(1)
			hud_view.call("set_inventory", inventory)
			_update_hud("THAT HIT THE SPOT")
			_save_progress()
		elif int(inventory.raw_meat) > 0:
			_update_hud("RAW MEAT ISN'T SAFE TO EAT - COOK IT AT HOME")
		elif int(inventory.produce) > 0:
			_update_hud("COOK THE PRODUCE AT HOME BEFORE EATING")
		else:
			_update_hud("NO FOOD YET - HUNT ANIMALS OR GROW CROPS")
		message_timer = 2.5
	if game_over and event.is_action_pressed("dash"):
		get_tree().paused = false
		_save_progress(true)
		get_tree().reload_current_scene()

func _on_craft_selected(weapon_id: StringName) -> void:
	if weapon_id == &"craft_sword":
		if int(inventory.wood) >= 3 and int(inventory.stone) >= 2:
			inventory.wood = int(inventory.wood) - 3
			inventory.stone = int(inventory.stone) - 2
			player.weapons.call("unlock_id", &"sword")
			_update_hud("CRAFTED A ROUGH SWORD")
	elif weapon_id == &"craft_cooker":
		if int(inventory.wood) >= 8 and int(inventory.stone) >= 10:
			inventory.wood = int(inventory.wood) - 8
			inventory.stone = int(inventory.stone) - 10
			cooker_built = true
			_update_hud("COOKER BUILT - USE THE HEARTH TO COOK")
	elif weapon_id == &"craft_seeds":
		if int(inventory.produce) >= 2:
			inventory.produce = int(inventory.produce) - 2
			inventory.seeds = int(inventory.seeds) + 3
			_update_hud("CRAFTED THREE SEEDS")
	else:
		var result: Dictionary = player.weapons.call("craft_weapon", weapon_id, int(inventory.scrap), int(inventory.crystals))
		if not result.is_empty():
			inventory.scrap = int(inventory.scrap) - int(result.scrap)
			inventory.crystals = int(inventory.crystals) - int(result.crystals)
			_update_hud("CRAFTED %s" % player.weapons.get("weapons")[player.weapons.get("weapon_index")].display_name)
	hud_view.call("set_inventory", inventory)
	craft_panel_open = false
	get_tree().paused = false
	_save_progress()

func _on_tutorial_closed() -> void:
	tutorial_open = false
	tutorial_seen = true
	get_tree().paused = false
	_save_progress()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player):
		_save_progress()

func _save_progress(after_death: bool = false) -> void:
	if not is_instance_valid(player) or not is_instance_valid(player.weapons): return
	var broken_nodes: Array = []
	for node in get_tree().get_nodes_in_group("gatherables"):
		if node.get("broken"):
			broken_nodes.append([roundi(node.position.x), roundi(node.position.y)])
	var crop_data: Array = []
	for crop in get_tree().get_nodes_in_group("crops"):
		crop_data.append({"x": crop.position.x, "y": crop.position.y, "planted": crop.get("planted"), "growth": crop.get("growth")})
	var chest_data: Array = []
	for treasure in treasure_nodes: chest_data.append(treasure.opened)
	var saved_position: Vector2 = _world_point(Vector2(1440,1010)) if after_death else (outside_position if in_home else player.global_position)
	var weapons: Node = player.weapons
	var state := {
		"version": 1,
		"inventory": inventory,
		"cooker_built": cooker_built,
		"cooking_timer": cooking_timer,
		"pending_meals": pending_meals,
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
		"wave": wave,
		"kills": kills,
		"xp_total": xp_total,
		"level": level,
		"level_xp": level_xp,
		"next_level_xp": next_level_xp,
		"is_night": false if after_death else is_night,
		"day_clock": 0.0 if after_death else day_clock,
		"remaining_to_spawn": 0 if after_death else remaining_to_spawn,
		"in_intermission": false if after_death else in_intermission,
		"intermission_timer": 0.0 if after_death else intermission_timer,
		"unlocked": weapons.get("unlocked"),
		"blueprints": weapons.get("blueprints"),
		"loaded": weapons.get("loaded"),
		"reserve": weapons.get("reserve"),
		"weapon_index": weapons.get("weapon_index"),
		"fire_rate_factor": weapons.get("fire_rate_factor"),
		"broken_nodes": broken_nodes,
		"crops": crop_data,
		"chests": chest_data
	}
	var json := JSON.stringify(state)
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		file = FileAccess.open(ProjectSettings.globalize_path("res://unhinged_progress.json"), FileAccess.WRITE)
	if file:
		file.store_string(json)
		file.close()

func _load_progress() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null and FileAccess.file_exists("res://unhinged_progress.json"):
		file = FileAccess.open("res://unhinged_progress.json", FileAccess.READ)
	if file == null: return
	var loaded_state: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not loaded_state is Dictionary or int(loaded_state.get("version", 0)) != 1: return
	var state: Dictionary = loaded_state
	var saved_inventory: Variant = state.get("inventory", {})
	if saved_inventory is Dictionary:
		for item in inventory: inventory[item] = int(saved_inventory.get(item, inventory[item]))
	cooker_built = bool(state.get("cooker_built", false))
	cooking_timer = clampf(float(state.get("cooking_timer", 0.0)), 0.0, COOKING_SECONDS)
	pending_meals = maxi(0, int(state.get("pending_meals", 0)))
	dawns_since_chest_restock = clampi(int(state.get("dawns_since_chest_restock", 0)), 0, CHEST_RESTOCK_DAWNS - 1)
	tutorial_seen = bool(state.get("tutorial_seen", false))
	wave = maxi(1, int(state.get("wave", 1)))
	kills = maxi(0, int(state.get("kills", 0)))
	xp_total = maxi(0, int(state.get("xp_total", 0)))
	level = maxi(1, int(state.get("level", 1)))
	level_xp = maxi(0, int(state.get("level_xp", 0)))
	next_level_xp = maxi(1, int(state.get("next_level_xp", 5 + level * 3)))
	is_night = bool(state.get("is_night", false))
	day_clock = float(state.get("day_clock", 0.0))
	# If loading into night, resume a wave instead of silently skipping it.
	if is_night:
		remaining_to_spawn = maxi(0, int(state.get("remaining_to_spawn", 5 + wave * 2)))
		in_intermission = bool(state.get("in_intermission", false))
		intermission_timer = float(state.get("intermission_timer", 0.0))
	else:
		remaining_to_spawn = 0
		in_intermission = false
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
	player.health_changed.emit(player.health,player.max_health)
	var controller: Node = player.weapons
	for pair in [["unlocked","unlocked"],["blueprints","blueprints"],["loaded","loaded"],["reserve","reserve"]]:
		var saved_array: Variant = state.get(pair[0], [])
		var destination: Array = controller.get(pair[1])
		if saved_array is Array and saved_array.size() == destination.size():
			for i in destination.size():
				destination[i] = bool(saved_array[i]) if pair[1] in ["unlocked","blueprints"] else int(saved_array[i])
			controller.set(pair[1],destination)
	controller.set("weapon_index",clampi(int(state.get("weapon_index",0)),0,controller.weapons.size()-1))
	controller.set("fire_rate_factor",float(state.get("fire_rate_factor",1.0)))
	controller.call("_notify")
	var saved_chests: Array = state.get("chests", [])
	for i in mini(saved_chests.size(),treasure_nodes.size()):
		if bool(saved_chests[i]): treasure_nodes[i].open()
	var saved_broken: Array = state.get("broken_nodes", [])
	for resource in get_tree().get_nodes_in_group("gatherables"):
		for position_data in saved_broken:
			if position_data is Array and position_data.size() >= 2 and absf(resource.position.x-float(position_data[0])) < 1.0 and absf(resource.position.y-float(position_data[1])) < 1.0:
				resource.call("restore_broken")
	var saved_crops: Array = state.get("crops", [])
	for crop in get_tree().get_nodes_in_group("crops"):
		for saved_crop in saved_crops:
			if absf(crop.position.x-float(saved_crop.get("x",0.0))) < 1.0 and absf(crop.position.y-float(saved_crop.get("y",0.0))) < 1.0:
				crop.call("restore_crop",bool(saved_crop.get("planted",false)),float(saved_crop.get("growth",0.0)),self)
	if is_instance_valid(hud_view): hud_view.call("set_inventory",inventory)
