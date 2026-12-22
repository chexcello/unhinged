extends Node2D
## A tilled farm plot. Crops grow one stage for every in-game day they were watered (or it
## rained), only in their seasons, and can regrow after harvest. The original Phase 1 API
## (plant / is_ready_to_harvest / harvest / restore_crop / planted / growth) is preserved.

const ItemDB := preload("res://scripts/item_db.gd")

var planted := false
var growth := 0.0          # Days grown (kept as float for compatibility with the old save field).
var growth_required := 2.0
var crop_id := ""
var watered := false
var withered := false
var regrowing := false
var day_state: Node
var sparkle := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("crops")

func _process(delta: float) -> void:
	sparkle += delta
	if is_ready_to_harvest(): queue_redraw()

func crop_def() -> Dictionary:
	return ItemDB.CROPS.get(crop_id, {})

func plant(game: Node, new_crop: String = "turnip") -> bool:
	if planted: return false
	if not ItemDB.CROPS.has(new_crop): new_crop = "turnip"
	planted = true
	crop_id = new_crop
	growth = 0.0
	withered = false
	regrowing = false
	growth_required = float(ItemDB.CROPS[new_crop].days)
	day_state = game
	queue_redraw()
	return true

func water() -> bool:
	if watered: return false
	watered = true
	queue_redraw()
	return true

func in_season(season: int) -> bool:
	if crop_id.is_empty(): return true
	return season in crop_def().get("seasons", [])

## Called once at every sunrise by the game.
func advance_day(season: int, rained: bool) -> void:
	if planted and not withered:
		if not in_season(season):
			withered = true
		elif watered or rained:
			growth = minf(growth_required, growth + 1.0)
	watered = rained
	queue_redraw()

func stage() -> int:
	if not planted: return -1
	if withered: return 4
	if is_ready_to_harvest(): return 3
	return clampi(int(floor(growth / maxf(1.0, growth_required) * 3.0)), 0, 2)

func is_ready_to_harvest() -> bool:
	return planted and not withered and growth >= growth_required

## Returns {"item": id, "qty": n} or an empty dictionary. Withered crops clear for nothing.
func harvest_yield(bonus: int = 0) -> Dictionary:
	if planted and withered:
		_clear()
		return {"item": "", "qty": 0}
	if not is_ready_to_harvest(): return {}
	var def := crop_def()
	var range_values: Array = def.get("yield", [1, 1])
	var qty := randi_range(int(range_values[0]), int(range_values[1])) + bonus
	var produce := crop_id
	var regrow_days := int(def.get("regrow", 0))
	if regrow_days > 0:
		growth = growth_required - float(regrow_days)
		regrowing = true
	else:
		_clear()
	queue_redraw()
	return {"item": produce, "qty": qty}

func harvest() -> bool:
	return not harvest_yield().is_empty()

func _clear() -> void:
	planted = false
	growth = 0.0
	crop_id = ""
	withered = false
	regrowing = false
	queue_redraw()

func restore_crop(is_planted: bool, saved_growth: float, game: Node, saved_crop: String = "turnip", saved_watered: bool = false, saved_withered: bool = false) -> void:
	planted = is_planted
	crop_id = saved_crop if is_planted else ""
	if is_planted and not ItemDB.CROPS.has(crop_id): crop_id = "turnip"
	growth_required = float(ItemDB.CROPS[crop_id].days) if is_planted else 2.0
	growth = clampf(saved_growth, 0.0, growth_required)
	watered = saved_watered
	withered = saved_withered and is_planted
	day_state = game
	queue_redraw()

func to_dict() -> Dictionary:
	return {"x": position.x, "y": position.y, "planted": planted, "growth": growth, "crop": crop_id, "watered": watered, "withered": withered}

func describe() -> String:
	if not planted: return "TILLED SOIL - PLANT SEEDS"
	var name := str(crop_def().get("name", "CROP"))
	if withered: return "%s WITHERED - HARVEST TO CLEAR" % name
	if is_ready_to_harvest(): return "%s READY TO HARVEST" % name
	return "%s DAY %d/%d%s" % [name, int(growth), int(growth_required), " - WATERED" if watered else " - NEEDS WATER"]

func _draw() -> void:
	var soil := Color("5a3f2f") if watered else Color("725039")
	draw_rect(Rect2(-16, -16, 32, 32), Color("382f37"))
	draw_rect(Rect2(-14, -14, 28, 28), Color("493b3a"))
	draw_rect(Rect2(-13, -13, 26, 25), soil)
	draw_rect(Rect2(-13, -13, 26, 2), soil.lightened(0.2))
	for row in [-8.0, 0.0, 8.0]:
		draw_rect(Rect2(-12, row, 24, 2), soil.lightened(0.12))
	draw_rect(Rect2(-11, -5, 3, 2), Color("9b7450"))
	draw_rect(Rect2(7, 5, 4, 2), Color("3c3030"))
	draw_rect(Rect2(-8, 11, 3, 2), Color("3c3030"))
	if watered:
		draw_rect(Rect2(8, -11, 3, 2), Color("78bad3", 0.85))
	if not planted: return
	var color: Color = crop_def().get("color", Color("e3bc58"))
	match stage():
		0:
			draw_rect(Rect2(-3, -2, 6, 6), Color("304d3b"))
			draw_rect(Rect2(-1, -3, 3, 7), Color("527b43"))
			draw_rect(Rect2(-6, -4, 6, 3), Color("416d43"))
			draw_rect(Rect2(-5, -5, 5, 3), Color("78b85a"))
			draw_rect(Rect2(1, -5, 6, 3), Color("416d43"))
			draw_rect(Rect2(2, -6, 5, 3), Color("78b85a"))
		1:
			draw_rect(Rect2(-3, -9, 6, 14), Color("304d3b"))
			draw_rect(Rect2(-1, -8, 3, 12), Color("527b43"))
			draw_rect(Rect2(-9, -7, 8, 5), Color("416d43"))
			draw_rect(Rect2(-8, -8, 6, 4), Color("78b85a"))
			draw_rect(Rect2(1, -11, 8, 5), Color("416d43"))
			draw_rect(Rect2(2, -12, 6, 4), Color("78b85a"))
			draw_rect(Rect2(-6, -6, 3, 1), Color("b0d56f"))
		2:
			draw_rect(Rect2(-3, -15, 6, 20), Color("304d3b"))
			draw_rect(Rect2(-1, -14, 3, 18), Color("527b43"))
			draw_rect(Rect2(-11, -10, 9, 6), Color("416d43"))
			draw_rect(Rect2(-10, -11, 7, 4), Color("78b85a"))
			draw_rect(Rect2(1, -15, 9, 6), Color("416d43"))
			draw_rect(Rect2(2, -16, 7, 4), Color("78b85a"))
			draw_rect(Rect2(-3, -17, 6, 4), color.darkened(0.3))
			draw_rect(Rect2(-7, -9, 4, 1), Color("b0d56f"))
		3:
			draw_rect(Rect2(-3, -15, 6, 20), Color("304d3b"))
			draw_rect(Rect2(-1, -14, 3, 18), Color("527b43"))
			draw_rect(Rect2(-11, -10, 9, 6), Color("416d43"))
			draw_rect(Rect2(-10, -11, 7, 4), Color("78b85a"))
			draw_rect(Rect2(1, -15, 9, 6), Color("416d43"))
			draw_rect(Rect2(2, -16, 7, 4), Color("78b85a"))
			draw_rect(Rect2(-9, -24, 18, 14), color.darkened(0.3))
			draw_rect(Rect2(-7, -23, 14, 11), color)
			draw_rect(Rect2(-5, -22, 5, 3), color.lightened(0.4))
			draw_rect(Rect2(3, -15, 4, 2), color.lightened(0.2))
			if int(sparkle * 3.0) % 2 == 0:
				draw_rect(Rect2(8, -24, 3, 3), Color("fff1a5"))
		4:
			draw_rect(Rect2(-3, -8, 6, 11), Color("403b37"))
			draw_rect(Rect2(-1, -7, 3, 9), Color("6b5a3c"))
			draw_rect(Rect2(-9, -5, 8, 4), Color("4c473a"))
			draw_rect(Rect2(-8, -4, 6, 3), Color("7d6a48"))
			draw_rect(Rect2(1, -10, 8, 4), Color("4c473a"))
			draw_rect(Rect2(2, -9, 6, 3), Color("7d6a48"))
