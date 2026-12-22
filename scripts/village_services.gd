extends Node
## Bramblewick village services: talking, friendship, gifts, shops, selling, trades,
## services, quest chains, daily bounties, storage chests and the journal data.

const NpcDB := preload("res://scripts/npc_db.gd")
const ItemDB := preload("res://scripts/item_db.gd")
const Biomes := preload("res://scripts/biomes.gd")

var game: Node
var home_storage: Dictionary = {}
var current_day := 1
var schedule_timer := 0.0
var last_line: Dictionary = {}
var open_storage_target: Node2D

func setup(owner_game: Node) -> void:
	game = owner_game

func _process(delta: float) -> void:
	if game == null or get_tree().paused: return
	schedule_timer -= delta
	if schedule_timer > 0.0: return
	schedule_timer = 0.5
	var hour: float = game.call("get_hour")
	for villager in get_tree().get_nodes_in_group("villagers"):
		villager.call("update_schedule", hour)

func _p() -> Node:
	return game.get("progression")

func hearts(id: String) -> int:
	return int(_p().call("friend_points", id))

# ---------------------------------------------------------------------------
# Quests
# ---------------------------------------------------------------------------
func _quest_value(quest: Dictionary) -> int:
	var p := _p()
	match str(quest.type):
		"kill": return int(p.call("kills_of", str(quest.target)))
		"stat": return int(p.call("stat", str(quest.target)))
		"discover": return int(p.call("stat", "discoveries"))
	return 0

func quest_progress(quest_id: String) -> int:
	var quest := NpcDB.quest(quest_id)
	var active: Dictionary = _p().get("quests_active")
	if quest.is_empty() or not active.has(quest_id): return 0
	match str(quest.type):
		"deliver": return mini(int(game.call("count", str(quest.target))), int(quest.count))
		"mini", "boss": return 1 if _p().call("is_defeated", str(quest.target)) else 0
		_: return mini(_quest_value(quest) - int(active[quest_id].get("base", 0)), int(quest.count))

func quest_ready(quest_id: String) -> bool:
	return quest_progress(quest_id) >= int(NpcDB.quest(quest_id).get("count", 1))

func available_quest(npc_id: String) -> String:
	var done: Array = _p().get("quests_done")
	var active: Dictionary = _p().get("quests_active")
	for quest_id in NpcDB.npc(npc_id).get("quests", []):
		if quest_id in done: continue
		if active.has(quest_id): return ""
		return str(quest_id)
	return ""

func active_quest(npc_id: String) -> String:
	var active: Dictionary = _p().get("quests_active")
	for quest_id in active.keys():
		if str(NpcDB.quest(str(quest_id)).get("giver", "")) == npc_id: return str(quest_id)
	return ""

func accept_quest(quest_id: String) -> void:
	var quest := NpcDB.quest(quest_id)
	var active: Dictionary = _p().get("quests_active")
	active[quest_id] = {"base": _quest_value(quest), "day": current_day}
	game.call("toast", "QUEST ACCEPTED: " + str(quest.title), 2.8)
	refresh_markers()

func complete_quest(quest_id: String) -> bool:
	var quest := NpcDB.quest(quest_id)
	if not quest_ready(quest_id): return false
	if str(quest.type) == "deliver":
		if not game.call("remove_inventory", str(quest.target), int(quest.count)): return false
	var active: Dictionary = _p().get("quests_active")
	active.erase(quest_id)
	(_p().get("quests_done") as Array).append(quest_id)
	var reward: Dictionary = quest.reward
	game.call("add_inventory", "coins", int(reward.get("coins", 0)), false)
	var items: Dictionary = reward.get("items", {})
	for item in items.keys(): game.call("add_inventory", str(item), int(items[item]), false)
	_p().call("add_friendship", str(quest.giver), int(reward.get("friend", 1)))
	_p().call("add_stat", "quests_completed")
	game.get("hud_view").call("show_banner", "QUEST COMPLETE", "%s  +%d COINS" % [str(quest.title), int(reward.get("coins", 0))])
	refresh_markers()
	game.call("_save_progress")
	return true

func refresh_markers() -> void:
	for villager in get_tree().get_nodes_in_group("villagers"):
		var id: String = villager.npc_id
		var active := active_quest(id)
		var marker := ""
		if not active.is_empty() and quest_ready(active): marker = "?"
		elif not available_quest(id).is_empty(): marker = "!"
		elif id == "pip" and _bounty_claimable(): marker = "?"
		villager.set("marker", marker)

func on_progress_event() -> void:
	refresh_markers()

func on_new_day(day: int) -> void:
	current_day = day
	_roll_bounty()
	refresh_markers()

# ---------------------------------------------------------------------------
# Bounties
# ---------------------------------------------------------------------------
func _roll_bounty() -> void:
	var bounty: Dictionary = _p().get("bounty")
	if int(bounty.get("day", -1)) == current_day: return
	var rng := RandomNumberGenerator.new()
	rng.seed = current_day * 31337
	var target: String = NpcDB.BOUNTY_TARGETS[rng.randi() % NpcDB.BOUNTY_TARGETS.size()]
	bounty.clear()
	bounty["day"] = current_day
	bounty["target"] = target
	bounty["count"] = 4 + mini(8, current_day / 2)
	bounty["base"] = int(_p().call("kills_of", target))
	bounty["reward"] = 20 + current_day * 4
	bounty["claimed"] = false

func _bounty_progress() -> int:
	var bounty: Dictionary = _p().get("bounty")
	if bounty.is_empty(): return 0
	return mini(int(_p().call("kills_of", str(bounty.target))) - int(bounty.base), int(bounty.count))

func _bounty_claimable() -> bool:
	var bounty: Dictionary = _p().get("bounty")
	return not bounty.is_empty() and not bool(bounty.get("claimed", false)) and _bounty_progress() >= int(bounty.count)

# ---------------------------------------------------------------------------
# Conversation menus
# ---------------------------------------------------------------------------
func _greeting(npc: Dictionary) -> String:
	var hour: float = game.call("get_hour")
	var key := "greet_day"
	if hour < 10.0: key = "greet_morning"
	elif hour >= 17.0: key = "greet_evening"
	var lines: Array = npc.get(key, ["HELLO."])
	return str(lines[(current_day + int(hour)) % lines.size()])

func _hearts_text(id: String) -> String:
	var h := hearts(id)
	return "FRIENDSHIP " + "<3 ".repeat(h) + ". ".repeat(10 - h)

func open_npc(id: String, line: String = "") -> void:
	var npc := NpcDB.npc(id)
	if npc.is_empty(): return
	var villager := _villager(id)
	var shop_open: bool = villager != null and villager.call("is_shop_open")
	var body := ("\"%s\"" % (line if not line.is_empty() else _greeting(npc))) + "\n" + _hearts_text(id) + "   (" + str(npc.personality) + ")"
	if is_instance_valid(game.get("world_depth")):
		var event_id := str(game.get("world_depth").call("get_active_event_id"))
		if not event_id.is_empty():
			body += "\nWORLD EVENT: " + event_id.replace("_", " ").to_upper()
	var rows: Array = []
	rows.append({"id": "chat", "name": "CHAT", "tag": "TALK", "detail": "+FRIENDSHIP ONCE A DAY" if int(_p().get("talked_today").get(id, -1)) != current_day else "ALREADY CHATTED TODAY", "ready": true})
	rows.append({"id": "gift", "name": "GIVE A GIFT", "tag": "GIFT", "detail": "LOVES " + ItemDB.item_name(str(npc.loves)), "ready": int(_p().get("gifted_today").get(id, -1)) != current_day})
	var active := active_quest(id)
	var offer := available_quest(id)
	if not active.is_empty():
		var quest := NpcDB.quest(active)
		rows.append({"id": "handin", "name": "QUEST: " + str(quest.title), "tag": "READY!" if quest_ready(active) else "ACTIVE", "detail": "%s  (%d/%d)" % [_quest_goal(quest), quest_progress(active), int(quest.count)], "ready": quest_ready(active)})
	elif not offer.is_empty():
		var quest := NpcDB.quest(offer)
		rows.append({"id": "offer", "name": "NEW QUEST: " + str(quest.title), "tag": "!", "detail": str(quest.text), "ready": true})
	if npc.get("bounties", false):
		var bounty: Dictionary = _p().get("bounty")
		if not bounty.is_empty():
			var claimed := bool(bounty.get("claimed", false))
			rows.append({"id": "bounty", "name": "DAILY BOUNTY: %d %s" % [int(bounty.count), NpcDB.enemy_name(str(bounty.target))], "tag": "CLAIMED" if claimed else ("CLAIM!" if _bounty_claimable() else "%d/%d" % [_bounty_progress(), int(bounty.count)]), "detail": "REWARD %d COINS - NEW BOUNTY EVERY DAY" % int(bounty.reward), "ready": _bounty_claimable()})
	if shop_open:
		rows.append({"id": "shop", "name": "BROWSE SHOP", "tag": "SHOP", "detail": "BUY GOODS WITH COINS", "ready": true})
		if not (npc.get("buys", []) as Array).is_empty(): rows.append({"id": "sell", "name": "SELL GOODS", "tag": "SELL", "detail": "BUYS: " + ", ".join(npc.buys).to_upper(), "ready": true})
		if npc.has("trades"): rows.append({"id": "trade", "name": "TRADE", "tag": "TRADE", "detail": "SWAP MATERIALS FOR RARE ITEMS", "ready": true})
		for service in npc.get("services", []):
			rows.append({"id": "svc:" + str(service.id), "name": str(service.name), "tag": "%d COINS" % int(service.price), "detail": str(service.detail), "ready": int(game.call("count", "coins")) >= int(service.price)})
	else:
		rows.append({"id": "closed", "name": "SHOP CLOSED", "tag": "8:30-17:00", "detail": "COME BACK DURING OPENING HOURS", "ready": false})
	rows.append({"id": "close", "name": "GOODBYE", "tag": "", "detail": "", "ready": true})
	game.call("open_menu", "npc:" + id, "%s - %s" % [str(npc.name), str(npc.role)], body, rows, "CLICK AN OPTION  -  ESC TO LEAVE")

func _quest_goal(quest: Dictionary) -> String:
	match str(quest.type):
		"deliver": return "BRING %d %s" % [int(quest.count), ItemDB.item_name(str(quest.target))]
		"kill": return "DEFEAT %d %s" % [int(quest.count), NpcDB.enemy_name(str(quest.target))]
		"mini": return "DEFEAT " + NpcDB.enemy_name(str(quest.target))
		"boss": return "DEFEAT " + str(quest.target).replace("_", " ").to_upper()
		"stat": return "%s x%d" % [str(quest.target).replace("_", " ").to_upper(), int(quest.count)]
		"discover": return "DISCOVER %d LANDMARKS" % int(quest.count)
	return ""

func _villager(id: String) -> Node2D:
	for villager in get_tree().get_nodes_in_group("villagers"):
		if villager.npc_id == id: return villager
	return null

func handle_menu(menu_id: String, row_id: String) -> void:
	var parts := menu_id.split(":")
	if menu_id == "merchant":
		game.get("world_depth").call("handle_merchant", row_id)
		return
	if parts[0] == "storage":
		_handle_storage(row_id)
		return
	if parts.size() < 2: return
	var id := parts[1]
	var npc := NpcDB.npc(id)
	match parts[0]:
		"npc": _handle_npc(id, npc, row_id)
		"npcshop": _buy(id, npc, row_id)
		"npcsell": _sell(id, npc, row_id)
		"npctrade": _trade(id, npc, row_id)
		"npcgift": _gift(id, npc, row_id)

func _handle_npc(id: String, npc: Dictionary, row_id: String) -> void:
	match row_id:
		"chat":
			var lines: Array = npc.lines
			var index := (int(last_line.get(id, -1)) + 1) % lines.size()
			last_line[id] = index
			var talked: Dictionary = _p().get("talked_today")
			if int(talked.get(id, -1)) != current_day:
				talked[id] = current_day
				var amount := 2 if game.get("world_depth").call("is_event_active", "celebration") else 1
				_p().call("add_friendship", id, amount)
			var reaction := str(game.get("world_depth").call("npc_reaction", id))
			open_npc(id, reaction if not reaction.is_empty() else str(lines[index]))
		"gift": _open_gift(id, npc)
		"offer":
			var quest_id := available_quest(id)
			if not quest_id.is_empty(): accept_quest(quest_id)
			open_npc(id, "THANK YOU! COME BACK WHEN IT'S DONE.")
		"handin":
			var quest_id := active_quest(id)
			if complete_quest(quest_id): open_npc(id, "WONDERFUL! YOU'RE A TRUE FRIEND OF BRAMBLEWICK.")
			else: open_npc(id, "NOT QUITE YET. " + _quest_goal(NpcDB.quest(quest_id)) + ".")
		"bounty":
			if _bounty_claimable():
				var bounty: Dictionary = _p().get("bounty")
				bounty["claimed"] = true
				game.call("add_inventory", "coins", int(bounty.reward), false)
				_p().call("add_friendship", id, 1)
				refresh_markers()
				open_npc(id, "WHOA! %d %s?! HERE'S YOUR REWARD!" % [int(bounty.count), NpcDB.enemy_name(str(bounty.target))])
		"shop": _open_shop(id, npc)
		"sell": _open_sell(id, npc)
		"trade": _open_trade(id, npc)
		"closed": pass
		_:
			if row_id.begins_with("svc:"): _service(id, npc, row_id.substr(4))

func _open_gift(id: String, npc: Dictionary) -> void:
	var rows: Array = []
	for item in ItemDB.sorted_ids(game.get("inventory")):
		if item == "coins": continue
		var cat := ItemDB.item_cat(item)
		if cat in ["food", "crop", "fish", "magic", "bar", "material"] and item != "raw_meat":
			rows.append({"id": item, "name": "%s x%d" % [ItemDB.item_name(item), int(game.call("count", item))], "tag": "LOVED!" if item == str(npc.loves) else "GIFT", "detail": "+3 FRIENDSHIP" if item == str(npc.loves) else "+1 FRIENDSHIP", "ready": true})
	rows.append({"id": "close", "name": "NEVER MIND", "tag": "", "detail": "", "ready": true})
	game.call("open_menu", "npcgift:" + id, "GIFT FOR " + str(npc.name), "ONE GIFT PER DAY. THEY LOVE " + ItemDB.item_name(str(npc.loves)), rows, "CLICK TO GIVE")

func _gift(id: String, npc: Dictionary, item: String) -> void:
	var gifted: Dictionary = _p().get("gifted_today")
	if int(gifted.get(id, -1)) == current_day:
		open_npc(id, "YOU ALREADY GAVE ME SOMETHING TODAY. BUT THANK YOU!")
		return
	if not game.call("remove_inventory", item, 1): return
	gifted[id] = current_day
	var loved := item == str(npc.loves)
	var amount := 3 if loved else 1
	if game.get("world_depth").call("is_event_active", "celebration"): amount *= 2
	_p().call("add_friendship", id, amount)
	open_npc(id, "OH MY! MY FAVOURITE! YOU REMEMBERED!" if loved else "HOW THOUGHTFUL. THANK YOU.")

func _shop_entries(id: String, npc: Dictionary) -> Array:
	var season: int = game.call("_season")
	var out: Array = []
	var settlement_level := int(game.get("world_depth").call("get_settlement_level"))
	for entry in npc.get("shop", []):
		if entry.has("season") and int(entry.season) != season: continue
		var item := str(entry.item)
		if item.begins_with("tool:"):
			var parts := item.split(":")
			if int(game.get("tools").get(parts[1], 0)) >= int(parts[2]): continue
		if entry.has("settlement") and settlement_level < int(entry.settlement): continue
		out.append(entry)
	if settlement_level >= 3:
		out.append({"item": "health_tonic", "price": 20})
	if settlement_level >= 4:
		out.append({"item": "moon_alloy", "price": 55})
	return out

func _open_shop(id: String, npc: Dictionary) -> void:
	var rows: Array = []
	var discount := 0.9 if hearts(id) >= 6 else 1.0
	for entry in _shop_entries(id, npc):
		var item := str(entry.item)
		var price := maxi(1, int(round(int(entry.price) * discount)))
		var need := int(entry.get("friend", 0))
		var name := ItemDB.item_name(item)
		if item.begins_with("tool:"):
			var parts := item.split(":")
			name = ItemDB.tool_name(parts[1], int(parts[2]))
		if hearts(id) < need:
			rows.append({"id": "locked", "name": "??? " + name, "tag": "LOCKED", "detail": "NEEDS %d FRIENDSHIP HEARTS" % need, "ready": false})
		else:
			rows.append({"id": item + "|" + str(price), "name": name, "tag": "%d COINS" % price, "detail": "YOU HAVE %d" % int(game.call("count", item)) if not item.begins_with("tool:") else "TOOL UPGRADE", "ready": int(game.call("count", "coins")) >= price})
	rows.append({"id": "close", "name": "DONE SHOPPING", "tag": "", "detail": "", "ready": true})
	game.call("open_menu", "npcshop:" + id, str(npc.name) + "'S SHOP", "COINS: %d%s" % [int(game.call("count", "coins")), "   (FRIEND DISCOUNT 10%)" if discount < 1.0 else ""], rows, "CLICK TO BUY ONE")

func _buy(id: String, npc: Dictionary, row_id: String) -> void:
	var parts := row_id.split("|")
	if parts.size() < 2: return
	var price := int(parts[1])
	if not game.call("remove_inventory", "coins", price):
		game.call("toast", "NOT ENOUGH COINS")
		return
	game.call("add_inventory", parts[0], 1, false)
	game.call("toast", "BOUGHT " + ItemDB.item_name(parts[0]), 1.4)
	_open_shop(id, npc)

func _sell_price(npc: Dictionary, item: String) -> int:
	return maxi(1, int(round(ItemDB.item_price(item) * float(npc.get("bonus", 1.0)))))

func _open_sell(id: String, npc: Dictionary) -> void:
	var rows: Array = []
	var buys: Array = npc.get("buys", [])
	for item in ItemDB.sorted_ids(game.get("inventory")):
		if item == "coins" or not (ItemDB.item_cat(item) in buys): continue
		rows.append({"id": item, "name": "%s x%d" % [ItemDB.item_name(item), int(game.call("count", item))], "tag": "%d COINS" % _sell_price(npc, item), "detail": "SELLS ONE", "ready": true})
	if rows.is_empty(): rows.append({"id": "locked", "name": "NOTHING TO SELL", "tag": "", "detail": "THEY BUY: " + ", ".join(buys).to_upper(), "ready": false})
	rows.append({"id": "close", "name": "DONE", "tag": "", "detail": "", "ready": true})
	game.call("open_menu", "npcsell:" + id, "SELL TO " + str(npc.name), "COINS: %d" % int(game.call("count", "coins")), rows, "CLICK TO SELL ONE")

func _sell(id: String, npc: Dictionary, item: String) -> void:
	if not game.call("remove_inventory", item, 1): return
	game.call("add_inventory", "coins", _sell_price(npc, item), false)
	_open_sell(id, npc)

func _open_trade(id: String, npc: Dictionary) -> void:
	var rows: Array = []
	var trades: Array = npc.get("trades", [])
	for i in trades.size():
		var trade: Dictionary = trades[i]
		rows.append({"id": str(i), "name": "%s x%d" % [ItemDB.item_name(str(trade.get)), int(trade.qty)], "tag": "TRADE", "detail": "FOR " + game.call("cost_text", trade.give), "ready": game.call("can_afford", trade.give)})
	rows.append({"id": "close", "name": "DONE", "tag": "", "detail": "", "ready": true})
	game.call("open_menu", "npctrade:" + id, str(npc.name) + "'S TRADES", "BARTER MATERIALS", rows, "CLICK TO TRADE")

func _trade(id: String, npc: Dictionary, row_id: String) -> void:
	var trades: Array = npc.get("trades", [])
	var index := int(row_id)
	if index < 0 or index >= trades.size(): return
	var trade: Dictionary = trades[index]
	if not game.call("can_afford", trade.give): return
	for item in trade.give.keys(): game.call("remove_inventory", str(item), int(trade.give[item]))
	game.call("add_inventory", str(trade.get), int(trade.qty), false)
	_open_trade(id, npc)

func _service(id: String, npc: Dictionary, service_id: String) -> void:
	var price := 0
	for service in npc.get("services", []):
		if str(service.id) == service_id: price = int(service.price)
	if not game.call("remove_inventory", "coins", price):
		open_npc(id, "COME BACK WITH %d COINS." % price)
		return
	var line := "DONE."
	match service_id:
		"fertilize":
			var grown := 0
			for crop in get_tree().get_nodes_in_group("crops"):
				if crop.get("planted") and not crop.get("withered") and not crop.call("is_ready_to_harvest"):
					crop.set("growth", minf(float(crop.get("growth")) + 1.0, float(crop.get("growth_required"))))
					crop.queue_redraw()
					grown += 1
			line = "I SPRINKLED MY SECRET MIX ON %d CROPS. DON'T ASK WHAT'S IN IT." % grown
		"ammo":
			game.get("player").weapons.call("add_ammo", 40)
			line = "THERE. TRY NOT TO WASTE IT ALL ON ONE GREMLIN."
		"sharpen":
			game.call("add_buff", "combat", 120.0)
			line = "EDGES SHARP. BARRELS CLEAN. GO HIT THINGS."
		"fortune":
			var parts: Array = []
			for d in range(current_day, current_day + 4):
				parts.append("NIGHT %d: %s" % [d, str(game.call("forecast_night", d)).to_upper()])
			line = "THE CARDS SPEAK... " + "  ".join(parts)
		"scout":
			var discovered: Dictionary = _p().get("discovered")
			for entry in Biomes.POIS: discovered[entry.id] = true
			line = "I DREW EVERYTHING ON YOUR MAP! PRESS M! IS IT GOOD? IT'S GOOD RIGHT?"
		"trail":
			var discovered: Dictionary = _p().get("discovered")
			var revealed := 0
			for entry in Biomes.POIS:
				if not discovered.has(entry.id) and entry.kind in ["secret","rare","lake","structure"]:
					discovered[entry.id] = true
					revealed += 1
					if revealed >= 4: break
			line = "FOUR TRAIL MARKERS ADDED. USE THEM BEFORE THE WEATHER CHANGES."
	game.call("_save_progress")
	open_npc(id, line)

# ---------------------------------------------------------------------------
# Storage chests
# ---------------------------------------------------------------------------
func _storage_items() -> Dictionary:
	if is_instance_valid(open_storage_target): return open_storage_target.call("storage")
	return home_storage

func open_storage(target: Node2D) -> void:
	open_storage_target = target
	var stored := _storage_items()
	var rows: Array = [{"id": "deposit_all", "name": "DEPOSIT ALL MATERIALS", "tag": "STORE", "detail": "MOVES MATERIALS, ORE, BARS AND CROPS INTO THE CHEST", "ready": true}]
	for item in ItemDB.sorted_ids(stored):
		rows.append({"id": "take:" + item, "name": "%s x%d" % [ItemDB.item_name(item), int(stored[item])], "tag": "TAKE", "detail": "CLICK TO TAKE ALL", "ready": true})
	rows.append({"id": "close", "name": "CLOSE CHEST", "tag": "", "detail": "", "ready": true})
	var title := "STORAGE CHEST" if is_instance_valid(target) else "PANTRY CHEST"
	game.call("open_menu", "storage:" + ("world" if is_instance_valid(target) else "home"), title, "%d KINDS OF ITEMS STORED" % ItemDB.sorted_ids(stored).size(), rows, "CLICK TO MOVE ITEMS")

func _handle_storage(row_id: String) -> void:
	var stored := _storage_items()
	if row_id == "deposit_all":
		for item in ItemDB.sorted_ids(game.get("inventory")):
			if ItemDB.item_cat(item) in ["material", "ore", "bar", "crop"]:
				var amount := int(game.call("count", item))
				if game.call("remove_inventory", item, amount): stored[item] = int(stored.get(item, 0)) + amount
	elif row_id.begins_with("take:"):
		var item := row_id.substr(5)
		var amount := int(stored.get(item, 0))
		stored.erase(item)
		game.call("add_inventory", item, amount, false)
	game.call("_save_progress")
	open_storage(open_storage_target)

# ---------------------------------------------------------------------------
# Journal and persistence
# ---------------------------------------------------------------------------
func journal_data() -> Dictionary:
	var p := _p()
	var quests: Array = []
	var active: Dictionary = p.get("quests_active")
	for quest_id in active.keys():
		var quest := NpcDB.quest(str(quest_id))
		quests.append({"title": str(quest.title), "giver": str(NpcDB.npc(str(quest.giver)).name), "goal": _quest_goal(quest), "progress": quest_progress(str(quest_id)), "count": int(quest.count), "ready": quest_ready(str(quest_id))})
	var bounty: Dictionary = p.get("bounty")
	if not bounty.is_empty() and not bool(bounty.get("claimed", false)):
		quests.append({"title": "DAILY BOUNTY", "giver": "PIP", "goal": "DEFEAT %d %s" % [int(bounty.count), NpcDB.enemy_name(str(bounty.target))], "progress": _bounty_progress(), "count": int(bounty.count), "ready": _bounty_claimable()})
	var friends: Array = []
	for id in NpcDB.NPCS.keys(): friends.append({"name": str(NpcDB.NPCS[id].name), "role": str(NpcDB.NPCS[id].role), "hearts": hearts(str(id))})
	var achievements: Array = []
	var unlocked: Dictionary = p.get("achievements")
	for entry in p.ACHIEVEMENTS:
		achievements.append({"title": str(entry.title), "desc": str(entry.desc), "done": unlocked.has(entry.id), "progress": mini(int(p.call("stat", str(entry.stat))), int(entry.goal)), "goal": int(entry.goal)})
	var stats: Array = []
	for pair in p.STAT_LABELS: stats.append([str(pair[1]), int(p.call("stat", str(pair[0])))])
	stats.append(["MAP EXPLORED", int(round(float(p.call("explored_ratio")) * 100.0))])
	var found_fish := 0
	var fish_ids: Array = p.get("FISH_IDS")
	var fish: Array = []
	for fish_id in fish_ids:
		var found: bool = p.call("has_seen", str(fish_id))
		if found: found_fish += 1
		fish.append({"name": ItemDB.item_name(str(fish_id)), "found": found})
	var discovered: Dictionary = p.get("discovered")
	var landmarks: Array = []
	var landmark_count := 0
	for poi in Biomes.POIS:
		var is_found := discovered.has(poi.id)
		if is_found: landmark_count += 1
		if str(poi.get("kind", "")) == "secret" and not is_found: continue
		landmarks.append({"name": str(poi.name), "found": is_found})
	var bosses := [
		{"id": "rootmaw", "name": "ROOTMAW"},
		{"id": "crag_golem", "name": "CRAG GOLEM"},
		{"id": "bog_mother", "name": "BOG MOTHER"},
		{"id": "gobblegloom", "name": "GOBBLEGLOOM"},
		{"id": "hollow_king", "name": "HOLLOW KING"},
		{"id": "ashen_drake", "name": "ASHEN DRAKE"},
	]
	for boss in bosses: boss["defeated"] = p.call("is_defeated", str(boss.id))
	var weapon_count := 0
	var weapons: Array = []
	var player: Node = game.get("player")
	if is_instance_valid(player):
		var weapon_controller: Node = player.get("weapons")
		var unlocked_weapons: Array = weapon_controller.get("unlocked")
		var weapon_data: Array = weapon_controller.get("weapons")
		for i in unlocked_weapons.size():
			var is_unlocked := bool(unlocked_weapons[i])
			if is_unlocked: weapon_count += 1
			weapons.append({"name": str(weapon_data[i].display_name), "unlocked": is_unlocked})
	var trials: Array = []
	var completed_trials: Dictionary = p.get("trials")
	for trial in p.LONG_TRIALS:
		trials.append({
			"title": str(trial.title),
			"description": str(trial.description),
			"progress": p.call("trial_progress", trial),
			"goal": int(trial.goal),
			"done": completed_trials.has(trial.id),
		})
	return {
		"quests": quests, "friends": friends, "achievements": achievements, "stats": stats,
		"done_count": (p.get("quests_done") as Array).size(),
		"collections": {"fish_found": found_fish, "fish_total": fish_ids.size(), "landmarks_found": landmark_count, "landmarks_total": Biomes.POIS.size(), "weapons_found": weapon_count, "weapons_total": weapons.size()},
		"fish": fish, "landmarks": landmarks, "bosses": bosses, "weapons": weapons, "trials": trials,
	}

func to_dict() -> Dictionary:
	return {"home_storage": home_storage, "current_day": current_day, "last_line": last_line}

func from_dict(data: Dictionary) -> void:
	var stored: Variant = data.get("home_storage", {})
	home_storage = {}
	if stored is Dictionary:
		for item in stored.keys(): home_storage[str(item)] = int(stored[item])
	current_day = int(data.get("current_day", game.get("day_count")))
	var lines: Variant = data.get("last_line", {})
	if lines is Dictionary: last_line = lines.duplicate()
	refresh_markers()
