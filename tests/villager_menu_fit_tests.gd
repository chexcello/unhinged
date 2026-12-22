extends SceneTree
## Villager menus: every row's text must stay inside its box, at every villager and with long quest text.

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: passes += 1
	else: failures.append(label)
	print(("  PASS " if condition else "  FAIL ") + label)

func _labels(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is Label: out.append(c)
		_labels(c, out)

func _inside(inner: Rect2, outer: Rect2) -> bool:
	return inner.position.y >= outer.position.y - 0.5 and inner.end.y <= outer.end.y + 0.5 and inner.position.x >= outer.position.x - 0.5 and inner.end.x <= outer.end.x + 0.5

func _audit(game: Node, label: String) -> void:
	await process_frame
	await process_frame
	var hud: Node = game.get("hud_view")
	var panel := hud.get("menu_panel") as Control
	if panel == null:
		check(false, label + ": menu opened")
		return
	var panel_rect := panel.get_global_rect()
	check(panel_rect.end.y <= 540.5 and panel_rect.end.x <= 960.5, label + ": panel stays on screen")
	var rows := panel.find_child("Rows", true, false) as Control
	var bad := 0
	for row in rows.get_child(0).get_children():
		var r := (row as Control).get_global_rect()
		var labels: Array = []
		_labels(row, labels)
		for l in labels:
			var lr := (l as Label).get_global_rect()
			var lines := (l as Label).get_line_count()
			var needed := (l as Label).get_combined_minimum_size().y
			if not _inside(lr, r) or lr.size.y + 0.5 < needed:
				bad += 1
				print("    overflow: '%s' label=%s row=%s lines=%d needed=%.1f" % [(l as Label).text.left(50), lr, r, lines, needed])
	var body_labels: Array = []
	for c in panel.get_child(0).get_children():
		if c is Label:
			var lr := (c as Label).get_global_rect()
			if not _inside(lr, panel_rect):
				bad += 1
				print("    body overflow: ", (c as Label).text.left(50))
	check(bad == 0, label + ": all text inside its boxes")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("loading", true)
	game.set("save_timer", 999999.0)
	if bool(game.get("in_main_menu")): game.call("_on_play_requested")
	if bool(game.get("tutorial_open")): game.call("_on_tutorial_closed")
	await process_frame
	var services: Node = game.get("services")
	for id in ["mira", "bertha", "grizzle", "vex", "reel", "pip"]:
		services.call("open_npc", id)
		await _audit(game, "villager " + id)
		services.call("open_npc", id, "THIS IS A VERY LONG GREETING THAT A VILLAGER MIGHT SAY WHEN THEY ARE IN A CHATTY MOOD AND HAVE A LOT ON THEIR MIND TODAY, MORE THAN USUAL.")
		await _audit(game, "villager " + id + " long line")
	var rows := [
		{"id": "a", "name": "NEW QUEST: A VERY LONG QUEST TITLE THAT GOES ON AND ON FOREVER", "tag": "READY!", "detail": "THE AUTUMN FAIR NEEDS TWO PUMPKINS. MINE GOT EATEN BY A SLIME. ALL OF THEM. EVERY SINGLE ONE, EVEN THE TINY ONE I WAS SAVING.", "ready": true},
		{"id": "b", "name": "SELL GOODS", "tag": "SELL", "detail": "BUYS: TURNIP, POTATO, TOMATO, CORN, PUMPKIN, GLOWBERRY, WHEAT, CARROT, FISH, SALMON, EEL", "ready": true},
		{"id": "c", "name": "GOODBYE", "tag": "", "detail": "", "ready": true},
	]
	game.call("open_menu", "npc:test", "BERTHA - FARMER", "\"HELLO.\"\nFRIENDSHIP <3 . . .", rows, "CLICK AN OPTION  -  ESC TO LEAVE")
	await _audit(game, "long rows")
	print("VILLAGER MENU: %d passed, %d failed" % [passes, failures.size()])
	quit(0 if failures.is_empty() else 1)
