extends Node
## Long-term progression: statistics, achievements, discoveries, explored map, villager
## friendship, quests, unlock flags and defeated bosses. Fully serialisable.

signal achievement_unlocked(title: String, description: String)
signal trial_completed(id: String, title: String, reward: Dictionary)

const FOG_COLS := 112
const FOG_ROWS := 84
const LEGACY_FOG_COLS := 64
const LEGACY_FOG_ROWS := 48
const ACHIEVEMENTS := [
	{"id": "first_wood", "title": "TIMBER!", "desc": "Chop your first tree", "stat": "trees_chopped", "goal": 1},
	{"id": "lumberjack", "title": "LUMBERJACK", "desc": "Chop 50 trees", "stat": "trees_chopped", "goal": 50},
	{"id": "rock_bottom", "title": "ROCK BOTTOM", "desc": "Mine 25 ore nodes", "stat": "ores_mined", "goal": 25},
	{"id": "green_thumb", "title": "GREEN THUMB", "desc": "Harvest 10 crops", "stat": "crops_harvested", "goal": 10},
	{"id": "big_farmer", "title": "BUMPER CROP", "desc": "Harvest 60 crops", "stat": "crops_harvested", "goal": 60},
	{"id": "gone_fishing", "title": "GONE FISHING", "desc": "Catch 10 fish", "stat": "fish_caught", "goal": 10},
	{"id": "chef", "title": "HOME CHEF", "desc": "Cook 15 meals", "stat": "meals_cooked", "goal": 15},
	{"id": "maker", "title": "MAKER", "desc": "Craft 25 items", "stat": "items_crafted", "goal": 25},
	{"id": "architect", "title": "ARCHITECT", "desc": "Place 40 structures", "stat": "structures_placed", "goal": 40},
	{"id": "survivor", "title": "SURVIVOR", "desc": "Survive 7 nights", "stat": "nights_survived", "goal": 7},
	{"id": "veteran", "title": "VETERAN", "desc": "Survive 20 nights", "stat": "nights_survived", "goal": 20},
	{"id": "bonker", "title": "GREMLIN BONKER", "desc": "Defeat 250 monsters", "stat": "enemies_killed", "goal": 250},
	{"id": "elite_hunter", "title": "ELITE HUNTER", "desc": "Defeat 10 elite monsters", "stat": "elites_killed", "goal": 10},
	{"id": "lair_breaker", "title": "LAIR BREAKER", "desc": "Defeat all three mini-bosses", "stat": "minibosses_killed", "goal": 3},
	{"id": "kingslayer", "title": "KINGSLAYER", "desc": "Defeat both major bosses", "stat": "bosses_killed", "goal": 2},
	{"id": "explorer", "title": "EXPLORER", "desc": "Discover 10 landmarks", "stat": "discoveries", "goal": 10},
	{"id": "treasure", "title": "TREASURE HUNTER", "desc": "Open 15 treasure caches", "stat": "chests_opened", "goal": 15},
	{"id": "friend", "title": "GOOD NEIGHBOUR", "desc": "Complete 5 villager quests", "stat": "quests_completed", "goal": 5},
	{"id": "tycoon", "title": "TYCOON", "desc": "Earn 1000 coins", "stat": "coins_earned", "goal": 1000},
	{"id": "combo", "title": "UNHINGED BUILD", "desc": "Unlock an upgrade combo", "stat": "combos_unlocked", "goal": 1},
]
const STAT_LABELS := [
	["days_survived", "DAYS LIVED"], ["nights_survived", "NIGHTS SURVIVED"], ["enemies_killed", "MONSTERS BONKED"],
	["elites_killed", "ELITES DEFEATED"], ["minibosses_killed", "MINI-BOSSES"], ["bosses_killed", "BOSSES"],
	["trees_chopped", "TREES CHOPPED"], ["ores_mined", "ORE MINED"], ["rocks_mined", "ROCKS BROKEN"],
	["crops_harvested", "CROPS HARVESTED"], ["strange_crops", "STRANGE CROPS"], ["fish_caught", "FISH CAUGHT"], ["meals_cooked", "MEALS COOKED"],
	["items_crafted", "ITEMS CRAFTED"], ["structures_placed", "STRUCTURES BUILT"], ["chests_opened", "CACHES OPENED"],
	["discoveries", "LANDMARKS FOUND"], ["quests_completed", "QUESTS DONE"], ["coins_earned", "COINS EARNED"],
	["distance_walked", "DISTANCE WALKED (M)"], ["deaths", "KNOCKOUTS"],
]
const FISH_IDS := ["fish", "trout", "cave_eel", "golden_koi", "storm_pike", "ghost_carp", "bog_lantern"]
const APEX_BOSSES := ["rootmaw", "crag_golem", "bog_mother", "gobblegloom", "hollow_king", "ashen_drake"]
const LONG_TRIALS := [
	{"id": "cartographer", "title": "CARTOGRAPHER", "description": "Discover 12 landmarks", "kind": "discoveries", "goal": 12, "reward": {"coins": 120, "crystals": 3}},
	{"id": "angler", "title": "MASTER ANGLER", "description": "Find every fish species", "kind": "fish", "goal": 7, "reward": {"coins": 100, "moonstone": 2}},
	{"id": "apex_hunter", "title": "APEX HUNTER", "description": "Defeat every named boss", "kind": "bosses", "goal": 6, "reward": {"coins": 250, "drake_scale": 2}},
]

var stats: Dictionary = {}
var achievements: Dictionary = {}     # id -> day unlocked
var discovered: Dictionary = {}       # poi id -> true
var explored := PackedByteArray()
var friendship: Dictionary = {}       # npc id -> points (0..10 hearts)
var talked_today: Dictionary = {}     # npc id -> day
var gifted_today: Dictionary = {}     # npc id -> day
var quests_active: Dictionary = {}    # quest id -> {"base": n}
var quests_done: Array = []
var bounty: Dictionary = {}
var flags: Dictionary = {}
var seen_items: Dictionary = {}
var kills_by_type: Dictionary = {}
var defeated: Dictionary = {}         # boss / mini-boss id -> day defeated
var combos: Dictionary = {}
var trials: Dictionary = {}           # trial id -> completion day

func _init() -> void:
	explored.resize(FOG_COLS * FOG_ROWS)
	explored.fill(0)

func stat(key: String) -> int:
	return int(stats.get(key, 0))

func add_stat(key: String, amount: int = 1) -> void:
	if amount == 0: return
	stats[key] = stat(key) + amount
	_check_achievements(key)
	check_trials()

func set_stat_max(key: String, value: int) -> void:
	if value > stat(key):
		stats[key] = value
		_check_achievements(key)

func _check_achievements(key: String) -> void:
	for entry in ACHIEVEMENTS:
		if entry.stat != key or achievements.has(entry.id): continue
		if stat(key) >= int(entry.goal):
			achievements[entry.id] = stat("days_survived")
			achievement_unlocked.emit(str(entry.title), str(entry.desc))

func mark_seen(item: String) -> void:
	seen_items[item] = true
	if item in FISH_IDS:
		check_trials()

func has_seen(item: String) -> bool:
	return seen_items.has(item)

func is_defeated(id: String) -> bool:
	return defeated.has(id)

func record_kill(enemy_type: String, elite: bool) -> void:
	kills_by_type[enemy_type] = int(kills_by_type.get(enemy_type, 0)) + 1
	add_stat("enemies_killed")
	if elite: add_stat("elites_killed")

func kills_of(enemy_type: String) -> int:
	return int(kills_by_type.get(enemy_type, 0))

func trial_progress(trial: Dictionary) -> int:
	match str(trial.get("kind", "")):
		"discoveries":
			return mini(stat("discoveries"), int(trial.get("goal", 0)))
		"fish":
			var fish_count := 0
			for fish_id in FISH_IDS:
				if seen_items.has(fish_id): fish_count += 1
			return fish_count
		"bosses":
			var boss_count := 0
			for boss_id in APEX_BOSSES:
				if defeated.has(boss_id): boss_count += 1
			return boss_count
	return 0

func check_trials() -> void:
	for trial in LONG_TRIALS:
		var id := str(trial.id)
		if trials.has(id) or trial_progress(trial) < int(trial.goal): continue
		trials[id] = stat("days_survived")
		trial_completed.emit(id, str(trial.title), (trial.reward as Dictionary).duplicate(true))

func explore(world_position: Vector2, world_size: Vector2) -> bool:
	var col := clampi(int(world_position.x / world_size.x * FOG_COLS), 0, FOG_COLS - 1)
	var row := clampi(int(world_position.y / world_size.y * FOG_ROWS), 0, FOG_ROWS - 1)
	var changed := false
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := col + dx
			var r := row + dy
			if c < 0 or r < 0 or c >= FOG_COLS or r >= FOG_ROWS: continue
			if dx * dx + dy * dy > 5: continue
			var index := r * FOG_COLS + c
			if explored[index] == 0:
				explored[index] = 1
				changed = true
	return changed

func explored_ratio() -> float:
	var count := 0
	for value in explored: count += int(value)
	return float(count) / float(explored.size())

func friend_points(npc_id: String) -> int:
	return int(friendship.get(npc_id, 0))

func add_friendship(npc_id: String, amount: int) -> void:
	friendship[npc_id] = clampi(friend_points(npc_id) + amount, 0, 10)

func unlock_met(condition: String, home_level: int, day: int) -> bool:
	if condition.is_empty(): return true
	var parts := condition.split(":")
	if parts.size() < 2: return false
	match parts[0]:
		"seen": return has_seen(parts[1])
		"boss", "mini": return is_defeated(parts[1])
		"quest": return parts[1] in quests_done
		"flag": return flags.has(parts[1])
		"day": return day >= int(parts[1])
		"home": return home_level >= int(parts[1])
	return false

func to_dict() -> Dictionary:
	return {
		"stats": stats, "achievements": achievements, "discovered": discovered,
		"explored": Marshalls.raw_to_base64(explored), "friendship": friendship,
		"talked_today": talked_today, "gifted_today": gifted_today, "quests_active": quests_active,
		"quests_done": quests_done, "bounty": bounty, "flags": flags, "seen_items": seen_items,
		"kills_by_type": kills_by_type, "defeated": defeated, "combos": combos, "trials": trials,
	}

func from_dict(data: Dictionary) -> void:
	for key in ["stats", "achievements", "discovered", "friendship", "talked_today", "gifted_today", "quests_active", "bounty", "flags", "seen_items", "kills_by_type", "defeated", "combos", "trials"]:
		var value: Variant = data.get(key, {})
		if value is Dictionary: set(key, (value as Dictionary).duplicate(true))
	var done: Variant = data.get("quests_done", [])
	if done is Array: quests_done = (done as Array).duplicate()
	var fog := str(data.get("explored", ""))
	if not fog.is_empty():
		var raw := Marshalls.base64_to_raw(fog)
		if raw.size() == FOG_COLS * FOG_ROWS:
			explored = raw
		elif raw.size() == LEGACY_FOG_COLS * LEGACY_FOG_ROWS:
			for row in LEGACY_FOG_ROWS:
				for col in LEGACY_FOG_COLS:
					explored[row * FOG_COLS + col] = raw[row * LEGACY_FOG_COLS + col]
	# JSON turns integers into floats; normalise the numeric dictionaries.
	for key in stats.keys(): stats[key] = int(stats[key])
	for key in friendship.keys(): friendship[key] = int(friendship[key])
	for key in kills_by_type.keys(): kills_by_type[key] = int(kills_by_type[key])
