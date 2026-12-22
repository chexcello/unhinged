extends Area2D
const UnhingedPlayer := preload("res://scripts/player.gd")

signal collected(value: int)

var value := 1
var player: UnhingedPlayer
var velocity := Vector2.ZERO
var life := 22.0
var pulse := 0.0

func setup(amount: int) -> void:
	value = amount

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 0
	collision_mask = 0
	player = get_tree().get_first_node_in_group("player") as UnhingedPlayer

func _physics_process(delta: float) -> void:
	life -= delta
	pulse += delta
	if not is_instance_valid(player): return
	var offset := player.global_position - global_position
	var pickup_range: float = 85.0 + player.pickup_radius_bonus
	if offset.length() < pickup_range:
		velocity = velocity.move_toward(offset.normalized() * (160.0 + (pickup_range - offset.length()) * 2.4), 650.0 * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 80.0 * delta)
	global_position += velocity * delta
	if offset.length() < 17.0:
		collected.emit(value)
		var game := get_tree().current_scene
		if game.has_method("spawn_burst"): game.call("spawn_burst", global_position, Color("7cf4cf"), 5)
		var effects := game.get_node_or_null("Effects") if is_instance_valid(game) else null
		if is_instance_valid(effects): effects.call("spawn_ring", global_position, Color("7cf4cf"), 18.0, 0.18)
		queue_free()
	elif life <= 0.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var scale := 1.0 + sin(pulse * 5.0) * 0.12
	draw_rect(Rect2(-7 * scale, -7 * scale, 14 * scale, 14 * scale), Color(0.35, 1.0, 0.75, 0.2))
	draw_rect(Rect2(-4, -6, 8, 12), Color("65e7bd"))
	draw_rect(Rect2(-2, -4, 4, 8), Color("d8fff0"))
