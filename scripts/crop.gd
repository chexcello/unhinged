extends Node2D

var planted := false
var growth := 0.0
var growth_required := 90.0
var day_state: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("crops")

func _process(delta: float) -> void:
	if planted and is_instance_valid(day_state) and not day_state.is_night:
		growth = minf(growth_required, growth + delta)
	queue_redraw()

func plant(game: Node) -> bool:
	if planted: return false
	planted = true
	growth = 0.0
	day_state = game
	queue_redraw()
	return true

func is_ready_to_harvest() -> bool:
	return planted and growth >= growth_required

func harvest() -> bool:
	if not is_ready_to_harvest(): return false
	planted = false
	growth = 0.0
	queue_redraw()
	return true

func restore_crop(is_planted: bool, saved_growth: float, game: Node) -> void:
	planted = is_planted
	growth = clampf(saved_growth,0.0,growth_required)
	day_state = game
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-24, -17, 48, 34), Color("493b3a"))
	draw_rect(Rect2(-20, -13, 40, 26), Color("725039"))
	for y in [-8.0, 0.0, 8.0]:
		draw_rect(Rect2(-17, y, 34, 2), Color("9b7043"))
	if planted:
		var height := 7.0 + (growth / growth_required) * 13.0
		var crop_color := Color("e3bc58") if is_ready_to_harvest() else Color("67a64d")
		draw_rect(Rect2(-3, 7 - height, 6, height), Color("527b43"))
		draw_rect(Rect2(-13, 1 - height * 0.55, 12, 6), crop_color)
		draw_rect(Rect2(1, -2 - height * 0.7, 12, 6), crop_color)
		if is_ready_to_harvest():
			draw_rect(Rect2(-3, -height - 4, 6, 4), Color("fff1a5"))
