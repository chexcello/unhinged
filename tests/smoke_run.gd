extends SceneTree
# Boots the main scene and simulates a few seconds of play.
var frames := 0
var game: Node
func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
func _process(_d: float) -> bool:
	frames += 1
	if frames == 5:
		if game.in_main_menu: game.call("_on_play_requested")
		if game.tutorial_open: game.call("_on_tutorial_closed")
		game.hud_view.call("_close_tutorial")
	if frames == 30:
		game.is_night = false
		game.day_clock = game.DAY_SECONDS - 1.0
	if frames == 400:
		print("SMOKE night=", game.is_night, " enemies=", get_nodes_in_group("enemies").size(), " day=", game.day_count)
		quit()
	return false
