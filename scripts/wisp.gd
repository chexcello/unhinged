extends Node2D
## Lantern wisps drift around on "wisp nights" and leave rare magic when caught.

var clock := 0.0
var drift := Vector2.ZERO
var player: Node2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("wisps")
	z_index = 3
	player = get_tree().get_first_node_in_group("player") as Node2D
	drift = Vector2.RIGHT.rotated(randf() * TAU) * 30.0

func _process(delta: float) -> void:
	clock += delta
	if int(clock * 2.0) != int((clock - delta) * 2.0):
		drift = drift.rotated(randf_range(-1.2, 1.2))
	var move := drift
	if is_instance_valid(player):
		var away := global_position - player.global_position
		if away.length() < 120.0: move += away.normalized() * 55.0
		if away.length() < 26.0:
			var game := get_tree().current_scene
			if game.has_method("on_wisp_caught"): game.call("on_wisp_caught", self)
			queue_free()
			return
	global_position = (global_position + move * delta).clamp(Vector2(80, 80), Vector2(4016, 2992))
	queue_redraw()

func _draw() -> void:
	var glow := 0.5 + 0.3 * sin(clock * 5.0)
	draw_rect(Rect2(-12, -12, 24, 24), Color(0.7, 0.85, 1.0, glow * 0.3))
	draw_rect(Rect2(-6, -6, 12, 12), Color(0.8, 0.9, 1.0, glow))
	draw_rect(Rect2(-3, -3, 6, 6), Color("ffffff"))
