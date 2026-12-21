extends Control

var frame_color := Color("ffffff")
var outer_color := Color("120f20")

func set_color(value: Color) -> void:
	frame_color = value
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: queue_redraw()

func _draw() -> void:
	var w := int(size.x)
	var h := int(size.y)
	if w < 10 or h < 10: return
	var b := 1
	var t := 2
	# Sleek solid retro pixel border (3px total): 1px dark outer trim + 2px beveled inner frame.
	draw_rect(Rect2(b, 0, w - b * 2, b), outer_color)
	draw_rect(Rect2(b, h - b, w - b * 2, b), outer_color)
	draw_rect(Rect2(0, b, b, h - b * 2), outer_color)
	draw_rect(Rect2(w - b, b, b, h - b * 2), outer_color)
	draw_rect(Rect2(b, b, w - b * 2, t), frame_color)
	draw_rect(Rect2(b, h - b - t, w - b * 2, t), frame_color.darkened(0.28))
	draw_rect(Rect2(b, b + t, t, h - (b + t) * 2), frame_color)
	draw_rect(Rect2(w - b - t, b + t, t, h - (b + t) * 2), frame_color.darkened(0.22))
	var hi := frame_color.lightened(0.32)
	draw_rect(Rect2(b, b, w - b * 2, 1), hi)
	draw_rect(Rect2(b, b, 2, 2), hi)
	draw_rect(Rect2(w - b - 2, b, 2, 2), frame_color)
	draw_rect(Rect2(b, h - b - 2, 2, 2), frame_color.darkened(0.22))
	draw_rect(Rect2(w - b - 2, h - b - 2, 2, 2), frame_color.darkened(0.35))
