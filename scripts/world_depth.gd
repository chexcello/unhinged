extends Node
## Phase 5A world evolution, dynamic events and settlement progression.

var game: Node
var active_event: Dictionary = {}
var event_timer := 0.0
var event_cooldown := 0
var event_history: Array[String] = []
var world_seed := 0
var unhinged_factor := 0.0
var factor_revealed := false
var settlement_level := 1
var discovered_secrets: Dictionary = {}
var world_flags: Dictionary = {}
var merchant_station: Area2D
var oddity_station: Area2D
var event_content_nodes: Array[Node] = []
var gloop_node: Node2D
var companion_timer := 0.0
const GLOOP_GIFTS := [["glowcap", 2], ["berries", 4], ["seeds", 3], ["odd_egg", 1], ["bait", 6], ["relic_shard", 1]]
const AnimalScene := preload("res://scenes/animal.tscn")
const ResourceScript := preload("res://scripts/resource_node.gd")
const Biomes := preload("res://scripts/biomes.gd")

func setup(owner_game: Node) -> void:
	game = owner_game
	if world_seed == 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		world_seed = rng.randi()
	if is_instance_valid(game):
		_refresh_event_station()

func factor_level() -> int:
	return clampi(1 + int(floor(unhinged_factor / 20.0)), 1, 5)

func factor_label() -> String:
	return ["NORMAL-ISH", "UNUSUAL", "CHAOTIC", "ABSURD", "COMPLETELY UNHINGED"][factor_level() - 1]

func factor_state() -> Dictionary:
	return {"value": roundi(unhinged_factor), "level": factor_level(), "label": factor_label(), "revealed": factor_revealed}

func change_factor(amount: float, source: String, announce: bool = true) -> void:
	var before := factor_level()
	unhinged_factor = clampf(unhinged_factor + amount, 0.0, 100.0)
	if unhinged_factor >= 20.0: factor_revealed = true
	if announce and factor_level() != before and is_instance_valid(game):
		var hud: Node = game.get("hud_view")
		if is_instance_valid(hud):
			hud.call("show_banner", "THE WORLD SHIFTS", "%s - %s" % [factor_label(), source.to_upper()])
		game.call("_save_progress")

func on_landmark_discovered(id: String) -> void:
	var amount := 8.0 if str(Biomes.poi(id).get("kind", "")) == "secret" else 2.0
	change_factor(amount, "A PLACE REMEMBERS YOU")

func is_event_active(id: String) -> bool:
	return str(active_event.get("id", "")) == id

func get_settlement_level() -> int:
	return settlement_level

func get_active_event_id() -> String:
	return str(active_event.get("id", ""))

func to_dict() -> Dictionary:
	return {
		"active_event": active_event,
		"event_timer": event_timer,
		"event_cooldown": event_cooldown,
		"event_history": event_history,
		"world_seed": world_seed,
		"unhinged_factor": unhinged_factor,
		"factor_revealed": factor_revealed,
		"settlement_level": settlement_level,
		"discovered_secrets": discovered_secrets,
		"world_flags": world_flags,
	}

func from_dict(data: Dictionary) -> void:
	active_event = (data.get("active_event", {}) as Dictionary).duplicate(true)
	event_timer = maxf(0.0, float(data.get("event_timer", 0.0)))
	event_cooldown = maxi(0, int(data.get("event_cooldown", 0)))
	world_seed = int(data.get("world_seed", world_seed))
	unhinged_factor = clampf(float(data.get("unhinged_factor", 0.0)), 0.0, 100.0)
	factor_revealed = bool(data.get("factor_revealed", unhinged_factor >= 20.0))
	event_history.clear()
	var saved_history: Variant = data.get("event_history", [])
	if saved_history is Array:
		for id in saved_history:
			if id is String: event_history.append(id)
	settlement_level = clampi(int(data.get("settlement_level", 1)), 1, 4)
	discovered_secrets = (data.get("discovered_secrets", {}) as Dictionary).duplicate(true)
	world_flags = (data.get("world_flags", {}) as Dictionary).duplicate(true)
	if is_instance_valid(game):
		var village: Node = game.get("village")
		if is_instance_valid(village) and village.has_method("set_settlement_level"):
			village.call("set_settlement_level", settlement_level)
	_refresh_event_station()
	_spawn_event_content()
	_spawn_companions()

func on_new_day(day: int) -> void:
	event_cooldown = maxi(0, event_cooldown - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + day * 31337
	change_factor(-rng.randf_range(0.5, 1.8), "A QUIETER DAY", false)
	if not world_flags.has("gloop") and factor_level() >= 2 and day >= 3 and rng.randf() < 0.5:
		world_flags["gloop"] = {"gift_day": 0, "met_day": day}
		_spawn_companions()
		if is_instance_valid(game):
			var hud: Node = game.get("hud_view")
			if is_instance_valid(hud): hud.call("show_banner", "SOMETHING FOLLOWS YOU", "A SMALL PURPLE GLOOP HAS CHOSEN YOU. NOBODY KNOWS WHY")
	if active_event.is_empty() and event_cooldown == 0:
		roll_event(day)
	update_settlement()

func roll_event(day: int) -> void:
	var rng := RandomNumberGenerator.new()
	var factor := factor_level()
	var player: Node = game.get("player") if is_instance_valid(game) else null
	var origin: Vector2 = player.global_position if is_instance_valid(player) else Biomes.poi_world("home")
	var biome := Biomes.biome_at(origin)
	var weather := str(game.get("weather")) if is_instance_valid(game) else "clear"
	var is_night := bool(game.get("is_night")) if is_instance_valid(game) else false
	rng.seed = world_seed + day * 104729 + event_history.size() * 15485863 + int(unhinged_factor * 97.0)
	var events: Array[Dictionary] = [
		{"id": "merchant", "name": "MERCHANT CARAVAN", "detail": "THE WEST ROAD OPENS - THE WANDERING MERCHANT ARRIVES", "duration": 240.0, "reward": "coins", "weight": 4.0},
		{"id": "celebration", "name": "BRAMBLEWICK FEAST", "detail": "SETTLEMENT BOND STRONG - FRIENDSHIP GAINS ARE DOUBLED", "duration": 240.0, "reward": "friendship", "weight": 4.0},
		{"id": "resource", "name": "STARFALL CACHE", "detail": "A CRYSTAL DEPOSIT GLEAMS BENEATH THE OLD WATCHTOWER", "duration": 180.0, "reward": "crystals", "weight": 3.0},
		{"id": "wildlife", "name": "RARE WILDLIFE", "detail": "UNUSUAL TRACKS CROSS THE %s" % Biomes.biome_name(biome), "duration": 300.0, "reward": "hide", "weight": 3.0},
		{"id": "invasion", "name": "SHADOW SWARM", "detail": "THE EASTERN TREE LINE IS MOVING - PREPARE THE WALLS", "duration": 210.0, "reward": "combat", "weight": 2.0},
		{"id": "meteor", "name": "METEOR GARDEN", "detail": "A CELESTIAL CRATER AWAKENS ELDERWOOD AND RELIC SHARDS", "duration": 260.0, "reward": "elderwood", "weight": 2.0},
	]
	if day >= 2 and factor >= 2:
		events.append({"id": "giant_chicken", "name": "THE BIG PECK", "detail": "SOMETHING HUGE IS PECKING AROUND THE %s" % Biomes.biome_name(biome), "duration": 220.0, "reward": "", "weight": 0.7 + float(factor - 1) * 0.45})
	if factor >= 3 and (weather == "rain" or is_night or biome in ["mushroom_wilds", "unhinged_reach"]):
		events.append({"id": "odd_machine", "name": "THE CROOKED MACHINE", "detail": "A MACHINE HUMS AT AN IMPOSSIBLE ANGLE - IT IS WAITING FOR A CHOICE", "duration": 180.0, "reward": "", "weight": 0.3 + float(factor - 2) * 0.5})
	events = events.filter(func(event: Dictionary) -> bool: return str(event.id) not in event_history.slice(-3))
	var total_weight := 0.0
	for event in events: total_weight += float(event.weight)
	var pick := rng.randf_range(0.0, total_weight)
	var selected: Dictionary = events.back()
	for event in events:
		pick -= float(event.weight)
		if pick <= 0.0:
			selected = event
			break
	active_event = selected.duplicate(true)
	event_history.append(str(active_event.id))
	while event_history.size() > 8: event_history.pop_front()
	event_timer = float(active_event.duration)
	event_cooldown = 3
	_prepare_event_content()
	if is_instance_valid(game):
		var hud: Node = game.get("hud_view")
		if is_instance_valid(hud): hud.call("show_banner", str(active_event.name), str(active_event.detail))
		game.call("toast", str(active_event.detail), 4.0)
		if str(active_event.id) == "invasion" and game.has_method("spawn_enemy_type"):
			var invasion_player: Node = game.get("player")
			if is_instance_valid(invasion_player):
				for i in 5:
					var angle := TAU * float(i) / 5.0
					game.call("spawn_enemy_type", "stalker", invasion_player.global_position + Vector2.RIGHT.rotated(angle) * 420.0, true)
		_spawn_event_content()
	_refresh_event_station()
	if is_instance_valid(game): game.call("_save_progress")

func _process(delta: float) -> void:
	companion_timer -= delta
	if companion_timer <= 0.0:
		companion_timer = 2.0
		_spawn_companions()
	if active_event.is_empty(): return
	event_timer -= delta
	if event_timer > 0.0: return
	_finish_event()

func _refresh_event_station() -> void:
	if is_instance_valid(merchant_station):
		merchant_station.queue_free()
		merchant_station = null
	if is_instance_valid(oddity_station):
		oddity_station.queue_free()
		oddity_station = null
	if active_event.is_empty() or not is_instance_valid(game):
		return
	if str(active_event.get("id", "")) == "merchant":
		var village: Node2D = game.get("village") as Node2D
		if not is_instance_valid(village): return
		merchant_station = Area2D.new()
		merchant_station.name = "TravellingMerchant"
		merchant_station.position = village.global_position + Vector2(0, 210)
		merchant_station.set_meta("kind", &"travelling_merchant")
		merchant_station.set_meta("title", "WANDERING MERCHANT")
		merchant_station.add_to_group("stations")
		merchant_station.collision_layer = 0
		merchant_station.collision_mask = 0
		game.add_child(merchant_station)
	elif str(active_event.get("id", "")) == "odd_machine" and not bool(active_event.get("resolved", false)):
		var site: Array = active_event.get("site_position", [])
		if site.size() < 2: return
		oddity_station = Area2D.new()
		oddity_station.name = "CrookedMachine"
		oddity_station.global_position = Vector2(float(site[0]), float(site[1]))
		oddity_station.set_meta("kind", &"oddity_site")
		oddity_station.set_meta("title", "CROOKED MACHINE")
		oddity_station.add_to_group("stations")
		oddity_station.collision_layer = 0
		oddity_station.collision_mask = 0
		game.add_child(oddity_station)

func _spawn_event_content() -> void:
	_clear_event_content()
	if not is_instance_valid(game) or active_event.is_empty() or bool(active_event.get("resolved", false)): return
	if not active_event.has("content"):
		_prepare_event_content()
	var actor_root: Node = game.get("actors_root")
	var saved_content: Variant = active_event.get("content", [])
	if not saved_content is Array: return
	for entry_value in saved_content:
		if not entry_value is Dictionary: continue
		var entry: Dictionary = entry_value
		var saved_position: Array = entry.get("position", [])
		if saved_position.size() < 2: continue
		var at := Vector2(float(saved_position[0]), float(saved_position[1]))
		var node: Node2D
		match str(entry.get("kind", "")):
			"fox", "rabbit", "giant_chicken":
				node = AnimalScene.instantiate() as Node2D
				node.call("configure", str(entry.kind))
				if is_instance_valid(actor_root): actor_root.add_child(node)
			"crystal", "elderwood":
				node = Node2D.new()
				node.set_script(ResourceScript)
				node.call("configure", str(entry.kind))
				game.add_child(node)
			_:
				continue
		node.global_position = at
		node.set_meta("world_event_content", true)
		event_content_nodes.append(node)

func _prepare_event_content() -> void:
	if not is_instance_valid(game) or active_event.is_empty(): return
	var content: Array = []
	var player: Node = game.get("player")
	var origin: Vector2 = player.global_position if is_instance_valid(player) else Biomes.poi_world("home")
	if bool(game.get("in_home")):
		var outside_position: Vector2 = game.get("outside_position")
		if outside_position != Vector2.ZERO: origin = outside_position
	var rng := RandomNumberGenerator.new()
	var day := int(game.get("day_count")) if is_instance_valid(game) else 1
	rng.seed = world_seed + day * 65537 + int(unhinged_factor * 193.0)
	match str(active_event.get("id", "")):
		"wildlife":
			for i in 4:
				var angle := TAU * float(i) / 4.0
				var at: Vector2 = (origin + Vector2.RIGHT.rotated(angle) * rng.randf_range(260.0, 520.0)).clamp(Vector2(120, 120), Biomes.WORLD_SIZE - Vector2(120, 120))
				content.append({"kind": "fox" if i % 2 == 0 else "rabbit", "position": [at.x, at.y]})
		"resource":
			for i in 3:
				var at: Vector2 = Biomes.poi_world("watchtower") + Vector2((i - 1) * 38.0, 48.0)
				content.append({"kind": "crystal", "position": [at.x, at.y]})
		"meteor":
			for i in 3:
				var at: Vector2 = Biomes.poi_world("ancient_grove") + Vector2((i - 1) * 42.0, rng.randf_range(-20.0, 20.0))
				content.append({"kind": "elderwood", "position": [at.x, at.y]})
		"giant_chicken":
			var at := (origin + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(180.0, 300.0)).clamp(Vector2(120, 120), Biomes.WORLD_SIZE - Vector2(120, 120))
			content.append({"kind": "giant_chicken", "position": [at.x, at.y]})
		"odd_machine":
			var at := (origin + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * 220.0).clamp(Vector2(120, 120), Biomes.WORLD_SIZE - Vector2(120, 120))
			active_event["site_position"] = [at.x, at.y]
	active_event["content"] = content

func _clear_event_content() -> void:
	for node in event_content_nodes:
		if is_instance_valid(node): node.queue_free()
	event_content_nodes.clear()

func open_merchant() -> void:
	if active_event.is_empty() or str(active_event.get("id", "")) != "merchant":
		game.call("toast", "THE CARAVAN HAS LEFT")
		return
	var rows: Array[Dictionary] = [
		{"id": "merchant:moonstone", "name": "MOONSTONE", "tag": "70 COINS", "detail": "RARE MAGIC MATERIAL", "ready": int(game.call("count", "coins")) >= 70},
		{"id": "merchant:crystals", "name": "CRYSTALS", "tag": "32 COINS", "detail": "FOR CRAFTING AND RELICS", "ready": int(game.call("count", "coins")) >= 32},
		{"id": "merchant:bait", "name": "WORM BAIT", "tag": "8 COINS", "detail": "12-UNIT LUCKY STOCK", "ready": int(game.call("count", "coins")) >= 8},
		{"id": "merchant:elderwood", "name": "ELDERWOOD", "tag": "55 COINS", "detail": "LIMITED TIMBER STOCK", "ready": int(game.call("count", "coins")) >= 55},
		{"id": "close", "name": "FAREWELL", "tag": "", "detail": "", "ready": true},
	]
	game.call("open_menu", "merchant", "WANDERING MERCHANT", "TRAVELER'S STOCK - ONLY HERE DURING THE CARAVAN", rows, "CLICK TO BUY")

func interact_giant_chicken() -> void:
	if not is_event_active("giant_chicken") or bool(active_event.get("resolved", false)):
		game.call("toast", "THE CHICKEN IS BUSY BEING ENORMOUS")
		return
	var rows: Array[Dictionary] = [
		{"id": "feed_chicken", "name": "OFFER 3 BERRIES", "tag": "ODD EGGS", "detail": "A PATIENT OFFER - MAYBE IT LIKES YOU", "ready": int(game.call("count", "berries")) >= 3},
		{"id": "watch_chicken", "name": "WATCH IT PECK", "tag": "NO COST", "detail": "SEE WHAT IT IS LOOKING FOR", "ready": not bool(active_event.get("watched", false))},
		{"id": "close", "name": "GIVE IT SPACE", "tag": "", "detail": "", "ready": true},
	]
	game.call("open_menu", "world_event:giant_chicken", "THE BIG PECK", "IT IS THE SIZE OF A SHED AND VERY FOCUSED ON ONE TINY BERRY.", rows, "CHOOSE")

func interact_oddity() -> void:
	if not is_event_active("odd_machine") or bool(active_event.get("resolved", false)):
		game.call("toast", "THE MACHINE IS QUIET")
		return
	var rows: Array[Dictionary] = [
		{"id": "stabilize", "name": "STABILIZE IT", "tag": "2 CRYSTALS", "detail": "REDUCE WORLD STRANGENESS; THE MACHINE MAY LEAVE A GIFT", "ready": int(game.call("count", "crystals")) >= 2},
		{"id": "overcharge", "name": "OVERCHARGE IT", "tag": "RISKY", "detail": "RAISE WORLD STRANGENESS AND DRAW OUT WHAT IS LISTENING", "ready": true},
		{"id": "close", "name": "LEAVE IT ALONE", "tag": "", "detail": "", "ready": true},
	]
	game.call("open_menu", "world_event:odd_machine", "THE CROOKED MACHINE", "ITS SHADOW POINTS UP. THE HUM CHANGES WHEN YOU LOOK AWAY.", rows, "CHOOSE")

func handle_world_event(event_id: String, row_id: String) -> void:
	if row_id == "watch_chicken":
		if not is_event_active("giant_chicken") or bool(active_event.get("watched", false)): return
		active_event["watched"] = true
		change_factor(2.0, "CURIOSITY ATTRACTS CURIOSITY")
		game.call("toast", "IT PECKS A LITTLE CIRCLE INTO THE DIRT")
		game.call("close_menu")
		return
	if event_id == "giant_chicken" and row_id == "feed_chicken":
		if not game.call("remove_inventory", "berries", 3):
			game.call("toast", "IT NEEDS THREE BERRIES")
			return
		game.call("add_inventory", "odd_egg", 2, false)
		active_event["resolved"] = true
		change_factor(-8.0, "A KIND OFFER SETTLES THE AIR")
		game.call("toast", "THE GIANT CHICKEN LEAVES TWO ODD EGGS")
	elif event_id == "odd_machine" and row_id == "stabilize":
		if not game.call("remove_inventory", "crystals", 2):
			game.call("toast", "THE MACHINE NEEDS TWO CRYSTALS")
			return
		game.call("add_inventory", "moonstone", 1, false)
		active_event["resolved"] = true
		change_factor(-20.0, "THE MACHINE FALLS QUIET")
	elif event_id == "odd_machine" and row_id == "overcharge":
		active_event["resolved"] = true
		change_factor(16.0, "THE MACHINE ANSWERS BACK")
		var site: Array = active_event.get("site_position", [])
		var event_player: Node2D = game.get("player") as Node2D
		var at: Vector2 = Vector2(float(site[0]), float(site[1])) if site.size() >= 2 else event_player.global_position
		for i in 3:
			game.call("spawn_enemy_type", "wraith", at + Vector2.RIGHT.rotated(TAU * float(i) / 3.0) * 112.0, true)
		game.call("toast", "THREE SHADOWS STEP OUT OF THE WRONG ANGLE")
	else:
		return
	game.call("close_menu")
	_finish_event()
	game.call("_save_progress")

func handle_merchant(row_id: String) -> void:
	var catalog := {
		"merchant:moonstone": ["moonstone", 1, 70],
		"merchant:crystals": ["crystals", 3, 32],
		"merchant:bait": ["bait", 12, 8],
		"merchant:elderwood": ["elderwood", 2, 55],
	}
	if not catalog.has(row_id): return
	var purchase: Array = catalog[row_id]
	if not game.call("remove_inventory", "coins", int(purchase[2])):
		game.call("toast", "NOT ENOUGH COINS")
		return
	game.call("add_inventory", str(purchase[0]), int(purchase[1]), false)
	game.call("toast", "MERCHANT SOLD " + str(purchase[1]) + " " + str(purchase[0]).replace("_", " ").to_upper())
	open_merchant()

func _finish_event() -> void:
	var finished_id := str(active_event.get("id", ""))
	var reward := str(active_event.get("reward", ""))
	match reward:
		"coins": game.call("add_inventory", "coins", 35, false)
		"crystals": game.call("add_inventory", "crystals", 2, false)
		"hide": game.call("add_inventory", "hide", 3, false)
		"elderwood":
			game.call("add_inventory", "elderwood", 2, false)
			if game.has_method("summon_boss"):
				var player: Node = game.get("player")
				if is_instance_valid(player):
					game.call("summon_boss", "ashen_drake", player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 460.0)
		"combat":
			game.call("toast", "THE SHADOW SWARM HAS PASSED")
		"friendship":
			var progression: Node = game.get("progression")
			if is_instance_valid(progression):
				for id in ["bertha", "grizzle", "vex", "reel", "pip"]:
					progression.call("add_friendship", id, 1)
	match finished_id:
		"celebration": change_factor(-4.0, "THE VILLAGE FINDS ITS RHYTHM")
		"meteor": change_factor(6.0, "SOMETHING FELL THROUGH")
		"invasion": change_factor(3.0, "THE WILDS TAKE NOTICE")
		"wildlife": change_factor(2.0, "A NEW TRACK CROSSES THE OLD ONES")
	if is_instance_valid(game):
		game.call("toast", "WORLD EVENT ENDED: " + str(active_event.get("name", "EVENT")), 3.0)
	active_event.clear()
	_clear_event_content()
	_refresh_event_station()

func update_settlement() -> void:
	if not is_instance_valid(game): return
	var progression: Node = game.get("progression")
	var structure_count := 0
	var building: Node = game.get("building")
	if is_instance_valid(building):
		structure_count = get_tree().get_nodes_in_group("structures").size()
	var next_level := 1
	if structure_count >= 12 or int(game.get("home_level")) >= 2: next_level = 2
	if structure_count >= 30 or int(game.get("home_level")) >= 3: next_level = 3
	if next_level >= 3 and is_instance_valid(progression) and int(progression.call("stat", "quests_completed")) >= 5: next_level = 4
	if next_level > settlement_level:
		settlement_level = next_level
		world_flags["settlement_level"] = settlement_level
		var village: Node = game.get("village")
		if is_instance_valid(village) and village.has_method("set_settlement_level"):
			village.call("set_settlement_level", settlement_level)
		var hud: Node = game.get("hud_view")
		if is_instance_valid(hud): hud.call("show_banner", "BRAMBLEWICK EVOLVED", "SETTLEMENT LEVEL %d" % settlement_level)

func on_secret_discovered(id: String) -> void:
	if discovered_secrets.has(id): return
	var valid_secrets := ["forgotten_observatory", "sunken_vault", "witch_garden", "ranger_camp", "skyfall_spire"]
	if id not in valid_secrets: return
	discovered_secrets[id] = true
	world_flags["secret_" + id] = true
	change_factor(10.0, "A SECRET CHANGES THE WORLD")
	var rewards := {
		"forgotten_observatory": {"crystals": 2, "moonstone": 1, "coins": 75},
		"sunken_vault": {"relic_shard": 3, "gold_bar": 1, "coins": 100},
		"witch_garden": {"glow_seeds": 2, "glowcap": 3, "coins": 50},
		"ranger_camp": {"elderwood": 3, "hide": 4, "coins": 60},
		"skyfall_spire": {"moonstone": 2, "relic_shard": 2, "coins": 120},
	}
	var reward: Dictionary = rewards.get(id, {"coins": 25})
	if not is_instance_valid(game): return
	var progression: Node = game.get("progression")
	if is_instance_valid(progression):
		var discovered: Dictionary = progression.get("discovered")
		if not discovered.has(id):
			discovered[id] = true
			progression.call("add_stat", "discoveries")
	for item in reward.keys():
		game.call("add_inventory", str(item), int(reward[item]), false)
	var hud: Node = game.get("hud_view")
	if is_instance_valid(hud): hud.call("show_banner", "SECRET DISCOVERED", id.replace("_", " ").to_upper())
	game.call("_save_progress")

func try_secret_puzzle(id: String) -> void:
	if not is_instance_valid(game): return
	if discovered_secrets.has(id):
		game.call("toast", "THIS SECRET IS ALREADY OPEN")
		return
	var puzzles := {
		"forgotten_observatory": {"cost": {"crystals": 2}, "hint": "THE CELESTIAL LOCK NEEDS 2 CRYSTALS"},
		"sunken_vault": {"cost": {"relic_shard": 3}, "hint": "THE SUNKEN SEAL DEMANDS 3 RELIC SHARDS"},
		"witch_garden": {"cost": {"glowcap": 3}, "hint": "THE GARDEN MUST BE FED 3 GLOWCAPS"},
		"ranger_camp": {"cost": {"elderwood": 2, "hide": 1}, "hint": "THE LOST CACHE NEEDS 2 ELDERWOOD AND 1 HIDE"},
		"skyfall_spire": {"cost": {"moonstone": 2, "relic_shard": 2}, "hint": "THE UPSIDE-DOWN SEAL NEEDS 2 MOONSTONE AND 2 RELIC SHARDS"},
	}
	if not puzzles.has(id):
		game.call("toast", "NOTHING ANSWERS")
		return
	var puzzle: Dictionary = puzzles[id]
	var cost: Dictionary = puzzle.cost
	if not game.call("can_afford", cost):
		game.call("toast", str(puzzle.hint))
		return
	for item in cost.keys():
		game.call("remove_inventory", str(item), int(cost[item]))
	on_secret_discovered(id)

## The gloop is a harmless companion that appears once the world gets strange and then stays with this save.
func _spawn_companions() -> void:
	if not world_flags.has("gloop") or is_instance_valid(gloop_node) or not is_instance_valid(game): return
	var actor_root: Node = game.get("actors_root")
	var player: Node2D = game.get("player") as Node2D
	if not is_instance_valid(actor_root) or not is_instance_valid(player) or bool(game.get("in_home")): return
	gloop_node = AnimalScene.instantiate() as Node2D
	gloop_node.call("configure", "gloop")
	actor_root.add_child(gloop_node)
	gloop_node.global_position = player.global_position + Vector2(-70, 30)

func interact_gloop() -> void:
	if not is_instance_valid(game) or not world_flags.has("gloop"): return
	var data: Dictionary = world_flags["gloop"]
	var day := int(game.get("day_count"))
	if int(data.get("gift_day", 0)) < day:
		var rng := RandomNumberGenerator.new()
		rng.seed = world_seed + day * 4099
		var gift: Array = GLOOP_GIFTS[rng.randi_range(0, GLOOP_GIFTS.size() - 1)]
		data["gift_day"] = day
		world_flags["gloop"] = data
		game.call("add_inventory", str(gift[0]), int(gift[1]), false)
		game.call("toast", "THE GLOOP COUGHS UP %d %s. IT SEEMS PROUD" % [int(gift[1]), str(gift[0]).replace("_", " ").to_upper()], 3.0)
		game.call("_save_progress")
		return
	game.call("toast", gloop_remark(), 3.0)

func gloop_remark() -> String:
	var weather := str(game.get("weather")) if is_instance_valid(game) else "clear"
	if bool(game.get("is_night")): return "THE GLOOP GLOWS A LITTLE. IT IS NOT AFRAID OF THE DARK. YOU MIGHT BE"
	if weather == "rain": return "THE GLOOP IS HAPPIER IN THE RAIN. IT IS NOW 10% LARGER"
	if weather == "snow": return "THE GLOOP HAS FROZEN SLIGHTLY. IT WOBBLES SLOWER, WITH DIGNITY"
	if not active_event.is_empty(): return "THE GLOOP STARES TOWARD %s. IT KNOWS SOMETHING" % str(active_event.get("name", "SOMETHING"))
	if factor_level() >= 4: return "THE GLOOP HUMS IN A KEY THAT DOES NOT EXIST"
	return ["THE GLOOP BLINKS. BOTH EYES. SEPARATELY", "THE GLOOP HAS NO GIFT TODAY. IT OFFERS SOLIDARITY", "THE GLOOP IS FOLLOWING YOU. IT IS NOT SORRY"][int(Time.get_ticks_msec() / 1000) % 3]
