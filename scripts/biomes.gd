extends RefCounted
## Deterministic biome layout and named points of interest. Coordinates in POIS are in the
## original 2880x1920 "base" space used by the rest of the project and scaled by WORLD_SCALE.

const WORLD_SIZE := Vector2(7168, 5376)
const WORLD_SCALE := Vector2(4096.0 / 2880.0, 3072.0 / 1920.0)
const CAVE_RECT := Rect2(2520, 770, 340, 460)

const NAMES := {
	"grassland": "SUNNY MEADOWS",
	"forest": "WHISPERWOOD",
	"mines": "IRONCRAG MINES",
	"caves": "HOLLOW CAVES",
	"ruins": "SUNKEN RUINS",
	"gloomfen": "GLOOMFEN",
	"desert": "COPPERGLASS DUNES",
	"highlands": "TUMBLEPEAK RIDGE",
	"frostlands": "SLEEPING SNOWFIELDS",
	"mushroom_wilds": "BELL-CAP THICKET",
	"unhinged_reach": "THE WRONG-SIDE",
}
## Danger 0 = peaceful by day, 2+ = monsters roam even in daylight.
const DANGER := {"grassland": 0, "forest": 0, "mines": 1, "caves": 2, "ruins": 2, "gloomfen": 3, "desert": 1, "highlands": 2, "frostlands": 1, "mushroom_wilds": 2, "unhinged_reach": 3}
const GROUND := {
	"grassland": [Color("4e984a"), Color("478b47")],
	"forest": [Color("397644"), Color("31683d")],
	"mines": [Color("84735f"), Color("766753")],
	"caves": [Color("46435b"), Color("39374e")],
	"ruins": [Color("76845e"), Color("667452")],
	"gloomfen": [Color("46564b"), Color("3c4a43")],
	"desert": [Color("c49a59"), Color("b8874e")],
	"highlands": [Color("77727c"), Color("625e6b")],
	"frostlands": [Color("9fb8c7"), Color("89a6b8")],
	"mushroom_wilds": [Color("68516d"), Color("57465f")],
	"unhinged_reach": [Color("554a7d"), Color("433c69")],
}
const MAP_COLORS := {
	"grassland": Color("4e984a"), "forest": Color("34703f"), "mines": Color("84735f"),
	"caves": Color("46435b"), "ruins": Color("76845e"), "gloomfen": Color("46564b"),
	"desert": Color("c49a59"), "highlands": Color("77727c"), "frostlands": Color("9fb8c7"),
	"mushroom_wilds": Color("68516d"), "unhinged_reach": Color("554a7d"),
}

const POIS := [
	{"id": "home", "name": "YOUR HOMESTEAD", "at": Vector2(1440, 960), "radius": 170.0, "kind": "home"},
	{"id": "village", "name": "BRAMBLEWICK VILLAGE", "at": Vector2(1880, 1160), "radius": 190.0, "kind": "village"},
	{"id": "ancient_grove", "name": "ANCIENT GROVE", "at": Vector2(300, 650), "radius": 150.0, "kind": "rare"},
	{"id": "abandoned_cabin", "name": "ABANDONED CABIN", "at": Vector2(600, 260), "radius": 110.0, "kind": "structure"},
	{"id": "watchtower", "name": "OLD WATCHTOWER", "at": Vector2(1060, 1660), "radius": 110.0, "kind": "structure"},
	{"id": "old_mine", "name": "OLD MINE SHAFT", "at": Vector2(2240, 230), "radius": 120.0, "kind": "structure"},
	{"id": "crystal_grotto", "name": "CRYSTAL GROTTO", "at": Vector2(2730, 900), "radius": 120.0, "kind": "rare"},
	{"id": "rootmaw_lair", "name": "ROOTMAW'S HOLLOW", "at": Vector2(340, 1015), "radius": 140.0, "kind": "lair", "boss": "rootmaw"},
	{"id": "crag_lair", "name": "CRAG GOLEM PIT", "at": Vector2(2700, 250), "radius": 140.0, "kind": "lair", "boss": "crag_golem"},
	{"id": "bog_lair", "name": "BOG MOTHER'S NEST", "at": Vector2(400, 1700), "radius": 150.0, "kind": "lair", "boss": "bog_mother"},
	{"id": "ruins_altar", "name": "HOLLOW ALTAR", "at": Vector2(2400, 1720), "radius": 120.0, "kind": "altar"},
	{"id": "moonwell", "name": "MOONWELL", "at": Vector2(2730, 1700), "radius": 100.0, "kind": "rare"},
	{"id": "mirror_lake", "name": "MIRROR LAKE", "at": Vector2(560, 1180), "radius": 190.0, "kind": "lake"},
	{"id": "forgotten_observatory", "name": "FORGOTTEN OBSERVATORY", "at": Vector2(2160, 420), "radius": 95.0, "kind": "secret"},
	{"id": "sunken_vault", "name": "SUNKEN VAULT", "at": Vector2(2520, 2100), "radius": 100.0, "kind": "secret"},
	{"id": "witch_garden", "name": "WITCH'S GARDEN", "at": Vector2(390, 520), "radius": 85.0, "kind": "secret"},
	{"id": "ranger_camp", "name": "LOST RANGER CAMP", "at": Vector2(3260, 1360), "radius": 90.0, "kind": "secret"},
	{"id": "glass_dunes", "name": "THE SINGING DUNES", "at": Vector2(3300, 830), "radius": 145.0, "kind": "rare"},
	{"id": "tumblepeak", "name": "TUMBLEPEAK LOOKOUT", "at": Vector2(4380, 520), "radius": 160.0, "kind": "structure"},
	{"id": "snowbell_lake", "name": "SNOWBELL LAKE", "at": Vector2(1710, 2520), "radius": 170.0, "kind": "lake"},
	{"id": "bellcap_grove", "name": "THE BELL-CAP GROVE", "at": Vector2(3320, 2480), "radius": 150.0, "kind": "rare"},
	{"id": "skyfall_spire", "name": "UPSIDE-DOWN SPIRE", "at": Vector2(4390, 2570), "radius": 120.0, "kind": "secret"},
]

static func river_y(x: float) -> float:
	return 690.0 + sin(x / 430.0) * 155.0 + sin(x / 170.0) * 40.0

static func biome_at_base(p: Vector2) -> String:
	var wob := sin(p.y / 97.0) * 34.0 + cos(p.x / 83.0) * 28.0
	if p.y >= 1920.0:
		if p.x >= 3900.0: return "unhinged_reach"
		if p.x >= 2880.0: return "mushroom_wilds"
		return "frostlands"
	if p.x >= 3900.0: return "highlands"
	if p.x >= 2880.0: return "desert"
	if CAVE_RECT.has_point(p): return "caves"
	if p.x < 820.0 + wob and p.y > 1330.0 - wob * 0.6: return "gloomfen"
	if p.x < 780.0 + wob: return "forest"
	if p.x > 1990.0 + wob and p.y < river_y(minf(p.x, 2710.0)) - 70.0: return "mines"
	if p.x > 1960.0 + wob and p.y > 1400.0 + wob * 0.6: return "ruins"
	return "grassland"

static func biome_at(world: Vector2) -> String:
	return biome_at_base(world / WORLD_SCALE)

static func biome_name(id: String) -> String:
	return str(NAMES.get(id, "WILDS"))

static func poi(id: String) -> Dictionary:
	for entry in POIS:
		if entry.id == id: return entry
	return {}

static func poi_world(id: String) -> Vector2:
	var entry := poi(id)
	if entry.is_empty(): return Vector2.ZERO
	return Vector2(entry.at) * WORLD_SCALE

## Rectangles (world space) of the rock ridge surrounding the Hollow Caves with two openings.
static func cave_wall_rects() -> Array[Rect2]:
	var r := Rect2(CAVE_RECT.position * WORLD_SCALE, CAVE_RECT.size * WORLD_SCALE)
	var t := 40.0
	var rects: Array[Rect2] = []
	var gap_top := 990.0 * WORLD_SCALE.y
	var gap_bottom := 1120.0 * WORLD_SCALE.y
	rects.append(Rect2(r.position.x, r.position.y, t, gap_top - r.position.y))
	rects.append(Rect2(r.position.x, gap_bottom, t, r.end.y - gap_bottom))
	rects.append(Rect2(r.position.x, r.position.y, r.size.x, t))
	var south_gap_l := 2620.0 * WORLD_SCALE.x
	var south_gap_r := 2720.0 * WORLD_SCALE.x
	rects.append(Rect2(r.position.x, r.end.y - t, south_gap_l - r.position.x, t))
	rects.append(Rect2(south_gap_r, r.end.y - t, r.end.x - south_gap_r, t))
	return rects
