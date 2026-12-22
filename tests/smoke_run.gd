extends SceneTree
# Boots the main scene and simulates a few seconds of play.
var frames := 0
var game: Node
var finishing := false
func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	game.set("save_timer", 999999.0)
func _process(_d: float) -> bool:
	if finishing: return false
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
		_finish_smoke()
	return false

func _finish_smoke() -> void:
	finishing = true
	root.get_node("GameAudio").call("stop_all_audio")
	await create_timer(0.2, true).timeout
	quit()
