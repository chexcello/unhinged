extends SceneTree
const UpgradeData := preload("res://scripts/upgrade_data.gd")

const UpgradeCatalog := preload("res://scripts/upgrade_catalog.gd")
const OUTPUT_DIR := "/tmp/unhinged_phase4_visuals"
const SETTINGS_PATH := "user://unhinged_settings.cfg"
const SAVE_FILES := ["unhinged_progress.json", "unhinged_progress.json.bak", "unhinged_progress.json.tmp"]

var failures: Array[String] = []
var screens := 0
var checks := 0
var original_save_files: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var settings_file_existed := FileAccess.file_exists(SETTINGS_PATH)
	var original_settings := FileAccess.get_file_as_bytes(SETTINGS_PATH) if settings_file_existed else PackedByteArray()
	_backup_and_clear_saves()
	var audio := root.get_node("GameAudio")
	var error := DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_error("Could not create visual audit directory: %s" % error_string(error))
		quit(1)
		return

	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.set("save_timer", 999999.0)
	game.set("tutorial_seen", true)
	game.call("_on_play_requested")
	await process_frame

	var display := game.get("hud_view") as Control
	display.set("banner_timer", 0.0)
	await _capture("gameplay", display)
	display.call("show_banner", "DISCOVERED", "VISUAL AUDIT")
	await _capture("discovery_banner", display)
	var discovered: Dictionary = game.get("progression").get("discovered")
	discovered["village"] = true

	var villagers := get_nodes_in_group("villagers")
	if not villagers.is_empty():
		game.get("player").global_position = villagers[0].global_position + Vector2(0, 40)
		await _capture("village", display)
	game.call("_toggle_home")
	await _capture("home_interior", display)
	game.call("_toggle_home")

	game.set("day_clock", 1.0)
	game.set("is_night", true)
	game.set("weather", "rain")
	game.call("_update_day_night", 0.01)
	game.call("_push_hud_info")
	await _capture("night_rain", display)
	game.set("day_clock", 0.0)
	game.set("day_count", 22)
	game.set("is_night", false)
	game.set("weather", "snow")
	game.call("_update_day_night", 0.01)
	game.call("_push_hud_info")
	await _capture("winter_snow", display)

	var inventory: Dictionary = game.get("inventory")
	display.call("set_inventory_open", true, inventory)
	await _capture("inventory", display)
	display.call("set_inventory_open", false, inventory)

	display.call("set_map_data", game.call("_map_data"))
	display.call("set_map_open", true)
	await _capture("map", display)
	display.call("set_map_open", false)

	display.call("set_journal", 1, game.get("services").call("journal_data"))
	await _capture("journal", display)
	display.call("set_journal", 4, game.get("services").call("journal_data"))
	await _capture("field_guide", display)
	display.call("set_journal", 0, {})

	game.call("_set_build_mode", true)
	game.call("_push_hud_info")
	await _capture("building", display)
	game.call("_set_build_mode", false)
	game.call("_push_hud_info")

	display.call("show_main_menu", true, "DAY 1 | LEVEL 1")
	await _capture("main_menu", display)
	display.call("close_main_menu")

	display.call("show_pause_menu")
	await _capture("pause", display)
	display.call("show_settings")
	await _capture("settings", display)
	var settings_panel := display.get("settings_panel") as Control
	var sliders := settings_panel.find_children("*", "HSlider", true, false)
	_check(sliders.size() == 4, "all four audio sliders render")
	if sliders.size() == 4:
		var old_music_volume := float(audio.get("music_volume"))
		(sliders[1] as HSlider).value = 25.0
		_check(is_equal_approx(float(audio.get("music_volume")), 0.25), "music slider updates its audio setting")
		audio.call("set_volume", "music", old_music_volume)
		(sliders[1] as HSlider).set_value_no_signal(old_music_volume * 100.0)

	var resolution_controls := settings_panel.find_children("*", "OptionButton", true, false)
	var resolution := resolution_controls[0] as OptionButton if not resolution_controls.is_empty() else null
	var original_width := int(audio.get("window_width"))
	var original_height := int(audio.get("window_height"))
	var original_resolution_index := _resolution_index(resolution, original_width, original_height)
	var test_resolution_index := (original_resolution_index + 1) % resolution.item_count
	var chosen_resolution: Vector2i = resolution.get_item_metadata(test_resolution_index)
	resolution.item_selected.emit(test_resolution_index)
	_check(int(audio.get("window_width")) == chosen_resolution.x and int(audio.get("window_height")) == chosen_resolution.y, "resolution option saves the chosen dimensions")
	_check(DisplayServer.window_get_size() == chosen_resolution, "resolution option resizes the live window")
	audio.call("set_resolution", original_width, original_height)
	resolution.select(original_resolution_index)

	var toggles := settings_panel.find_children("*", "CheckButton", true, false)
	_check(toggles.size() == 2, "fullscreen and VSync controls render")
	if toggles.size() == 2:
		var fullscreen_toggle := toggles[0] as CheckButton
		var old_fullscreen := bool(audio.get("fullscreen"))
		fullscreen_toggle.toggled.emit(not old_fullscreen)
		_check(bool(audio.get("fullscreen")) == not old_fullscreen, "fullscreen toggle applies its setting")
		_check(DisplayServer.window_get_mode() == (DisplayServer.WINDOW_MODE_FULLSCREEN if not old_fullscreen else DisplayServer.WINDOW_MODE_WINDOWED), "fullscreen toggle changes the live window mode")
		fullscreen_toggle.toggled.emit(old_fullscreen)
		var vsync_toggle := toggles[1] as CheckButton
		var old_vsync := bool(audio.get("vsync"))
		vsync_toggle.toggled.emit(not old_vsync)
		_check(bool(audio.get("vsync")) == not old_vsync, "VSync toggle applies its setting")
		_check(DisplayServer.window_get_vsync_mode() == (DisplayServer.VSYNC_DISABLED if old_vsync else DisplayServer.VSYNC_ENABLED), "VSync toggle changes the live presentation mode")
		vsync_toggle.toggled.emit(old_vsync)
	display.call("close_settings")
	display.call("close_pause_menu")

	display.call("show_keybinds")
	await _capture("keybinds", display)
	var keybinds_panel := display.get("keybinds_panel") as Control
	var key_buttons := keybinds_panel.find_children("*", "Button", true, false)
	var original_bindings: Dictionary = audio.get("custom_bindings").duplicate(true)
	var original_events: Array = InputMap.action_get_events("move_up").duplicate(true)
	if not key_buttons.is_empty():
		display.call("_begin_rebind", "move_up", key_buttons[0])
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEY_F12
		key_event.keycode = KEY_F12
		key_event.pressed = true
		display.call("_input", key_event)
		_check(InputMap.action_has_event("move_up", key_event), "keybind screen captures and applies a key")
		audio.set("custom_bindings", original_bindings)
		InputMap.action_erase_events("move_up")
		for event in original_events:
			InputMap.action_add_event("move_up", event.duplicate())
		audio.call("_save_settings")
	else:
		failures.append("keybind screen has no binding buttons")
	display.call("close_keybinds")

	display.call("show_tutorial")
	await _capture("tutorial", display)
	display.call("_close_tutorial")

	var rows: Array[Dictionary] = [
		{"id": "sample", "name": "LONG SAMPLE OPTION", "detail": "A useful description", "ready": true},
		{"id": "locked", "name": "LOCKED OPTION", "detail": "Find a relic to unlock this", "ready": false},
	]
	display.call("show_menu", "audit", "VILLAGE SERVICES", "Trade, talk, and prepare for the night.", rows, "E TO CLOSE")
	await _capture("dialogue", display)
	display.call("close_menu")

	var craft_options: Array[Dictionary] = [
		{"id": &"test_recipe", "name": "PIXEL TEST RECIPE", "rarity": "RARE", "recipe": "3 WOOD + 2 STONE", "ready": true},
		{"id": &"locked_recipe", "name": "LOCKED RECIPE", "rarity": "EPIC", "recipe": "BOSS DROP", "ready": false},
	]
	display.call("show_craft_choices", craft_options, 3, 0)
	await _capture("crafting", display)
	display.call("close_craft_choices")

	var upgrades: Array[UpgradeData] = UpgradeCatalog.create_upgrades()
	var upgrade_choices: Array[UpgradeData] = [upgrades[0], upgrades[1], upgrades[2]]
	display.call("show_upgrade_choices", upgrade_choices)
	await _capture("upgrades", display)
	display.call("close_upgrade_choices")

	display.call("show_reset_confirm", "audit", func() -> void: pass)
	await _capture("reset_confirmation", display)
	display.call("close_reset_confirm")

	display.call("show_game_over", 30, 240)
	await _capture("game_over", display)
	display.call("clear_game_over")

	audio.call("stop_all_audio")
	await process_frame
	await create_timer(0.2, true).timeout
	_restore_saves()
	if settings_file_existed:
		var restore_file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		if restore_file == null:
			failures.append("original settings file could not be restored")
		else:
			restore_file.store_buffer(original_settings)
			restore_file.flush()
			if restore_file.get_error() != OK:
				failures.append("original settings file could not be restored")
			restore_file.close()
	else:
		var user_dir := DirAccess.open("user://")
		if user_dir != null and user_dir.file_exists("unhinged_settings.cfg"):
			user_dir.remove("unhinged_settings.cfg")
			if user_dir.file_exists("unhinged_settings.cfg"):
				failures.append("temporary settings file could not be removed")
	print("VISUAL AUDIT RESULT: %d screens, %d checks, %d failures" % [screens, checks, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(1 if not failures.is_empty() else 0)

func _capture(name: String, display: Control) -> void:
	if name != "discovery_banner":
		display.set("banner_timer", 0.0)
	await process_frame
	await process_frame
	_audit_control_layout(name, display)
	var image := root.get_viewport().get_texture().get_image()
	var error := image.save_png("%s/%s.png" % [OUTPUT_DIR, name])
	if error != OK:
		failures.append("%s screenshot save failed: %s" % [name, error_string(error)])
	screens += 1

func _audit_control_layout(screen: String, root_control: Control) -> void:
	var viewport_rect := Rect2(Vector2.ZERO, root_control.size)
	var controls: Array[Control] = [root_control]
	_collect_controls(root_control, controls)
	for control in controls:
		if not control.visible or control == root_control:
			continue
		var rect := control.get_global_rect()
		if rect.size.x < 0.0 or rect.size.y < 0.0:
			failures.append("%s: %s has a negative size" % [screen, control.get_path()])
			continue
		if control.get_parent() == root_control and not viewport_rect.encloses(rect):
			failures.append("%s: %s extends outside the viewport: %s" % [screen, control.get_path(), rect])
		var parent := control.get_parent()
		if parent is Container and not parent is ScrollContainer:
			var minimum := control.get_combined_minimum_size()
			if control.size.x + 0.5 < minimum.x or control.size.y + 0.5 < minimum.y:
				failures.append("%s: %s is smaller than its content minimum (%s < %s)" % [screen, control.get_path(), control.size, minimum])
	for parent in controls:
		if not (parent is HBoxContainer or parent is VBoxContainer):
			continue
		var children: Array[Control] = []
		for child in parent.get_children():
			if child is Control and child.visible and child.size.x > 0.0 and child.size.y > 0.0:
				children.append(child)
		for i in children.size():
			for j in range(i + 1, children.size()):
				if children[i].get_global_rect().intersects(children[j].get_global_rect()):
					failures.append("%s: %s overlaps %s inside %s" % [screen, children[i].get_path(), children[j].get_path(), parent.get_path()])

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)

func _resolution_index(option: OptionButton, width: int, height: int) -> int:
	for index in option.item_count:
		var size: Vector2i = option.get_item_metadata(index)
		if size.x == width and size.y == height:
			return index
	return 1

func _collect_controls(node: Node, result: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			result.append(child)
		_collect_controls(child, result)

func _backup_and_clear_saves() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		failures.append("could not open user data directory for save isolation")
		return
	for file_name in SAVE_FILES:
		if dir.file_exists(file_name):
			original_save_files[file_name] = FileAccess.get_file_as_bytes("user://%s" % file_name)
			dir.remove(file_name)
			if dir.file_exists(file_name):
				failures.append("could not isolate existing save file %s" % file_name)

func _restore_saves() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		failures.append("could not reopen user data directory to restore saves")
		return
	for file_name in SAVE_FILES:
		if dir.file_exists(file_name):
			dir.remove(file_name)
			if dir.file_exists(file_name):
				failures.append("could not remove test save file %s" % file_name)
				continue
		if original_save_files.has(file_name):
			var output := FileAccess.open("user://%s" % file_name, FileAccess.WRITE)
			if output == null:
				failures.append("could not restore original save file %s" % file_name)
			else:
				output.store_buffer(original_save_files[file_name])
				output.flush()
				if output.get_error() != OK:
					failures.append("could not restore original save file %s" % file_name)
				output.close()
