extends Node2D
## Bramblewick: a small settlement with five villager homes, market stalls and a plaza well.

const NpcDB := preload("res://scripts/npc_db.gd")
const VillagerScript := preload("res://scripts/villager.gd")

var villagers: Array[Node2D] = []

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
	for i in 60:
		var a := float(i) * 2.399
		var r := sqrt(float(i) / 60.0) * 220.0
		draw_rect(Rect2(Vector2(cos(a) * r, sin(a) * r * 0.75), Vector2(8, 5)), Color("a8977c"))
	# Market stalls.
	for id in NpcDB.NPCS.keys():
		var stall: Vector2 = NpcDB.NPCS[id].stall
		var awning: Color = NpcDB.NPCS[id].shirt
		draw_rect(Rect2(stall + Vector2(-26, -6), Vector2(52, 18)), Color("6a4430"))
		draw_rect(Rect2(stall + Vector2(-24, -4), Vector2(48, 10)), Color("b98a5a"))
		draw_rect(Rect2(stall + Vector2(-30, -28), Vector2(60, 10)), awning)
		for x in range(-30, 30, 12):
			draw_rect(Rect2(stall + Vector2(x, -28), Vector2(6, 10)), Color("f6e9c8"))
		draw_rect(Rect2(stall + Vector2(-28, -18), Vector2(3, 14)), Color("6a4430"))
		draw_rect(Rect2(stall + Vector2(25, -18), Vector2(3, 14)), Color("6a4430"))
	# Homes.
	for id in NpcDB.NPCS.keys():
		var house: Vector2 = NpcDB.NPCS[id].house
		var roof: Color = (NpcDB.NPCS[id].shirt as Color).darkened(0.2)
		draw_rect(Rect2(house + Vector2(-36, -24), Vector2(72, 54)), Color("30243a"))
		draw_rect(Rect2(house + Vector2(-33, -20), Vector2(66, 46)), Color("d4b48a"))
		for row in 5:
			var w := 10 + row * 8
			draw_rect(Rect2(house + Vector2(-w - 2, -54 + row * 7), Vector2((w + 2) * 2, 8)), Color("30243a"))
			draw_rect(Rect2(house + Vector2(-w, -54 + row * 7), Vector2(w * 2, 7)), roof if row % 2 == 0 else roof.lightened(0.12))
		draw_rect(Rect2(house + Vector2(-8, 4), Vector2(16, 22)), Color("68453e"))
		draw_rect(Rect2(house + Vector2(-26, -10), Vector2(12, 10)), Color("f0c477"))
		draw_rect(Rect2(house + Vector2(14, -10), Vector2(12, 10)), Color("f0c477"))
	# Well.
	draw_rect(Rect2(-16, -10, 32, 22), Color("515367"))
	draw_rect(Rect2(-12, -8, 24, 10), Color("286b91"))
	draw_rect(Rect2(-18, -30, 4, 22), Color("6a4430"))
	draw_rect(Rect2(14, -30, 4, 22), Color("6a4430"))
	draw_rect(Rect2(-20, -34, 40, 6), Color("a74450"))
	# Signpost.
	draw_rect(Rect2(-232, 116, 4, 30), Color("6a4430"))
	draw_rect(Rect2(-262, 100, 64, 18), Color("b98a5a"))
	draw_rect(Rect2(-258, 106, 56, 3), Color("6a4430"))
	draw_rect(Rect2(-258, 111, 40, 3), Color("6a4430"))
