extends Node2D
## Bramblewick: a small settlement with five villager homes, market stalls and a plaza well.

const NpcDB := preload("res://scripts/npc_db.gd")
const VillagerScript := preload("res://scripts/villager.gd")
const PixelTexture := preload("res://scripts/pixel_texture.gd")

var villagers: Array[Node2D] = []
var settlement_level := 1

func set_settlement_level(level: int) -> void:
	settlement_level = clampi(level, 1, 4)
	queue_redraw()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("village")
	z_index = 0
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 1
	add_child(body)
	for id in NpcDB.NPCS.keys():
		var house_at: Vector2 = NpcDB.NPCS[id].house
		_add_box(body, Vector2(70, 46), house_at + Vector2(0, -6))
	_add_box(body, Vector2(30, 26), Vector2.ZERO)
	queue_redraw()

func spawn_villagers(container: Node) -> void:
	for id in NpcDB.NPCS.keys():
		var villager := Node2D.new()
		villager.set_script(VillagerScript)
		villager.call("setup", str(id), global_position)
		container.add_child(villager)
		villagers.append(villager)

func _add_box(body: StaticBody2D, size: Vector2, at: Vector2) -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	collider.position = at
	body.add_child(collider)

func _draw() -> void:
	# Cobbled plaza.
	for ring in [Vector2(250, 190), Vector2(236, 178)]:
		var pts := PackedVector2Array()
		for i in 28:
			var a := TAU * float(i) / 28.0
			pts.append(Vector2(cos(a) * ring.x, sin(a) * ring.y))
		draw_colored_polygon(pts, Color("9a8a74") if ring.x > 240 else Color("b8a68a"))
	PixelTexture.scatter(self, Rect2(-170,-120,340,240), 4100, 94, Color("d0b998",0.28), Color("625b59",0.34))
	for i in 108:
		var a := float(i) * 2.399
		var r := sqrt(float(i) / 108.0) * 220.0
		var stone_at := Vector2(cos(a) * r, sin(a) * r * 0.75)
		draw_rect(Rect2(stone_at, Vector2(4, 3)), Color("827a70"))
		draw_rect(Rect2(stone_at + Vector2(1, 0), Vector2(2, 1)), Color("c2b295"))
		if i % 4 == 0: draw_rect(Rect2(stone_at + Vector2(4, 2), Vector2(2, 2)), Color("6c625d"))
	# Small flower beds break up the paved edge without narrowing the walkways.
	for bed in [Vector2(-224,-90),Vector2(224,-90),Vector2(-222,110),Vector2(222,110)]:
		draw_rect(Rect2(bed + Vector2(-24,4),Vector2(48,18)),Color("453744"))
		draw_rect(Rect2(bed + Vector2(-21,2),Vector2(42,14)),Color("563f37"))
		PixelTexture.scatter(self,Rect2(bed + Vector2(-18,3),Vector2(36,9)),int(absf(bed.x*13.0+bed.y*17.0)),6,Color("9d7751",0.35),Color("302f39",0.4))
		for flower_x in [-14,0,13]:
			draw_rect(Rect2(bed + Vector2(flower_x, -5),Vector2(4,9)),Color("438657"))
			draw_rect(Rect2(bed + Vector2(flower_x-2,-10),Vector2(8,6)),Color("f280a3") if flower_x != 0 else Color("f5e28a"))
			draw_rect(Rect2(bed + Vector2(flower_x,-8),Vector2(3,3)),Color("fff1a0"))
	# Market stalls.
	for id in NpcDB.NPCS.keys():
		var stall: Vector2 = NpcDB.NPCS[id].stall
		var awning: Color = NpcDB.NPCS[id].shirt
		draw_rect(Rect2(stall + Vector2(-31,-30),Vector2(62,14)),Color("34283b"))
		draw_rect(Rect2(stall + Vector2(-26, -6), Vector2(52, 18)), Color("6a4430"))
		draw_rect(Rect2(stall + Vector2(-24, -4), Vector2(48, 10)), Color("b98a5a"))
		PixelTexture.scatter(self, Rect2(stall + Vector2(-20, -2), Vector2(40, 6)), hash(str(id)) + 1700, 5, Color("e1b979", 0.35), Color("674532", 0.35))
		draw_rect(Rect2(stall + Vector2(-30, -28), Vector2(60, 10)), awning)
		for x in range(-30, 30, 12):
			draw_rect(Rect2(stall + Vector2(x, -28), Vector2(6, 10)), Color("f6e9c8"))
		PixelTexture.scatter(self,Rect2(stall + Vector2(-28,-26),Vector2(56,6)),hash(str(id))+1750,5,Color("ffffff",0.32),awning.darkened(0.3))
		draw_rect(Rect2(stall + Vector2(-28, -18), Vector2(3, 14)), Color("6a4430"))
		draw_rect(Rect2(stall + Vector2(25, -18), Vector2(3, 14)), Color("6a4430"))
		draw_rect(Rect2(stall + Vector2(-28,-17),Vector2(3,2)),Color("c08a57"))
		draw_rect(Rect2(stall + Vector2(25,-17),Vector2(3,2)),Color("c08a57"))
		_draw_stall_goods(str(id),stall)
	# Homes.
	for id in NpcDB.NPCS.keys():
		var house: Vector2 = NpcDB.NPCS[id].house
		var roof: Color = (NpcDB.NPCS[id].shirt as Color).darkened(0.2)
		draw_rect(Rect2(house + Vector2(20,-68),Vector2(12,28)),Color("30243a"))
		draw_rect(Rect2(house + Vector2(22,-66),Vector2(8,22)),Color("8c6654"))
		draw_rect(Rect2(house + Vector2(21,-69),Vector2(10,4)),Color("c4a18a"))
		draw_rect(Rect2(house + Vector2(-36, -24), Vector2(72, 54)), Color("30243a"))
		draw_rect(Rect2(house + Vector2(-33, -20), Vector2(66, 46)), Color("d4b48a"))
		PixelTexture.scatter(self, Rect2(house + Vector2(-28, -15), Vector2(56, 35)), hash(str(id)) + 1800, 8, Color("f5d9a8", 0.35), Color("8d6a5a", 0.3))
		for row in 5:
			var w := 10 + row * 8
			var roof_color := roof if row % 2 == 0 else roof.lightened(0.12)
			draw_rect(Rect2(house + Vector2(-w - 2, -54 + row * 7), Vector2((w + 2) * 2, 8)), Color("30243a"))
			draw_rect(Rect2(house + Vector2(-w, -54 + row * 7), Vector2(w * 2, 7)), roof_color)
			PixelTexture.scatter(self, Rect2(house + Vector2(-w + 2, -53 + row * 7), Vector2(w * 2 - 4, 5)), hash(str(id)) + 1900 + row, 3, roof_color.lightened(0.28), roof_color.darkened(0.25))
		draw_rect(Rect2(house + Vector2(-30,-12),Vector2(18,15)),Color("403542"))
		draw_rect(Rect2(house + Vector2(-27,-9),Vector2(12,10)),Color("f0c477"))
		draw_rect(Rect2(house + Vector2(-23,-9),Vector2(3,10)),Color("493b48"))
		draw_rect(Rect2(house + Vector2(-27,-5),Vector2(12,2)),Color("493b48"))
		draw_rect(Rect2(house + Vector2(12,-12),Vector2(18,15)),Color("403542"))
		draw_rect(Rect2(house + Vector2(15,-9),Vector2(12,10)),Color("f0c477"))
		draw_rect(Rect2(house + Vector2(19,-9),Vector2(3,10)),Color("493b48"))
		draw_rect(Rect2(house + Vector2(15,-5),Vector2(12,2)),Color("493b48"))
		draw_rect(Rect2(house + Vector2(-10,2),Vector2(20,27)),Color("30243a"))
		draw_rect(Rect2(house + Vector2(-8,4),Vector2(16,22)),Color("68453e"))
		draw_rect(Rect2(house + Vector2(-5,7),Vector2(10,16)),Color("9c6544"))
		draw_rect(Rect2(house + Vector2(4,15),Vector2(3,3)),Color("f2cb78"))
		draw_rect(Rect2(house + Vector2(-13,25),Vector2(26,4)),Color("80604c"))
		PixelTexture.scatter(self,Rect2(house + Vector2(-5,8),Vector2(10,10)),hash(str(id))+1950,3,Color("d9a06a",0.4),Color("593b37",0.4))
	# Well.
	draw_rect(Rect2(-22, -9, 44, 27), Color("30283a"))
	draw_rect(Rect2(-19,-8,38,24),Color("6c6d7a"))
	for x in [-16,-7,3,12]:
		draw_rect(Rect2(x,-7,7,6),Color("9996a1"))
		draw_rect(Rect2(x+2,1,7,5),Color("595d6d"))
	draw_rect(Rect2(-13, -7, 26, 13), Color("286b91"))
	draw_rect(Rect2(-10,-5,18,3),Color("66bdd1"))
	draw_rect(Rect2(-4,1,9,3),Color("1c5878"))
	PixelTexture.scatter(self,Rect2(-12,-6,24,10),4101,5,Color("a7eff0",0.42),Color("174567",0.35))
	draw_rect(Rect2(-18, -30, 4, 22), Color("6a4430"))
	draw_rect(Rect2(14, -30, 4, 22), Color("6a4430"))
	draw_rect(Rect2(-16,-28,2,18),Color("a87b4f"))
	draw_rect(Rect2(15,-28,2,18),Color("a87b4f"))
	draw_rect(Rect2(-2,-30,4,22),Color("6a4430"))
	draw_rect(Rect2(-1,-27,2,14),Color("c49a64"))
	draw_rect(Rect2(-20, -34, 40, 6), Color("a74450"))
	draw_rect(Rect2(-18,-35,36,2),Color("e27b62"))
	# Signpost.
	draw_rect(Rect2(-232, 116, 4, 30), Color("6a4430"))
	draw_rect(Rect2(-262, 100, 64, 18), Color("b98a5a"))
	draw_rect(Rect2(-258, 106, 56, 3), Color("6a4430"))
	draw_rect(Rect2(-258, 111, 40, 3), Color("6a4430"))
	if settlement_level >= 2:
		for lantern in [Vector2(-180,-150),Vector2(180,-150),Vector2(-180,150),Vector2(180,150)]:
			draw_rect(Rect2(lantern + Vector2(-2,-24),Vector2(4,24)),Color("6a4430"))
			draw_rect(Rect2(lantern + Vector2(-6,-30),Vector2(12,10)),Color("30283a"))
			draw_rect(Rect2(lantern + Vector2(-3,-27),Vector2(6,6)),Color("ffd46f"))
	if settlement_level >= 3:
		draw_rect(Rect2(-90,-190,180,12),Color("30283a"))
		draw_rect(Rect2(-82,-188,164,8),Color("b6697d"))
		for i in 5:
			draw_rect(Rect2(-70+i*34,-202,12,16),Color("d39a55"))

func _draw_stall_goods(id: String, stall: Vector2) -> void:
	match id:
		"bertha":
			draw_rect(Rect2(stall + Vector2(-17,-13),Vector2(7,8)),Color("db8a39"))
			draw_rect(Rect2(stall + Vector2(-16,-15),Vector2(5,3)),Color("4e9850"))
			draw_rect(Rect2(stall + Vector2(-5,-12),Vector2(7,7)),Color("b94c55"))
			draw_rect(Rect2(stall + Vector2(-4,-15),Vector2(4,4)),Color("4e9850"))
			draw_rect(Rect2(stall + Vector2(8,-12),Vector2(7,7)),Color("e2bc57"))
			draw_rect(Rect2(stall + Vector2(9,-15),Vector2(4,4)),Color("4e9850"))
			draw_rect(Rect2(stall + Vector2(20,-11),Vector2(6,7)),Color("f1d8a0"))
		"grizzle":
			draw_rect(Rect2(stall + Vector2(-18,-11),Vector2(12,7)),Color("4a3b46"))
			draw_rect(Rect2(stall + Vector2(-16,-10),Vector2(8,4)),Color("c0c6ca"))
			draw_rect(Rect2(stall + Vector2(-2,-14),Vector2(3,11)),Color("744b39"))
			draw_rect(Rect2(stall + Vector2(-7,-15),Vector2(13,5)),Color("bfc9cc"))
			draw_rect(Rect2(stall + Vector2(12,-12),Vector2(10,7)),Color("657582"))
			draw_rect(Rect2(stall + Vector2(14,-13),Vector2(6,2)),Color("e4edf0"))
		"vex":
			for x in [-18,-3,12]:
				draw_rect(Rect2(stall + Vector2(x,-13),Vector2(8,11)),Color("40344b"))
				draw_rect(Rect2(stall + Vector2(x+1,-11),Vector2(6,8)),Color("8d5eb3"))
				draw_rect(Rect2(stall + Vector2(x+2,-9),Vector2(4,5)),Color("c78bed"))
				draw_rect(Rect2(stall + Vector2(x+2,-16),Vector2(4,3)),Color("d9bd73"))
			draw_rect(Rect2(stall + Vector2(24,-13),Vector2(5,7)),Color("7ee3ec"))
		"reel":
			draw_rect(Rect2(stall + Vector2(-19,-11),Vector2(38,7)),Color("74503c"))
			draw_colored_polygon(PackedVector2Array([stall+Vector2(-17,-11),stall+Vector2(-8,-15),stall+Vector2(3,-12),stall+Vector2(-7,-7)]),Color("78a9bb"))
			draw_rect(Rect2(stall + Vector2(-11,-13),Vector2(3,2)),Color("d4edf0"))
			draw_rect(Rect2(stall + Vector2(9,-13),Vector2(8,7)),Color("567e8c"))
			draw_rect(Rect2(stall + Vector2(11,-15),Vector2(4,3)),Color("adcece"))
			draw_rect(Rect2(stall + Vector2(22,-13),Vector2(6,8)),Color("a87b4f"))
			draw_rect(Rect2(stall + Vector2(23,-15),Vector2(4,2)),Color("d1aa6b"))
		"pip":
			draw_rect(Rect2(stall + Vector2(-20,-14),Vector2(15,9)),Color("e8d6a8"))
			draw_rect(Rect2(stall + Vector2(-17,-12),Vector2(8,2)),Color("6793a5"))
			draw_rect(Rect2(stall + Vector2(-17,-8),Vector2(6,2)),Color("a94d53"))
			draw_rect(Rect2(stall + Vector2(3,-12),Vector2(5,10)),Color("80503c"))
			draw_rect(Rect2(stall + Vector2(1,-15),Vector2(9,4)),Color("aeb6c4"))
			draw_rect(Rect2(stall + Vector2(17,-12),Vector2(9,7)),Color("567e50"))
			draw_rect(Rect2(stall + Vector2(18,-16),Vector2(7,5)),Color("d7a95c"))
