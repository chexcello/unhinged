extends Node
## Phase 5A world evolution, dynamic events and settlement progression.

var game: Node
var active_event: Dictionary = {}
var event_timer := 0.0
var event_cooldown := 0
var settlement_level := 1
var discovered_secrets: Dictionary = {}
var world_flags: Dictionary = {}
var merchant_station: Area2D
var event_content_nodes: Array[Node] = []
const AnimalScene := preload("res://scenes/animal.tscn")
const ResourceScript := preload("res://scripts/resource_node.gd")
const Biomes := preload("res://scripts/biomes.gd")

func setup(owner_game: Node) -> void:
	game = owner_game
	if is_instance_valid(game):
		_refresh_event_station()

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
		"settlement_level": settlement_level,
		"discovered_secrets": discovered_secrets,
		"world_flags": world_flags,
	}

func from_dict(data: Dictionary) -> void:
	active_event = (data.get("active_event", {}) as Dictionary).duplicate(true)
	event_timer = maxf(0.0, float(data.get("event_timer", 0.0)))
	event_cooldown = maxi(0, int(data.get("event_cooldown", 0)))
	settlement_level = clampi(int(data.get("settlement_level", 1)), 1, 4)
	discovered_secrets = (data.get("discovered_secrets", {}) as Dictionary).duplicate(true)
	world_flags = (data.get("world_flags", {}) as Dictionary).duplicate(true)
	if is_instance_valid(game):
		var village: Node = game.get("village")
		if is_instance_valid(village) and village.has_method("set_settlement_level"):
			village.call("set_settlement_level", settlement_level)
	_refresh_event_station()
	_spawn_event_content()

func on_new_day(day: int) -> void:
	event_cooldown = maxi(0, event_cooldown - 1)
	if active_event.is_empty() and event_cooldown == 0:
		roll_event(day)
	update_settlement()

func roll_event(day: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 104729 + 73
	var roll := rng.randi_range(0, 5)
	var events: Array[Dictionary] = [
		{"id": "merchant", "name": "MERCHANT CARAVAN", "detail": "THE WEST ROAD OPENS - THE WANDERING MERCHANT ARRIVES", "duration": 240.0, "reward": "coins"},
		{"id": "celebration", "name": "BRAMBLEWICK FEAST", "detail": "SETTLEMENT BOND STRONG - FRIENDSHIP GAINS ARE DOUBLED", "duration": 240.0, "reward": "friendship"},
		{"id": "resource", "name": "STARFALL CACHE", "detail": "A CRYSTAL DEPOSIT GLEAMS BENEATH THE OLD WATCHTOWER", "duration": 180.0, "reward": "crystals"},
		{"id": "wildlife", "name": "RARE WILDLIFE", "detail": "MOON-HAWKS AND FOXES HAVE APPEARED ACROSS THE WILDS", "duration": 300.0, "reward": "hide"},
		{"id": "invasion", "name": "SHADOW SWARM", "detail": "THE EASTERN TREE LINE IS MOVING - PREPARE THE WALLS", "duration": 210.0, "reward": "combat"},
		{"id": "meteor", "name": "METEOR GARDEN", "detail": "A CELESTIAL CRATER AWAKENS ELDERWOOD AND RELIC SHARDS", "duration": 260.0, "reward": "elderwood"},
	]
	active_event = events[roll].duplicate(true)
	event_timer = float(active_event.duration)
	event_cooldown = 3
	_prepare_event_content()
	if is_instance_valid(game):
		var hud: Node = game.get("hud_view")
		if is_instance_valid(hud): hud.call("show_banner", str(active_event.name), str(active_event.detail))
		game.call("toast", str(active_event.detail), 4.0)
		if str(active_event.id) == "invasion" and game.has_method("spawn_enemy_type"):
			var player: Node = game.get("player")
			if is_instance_valid(player):
				for i in 5:
					var angle := TAU * float(i) / 5.0
					game.call("spawn_enemy_type", "stalker", player.global_position + Vector2.RIGHT.rotated(angle) * 420.0, true)
		_spawn_event_content()
	_refresh_event_station()

func _process(delta: float) -> void:
	if active_event.is_empty(): return
	event_timer -= delta
	if event_timer > 0.0: return
	_finish_event()

func _refresh_event_station() -> void:
	if is_instance_valid(merchant_station):
		merchant_station.queue_free()
		merchant_station = null
	if active_event.is_empty() or str(active_event.get("id", "")) != "merchant" or not is_instance_valid(game):
		return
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

func _spawn_event_content() -> void:
	_clear_event_content()
	if not is_instance_valid(game) or active_event.is_empty(): return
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
			"fox", "rabbit":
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
	var origin: Vector2 = player.global_position if is_instance_valid(player) else Vector2(2048, 1536)
	match str(active_event.get("id", "")):
		"wildlife":
			for i in 4:
				var angle := TAU * float(i) / 4.0
				var at: Vector2 = (origin + Vector2.RIGHT.rotated(angle) * randf_range(260.0, 520.0)).clamp(Vector2(120, 120), Vector2(3976, 2952))
				content.append({"kind": "fox" if i % 2 == 0 else "rabbit", "position": [at.x, at.y]})
		"resource":
			for i in 3:
				var at: Vector2 = Biomes.poi_world("watchtower") + Vector2((i - 1) * 38.0, 48.0)
				content.append({"kind": "crystal", "position": [at.x, at.y]})
		"meteor":
			for i in 3:
				var at: Vector2 = Biomes.poi_world("ancient_grove") + Vector2((i - 1) * 42.0, randf_range(-20.0, 20.0))
				content.append({"kind": "elderwood", "position": [at.x, at.y]})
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
	var valid_secrets := ["forgotten_observatory", "sunken_vault", "witch_garden", "ranger_camp"]
	if id not in valid_secrets: return
	discovered_secrets[id] = true
	world_flags["secret_" + id] = true
	var rewards := {
		"forgotten_observatory": {"crystals": 2, "moonstone": 1, "coins": 75},
		"sunken_vault": {"relic_shard": 3, "gold_bar": 1, "coins": 100},
		"witch_garden": {"glow_seeds": 2, "glowcap": 3, "coins": 50},
		"ranger_camp": {"elderwood": 3, "hide": 4, "coins": 60},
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
