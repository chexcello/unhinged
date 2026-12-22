extends RefCounted
## Crafting recipes grouped by station. Outputs are item ids, or typed outputs:
## "tool:<kind>:<tier>", "armor:<tier>", "weapon:<id>", "home:<level>", "special:<id>".
## Unlock conditions: "" (always), "seen:<item>", "boss:<id>", "mini:<id>", "quest:<id>",
## "flag:<id>", "day:<n>", "home:<level>".

const STATIONS := {
	"hand": "POCKET CRAFTING",
	"workbench": "WORKBENCH",
	"forge": "FURNACE",
	"anvil": "ANVIL",
	"kitchen": "KITCHEN",
}

const RECIPES := [
	# --- Pocket crafting (C anywhere) ---
	{"id": "planks", "station": "hand", "out": "planks", "qty": 4, "in": {"wood": 2}, "unlock": ""},
	{"id": "stone_axe", "station": "hand", "out": "tool:axe:1", "qty": 1, "in": {"wood": 3, "stone": 3}, "unlock": ""},
	{"id": "stone_pickaxe", "station": "hand", "out": "tool:pickaxe:1", "qty": 1, "in": {"wood": 3, "stone": 3}, "unlock": ""},
	{"id": "stone_hoe", "station": "hand", "out": "tool:hoe:1", "qty": 1, "in": {"wood": 2, "stone": 2}, "unlock": ""},
	{"id": "wooden_can", "station": "hand", "out": "tool:can:1", "qty": 1, "in": {"wood": 4, "stone": 1}, "unlock": ""},
	{"id": "bamboo_rod", "station": "hand", "out": "tool:rod:1", "qty": 1, "in": {"wood": 4, "fiber": 3}, "unlock": ""},
	{"id": "torch", "station": "hand", "out": "torch", "qty": 3, "in": {"wood": 1, "coal": 1}, "unlock": "seen:coal"},
	{"id": "workbench_item", "station": "hand", "out": "workbench", "qty": 1, "in": {"planks": 6, "stone": 2}, "unlock": ""},
	{"id": "bait", "station": "hand", "out": "bait", "qty": 3, "in": {"fiber": 1, "mushroom": 1}, "unlock": "seen:mushroom"},
	# --- Workbench ---
	{"id": "craft_sword", "station": "workbench", "out": "weapon:sword", "qty": 1, "in": {"wood": 3, "stone": 2}, "unlock": ""},
	{"id": "craft_cooker", "station": "workbench", "out": "special:cooker", "qty": 1, "in": {"wood": 8, "stone": 10}, "unlock": ""},
	{"id": "hide_vest", "station": "workbench", "out": "armor:1", "qty": 1, "in": {"hide": 4, "fiber": 3}, "unlock": "seen:hide"},
	{"id": "wood_wall", "station": "workbench", "out": "wood_wall", "qty": 2, "in": {"planks": 3}, "unlock": ""},
	{"id": "wood_floor", "station": "workbench", "out": "wood_floor", "qty": 4, "in": {"planks": 2}, "unlock": ""},
	{"id": "wood_door", "station": "workbench", "out": "wood_door", "qty": 1, "in": {"planks": 4}, "unlock": ""},
	{"id": "fence", "station": "workbench", "out": "fence", "qty": 4, "in": {"wood": 3}, "unlock": ""},
	{"id": "storage_chest", "station": "workbench", "out": "storage_chest", "qty": 1, "in": {"planks": 8, "stone": 2}, "unlock": ""},
	{"id": "table", "station": "workbench", "out": "table", "qty": 1, "in": {"planks": 5}, "unlock": ""},
	{"id": "chair", "station": "workbench", "out": "chair", "qty": 1, "in": {"planks": 3}, "unlock": ""},
	{"id": "rug", "station": "workbench", "out": "rug", "qty": 1, "in": {"fiber": 6}, "unlock": ""},
	{"id": "flower_pot", "station": "workbench", "out": "flower_pot", "qty": 1, "in": {"stone": 2, "fiber": 2}, "unlock": ""},
	{"id": "banner", "station": "workbench", "out": "banner", "qty": 1, "in": {"fiber": 4, "planks": 1}, "unlock": ""},
	{"id": "scarecrow", "station": "workbench", "out": "scarecrow", "qty": 1, "in": {"wood": 3, "fiber": 4}, "unlock": ""},
	{"id": "animal_pen", "station": "workbench", "out": "animal_pen", "qty": 1, "in": {"wood": 12, "fiber": 8}, "unlock": "seen:hide"},
	{"id": "apiary", "station": "workbench", "out": "apiary", "qty": 1, "in": {"planks": 8, "berries": 4, "glass": 1}, "unlock": "seen:berries"},
	{"id": "cooking_pot", "station": "workbench", "out": "cooking_pot", "qty": 1, "in": {"stone": 8, "wood": 4}, "unlock": ""},
	{"id": "furnace", "station": "workbench", "out": "furnace", "qty": 1, "in": {"stone": 14, "coal": 2}, "unlock": "seen:coal"},
	{"id": "stone_brick", "station": "workbench", "out": "stone_brick", "qty": 1, "in": {"stone": 2}, "unlock": ""},
	{"id": "stone_wall", "station": "workbench", "out": "stone_wall", "qty": 2, "in": {"stone_brick": 3}, "unlock": ""},
	{"id": "stone_floor", "station": "workbench", "out": "stone_floor", "qty": 4, "in": {"stone_brick": 2}, "unlock": ""},
	{"id": "anvil", "station": "workbench", "out": "anvil", "qty": 1, "in": {"copper_bar": 5, "stone": 6}, "unlock": "seen:copper_bar"},
	{"id": "lamp", "station": "workbench", "out": "lamp", "qty": 1, "in": {"iron_bar": 1, "coal": 2, "glass": 1}, "unlock": "seen:iron_bar"},
	{"id": "statue", "station": "workbench", "out": "statue", "qty": 1, "in": {"stone_brick": 10, "gold_bar": 2}, "unlock": "seen:gold_bar"},
	{"id": "home_2", "station": "workbench", "out": "home:2", "qty": 1, "in": {"planks": 20, "stone_brick": 10, "glass": 2}, "unlock": "home:1"},
	{"id": "home_3", "station": "workbench", "out": "home:3", "qty": 1, "in": {"planks": 30, "iron_bar": 6, "glass": 6, "gold_bar": 1}, "unlock": "home:2"},
	{"id": "seed_turnip", "station": "workbench", "out": "seeds", "qty": 3, "in": {"turnip": 2}, "unlock": ""},
	{"id": "seed_potato", "station": "workbench", "out": "potato_seeds", "qty": 3, "in": {"potato": 2}, "unlock": "seen:potato"},
	{"id": "seed_tomato", "station": "workbench", "out": "tomato_seeds", "qty": 3, "in": {"tomato": 2}, "unlock": "seen:tomato"},
	{"id": "seed_corn", "station": "workbench", "out": "corn_seeds", "qty": 3, "in": {"corn": 2}, "unlock": "seen:corn"},
	{"id": "seed_pumpkin", "station": "workbench", "out": "pumpkin_seeds", "qty": 2, "in": {"pumpkin": 1}, "unlock": "seen:pumpkin"},
	{"id": "seed_frost", "station": "workbench", "out": "frost_seeds", "qty": 3, "in": {"frost_root": 2}, "unlock": "seen:frost_root"},
	{"id": "seed_glow", "station": "workbench", "out": "glow_seeds", "qty": 2, "in": {"glowberry": 1, "crystals": 1}, "unlock": "seen:glowberry"},
	{"id": "glow_seeds_magic", "station": "workbench", "out": "glow_seeds", "qty": 1, "in": {"glowcap": 2, "crystals": 1, "seeds": 1}, "unlock": "seen:glowcap"},
	# --- Furnace (smelting) ---
	{"id": "copper_bar", "station": "forge", "out": "copper_bar", "qty": 1, "in": {"copper_ore": 2, "coal": 1}, "unlock": ""},
	{"id": "iron_bar", "station": "forge", "out": "iron_bar", "qty": 1, "in": {"iron_ore": 2, "coal": 1}, "unlock": ""},
	{"id": "gold_bar", "station": "forge", "out": "gold_bar", "qty": 1, "in": {"gold_ore": 2, "coal": 2}, "unlock": ""},
	{"id": "glass", "station": "forge", "out": "glass", "qty": 1, "in": {"stone": 2, "coal": 1}, "unlock": ""},
	{"id": "moon_alloy", "station": "forge", "out": "moon_alloy", "qty": 1, "in": {"gold_bar": 1, "moonstone": 2, "crystals": 1}, "unlock": "seen:moonstone"},
	{"id": "scrap_melt", "station": "forge", "out": "iron_bar", "qty": 1, "in": {"scrap": 4, "coal": 1}, "unlock": ""},
	# --- Anvil (metal tools, armour, weapons) ---
	{"id": "copper_axe", "station": "anvil", "out": "tool:axe:2", "qty": 1, "in": {"copper_bar": 3, "wood": 2}, "unlock": ""},
	{"id": "copper_pickaxe", "station": "anvil", "out": "tool:pickaxe:2", "qty": 1, "in": {"copper_bar": 3, "wood": 2}, "unlock": ""},
	{"id": "iron_axe", "station": "anvil", "out": "tool:axe:3", "qty": 1, "in": {"iron_bar": 3, "wood": 2}, "unlock": "seen:iron_bar"},
	{"id": "iron_pickaxe", "station": "anvil", "out": "tool:pickaxe:3", "qty": 1, "in": {"iron_bar": 3, "wood": 2}, "unlock": "seen:iron_bar"},
	{"id": "crystal_axe", "station": "anvil", "out": "tool:axe:4", "qty": 1, "in": {"moon_alloy": 2, "crystals": 2}, "unlock": "seen:moon_alloy"},
	{"id": "crystal_pickaxe", "station": "anvil", "out": "tool:pickaxe:4", "qty": 1, "in": {"moon_alloy": 2, "crystals": 2}, "unlock": "seen:moon_alloy"},
	{"id": "copper_can", "station": "anvil", "out": "tool:can:2", "qty": 1, "in": {"copper_bar": 3}, "unlock": ""},
	{"id": "steel_rod", "station": "anvil", "out": "tool:rod:2", "qty": 1, "in": {"iron_bar": 2, "fiber": 2}, "unlock": "seen:iron_bar"},
	{"id": "sprinkler", "station": "anvil", "out": "sprinkler", "qty": 1, "in": {"copper_bar": 2, "iron_bar": 1}, "unlock": "seen:iron_bar"},
	{"id": "copper_mail", "station": "anvil", "out": "armor:2", "qty": 1, "in": {"copper_bar": 6, "hide": 2}, "unlock": ""},
	{"id": "iron_plate", "station": "anvil", "out": "armor:3", "qty": 1, "in": {"iron_bar": 8, "hide": 2}, "unlock": "seen:iron_bar"},
	{"id": "moon_aegis", "station": "anvil", "out": "armor:4", "qty": 1, "in": {"moon_alloy": 4, "hide": 2}, "unlock": "boss:gobblegloom"},
	{"id": "iron_cleaver", "station": "anvil", "out": "weapon:cleaver", "qty": 1, "in": {"iron_bar": 4, "wood": 2}, "unlock": "seen:iron_bar"},
	{"id": "bolt_flinger", "station": "anvil", "out": "weapon:crossbow", "qty": 1, "in": {"iron_bar": 3, "wood": 4, "fiber": 4}, "unlock": "mini:rootmaw"},
	{"id": "spicy_hose", "station": "anvil", "out": "weapon:flamer", "qty": 1, "in": {"copper_bar": 6, "coal": 6, "gold_bar": 1}, "unlock": "mini:crag_golem"},
	{"id": "moon_wand", "station": "anvil", "out": "weapon:wand", "qty": 1, "in": {"moon_alloy": 3, "crystals": 3, "elderwood": 2}, "unlock": "boss:hollow_king"},
	{"id": "obsidian_edge", "station": "anvil", "out": "weapon:obsidian_blade", "qty": 1, "in": {"drake_scale": 2, "moon_alloy": 2, "elderwood": 3}, "unlock": "boss:ashen_drake"},
	{"id": "ammo_pack", "station": "anvil", "out": "special:ammo", "qty": 1, "in": {"scrap": 2, "copper_bar": 1}, "unlock": ""},
	{"id": "gloom_bait", "station": "anvil", "out": "special:summon_gobblegloom", "qty": 1, "in": {"bog_moss": 5, "raw_meat": 3, "crystals": 1}, "unlock": "boss:gobblegloom"},
	# --- Kitchen (home cooker / cooking pot) ---
	{"id": "cook_meat", "station": "kitchen", "out": "cooked_meat", "qty": 1, "in": {"raw_meat": 1}, "unlock": ""},
	{"id": "upside_down_omelette", "station": "kitchen", "out": "upside_down_omelette", "qty": 1, "in": {"odd_egg": 1, "mushroom": 1}, "unlock": "seen:odd_egg"},
	{"id": "grilled_fish", "station": "kitchen", "out": "grilled_fish", "qty": 1, "in": {"fish": 1}, "unlock": ""},
	{"id": "grilled_trout", "station": "kitchen", "out": "grilled_fish", "qty": 2, "in": {"trout": 1}, "unlock": "seen:trout"},
	{"id": "veggie_stew", "station": "kitchen", "out": "veggie_stew", "qty": 1, "in": {"turnip": 1, "potato": 1}, "unlock": ""},
	{"id": "turnip_mash", "station": "kitchen", "out": "cooked_meat", "qty": 1, "in": {"turnip": 2}, "unlock": ""},
	{"id": "corn_fritters", "station": "kitchen", "out": "corn_fritters", "qty": 1, "in": {"corn": 2}, "unlock": "seen:corn"},
	{"id": "pumpkin_pie", "station": "kitchen", "out": "pumpkin_pie", "qty": 1, "in": {"pumpkin": 1, "berries": 2}, "unlock": "seen:pumpkin"},
	{"id": "miners_hotpot", "station": "kitchen", "out": "miners_hotpot", "qty": 1, "in": {"potato": 1, "raw_meat": 1, "mushroom": 1}, "unlock": ""},
	{"id": "frost_soup", "station": "kitchen", "out": "frost_soup", "qty": 1, "in": {"frost_root": 2, "fish": 1}, "unlock": "seen:frost_root"},
	{"id": "sushi_platter", "station": "kitchen", "out": "sushi_platter", "qty": 1, "in": {"trout": 1, "cave_eel": 1, "tomato": 1}, "unlock": "seen:cave_eel"},
	{"id": "glow_tart", "station": "kitchen", "out": "glow_tart", "qty": 1, "in": {"glowberry": 2, "corn": 1, "feather": 1}, "unlock": "seen:glowberry"},
	{"id": "storm_skewer", "station": "kitchen", "out": "storm_skewer", "qty": 1, "in": {"storm_pike": 1, "corn": 1}, "unlock": "seen:storm_pike"},
	{"id": "phantom_chowder", "station": "kitchen", "out": "phantom_chowder", "qty": 1, "in": {"ghost_carp": 1, "potato": 1}, "unlock": "seen:ghost_carp"},
	{"id": "lantern_stew", "station": "kitchen", "out": "lantern_stew", "qty": 1, "in": {"bog_lantern": 1, "mushroom": 1}, "unlock": "seen:bog_lantern"},
	{"id": "screaming_soup", "station": "kitchen", "out": "screaming_soup", "qty": 1, "in": {"screaming_turnip": 1, "fish": 1}, "unlock": "seen:screaming_turnip"},
	{"id": "mutant_medley", "station": "kitchen", "out": "mutant_medley", "qty": 1, "in": {"blinking_tomato": 1, "twin_corn": 1}, "unlock": "seen:twin_corn"},
	{"id": "wise_hash", "station": "kitchen", "out": "mutant_medley", "qty": 1, "in": {"wise_potato": 1, "humming_pumpkin": 1}, "unlock": "seen:wise_potato"},
	{"id": "starberry_jam", "station": "kitchen", "out": "starberry_jam", "qty": 2, "in": {"starberry": 1, "honey": 1}, "unlock": "seen:starberry"},
	{"id": "everfrost_sorbet", "station": "kitchen", "out": "starberry_jam", "qty": 1, "in": {"everfrost_root": 1, "berries": 3}, "unlock": "seen:everfrost_root"},
	{"id": "health_tonic", "station": "kitchen", "out": "health_tonic", "qty": 1, "in": {"glowcap": 1, "berries": 2}, "unlock": "seen:glowcap"},
	{"id": "honey_tonic", "station": "kitchen", "out": "health_tonic", "qty": 2, "in": {"honey": 2, "berries": 2}, "unlock": "seen:honey"},
]

static func for_station(station: String) -> Array:
	var list: Array = []
	for recipe in RECIPES:
		if recipe.station == station: list.append(recipe)
	return list

static func find(recipe_id: String) -> Dictionary:
	for recipe in RECIPES:
		if recipe.id == recipe_id: return recipe
	return {}

static func describe_unlock(condition: String) -> String:
	if condition.is_empty(): return ""
	var parts := condition.split(":")
	match parts[0]:
		"seen": return "DISCOVER " + str(parts[1]).replace("_", " ").to_upper()
		"boss": return "DEFEAT " + str(parts[1]).replace("_", " ").to_upper()
		"mini": return "DEFEAT " + str(parts[1]).replace("_", " ").to_upper()
		"quest": return "FINISH A VILLAGE QUEST"
		"home": return "HOME LEVEL " + str(parts[1])
		"day": return "SURVIVE TO DAY " + str(parts[1])
	return "???"
