extends RefCounted
## Villager personalities, dialogue, shops, services and quest chains for Bramblewick.

const NPCS := {
	"mira": {
		"name": "MIRA NIGHTSONG", "role": "RANGER", "personality": "WATCHFUL EXPLORER",
		"shirt": Color("5f7d55"), "hair": Color("2f2a44"), "skin": Color("d79a7b"),
		"house": Vector2(180,-160), "stall": Vector2(150,-70), "plaza": Vector2(100,-30),
		"loves": "elderwood",
		"greet_morning": ["THE EAST TRAIL HAS NEW FOOTPRINTS.", "DAWN FROM THE WATCHTOWER IS WORTH THE CLIMB."],
		"greet_day": ["I CAN READ THE WILD'S MOOD FROM THE CLOUDS.", "BRAMBLEWICK GROWS STRONGER EVERY SEASON."],
		"greet_evening": ["TRAVEL OFF THE ROADS AFTER DARK AND YOU WILL LEARN WHY I AM ALWAYS READY."],
		"lines": ["SOME TRACKS END BEFORE THE GROUND SHOULD END. LOOK UP.", "THE OLD RANGER CAMP IS NOT ABANDONED. IT IS SLEEPING.", "A HEALTHY TRAIL HAS TWO SAFE EXITS.", "METEOR GARDENS GROW STRANGER THAN ANY FOREST.", "THE ASHEN DRAKE ROOSTS WHERE THE NORTH ROCKS TURN ORANGE."],
		"shop": [{"item": "elderwood","price":18},{"item":"moonstone","price":80,"friend":6},{"item":"drake_scale","price":90,"friend":8}],
		"buys": ["material","magic"],
		"services": [{"id":"trail","name":"MARK SAFE TRAILS","price":35,"detail":"REVEAL FOUR NEARBY LANDMARKS"}],
		"quests":["q_mira_1","q_mira_2"],
	},
	"bertha": {
		"name": "OLD BERTHA", "role": "FARMER", "personality": "CHEERFUL GOSSIP",
		"shirt": Color("d7a74f"), "hair": Color("e8e4dc"), "skin": Color("f1c39f"),
		"house": Vector2(-120, -90), "stall": Vector2(-70, 40), "plaza": Vector2(-20, 10),
		"loves": "pumpkin_pie",
		"greet_morning": ["MORNING, DEAR! THE DEW'S STILL ON THE TURNIPS.", "OH! YOU'RE UP EARLY. GOOD - EARLY ROOTS MAKE STRONG CROPS."],
		"greet_day": ["SUN'S HIGH, SOIL'S WARM. PERFECT PLANTING WEATHER!", "HAVE YOU WATERED TODAY? CROPS DON'T GROW ON GOOD INTENTIONS."],
		"greet_evening": ["GETTING DARK. LOCK YOUR DOOR, DEAR. THE GREMLINS GET BOLD.", "I'LL BE HEADING IN SOON. MY KNEES CAN'T OUTRUN A GOBLIN."],
		"lines": ["SOMETIMES A CROP COMES UP STRANGE. RAIN, LUCK, THAT GLOOPY FELLOW... I KEEP THE WEIRD ONES. FOR SCIENCE.", "DID YOU HEAR? GRIZZLE SMILED LAST TUESDAY. NOBODY BELIEVES ME.", "PIP KEEPS CLIMBING THE OLD WATCHTOWER. GIVES ME A FRIGHT EVERY TIME.", "EACH CROP HAS ITS SEASON. PLANT OUT OF SEASON AND IT'LL WITHER, POOR THING.", "A SCARECROW NEAR YOUR FIELD MEANS BIGGER HARVESTS. TRUST AN OLD WOMAN.", "RAIN SAVES YOU A TRIP WITH THE WATERING CAN. NATURE'S CHORES!", "VEX ONCE TOLD ME MY FORTUNE. SHE SAID 'TURNIPS'. SHE WAS RIGHT."],
		"shop": [
			{"item": "seeds", "price": 4}, {"item": "potato_seeds", "price": 6, "season": 0}, {"item": "tomato_seeds", "price": 8, "season": 1},
			{"item": "corn_seeds", "price": 8, "season": 1}, {"item": "corn_seeds", "price": 9, "season": 2}, {"item": "pumpkin_seeds", "price": 12, "season": 2},
			{"item": "frost_seeds", "price": 10, "season": 3}, {"item": "berries", "price": 4}, {"item": "scarecrow", "price": 30, "friend": 2},
			{"item": "glow_seeds", "price": 40, "friend": 5},
		],
		"buys": ["crop"],
		"services": [{"id": "fertilize", "name": "FERTILIZE MY FIELDS", "price": 25, "detail": "ALL PLANTED CROPS GROW ONE DAY"}],
		"quests": ["q_bertha_1", "q_bertha_2", "q_bertha_3", "q_bertha_4"],
	},
	"grizzle": {
		"name": "GRIZZLE", "role": "BLACKSMITH", "personality": "GRUMPY CRAFTSMAN",
		"shirt": Color("6b4a3a"), "hair": Color("3a2a2a"), "skin": Color("d39a7a"),
		"house": Vector2(120, -90), "stall": Vector2(80, 40), "plaza": Vector2(30, 20),
		"loves": "gold_bar",
		"greet_morning": ["HMPH. FORGE ISN'T EVEN HOT YET.", "YOU AGAIN. FINE. WHAT."],
		"greet_day": ["IF YOU'RE NOT BUYING, YOU'RE BLOCKING THE LIGHT.", "ORE IN THE NORTH-EAST. BIG ROCKS, BIGGER GOLEMS. BRING A REAL PICKAXE."],
		"greet_evening": ["SHOP'S CLOSING. GO HOME BEFORE SOMETHING EATS YOU.", "NIGHT'S COMING. I'D SAY 'BE SAFE' BUT YOU WON'T LISTEN."],
		"lines": ["COPPER PICKAXE FOR IRON. IRON PICKAXE FOR GOLD. IT'S NOT COMPLICATED.", "A FURNACE NEEDS COAL. EVERYTHING GOOD NEEDS COAL.", "BERTHA TALKS TOO MUCH. ...HER PIES ARE ACCEPTABLE.", "ARMOR WON'T MAKE YOU BRAVE. IT'LL MAKE YOU HARDER TO KILL. CLOSE ENOUGH.", "THAT CRAG GOLEM UP NORTH KEEPS THROWING MY ORE CARTS. DEAL WITH IT AND I'LL OWE YOU.", "AN ANVIL TURNS BARS INTO TOOLS. TOOLS TURN ROCKS INTO MONEY."],
		"shop": [
			{"item": "coal", "price": 5}, {"item": "copper_ore", "price": 7}, {"item": "stone_brick", "price": 4}, {"item": "glass", "price": 9},
			{"item": "iron_ore", "price": 12, "friend": 2}, {"item": "iron_bar", "price": 30, "friend": 4}, {"item": "anvil", "price": 90, "friend": 1},
		],
		"buys": ["ore", "bar", "material"],
		"services": [{"id": "ammo", "name": "AMMO REFILL", "price": 15, "detail": "+40 AMMO FOR EVERY OWNED GUN"}, {"id": "sharpen", "name": "SHARPEN WEAPONS", "price": 12, "detail": "COMBAT BUFF FOR 2 MINUTES"}],
		"quests": ["q_grizzle_1", "q_grizzle_2", "q_grizzle_3"],
	},
	"vex": {
		"name": "MADAME VEX", "role": "WITCH", "personality": "MYSTERIOUS",
		"shirt": Color("5b3f8c"), "hair": Color("2a1f3d"), "skin": Color("d8c4e8"),
		"house": Vector2(0, -150), "stall": Vector2(0, -60), "plaza": Vector2(-40, -20),
		"loves": "glowcap",
		"greet_morning": ["THE STARS HAVE GONE TO SLEEP. HOW DULL.", "YOU WALK IN THE DAYLIGHT, YET SMELL OF MOONSTONE..."],
		"greet_day": ["THE CRYSTALS HUM TODAY. CAN YOU HEAR THEM? NO? PITY.", "I SEE... A GREAT DEAL OF SCRAP IN YOUR FUTURE."],
		"greet_evening": ["AH, DUSK. THE VEIL THINS. THE WRAITHS WILL WALK.", "SOMETHING STIRS BENEATH THE SUNKEN RUINS. IT REMEMBERS A CROWN."],
		"lines": ["THE HOLLOW KING SLEEPS UNDER THE ALTAR. FIVE RELIC SHARDS WILL WAKE HIM. DON'T.", "MOONSTONE GROWS WHERE LIGHT NEVER FALLS. TRY THE CRYSTAL GROTTO.", "THE GLOOMFEN BELONGS TO THE BOG MOTHER. EVEN IN SUNLIGHT, HER CHILDREN HUNT.", "BLOOD MOONS COME WHEN THE WORLD IS RESTLESS. PREPARE WELL.", "GLOWCAPS AND BERRIES MAKE A FINE TONIC. HEALS WHAT AILS. MOSTLY.", "I ONCE TURNED A GREMLIN INTO A TEAPOT. IT WAS AN IMPROVEMENT."],
		"shop": [
			{"item": "health_tonic", "price": 40}, {"item": "glowcap", "price": 16}, {"item": "crystals", "price": 45, "friend": 2},
			{"item": "moonstone", "price": 85, "friend": 4}, {"item": "glow_seeds", "price": 30, "friend": 3},
		],
		"buys": ["magic"],
		"trades": [{"give": {"relic_shard": 3}, "get": "moonstone", "qty": 1}, {"give": {"glowcap": 4}, "get": "crystals", "qty": 1}, {"give": {"bog_moss": 4}, "get": "health_tonic", "qty": 1}],
		"services": [{"id": "fortune", "name": "READ MY FORTUNE", "price": 10, "detail": "LEARN WHAT THE NEXT NIGHTS HOLD"}],
		"quests": ["q_vex_1", "q_vex_2", "q_vex_3"],
	},
	"reel": {
		"name": "CAPTAIN REEL", "role": "FISHER", "personality": "LAID-BACK",
		"shirt": Color("3f7fa8"), "hair": Color("c9c2b0"), "skin": Color("e0a882"),
		"house": Vector2(-160, 80), "stall": Vector2(-90, 140), "plaza": Vector2(-60, 60),
		"loves": "sushi_platter",
		"greet_morning": ["FISH BITE BEST AT DAWN. OR WHENEVER. FISH DON'T WEAR WATCHES.", "MORNIN'. SMELLS LIKE A TROUT KINDA DAY."],
		"greet_day": ["NO RUSH, FRIEND. THE RIVER AIN'T GOIN' ANYWHERE.", "RIVERS GOT TROUT. PONDS GOT SUNFISH. CAVES GOT... EELS. SLIMY LITTLE GUYS."],
		"greet_evening": ["THE GOLDEN KOI COMES OUT AT NIGHT, THEY SAY. SO DO THE MONSTERS. YOUR CALL.", "SUN'S DOWN. TIME FOR A NAP. OR TWO."],
		"lines": ["STORM PIKE ONLY BITE IN THE RAIN. THEY THRASH LIKE LIGHTNING.", "I SAW A FISH MADE OF FOG ONCE. AT NIGHT. IT SWAM AWAY FROM THE HOOK.", "IN THE GLOOMFEN THE FISH GLOW. THE GREEN ZONE BREATHES WITH THEM.", "WHEN THE BOBBER DIPS - CLICK! THEN STOP THE NEEDLE IN THE GREEN.", "BAIT MAKES FISH BITE FASTER. WORMS ARE NATURE'S LITTLE SALESMEN.", "A STEEL ROD WIDENS YOUR CATCH ZONE. FEWER 'ONE THAT GOT AWAY' STORIES.", "I CAUGHT A GOLDEN KOI ONCE. WELL. I SAW ONE. ...I THINK.", "COOK YOUR FISH. RAW FISH IS FOR CATS AND MADMEN.", "PIP ASKED ME IF FISH SLEEP. I SAID 'ONLY ON WEEKENDS'. KID BELIEVED ME."],
		"shop": [{"item": "bait", "price": 3}, {"item": "tool:rod:1", "price": 30}, {"item": "tool:rod:2", "price": 160, "friend": 3}],
		"buys": ["fish"],
		"bonus": 1.3,
		"services": [],
		"quests": ["q_reel_1", "q_reel_2", "q_reel_3", "q_reel_4"],
	},
	"pip": {
		"name": "PIP", "role": "YOUNG ADVENTURER", "personality": "EXCITABLE",
		"shirt": Color("4fa35f"), "hair": Color("b5562c"), "skin": Color("f5c7a1"),
		"house": Vector2(160, 80), "stall": Vector2(95, 140), "plaza": Vector2(60, 60),
		"loves": "berries",
		"greet_morning": ["YOU'RE AWAKE! I'VE BEEN AWAKE FOR HOURS! OKAY ONE HOUR!", "DID YOU SEE ANY MONSTERS LAST NIGHT? HOW BIG? BIGGER THAN A COW?"],
		"greet_day": ["I'M GONNA BE AN ADVENTURER LIKE YOU SOMEDAY! ...CAN I HOLD YOUR SWORD? NO? OKAY.", "I MAPPED THE WHOLE VILLAGE! IT'S MOSTLY CHICKENS."],
		"greet_evening": ["MOM SAYS I HAVE TO BE INSIDE BEFORE DARK. MONSTERS DON'T HAVE MOMS.", "IT'S GETTING SCARY OUT. YOU'RE NOT SCARED, RIGHT? RIGHT??"],
		"lines": ["THERE'S A HOLLOW TREE IN WHISPERWOOD WITH A BIG ROOT MONSTER! ROOTMAW! I NAMED IT!", "THE OLD WATCHTOWER HAS THE BEST VIEW. ALSO SPIDERS.", "THE CAVES TO THE EAST GLOW AT NIGHT. GRIZZLE SAYS THAT'S CRYSTALS. I SAY GHOSTS.", "EVERY FEW NIGHTS SOMETHING HUGE SHOWS UP! VEX ALWAYS KNOWS WHEN!", "I HEARD THERE'S TREASURE HIDDEN IN EVERY CORNER OF THE MAP. LIKE, ACTUAL CORNERS.", "IF YOU PUT TORCHES AROUND YOUR HOUSE, FEWER MONSTERS SHOW UP. I READ THAT. OR DREAMT IT."],
		"shop": [{"item": "torch", "price": 6}, {"item": "bait", "price": 4}],
		"buys": [],
		"services": [{"id": "scout", "name": "SCOUT REPORT", "price": 30, "detail": "MARK EVERY LANDMARK ON YOUR MAP"}],
		"quests": ["q_pip_1", "q_pip_2", "q_pip_3"],
		"bounties": true,
	},
}

const QUESTS := {
	"q_mira_1": {"giver":"mira","title":"THE OLD TRAIL","text":"FIND AND UNLOCK THE LOST RANGER CAMP.","type":"discover","target":"","count":1,"reward":{"coins":100,"items":{"elderwood":4},"friend":3}},
	"q_mira_2": {"giver":"mira","title":"DRAKE IN THE NORTH","text":"THE ASHEN DRAKE HAS BEEN SEEN OVER THE MINES. HUNT IT.","type":"boss","target":"ashen_drake","count":1,"reward":{"coins":500,"items":{"drake_scale":1,"moon_alloy":2},"friend":4}},
	"q_bertha_1": {"giver": "bertha", "title": "SEEDS OF HOPE", "text": "MY TURNIP BED FLOODED! COULD YOU GROW ME THREE TURNIPS?", "type": "deliver", "target": "turnip", "count": 3, "reward": {"coins": 30, "items": {"potato_seeds": 4}, "friend": 2}},
	"q_bertha_2": {"giver": "bertha", "title": "STEW FOR THE SICK", "text": "OLD MAN HOBB IS POORLY. A VEGGIE STEW WOULD PERK HIM RIGHT UP.", "type": "deliver", "target": "veggie_stew", "count": 1, "reward": {"coins": 50, "items": {"tomato_seeds": 4, "corn_seeds": 3}, "friend": 2}},
	"q_bertha_3": {"giver": "bertha", "title": "PRIZE PUMPKIN", "text": "THE AUTUMN FAIR NEEDS TWO PUMPKINS. MINE GOT EATEN BY A SLIME. ALL OF THEM.", "type": "deliver", "target": "pumpkin", "count": 2, "reward": {"coins": 120, "items": {"glow_seeds": 2}, "friend": 3}},
	"q_bertha_4": {"giver": "bertha", "title": "THE TURNIP SPEAKS", "text": "SOMETIMES A CROP COMES UP... WRONG. WONDERFULLY WRONG. BRING ME A SCREAMING TURNIP.", "type": "deliver", "target": "screaming_turnip", "count": 1, "reward": {"coins": 150, "items": {"glow_seeds": 3, "sprinkler": 1}, "friend": 3}},
	"q_reel_4": {"giver": "reel", "title": "THE ONE THAT HAUNTS", "text": "I CAUGHT A FISH YOU COULD SEE THROUGH. NOBODY BELIEVES ME. CATCH A GHOST CARP AT NIGHT.", "type": "deliver", "target": "ghost_carp", "count": 1, "reward": {"coins": 160, "items": {"bait": 10, "phantom_chowder": 1}, "friend": 4}},
	"q_grizzle_1": {"giver": "grizzle", "title": "ORE FOR THE FORGE", "text": "BRING ME SIX COPPER ORE. DON'T DAWDLE.", "type": "deliver", "target": "copper_ore", "count": 6, "reward": {"coins": 40, "items": {"copper_bar": 3}, "friend": 2}},
	"q_grizzle_2": {"giver": "grizzle", "title": "GOLEM TROUBLE", "text": "THE CRAG GOLEM IN THE NORTH-EAST PIT. SMASH IT. I'LL PAY IN IRON.", "type": "mini", "target": "crag_golem", "count": 1, "reward": {"coins": 150, "items": {"iron_bar": 4}, "friend": 3}},
	"q_grizzle_3": {"giver": "grizzle", "title": "MASTERWORK", "text": "THREE GOLD BARS. I'M MAKING SOMETHING... NONE OF YOUR BUSINESS.", "type": "deliver", "target": "gold_bar", "count": 3, "reward": {"coins": 200, "items": {"moon_alloy": 1}, "friend": 3}},
	"q_vex_1": {"giver": "vex", "title": "WHISPERS IN THE DARK", "text": "WRAITHS WALK THE NIGHT. BANISH FIVE OF THEM. THEIR ECHOES ANNOY ME.", "type": "kill", "target": "wraith", "count": 5, "reward": {"coins": 60, "items": {"moonstone": 1}, "friend": 2}},
	"q_vex_2": {"giver": "vex", "title": "RELICS OF THE HOLLOW", "text": "FIVE RELIC SHARDS FROM THE SUNKEN RUINS. FOR... RESEARCH.", "type": "deliver", "target": "relic_shard", "count": 5, "reward": {"coins": 90, "items": {"crystals": 2}, "friend": 2}},
	"q_vex_3": {"giver": "vex", "title": "THE HOLLOW KING", "text": "THE KING BENEATH THE ALTAR MUST FALL. FACE HIM ON THE TENTH NIGHT, OR WAKE HIM YOURSELF.", "type": "boss", "target": "hollow_king", "count": 1, "reward": {"coins": 300, "items": {"moonstone": 3}, "friend": 4}},
	"q_reel_1": {"giver": "reel", "title": "FIRST CATCH", "text": "CATCH THREE FISH. ANY FISH. EVEN A SAD LITTLE ONE COUNTS.", "type": "stat", "target": "fish_caught", "count": 3, "reward": {"coins": 25, "items": {"bait": 5}, "friend": 2}},
	"q_reel_2": {"giver": "reel", "title": "EEL APPEAL", "text": "TWO CAVE EELS. FISH THE POOLS IN THE HOLLOW CAVES. BRING A LIGHT.", "type": "deliver", "target": "cave_eel", "count": 2, "reward": {"coins": 80, "items": {"tool:rod:2": 1}, "friend": 2}},
	"q_reel_3": {"giver": "reel", "title": "THE GOLDEN ONE", "text": "A GOLDEN KOI. JUST ONE. SO I KNOW IT'S REAL.", "type": "deliver", "target": "golden_koi", "count": 1, "reward": {"coins": 250, "items": {"sushi_platter": 2}, "friend": 4}},
	"q_pip_1": {"giver": "pip", "title": "SCOUT THE WILDS", "text": "FIND FIVE COOL PLACES AND TELL ME ABOUT THEM! PLEEEASE?", "type": "discover", "target": "", "count": 5, "reward": {"coins": 40, "items": {"torch": 5}, "friend": 2}},
	"q_pip_2": {"giver": "pip", "title": "ROOT OF THE PROBLEM", "text": "ROOTMAW LIVES IN WHISPERWOOD! BEAT IT! I'LL TELL EVERYONE!", "type": "mini", "target": "rootmaw", "count": 1, "reward": {"coins": 120, "items": {"hide": 6}, "friend": 3}},
	"q_pip_3": {"giver": "pip", "title": "GLOOM BUSTER", "text": "VEX SAYS A HUGE GOOEY THING COMES ON THE FIFTH NIGHT. GOBBLEGLOOM! YOU CAN TAKE IT!", "type": "boss", "target": "gobblegloom", "count": 1, "reward": {"coins": 250, "items": {"crystals": 3}, "friend": 4}},
}

const BOUNTY_TARGETS := ["melee", "fast", "ranged", "slime", "bat", "skeleton", "hound", "wraith", "lurker", "golem"]
const ENEMY_NAMES := {"melee": "GREMLINS", "fast": "ZIPPERS", "ranged": "SPITTERS", "heavy": "BRUTES", "explosive": "BOOMERS", "flying": "FLAPPERS", "summoner": "CALLERS", "slime": "SLIMES", "slimelet": "SLIMELETS", "bat": "CAVE BATS", "golem": "ROCK GOLEMS", "skeleton": "SKELETONS", "lurker": "BOG LURKERS", "wraith": "WRAITHS", "hound": "SHADOW HOUNDS", "rootmaw": "ROOTMAW", "crag_golem": "CRAG GOLEM", "bog_mother": "BOG MOTHER", "stalker": "FEN STALKERS", "ember": "EMBER HEXES", "warden": "GRAVE WARDENS", "shieldbearer": "SHIELDBEARERS", "drummer": "WAR DRUMMERS", "leech": "BOG LEECHES"}

static func npc(id: String) -> Dictionary:
	return NPCS.get(id, {})

static func quest(id: String) -> Dictionary:
	return QUESTS.get(id, {})

static func enemy_name(id: String) -> String:
	return str(ENEMY_NAMES.get(id, id.to_upper()))
