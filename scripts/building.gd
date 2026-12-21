extends Node2D
## Top-down building system: grid placement with previews, rotation, collision checks,
## removal with refunds, and persistence. Farm plots share the same grid occupancy.

const StructureScript := preload("res://scripts/structure.gd")
const ItemDB := preload("res://scripts/item_db.gd")
const CELL := 32
const REACH := 260.0
const WORLD_SIZE := Vector2(4096, 3072)

var game: Node
var floors_root: Node2D
var solids_root: Node2D
var cells: Dictionary = {}      # Vector2i -> {"floor": Node, "solid": Node}
var build_mode := false
var selected_kind := ""
var rotation_index := 0
var preview_cell := Vector2i.ZERO
var preview_reason := ""
var no_build_zones: Array[Rect2] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	floors_root = Node2D.new()
	floors_root.name = "Floors"
	add_child(floors_root)
	solids_root = Node2D.new()
	solids_root.name = "Solids"
	add_child(solids_root)
	var preview_layer := Node2D.new()
	preview_layer.name = "Preview"
	preview_layer.z_index = 3
	add_child(preview_layer)
	preview_layer.draw.connect(_draw_preview.bind(preview_layer))

func setup(owner_game: Node, zones: Array[Rect2]) -> void:
	game = owner_game
	no_build_zones = zones

static func world_to_cell(point: Vector2) -> Vector2i:
	return Vector2i(int(floor(point.x / CELL)), int(floor(point.y / CELL)))

static func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c * CELL) + Vector2(CELL, CELL) * 0.5

func placeable_kinds() -> Array:
	var list: Array = []
	if not is_instance_valid(game): return list
	var inventory: Dictionary = game.get("inventory")
	for id in ItemDB.sorted_ids(inventory):
		if ItemDB.item_cat(id) == "placeable" and StructureScript.SPECS.has(id): list.append(id)
	return list

func set_build_mode(enabled: bool) -> void:
	build_mode = enabled
	if build_mode:
		var kinds := placeable_kinds()
		if selected_kind not in kinds: selected_kind = kinds[0] if not kinds.is_empty() else ""
	_refresh_preview()

func cycle(direction: int) -> void:
	var kinds := placeable_kinds()
	if kinds.is_empty():
		selected_kind = ""
		return
	var index := kinds.find(selected_kind)
	index = (index + direction + kinds.size()) % kinds.size() if index >= 0 else 0
	selected_kind = kinds[index]
	_refresh_preview()

func rotate_selection() -> void:
	rotation_index = (rotation_index + 1) % 2
	_refresh_preview()

func _physics_process(_delta: float) -> void:
	if build_mode: _refresh_preview()

func _refresh_preview() -> void:
	if not build_mode or not is_instance_valid(game):
		get_node("Preview").queue_redraw()
		return
	if selected_kind != "" and selected_kind not in placeable_kinds():
		cycle(1)
	var mouse := get_global_mouse_position()
	if selected_kind.is_empty():
		preview_reason = "NOTHING TO PLACE - CRAFT FURNITURE OR WALLS"
	else:
		var s := StructureScript.size_for(selected_kind, rotation_index)
		var origin := world_to_cell(mouse - Vector2(s - Vector2i.ONE) * CELL * 0.5)
		preview_cell = origin
		preview_reason = placement_problem(selected_kind, origin, rotation_index)
	get_node("Preview").queue_redraw()

## Returns "" when placement is allowed, otherwise a short reason for the player.
func placement_problem(kind: String, origin: Vector2i, rot: int) -> String:
	if not StructureScript.SPECS.has(kind): return "CAN'T BUILD THAT"
	if int(game.get("inventory").get(kind, 0)) <= 0: return "NONE LEFT"
	var spec: Dictionary = StructureScript.SPECS[kind]
	var layer := str(spec.layer)
	var s := StructureScript.size_for(kind, rot)
	var center := StructureScript.center_for(kind, origin, rot)
	var rect := Rect2(Vector2(origin * CELL), Vector2(s * CELL))
	if rect.position.x < 64 or rect.position.y < 64 or rect.end.x > WORLD_SIZE.x - 64 or rect.end.y > WORLD_SIZE.y - 64: return "TOO CLOSE TO THE WORLD EDGE"
	var player: Node2D = game.get("player")
	if is_instance_valid(player) and player.global_position.distance_to(center) > REACH: return "TOO FAR AWAY"
	for zone in no_build_zones:
		if zone.intersects(rect): return "CAN'T BUILD HERE"
	for x in s.x:
		for y in s.y:
			var c := origin + Vector2i(x, y)
			var entry: Dictionary = cells.get(c, {})
			if layer == "floor" and is_instance_valid(entry.get("floor")): return "FLOOR ALREADY HERE"
			if layer == "solid" and is_instance_valid(entry.get("solid")): return "SPACE OCCUPIED"
			if layer == "solid" and is_instance_valid(entry.get("floor")) and entry.floor.is_in_group("crops"): return "FARM PLOT IN THE WAY"
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(s * CELL) - Vector2(6, 6)
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	query.collision_mask = 4 | 1 | 2 if bool(spec.collide) else 4
	for hit in space.intersect_shape(query, 16):
		var collider: Object = hit.get("collider")
		if collider == null: continue
		if collider is Node and (collider as Node).has_meta("structure") and layer == "floor": continue
		if collider is Node and (collider as Node).is_in_group("player"): return "YOU'RE STANDING THERE"
		return "BLOCKED"
	return ""

func try_place() -> bool:
	if selected_kind.is_empty(): return false
	_refresh_preview()
	if not preview_reason.is_empty():
		game.call("toast", preview_reason)
		return false
	var structure := place(selected_kind, preview_cell, rotation_index)
	if structure == null: return false
	game.call("remove_inventory", selected_kind, 1)
	game.call("on_structure_placed", structure)
	_refresh_preview()
	return true

func place(kind: String, origin: Vector2i, rot: int, saved: Dictionary = {}) -> Node2D:
	var structure := Node2D.new()
	structure.set_script(StructureScript)
	structure.call("setup", kind, origin, rot, saved)
	var layer := str(StructureScript.SPECS[structure.kind].layer)
	(floors_root if layer == "floor" else solids_root).add_child(structure)
	for c in structure.call("cells"):
		var entry: Dictionary = cells.get(c, {})
		entry[layer] = structure
		cells[c] = entry
	return structure

func structure_at(point: Vector2) -> Node2D:
	var entry: Dictionary = cells.get(world_to_cell(point), {})
	if is_instance_valid(entry.get("solid")) and entry.solid.is_in_group("structures"): return entry.solid
	if is_instance_valid(entry.get("floor")) and entry.floor.is_in_group("structures"): return entry.floor
	return null

func try_remove_at(point: Vector2) -> bool:
	var structure := structure_at(point)
	if structure == null: return false
	var player: Node2D = game.get("player")
	if is_instance_valid(player) and player.global_position.distance_to(structure.global_position) > REACH:
		game.call("toast", "TOO FAR AWAY TO DISMANTLE")
		return true
	if structure.kind == "storage_chest":
		var items: Dictionary = structure.call("storage")
		for id in items.keys(): game.call("add_inventory", str(id), int(items[id]), false)
	remove_structure(structure)
	game.call("add_inventory", structure.kind, 1, false)
	game.call("toast", "PICKED UP " + ItemDB.item_name(structure.kind))
	return true

func remove_structure(structure: Node2D) -> void:
	var layer: String = structure.call("layer")
	for c in structure.call("cells"):
		var entry: Dictionary = cells.get(c, {})
		if entry.get(layer) == structure: entry.erase(layer)
		if entry.is_empty(): cells.erase(c)
		else: cells[c] = entry
	structure.queue_free()

func register_plot(plot: Node2D) -> bool:
	var c := world_to_cell(plot.global_position)
	var entry: Dictionary = cells.get(c, {})
	if is_instance_valid(entry.get("floor")) or is_instance_valid(entry.get("solid")): return false
	entry["floor"] = plot
	cells[c] = entry
	return true

func cell_free_for_plot(c: Vector2i) -> String:
	var entry: Dictionary = cells.get(c, {})
	if is_instance_valid(entry.get("floor")) or is_instance_valid(entry.get("solid")): return "SOMETHING IS ALREADY HERE"
	var rect := Rect2(Vector2(c * CELL), Vector2(CELL, CELL))
	for zone in no_build_zones:
		if zone.intersects(rect): return "CAN'T TILL HERE"
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(CELL - 6, CELL - 6)
	query.shape = shape
	query.transform = Transform2D(0.0, cell_center(c))
	query.collision_mask = 4
	if not space.intersect_shape(query, 1).is_empty(): return "GROUND IS BLOCKED"
	return ""

func structures_of_kind(kind: String) -> Array:
	var list: Array = []
	for node in get_tree().get_nodes_in_group("structures"):
		if is_instance_valid(node) and node.kind == kind and not node.is_queued_for_deletion(): list.append(node)
	return list

func light_sources() -> Array:
	var list: Array = []
	for node in get_tree().get_nodes_in_group("structures"):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and float(node.call("light_radius")) > 0.0: list.append(node)
	return list

func serialize() -> Array:
	var list: Array = []
	for root in [floors_root, solids_root]:
		for node in root.get_children():
			if node.is_queued_for_deletion(): continue
			list.append(node.call("to_dict"))
	return list

func restore(saved: Array) -> void:
	for entry in saved:
		if not entry is Dictionary: continue
		var kind := str(entry.get("kind", ""))
		if not StructureScript.SPECS.has(kind): continue
		var saved_data: Variant = entry.get("data", {})
		place(kind, Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0))), int(entry.get("rot", 0)), saved_data if saved_data is Dictionary else {})

func clear_all() -> void:
	for root in [floors_root, solids_root]:
		for node in root.get_children(): node.queue_free()
	cells.clear()

func _draw_preview(canvas: Node2D) -> void:
	if not build_mode or selected_kind.is_empty(): return
	var s := StructureScript.size_for(selected_kind, rotation_index)
	var rect := Rect2(Vector2(preview_cell * CELL), Vector2(s * CELL))
	var ok := preview_reason.is_empty()
	var color := Color(0.45, 1.0, 0.55, 0.35) if ok else Color(1.0, 0.35, 0.4, 0.35)
	canvas.draw_rect(rect, color)
	canvas.draw_rect(rect, Color(color, 0.9), false, 2.0)
	if rotation_index == 1 and bool(StructureScript.SPECS[selected_kind].get("rotates", false)):
		canvas.draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(6, 6)), Color("fff1a5"))
