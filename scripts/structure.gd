extends Node2D
## A permanent player-built object placed on the 32px build grid.

const CELL := 32
const PixelTexture := preload("res://scripts/pixel_texture.gd")
const SPECS := {
	"wood_wall": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "rotates": true},
	"stone_wall": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "rotates": true},
	"fence": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "rotates": true},
	"wood_door": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "rotates": true, "station": "structure_door", "title": "DOOR"},
	"wood_floor": {"size": Vector2i(1, 1), "layer": "floor", "collide": false},
	"stone_floor": {"size": Vector2i(1, 1), "layer": "floor", "collide": false},
	"rug": {"size": Vector2i(2, 1), "layer": "floor", "collide": false, "rotates": true},
	"storage_chest": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "station": "chest", "title": "STORAGE CHEST"},
	"workbench": {"size": Vector2i(2, 1), "layer": "solid", "collide": true, "rotates": true, "station": "bench", "title": "WORKBENCH"},
	"furnace": {"size": Vector2i(2, 2), "layer": "solid", "collide": true, "station": "forge", "title": "FURNACE", "light": 140.0},
	"anvil": {"size": Vector2i(2, 1), "layer": "solid", "collide": true, "rotates": true, "station": "anvil", "title": "ANVIL"},
	"cooking_pot": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "station": "kitchen", "title": "COOKING POT", "light": 110.0},
	"torch": {"size": Vector2i(1, 1), "layer": "solid", "collide": false, "light": 190.0},
	"lamp": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "light": 290.0},
	"table": {"size": Vector2i(2, 1), "layer": "solid", "collide": true, "rotates": true},
	"chair": {"size": Vector2i(1, 1), "layer": "solid", "collide": true, "rotates": true},
	"flower_pot": {"size": Vector2i(1, 1), "layer": "solid", "collide": false},
	"banner": {"size": Vector2i(1, 1), "layer": "solid", "collide": false},
	"statue": {"size": Vector2i(2, 2), "layer": "solid", "collide": true, "light": 120.0},
	"sprinkler": {"size": Vector2i(1, 1), "layer": "solid", "collide": false},
	"scarecrow": {"size": Vector2i(1, 1), "layer": "solid", "collide": false},
	"animal_pen": {"size": Vector2i(3, 3), "layer": "floor", "collide": false, "rotates": true},
	"apiary": {"size": Vector2i(2, 1), "layer": "solid", "collide": true, "light": 70.0},
}

var kind := "wood_wall"
var cell := Vector2i.ZERO
var rot := 0
var data: Dictionary = {}
var body: StaticBody2D
var anim := 0.0

static func size_for(structure_kind: String, rotation_index: int) -> Vector2i:
	var s: Vector2i = SPECS.get(structure_kind, SPECS.wood_wall).size
	if rotation_index % 2 == 1: return Vector2i(s.y, s.x)
	return s

static func center_for(structure_kind: String, origin: Vector2i, rotation_index: int) -> Vector2:
	var s := size_for(structure_kind, rotation_index)
	return Vector2(origin * CELL) + Vector2(s * CELL) * 0.5

func setup(structure_kind: String, origin: Vector2i, rotation_index: int, saved: Dictionary = {}) -> void:
	kind = structure_kind if SPECS.has(structure_kind) else "wood_wall"
	cell = origin
	rot = rotation_index % 4 if bool(SPECS[kind].get("rotates", false)) else 0
	data = saved.duplicate(true)
	if kind == "storage_chest" and not data.has("items"): data["items"] = {}
	position = center_for(kind, cell, rot)

func spec() -> Dictionary:
	return SPECS[kind]

func layer() -> String:
	return str(spec().layer)

func cells() -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	var s := size_for(kind, rot)
	for y in s.y:
		for x in s.x:
			list.append(cell + Vector2i(x, y))
	return list

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("structures")
	var s := size_for(kind, rot)
	if bool(spec().collide):
		body = StaticBody2D.new()
		body.collision_layer = 4
		body.collision_mask = 1
		body.set_meta("structure", self)
		var shape_node := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(s * CELL) - Vector2(4, 4)
		shape_node.shape = shape
		body.add_child(shape_node)
		add_child(body)
		if kind == "wood_door" and bool(data.get("open", false)): body.collision_layer = 0
	if spec().has("station"):
		var station := Area2D.new()
		station.set_meta("kind", StringName(str(spec().station)))
		station.set_meta("title", str(spec().get("title", "INTERACT")))
		station.set_meta("structure", self)
		station.add_to_group("stations")
		station.collision_layer = 0
		station.collision_mask = 0
		add_child(station)
	if spec().has("light"):
		var light := PointLight2D.new()
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 0.85, 0.55, 1.0))
		gradient.set_color(1, Color(1.0, 0.85, 0.55, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 128
		texture.height = 128
		light.texture = texture
		light.texture_scale = float(spec().light) / 64.0
		light.energy = 0.7
		light.position = Vector2(0, -8)
		add_child(light)
	z_index = 0
	queue_redraw()

func light_radius() -> float:
	return float(spec().get("light", 0.0))

func toggle_door() -> bool:
	if kind != "wood_door": return false
	data["open"] = not bool(data.get("open", false))
	if is_instance_valid(body): body.collision_layer = 0 if bool(data.open) else 4
	queue_redraw()
	return bool(data.open)

func storage() -> Dictionary:
	if not data.has("items"): data["items"] = {}
	return data["items"]

func to_dict() -> Dictionary:
	return {"kind": kind, "x": cell.x, "y": cell.y, "rot": rot, "data": data}

func _process(delta: float) -> void:
	if spec().has("light") or kind == "sprinkler" or kind == "banner":
		anim += delta
		queue_redraw()

func _draw() -> void:
	var s := Vector2(size_for(kind, rot) * CELL)
	var half := s * 0.5
	var outline := Color("29283d")
	match kind:
		"wood_floor":
			draw_rect(Rect2(-half, s), Color("8a6444"))
			for i in 4: draw_rect(Rect2(-half.x, -half.y + i * 8 + 1, s.x, 6), Color("b98a5a") if i % 2 == 0 else Color("a87b4f"))
			PixelTexture.scatter(self, Rect2(-half + Vector2(2, 2), s - Vector2(4, 4)), _texture_seed(1), 8, Color("e1b979", 0.32), Color("563d36", 0.35))
		"stone_floor":
			draw_rect(Rect2(-half, s), Color("6d6b78"))
			draw_rect(Rect2(-half + Vector2(1, 1), Vector2(14, 14)), Color("8d8b98"))
			draw_rect(Rect2(-half + Vector2(17, 17), Vector2(14, 14)), Color("8d8b98"))
			draw_rect(Rect2(-half + Vector2(17, 1), Vector2(14, 14)), Color("7f7d8b"))
			draw_rect(Rect2(-half + Vector2(1, 17), Vector2(14, 14)), Color("7f7d8b"))
			PixelTexture.scatter(self, Rect2(-half + Vector2(2, 2), s - Vector2(4, 4)), _texture_seed(2), 8, Color("c2bfca", 0.3), Color("454552", 0.35))
		"rug":
			draw_rect(Rect2(-half + Vector2(2, 3), s - Vector2(4, 6)), Color("563e55"))
			draw_rect(Rect2(-half + Vector2(5, 6), s - Vector2(10, 12)), Color("b6697d"))
			PixelTexture.scatter(self, Rect2(-half + Vector2(7, 8), s - Vector2(14, 16)), _texture_seed(3), 9, Color("f0b5ac", 0.36), Color("703f5b", 0.42))
			draw_rect(Rect2(-half + Vector2(10, 11), s - Vector2(20, 22)), Color("d89a9a"))
		"wood_wall", "stone_wall":
			var wall := Color("8a5a3a") if kind == "wood_wall" else Color("6c6e80")
			var top := Color("b77c4c") if kind == "wood_wall" else Color("9a9cad")
			draw_rect(Rect2(-half + Vector2(0, 4), s), outline)
			draw_rect(Rect2(-half, s - Vector2(0, 2)), wall)
			PixelTexture.scatter(self, Rect2(-half + Vector2(2, 9), s - Vector2(4, 13)), _texture_seed(4), 8, Color("d5a26c", 0.34), Color("343745", 0.36))
			draw_rect(Rect2(-half, Vector2(s.x, 7)), top)
			if kind == "wood_wall":
				for i in 3: draw_rect(Rect2(-half.x + 2 + i * 10, -half.y + 8, 2, s.y - 12), Color("6a4430"))
			else:
				draw_rect(Rect2(-half.x, -2, s.x, 2), Color("515367"))
				draw_rect(Rect2(-2, -half.y + 7, 2, 9), Color("515367"))
		"fence":
			var vertical := rot % 2 == 1
			if vertical:
				draw_rect(Rect2(-3, -half.y, 6, s.y), Color("8a6444"))
				draw_rect(Rect2(-6, -half.y + 2, 12, 5), Color("c49a64"))
				draw_rect(Rect2(-6, half.y - 8, 12, 5), Color("c49a64"))
			else:
				draw_rect(Rect2(-half.x, -6, s.x, 4), Color("c49a64"))
				draw_rect(Rect2(-half.x, 3, s.x, 4), Color("c49a64"))
				draw_rect(Rect2(-half.x + 2, -12, 5, 22), Color("8a6444"))
				draw_rect(Rect2(half.x - 7, -12, 5, 22), Color("8a6444"))
		"wood_door":
			draw_rect(Rect2(-half + Vector2(0, 4), s), outline)
			if bool(data.get("open", false)):
				draw_rect(Rect2(-half, Vector2(6, s.y)), Color("9b6548"))
				draw_rect(Rect2(-half + Vector2(6, 0), Vector2(s.x - 6, s.y)), Color("3a2c33"))
			else:
				draw_rect(Rect2(-half, s - Vector2(0, 2)), Color("9b6548"))
				draw_rect(Rect2(-half + Vector2(4, 4), s - Vector2(8, 10)), Color("bc8054"))
				PixelTexture.scatter(self, Rect2(-half + Vector2(6, 6), s - Vector2(12, 14)), _texture_seed(5), 6, Color("e0a16a", 0.34), Color("674237", 0.38))
				draw_rect(Rect2(Vector2(6, 0), Vector2(4, 4)), Color("f2cb78"))
		"storage_chest":
			draw_rect(Rect2(-15, -9, 30, 22), outline)
			draw_rect(Rect2(-13, -11, 26, 20), Color("a76a3f"))
			PixelTexture.scatter(self, Rect2(-10, -5, 20, 10), _texture_seed(6), 7, Color("e3ac63", 0.38), Color("593c3b", 0.42))
			draw_rect(Rect2(-13, -10, 26, 5), Color("e3a74f"))
			draw_rect(Rect2(-3, -10, 6, 15), Color("f5d178"))
		"workbench":
			draw_rect(Rect2(-half + Vector2(2, 8), s - Vector2(4, 6)), Color("543a3b"))
			draw_rect(Rect2(-half + Vector2(0, 2), Vector2(s.x, 9)), Color("bd8551"))
			PixelTexture.scatter(self, Rect2(-half + Vector2(4, 4), Vector2(s.x - 8, 5)), _texture_seed(7), 7, Color("edc27a", 0.38), Color("71483c", 0.42))
			draw_rect(Rect2(-half + Vector2(8, -6), Vector2(10, 8)), Color("d5bd85"))
			draw_rect(Rect2(-half + Vector2(s.x - 22, -4), Vector2(14, 6)), Color("819aa3"))
		"furnace":
			draw_rect(Rect2(-half + Vector2(2, 2), s - Vector2(4, 2)), Color("514250"))
			draw_rect(Rect2(-half + Vector2(8, 8), s - Vector2(16, 14)), Color("77747d"))
			PixelTexture.scatter(self, Rect2(-half + Vector2(5, 5), s - Vector2(10, 12)), _texture_seed(8), 12, Color("b4afba", 0.32), Color("302b3d", 0.4))
			draw_rect(Rect2(-12, -2, 24, 18), Color("28283a"))
			var flame := 8.0 + absf(sin(anim * 9.0)) * 6.0
			draw_rect(Rect2(-9, 14 - flame, 18, flame), Color("ff874d"))
			draw_rect(Rect2(-5, 14 - flame * 0.6, 10, flame * 0.6), Color("ffd06b"))
			draw_rect(Rect2(14, -half.y - 10, 10, 18), Color("514250"))
		"anvil":
			draw_rect(Rect2(-22, -6, 44, 10), outline)
			draw_rect(Rect2(-20, -8, 40, 9), Color("5d5f73"))
			draw_rect(Rect2(-20, -8, 40, 3), Color("9a9cad"))
			draw_rect(Rect2(-8, 1, 16, 12), Color("44465a"))
			draw_rect(Rect2(-14, 11, 28, 4), Color("34364a"))
		"cooking_pot":
			draw_rect(Rect2(-13, -2, 26, 15), outline)
			draw_rect(Rect2(-12, -6, 24, 16), Color("514250"))
			draw_rect(Rect2(-10, -8, 20, 4), Color("8e8a96"))
			var bubble := fposmod(anim * 12.0, 10.0)
			draw_rect(Rect2(-4, -12 - bubble, 4, 4), Color("e9f3df", 0.7))
			draw_rect(Rect2(-10, 10, 20, 4), Color("ff874d"))
		"torch":
			draw_rect(Rect2(-2, -6, 4, 18), Color("6a4430"))
			var f := 6.0 + absf(sin(anim * 11.0)) * 4.0
			draw_rect(Rect2(-4, -6 - f, 8, f), Color("ff874d"))
			draw_rect(Rect2(-2, -5 - f * 0.6, 4, f * 0.6), Color("fff0a3"))
		"lamp":
			draw_rect(Rect2(-2, -14, 4, 28), Color("3d3f52"))
			draw_rect(Rect2(-7, -24, 14, 12), Color("3d3f52"))
			draw_rect(Rect2(-5, -22, 10, 8), Color("ffe39a"))
			draw_rect(Rect2(-7, 11, 14, 4), Color("3d3f52"))
		"table":
			draw_rect(Rect2(-half + Vector2(2, 6), s - Vector2(4, 4)), Color("5c413a"))
			draw_rect(Rect2(-half + Vector2(0, 2), s - Vector2(0, 8)), Color("ba8553"))
			PixelTexture.scatter(self, Rect2(-half + Vector2(4, 4), Vector2(s.x - 8, 4)), _texture_seed(9), 7, Color("edc27a", 0.38), Color("71483c", 0.42))
			draw_rect(Rect2(-half + Vector2(6, 6), Vector2(s.x * 0.4, 5)), Color("e4bc79"))
		"chair":
			draw_rect(Rect2(-9, -14, 18, 6), Color("7a5236"))
			draw_rect(Rect2(-9, -8, 18, 10), Color("a7774b"))
			draw_rect(Rect2(-9, 2, 3, 10), Color("6a4430"))
			draw_rect(Rect2(6, 2, 3, 10), Color("6a4430"))
		"flower_pot":
			draw_rect(Rect2(-8, 2, 16, 12), Color("985f4d"))
			draw_rect(Rect2(-10, -8, 20, 11), Color("438657"))
			draw_rect(Rect2(-7, -13, 5, 5), Color("f280a3"))
			draw_rect(Rect2(2, -12, 5, 5), Color("f5e28a"))
		"banner":
			draw_rect(Rect2(-2, -26, 4, 40), Color("6a4430"))
			var wave := sin(anim * 3.0) * 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(2, -24), Vector2(16 + wave, -22), Vector2(16 + wave, -4), Vector2(9, -8), Vector2(2, -4)]), Color("a74450"))
			draw_rect(Rect2(6, -18, 5, 5), Color("ffd46f"))
		"statue":
			draw_rect(Rect2(-24, 14, 48, 14), Color("6c6e80"))
			draw_rect(Rect2(-12, -20, 24, 34), Color("d9a83f"))
			draw_rect(Rect2(-9, -34, 18, 16), Color("ffd96b"))
			draw_rect(Rect2(-5, -30, 3, 3), Color("6b4c1e"))
			draw_rect(Rect2(3, -30, 3, 3), Color("6b4c1e"))
			draw_rect(Rect2(-20, -14, 8, 18), Color("d9a83f"))
			draw_rect(Rect2(12, -24, 8, 14), Color("d9a83f"))
		"sprinkler":
			draw_rect(Rect2(-6, -2, 12, 12), Color("5d5f73"))
			draw_rect(Rect2(-2, -10, 4, 10), Color("9a9cad"))
			var spin := anim * 4.0
			for i in 4:
				var d := Vector2.RIGHT.rotated(spin + i * PI * 0.5) * 9.0
				draw_rect(Rect2(d + Vector2(-2, -12), Vector2(3, 3)), Color("7fc8e8"))
		"scarecrow":
			draw_rect(Rect2(-2, -20, 4, 34), Color("6a4430"))
			draw_rect(Rect2(-14, -12, 28, 4), Color("6a4430"))
			draw_rect(Rect2(-8, -10, 16, 16), Color("a74450"))
			draw_rect(Rect2(-7, -26, 14, 12), Color("e3bc58"))
			draw_rect(Rect2(-10, -30, 20, 5), Color("7a5236"))
			draw_rect(Rect2(-4, -22, 2, 2), Color("29283d"))
			draw_rect(Rect2(2, -22, 2, 2), Color("29283d"))
		"animal_pen":
			draw_rect(Rect2(-half + Vector2(0,0),s),Color("6a4430",0.55))
			for x in range(int(-half.x),int(half.x),16):
				draw_rect(Rect2(x,-half.y,5,s.y),Color("c49a64"))
				draw_rect(Rect2(x+1,-half.y+4,3,s.y-8),Color("8a6444"))
			for y in range(int(-half.y),int(half.y),16):
				draw_rect(Rect2(-half.x,y,s.x,5),Color("b98a5a"))
			draw_rect(Rect2(-10,-10,20,18),Color("8a6444"))
			draw_rect(Rect2(-7,-7,14,12),Color("d39a55"))
		"apiary":
			draw_rect(Rect2(-30,-12,60,28),Color("4a3540"))
			draw_rect(Rect2(-26,-10,52,22),Color("c9a05a"))
			for y in [-6,2,10]:
				draw_rect(Rect2(-24,y,48,4),Color("f4d35e"))
			draw_rect(Rect2(-5,-5,10,8),Color("7a5236"))
			var buzz := sin(anim*5.0)*3.0
			draw_rect(Rect2(18+buzz,-18,4,4),Color("ffd46f"))

func _texture_seed(salt: int) -> int:
	return abs(cell.x * 374761393 + cell.y * 668265263 + hash(kind) + salt)
