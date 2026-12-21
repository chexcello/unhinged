extends Control

var frame_color := Color("ffffff")

func set_color(value: Color) -> void:
	frame_color = value
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: queue_redraw()

func _draw() -> void:
	var pixel := 3.0
	for x in range(0, int(size.x), 9):
		var length := minf(pixel, size.x - x)
		draw_rect(Rect2(x,0,length,pixel),frame_color)
		draw_rect(Rect2(x,size.y-pixel,length,pixel),frame_color)
	for y in range(3, int(size.y)-3, 9):
		var length := minf(pixel, size.y-y)
		draw_rect(Rect2(0,y,pixel,length),frame_color)
		draw_rect(Rect2(size.x-pixel,y,pixel,length),frame_color)
