extends RefCounted
## Static item, crop, fish and food definitions shared by crafting, farming, shops and the HUD.

const CATEGORY_ORDER := ["tool", "material", "ore", "bar", "magic", "crop", "seed", "fish", "food", "placeable", "misc"]

const ITEMS := {
	# Raw materials
	"wood": {"name": "WOOD", "cat": "material", "price": 1, "color": Color("a8774b")},
	"stone": {"name": "STONE", "cat": "material", "price": 1, "color": Color("9695a0")},
	"fiber": {"name": "PLANT FIBER", "cat": "material", "price": 1, "color": Color("8fc46a")},
	"planks": {"name": "PLANKS", "cat": "material", "price": 1, "color": Color("d39a55")},
	"stone_brick": {"name": "STONE BRICK", "cat": "material", "price": 2, "color": Color("858393")},
	"glass": {"name": "GLASS", "cat": "material", "price": 4, "color": Color("b9ecf2")},
	"hide": {"name": "HIDE", "cat": "material", "price": 4, "color": Color("a5734f")},
	"feather": {"name": "FEATHER", "cat": "material", "price": 2, "color": Color("f6e9c8")},
	"scrap": {"name": "SCRAP", "cat": "material", "price": 3, "color": Color("aca3bd")},
	"elderwood": {"name": "ELDERWOOD", "cat": "material", "price": 10, "color": Color("c9a0ff")},
	"bog_moss": {"name": "BOG MOSS", "cat": "material", "price": 5, "color": Color("6f8c58")},
	"mushroom": {"name": "MUSHROOM", "cat": "material", "price": 2, "color": Color("d86e5f")},
	"glowcap": {"name": "GLOWCAP", "cat": "magic", "price": 8, "color": Color("7ef0d2")},
	"relic_shard": {"name": "RELIC SHARD", "cat": "magic", "price": 9, "color": Color("e7cf7a")},
	# Ores and bars
	"coal": {"name": "COAL", "cat": "ore", "price": 2, "color": Color("3a3644")},
	"copper_ore": {"name": "COPPER ORE", "cat": "ore", "price": 3, "color": Color("d98a55")},
	"iron_ore": {"name": "IRON ORE", "cat": "ore", "price": 5, "color": Color("b6aaa0")},
	"gold_ore": {"name": "GOLD ORE", "cat": "ore", "price": 9, "color": Color("f3cf5b")},
	"copper_bar": {"name": "COPPER BAR", "cat": "bar", "price": 9, "color": Color("e9935a")},
	"iron_bar": {"name": "IRON BAR", "cat": "bar", "price": 14, "color": Color("d6d3de")},
	"gold_bar": {"name": "GOLD BAR", "cat": "bar", "price": 24, "color": Color("ffd96b")},
	"moon_alloy": {"name": "MOON ALLOY", "cat": "bar", "price": 60, "color": Color("b8c5ff")},
	# Rare magic
	"crystals": {"name": "CRYSTALS", "cat": "magic", "price": 18, "color": Color("8df4ff")},
	"moonstone": {"name": "MOONSTONE", "cat": "magic", "price": 30, "color": Color("c9d4ff")},
	"gloom_heart": {"name": "GLOOM HEART", "cat": "magic", "price": 120, "color": Color("8a5bd6")},
	"hollow_crown": {"name": "HOLLOW CROWN", "cat": "magic", "price": 200, "color": Color("ffe27a")},
	"drake_scale": {"name": "ASHEN DRAKE SCALE", "cat": "magic", "price": 140, "color": Color("ff9a55")},
	# Crops and seeds
	"turnip": {"name": "TURNIP", "cat": "crop", "price": 6, "color": Color("f2d6e7")},
	"potato": {"name": "POTATO", "cat": "crop", "price": 7, "color": Color("c9a26b")},
	"tomato": {"name": "TOMATO", "cat": "crop", "price": 8, "color": Color("ee5a4f")},
	"corn": {"name": "CORN", "cat": "crop", "price": 10, "color": Color("f4d35e")},
	"pumpkin": {"name": "PUMPKIN", "cat": "crop", "price": 16, "color": Color("f08a3c")},
	"frost_root": {"name": "FROST ROOT", "cat": "crop", "price": 14, "color": Color("a8e0ff")},
	"glowberry": {"name": "GLOWBERRY", "cat": "crop", "price": 30, "color": Color("d37bff")},
	# Strange crops: rare mutations of ordinary harvests
	"screaming_turnip": {"name": "SCREAMING TURNIP", "cat": "crop", "price": 40, "color": Color("ff9fd0")},
	"wise_potato": {"name": "POTATO WITH OPINIONS", "cat": "crop", "price": 44, "color": Color("e0b97a")},
	"blinking_tomato": {"name": "TOMATO THAT BLINKS", "cat": "crop", "price": 46, "color": Color("ff6b9a")},
	"twin_corn": {"name": "TWO-HEADED CORN", "cat": "crop", "price": 50, "color": Color("fff27a")},
	"humming_pumpkin": {"name": "HUMMING PUMPKIN", "cat": "crop", "price": 70, "color": Color("ffb057")},
	"everfrost_root": {"name": "EVERFROST ROOT", "cat": "crop", "price": 60, "color": Color("d9f4ff")},
	"starberry": {"name": "STARBERRY", "cat": "crop", "price": 110, "color": Color("fff3a8")},
	"berries": {"name": "WILD BERRIES", "cat": "food", "price": 2, "color": Color("c94f7c"), "heal": 1},
	"seeds": {"name": "TURNIP SEEDS", "cat": "seed", "price": 2, "color": Color("e9d8a6"), "crop": "turnip"},
	"potato_seeds": {"name": "POTATO SEEDS", "cat": "seed", "price": 3, "color": Color("c9a26b"), "crop": "potato"},
	"tomato_seeds": {"name": "TOMATO SEEDS", "cat": "seed", "price": 4, "color": Color("ee5a4f"), "crop": "tomato"},
	"corn_seeds": {"name": "CORN SEEDS", "cat": "seed", "price": 4, "color": Color("f4d35e"), "crop": "corn"},
	"pumpkin_seeds": {"name": "PUMPKIN SEEDS", "cat": "seed", "price": 6, "color": Color("f08a3c"), "crop": "pumpkin"},
	"frost_seeds": {"name": "FROST ROOT SEEDS", "cat": "seed", "price": 5, "color": Color("a8e0ff"), "crop": "frost_root"},
	"glow_seeds": {"name": "GLOWBERRY SEEDS", "cat": "seed", "price": 14, "color": Color("d37bff"), "crop": "glowberry"},
	# Fish
	"fish": {"name": "SUNFISH", "cat": "fish", "price": 5, "color": Color("7fc8e8")},
	"trout": {"name": "RIVER TROUT", "cat": "fish", "price": 9, "color": Color("9bd59a")},
	"cave_eel": {"name": "CAVE EEL", "cat": "fish", "price": 14, "color": Color("7b6fb0")},
	"golden_koi": {"name": "GOLDEN KOI", "cat": "fish", "price": 45, "color": Color("ffcf4a")},
	"storm_pike": {"name": "STORM PIKE", "cat": "fish", "price": 38, "color": Color("9fb4ff")},
	"ghost_carp": {"name": "GHOST CARP", "cat": "fish", "price": 42, "color": Color("dfe9ff")},
	"bog_lantern": {"name": "BOG LANTERNFISH", "cat": "fish", "price": 34, "color": Color("c6f26a")},
	"bait": {"name": "WORM BAIT", "cat": "misc", "price": 1, "color": Color("d58a8a")},
	# Food
	"raw_meat": {"name": "RAW MEAT", "cat": "food", "price": 3, "color": Color("ff986f")},
	"odd_egg": {"name": "ODD EGG", "cat": "food", "price": 12, "color": Color("b8e4a0"), "heal": 1},
	"upside_down_omelette": {"name": "UPSIDE-DOWN OMELETTE", "cat": "food", "price": 32, "color": Color("b8d779"), "heal": 3, "buffs": ["gather"], "time": 120.0},
	"cooked_meat": {"name": "COOKED MEAT", "cat": "food", "price": 6, "color": Color("c46a42"), "heal": 2},
	"grilled_fish": {"name": "GRILLED FISH", "cat": "food", "price": 9, "color": Color("e8b06f"), "heal": 2, "buffs": ["regen"], "time": 45.0},
	"veggie_stew": {"name": "VEGGIE STEW", "cat": "food", "price": 16, "color": Color("d7b45a"), "heal": 2, "buffs": ["regen"], "time": 90.0},
	"corn_fritters": {"name": "CORN FRITTERS", "cat": "food", "price": 22, "color": Color("f4d35e"), "heal": 1, "buffs": ["speed"], "time": 120.0},
	"pumpkin_pie": {"name": "PUMPKIN PIE", "cat": "food", "price": 34, "color": Color("f08a3c"), "heal": 2, "buffs": ["combat"], "time": 120.0},
	"miners_hotpot": {"name": "MINER'S HOTPOT", "cat": "food", "price": 20, "color": Color("b5784f"), "heal": 2, "buffs": ["gather"], "time": 150.0},
	"frost_soup": {"name": "FROST SOUP", "cat": "food", "price": 30, "color": Color("a8e0ff"), "heal": 2, "buffs": ["speed", "regen"], "time": 100.0},
	"sushi_platter": {"name": "SUSHI PLATTER", "cat": "food", "price": 40, "color": Color("f2b8c6"), "heal": 3, "buffs": ["combat", "regen"], "time": 110.0},
	"glow_tart": {"name": "GLOWBERRY TART", "cat": "food", "price": 90, "color": Color("d37bff"), "heal": 4, "buffs": ["speed", "regen", "combat", "gather"], "time": 180.0},
	"storm_skewer": {"name": "STORM SKEWER", "cat": "food", "price": 70, "color": Color("9fb4ff"), "heal": 3, "buffs": ["speed", "combat"], "time": 150.0},
	"phantom_chowder": {"name": "PHANTOM CHOWDER", "cat": "food", "price": 75, "color": Color("dfe9ff"), "heal": 3, "buffs": ["regen", "luck"], "time": 150.0},
	"lantern_stew": {"name": "LANTERN STEW", "cat": "food", "price": 60, "color": Color("c6f26a"), "heal": 2, "buffs": ["gather", "luck"], "time": 150.0},
	"screaming_soup": {"name": "SCREAMING SOUP", "cat": "food", "price": 55, "color": Color("ff9fd0"), "heal": 3, "buffs": ["combat", "luck"], "time": 120.0},
	"mutant_medley": {"name": "MUTANT MEDLEY", "cat": "food", "price": 120, "color": Color("ffd86b"), "heal": 4, "buffs": ["speed", "regen", "luck"], "time": 200.0},
	"starberry_jam": {"name": "STARBERRY JAM", "cat": "food", "price": 150, "color": Color("fff3a8"), "heal": 5, "buffs": ["luck"], "time": 300.0},
	"honey": {"name": "WILD HONEY", "cat": "food", "price": 12, "color": Color("ffd46f"), "heal": 2, "buffs": ["regen"], "time": 75.0},
	"health_tonic": {"name": "HEALTH TONIC", "cat": "food", "price": 25, "color": Color("ff6f8f"), "heal": 6},
	# Placeables
	"workbench": {"name": "WORKBENCH", "cat": "placeable", "price": 8, "color": Color("bd8551")},
	"furnace": {"name": "FURNACE", "cat": "placeable", "price": 14, "color": Color("77747d")},
	"anvil": {"name": "ANVIL", "cat": "placeable", "price": 30, "color": Color("5d5f73")},
	"cooking_pot": {"name": "COOKING POT", "cat": "placeable", "price": 12, "color": Color("514250")},
	"storage_chest": {"name": "STORAGE CHEST", "cat": "placeable", "price": 10, "color": Color("a76a3f")},
	"wood_wall": {"name": "WOOD WALL", "cat": "placeable", "price": 2, "color": Color("8a5a3a")},
	"stone_wall": {"name": "STONE WALL", "cat": "placeable", "price": 4, "color": Color("6c6e80")},
	"wood_floor": {"name": "WOOD FLOOR", "cat": "placeable", "price": 1, "color": Color("b98a5a")},
	"stone_floor": {"name": "STONE FLOOR", "cat": "placeable", "price": 2, "color": Color("8d8b98")},
	"wood_door": {"name": "WOOD DOOR", "cat": "placeable", "price": 4, "color": Color("9b6548")},
	"fence": {"name": "FENCE", "cat": "placeable", "price": 1, "color": Color("c49a64")},
	"torch": {"name": "TORCH", "cat": "placeable", "price": 2, "color": Color("ffb45d")},
	"lamp": {"name": "IRON LAMP", "cat": "placeable", "price": 12, "color": Color("ffe39a")},
	"table": {"name": "TABLE", "cat": "placeable", "price": 6, "color": Color("ba8553")},
	"chair": {"name": "CHAIR", "cat": "placeable", "price": 4, "color": Color("a7774b")},
	"rug": {"name": "COZY RUG", "cat": "placeable", "price": 5, "color": Color("b6697d")},
	"flower_pot": {"name": "FLOWER POT", "cat": "placeable", "price": 4, "color": Color("f280a3")},
	"banner": {"name": "BANNER", "cat": "placeable", "price": 5, "color": Color("a74450")},
	"statue": {"name": "GOLD STATUE", "cat": "placeable", "price": 60, "color": Color("ffd96b")},
	"sprinkler": {"name": "SPRINKLER", "cat": "placeable", "price": 30, "color": Color("7fc8e8")},
	"scarecrow": {"name": "SCARECROW", "cat": "placeable", "price": 8, "color": Color("e3bc58")},
	"animal_pen": {"name": "ANIMAL PEN", "cat": "placeable", "price": 18, "color": Color("b98a5a")},
	"apiary": {"name": "APIARY", "cat": "placeable", "price": 24, "color": Color("f4d35e")},
	# Currency
	"coins": {"name": "COINS", "cat": "misc", "price": 1, "color": Color("ffd46f")},
}

const CROPS := {
	"turnip": {"name": "TURNIP", "days": 2, "seasons": [0, 2], "seed": "seeds", "yield": [1, 2], "regrow": 0, "color": Color("f2d6e7")},
	"potato": {"name": "POTATO", "days": 3, "seasons": [0], "seed": "potato_seeds", "yield": [2, 3], "regrow": 0, "color": Color("c9a26b")},
	"tomato": {"name": "TOMATO", "days": 3, "seasons": [1], "seed": "tomato_seeds", "yield": [1, 2], "regrow": 2, "color": Color("ee5a4f")},
	"corn": {"name": "CORN", "days": 4, "seasons": [1, 2], "seed": "corn_seeds", "yield": [1, 3], "regrow": 0, "color": Color("f4d35e")},
	"pumpkin": {"name": "PUMPKIN", "days": 4, "seasons": [2], "seed": "pumpkin_seeds", "yield": [1, 1], "regrow": 0, "color": Color("f08a3c")},
	"frost_root": {"name": "FROST ROOT", "days": 3, "seasons": [3], "seed": "frost_seeds", "yield": [1, 2], "regrow": 0, "color": Color("a8e0ff")},
	"glowberry": {"name": "GLOWBERRY", "days": 5, "seasons": [0, 1, 2, 3], "seed": "glow_seeds", "yield": [2, 3], "regrow": 3, "color": Color("d37bff")},
}

## Each crop can rarely mutate into a strange variety at harvest.
const STRANGE_CROPS := {
	"turnip": "screaming_turnip", "potato": "wise_potato", "tomato": "blinking_tomato", "corn": "twin_corn",
	"pumpkin": "humming_pumpkin", "frost_root": "everfrost_root", "glowberry": "starberry",
}
const STRANGE_CROP_LINES := {
	"screaming_turnip": "IT SCREAMED WHEN YOU PULLED IT UP. THEN IT STOPPED. THEN IT DIDN'T.",
	"wise_potato": "THIS POTATO HAS OPINIONS. MOSTLY ABOUT YOUR FARMING.",
	"blinking_tomato": "THE TOMATO BLINKED. YOU BLINKED BACK. IT WON.",
	"twin_corn": "TWO HEADS. ONE COB. NO EXPLANATION.",
	"humming_pumpkin": "IT HUMS A TUNE YOU ALMOST REMEMBER.",
	"everfrost_root": "IT'S COLDER THAN WINTER. YOUR BAG IS FROSTY NOW.",
	"starberry": "A BERRY THAT FELL FROM SOMEWHERE MUCH HIGHER UP.",
}

const SEASONS := ["SPRING", "SUMMER", "AUTUMN", "WINTER"]

const TOOL_NAMES := {
	"axe": ["NO AXE", "STONE AXE", "COPPER AXE", "IRON AXE", "CRYSTAL AXE"],
	"pickaxe": ["NO PICKAXE", "STONE PICKAXE", "COPPER PICKAXE", "IRON PICKAXE", "CRYSTAL PICKAXE"],
	"hoe": ["NO HOE", "STONE HOE"],
	"can": ["NO WATERING CAN", "WOODEN CAN", "COPPER CAN"],
	"rod": ["NO FISHING ROD", "BAMBOO ROD", "STEEL ROD"],
	"armor": ["NO ARMOR", "HIDE VEST", "COPPER MAIL", "IRON PLATE", "MOON AEGIS"],
}

static func item_name(id: String) -> String:
	if ITEMS.has(id): return str(ITEMS[id].name)
	return id.replace("_", " ").to_upper()

static func item_cat(id: String) -> String:
	if ITEMS.has(id): return str(ITEMS[id].cat)
	return "misc"

static func item_price(id: String) -> int:
	if ITEMS.has(id): return int(ITEMS[id].price)
	return 1

static func item_color(id: String) -> Color:
	if ITEMS.has(id): return ITEMS[id].color
	return Color("e9defe")

static func is_food(id: String) -> bool:
	return ITEMS.has(id) and ITEMS[id].has("heal")

static func seed_crop(id: String) -> String:
	if ITEMS.has(id) and ITEMS[id].has("crop"): return str(ITEMS[id].crop)
	return ""

static func tool_name(tool: String, tier: int) -> String:
	var names: Array = TOOL_NAMES.get(tool, [])
	if names.is_empty(): return tool.to_upper()
	return str(names[clampi(tier, 0, names.size() - 1)])

static func sorted_ids(items: Dictionary) -> Array:
	var ids: Array = []
	for key in items.keys():
		if int(items[key]) > 0: ids.append(str(key))
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ca := CATEGORY_ORDER.find(item_cat(a))
		var cb := CATEGORY_ORDER.find(item_cat(b))
		if ca != cb: return ca < cb
		return a < b)
	return ids
