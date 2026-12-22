extends SceneTree
const UpgradeData := preload("res://scripts/upgrade_data.gd")

const UpgradeCatalog := preload("res://scripts/upgrade_catalog.gd")
const SETTINGS_PATH := "user://unhinged_settings.cfg"

var failures: Array[String] = []
var passes := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var settings_file_existed := FileAccess.file_exists(SETTINGS_PATH)
	var original_settings := FileAccess.get_file_as_bytes(SETTINGS_PATH) if settings_file_existed else PackedByteArray()
	var audio := root.get_node("GameAudio")
	check(audio.get("music_player").playing, "procedural music starts with the game")
	audio.call("set_music_state", "night")
	var music_cache: Dictionary = audio.get("music_cache")
	check(music_cache.has("night") and music_cache["night"] is AudioStreamWAV, "night music is generated as a WAV loop")
	audio.call("set_music_state", "menu")
	audio.call("set_ambience", "rain", true)
	check(audio.get("ambience_player").stream is AudioStreamWAV and audio.get("ambience_player").playing, "weather ambience is generated and played as a WAV loop")
	for state in ["menu", "day", "night", "combat"]:
		audio.call("set_music_state", state)
		check(audio.get("music_cache").has(state), "%s music is generated and cached" % state)
	for weather in ["clear", "rain", "snow", "indoor"]:
		audio.call("set_ambience", weather, true)
		check(audio.get("ambience_cache").has("%s_night" % weather), "%s nighttime ambience is generated and cached" % weather)
	for sound in ["ui", "hit", "death", "enemy_hit", "boss_hit", "boss", "dash", "level_up", "upgrade", "shot", "shotgun", "flame", "zap", "boom", "reload", "collect", "build", "craft", "water", "fish", "plant", "chop", "mine", "gather"]:
		audio.call("play_sfx", StringName(sound))
	check(audio.get("sfx_cache").size() >= 24, "weapon, combat, XP, gathering, crafting, farming, and UI SFX are generated")
	var sfx_playing := false
	for voice in audio.get("sfx_players"):
		if voice.playing:
			sfx_playing = true
			break
	check(sfx_playing, "sound effects play through the audio voice pool")
	audio.call("_save_settings")
	var saved_settings := ConfigFile.new()
	check(saved_settings.load("user://unhinged_settings.cfg") == OK, "settings are saved in the user config")
	check(saved_settings.get_value("audio", "ambience", -1.0) == audio.get_setting("ambience"), "ambience volume persists")

	var old_bindings: Dictionary = audio.get("custom_bindings").duplicate(true)
	var old_events: Array = InputMap.action_get_events("move_up").duplicate(true)
	var temporary_key := InputEventKey.new()
	temporary_key.physical_keycode = KEY_F12
	check(audio.call("rebind_action", "move_up", temporary_key), "a keyboard action can be rebound")
	check(InputMap.action_has_event("move_up", temporary_key), "the new key is installed in InputMap")
	audio.set("custom_bindings", old_bindings)
	InputMap.action_erase_events("move_up")
	for event in old_events:
		InputMap.action_add_event("move_up", event.duplicate())
	audio.call("_save_settings")
	var reloaded_audio: Node = load("res://scripts/game_audio.gd").new()
	reloaded_audio.call("_load_settings")
	var settings_match := true
	for setting in ["master", "music", "sfx", "ambience", "fullscreen", "vsync", "width", "height"]:
		if reloaded_audio.call("get_setting", setting) != audio.call("get_setting", setting):
			settings_match = false
	check(settings_match, "audio and display settings reload from disk")
	check(reloaded_audio.get("custom_bindings") == old_bindings, "custom bindings reload from disk")
	reloaded_audio.free()

	var hud_scene: PackedScene = load("res://scenes/hud.tscn")
	var hud := hud_scene.instantiate()
	root.add_child(hud)
	var display := hud.get_node("Display")
	display.call("show_settings")
	check(bool(display.get("settings_open")), "settings screen opens from the HUD")
	await process_frame
	var settings_panel := display.get("settings_panel") as Control
	var settings_contents := settings_panel.get_child(0) as Control
	check(settings_contents.size.y >= settings_contents.get_combined_minimum_size().y, "settings controls fit within the panel")
	display.call("close_settings")
	check(not bool(display.get("settings_open")), "settings screen closes cleanly")
	display.call("show_keybinds")
	check(bool(display.get("keybinds_open")), "interactive keybind screen opens")
	await process_frame
	var keybinds_panel := display.get("keybinds_panel") as Control
	var keybinds_contents := keybinds_panel.get_child(0) as Control
	check(keybinds_contents.size.y >= keybinds_contents.get_combined_minimum_size().y, "keybind controls fit the available panel")
	display.call("close_keybinds")
	display.call("show_main_menu", false)
	await process_frame
	var main_menu: Control = display.get("main_menu_panel")
	var main_card := main_menu.get_child(1) as Control
	var main_content := main_card.get_child(0) as Control
	check(main_content.size.y >= main_content.get_combined_minimum_size().y, "main menu content fits its centered card")
	display.call("close_main_menu")
	display.call("show_pause_menu")
	await process_frame
	var pause_panel := display.get("pause_panel") as Control
	check(_panel_content_fits(pause_panel), "pause menu content fits its panel")
	display.call("close_pause_menu")
	display.call("show_tutorial")
	await process_frame
	var tutorial_panel := display.get("tutorial_panel") as Control
	check(_panel_content_fits(tutorial_panel), "tutorial content fits its panel")
	display.call("_close_tutorial")
	var rows: Array[Dictionary] = [{"id": "test", "name": "LONG SAMPLE OPTION", "detail": "A test description", "ready": true}]
	display.call("show_menu", "test", "SAMPLE DIALOGUE", "A short body", rows, "CLICK TO CONTINUE")
	await process_frame
	check(_panel_content_fits(display.get("menu_panel")), "dialogue/menu rows fit within their panel")
	display.call("close_menu")
	var craft_options: Array[Dictionary] = [{"id": &"test", "name": "PIXEL TEST RECIPE", "rarity": "RARE", "recipe": "3 WOOD", "ready": true}]
	display.call("show_craft_choices", craft_options, 3, 0)
	await process_frame
	check(_panel_content_fits(display.get("craft_panel")), "crafting content fits within its panel")
	display.call("close_craft_choices")
	var all_upgrades: Array[UpgradeData] = UpgradeCatalog.create_upgrades()
	var upgrade_choices: Array[UpgradeData] = [all_upgrades[0], all_upgrades[1], all_upgrades[2]]
	display.call("show_upgrade_choices", upgrade_choices)
	await process_frame
	check(_panel_content_fits(display.get("choice_panel")), "upgrade cards fit within their selection panel")
	display.call("close_upgrade_choices")
	display.call("show_game_over", 30, 240)
	await process_frame
	check(_panel_content_fits(display.get("game_over_panel")), "game-over actions fit within their panel")
	display.call("clear_game_over")
	var no_op := func() -> void: pass
	display.call("show_reset_confirm", "test", no_op)
	await process_frame
	check(_panel_content_fits(display.get("reset_panel")), "reset confirmation fits within its panel")
	display.call("close_reset_confirm")
	display.call("set_inventory_open", true, {"wood": 25, "stone": 12})
	check(bool(display.get("inventory_open")), "inventory overlay opens")
	display.call("set_inventory_open", false, {})
	display.call("set_map_open", true)
	check(bool(display.get("map_open")), "map overlay opens")
	display.call("set_map_open", false)
	hud.queue_free()

	var effects := Node2D.new()
	effects.set_script(load("res://scripts/effects.gd"))
	root.add_child(effects)
	effects.call("spawn_burst", Vector2.ZERO, Color.WHITE, 1000)
	var particles: Array = effects.get("particles")
	check(particles.size() == 700, "transient particle count is capped")
	for i in 40:
		effects.call("spawn_ring", Vector2.ZERO, Color.WHITE, 50.0)
	var rings: Array = effects.get("rings")
	check(rings.size() == 32, "impact ring count is capped")
	for i in 100:
		effects.call("spawn_damage_number", Vector2.ZERO, i)
	check(effects.get_child_count() == 80, "damage label nodes are capped during burst creation")
	effects.queue_free()
	var features := Node2D.new()
	features.set_script(load("res://scripts/world_features.gd"))
	root.add_child(features)
	features.call("set_atmosphere", 3, "snow")
	check(int(features.get("season_index")) == 3 and str(features.get("weather")) == "snow", "seasonal foliage and snow atmosphere state update together")
	features.queue_free()
	var projectile_script: Script = load("res://scripts/projectile.gd")
	for i in 330:
		var projectile := Area2D.new()
		projectile.set_script(projectile_script)
		projectile.call("setup", Vector2.RIGHT, 100.0, 1, Color.WHITE)
		root.add_child(projectile)
	var active_projectiles := get_nodes_in_group("projectiles")
	check(active_projectiles.size() == 320, "active projectile count is capped")
	if not active_projectiles.is_empty():
		var projectile := active_projectiles[0] as Area2D
		check(projectile.monitoring and not projectile.monitorable, "projectiles detect bodies without monitoring one another")
	for projectile in active_projectiles:
		projectile.queue_free()

	var player := CharacterBody2D.new()
	player.set_script(load("res://scripts/player.gd"))
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	player.add_child(camera)
	var weapon_controller := Node.new()
	weapon_controller.name = "WeaponController"
	weapon_controller.set_script(load("res://scripts/weapon_controller.gd"))
	player.add_child(weapon_controller)
	root.add_child(player)
	Input.action_press("move_right")
	Input.action_press("sprint")
	await physics_frame
	await physics_frame
	check(bool(player.get("is_sprinting")) and player.velocity.x > 0.0, "running animation state follows sprint movement")
	Input.action_release("move_right")
	Input.action_release("sprint")
	Input.action_press("dash")
	await physics_frame
	await physics_frame
	check(float(player.get("dash_time")) > 0.0, "dash animation state starts with the gameplay dash")
	Input.action_release("dash")
	player.call("show_weapon_attack", Vector2.RIGHT)
	check(float(player.get("weapon_recoil_time")) > 0.0, "firearm attack enters recoil animation")
	player.call("show_tool_swing", Vector2.RIGHT, "axe")
	check(float(player.get("tool_swing_time")) > 0.0, "tool action enters swing animation")
	for i in 4:
		player.set("invulnerable_time", 0.0)
		player.call("take_damage", 2)
	paused = true
	player.set("invulnerable_time", 0.0)
	player.call("take_damage", 2)
	var death_stream: AudioStream = audio.get("sfx_cache").get("death")
	var death_voice_playing := false
	for voice in audio.get("sfx_players"):
		if voice.playing and voice.stream == death_stream:
			death_voice_playing = true
			break
	check(death_voice_playing, "player death triggers its dedicated sound effect")
	await create_timer(0.52, true).timeout
	check(float(player.get("death_progress")) > 0.95, "player death animation completes")
	paused = false

	var villager := Node2D.new()
	villager.set_script(load("res://scripts/villager.gd"))
	root.add_child(villager)
	villager.call("setup", "bertha", Vector2.ZERO)
	var position_before_work := villager.position
	villager.call("update_schedule", 12.0)
	await process_frame
	await process_frame
	check(str(villager.get("activity")) == "stall" and villager.position != position_before_work, "villager walks to work and enters the stall activity")
	villager.call("play_interaction", Vector2(30, 0))
	check(float(villager.get("interaction_time")) > 0.0, "villager interaction gesture starts")
	villager.queue_free()
	player.queue_free()
	audio.call("stop_all_audio")
	await process_frame
	await create_timer(0.2, true).timeout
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
			if user_dir.remove("unhinged_settings.cfg") != OK:
				failures.append("temporary settings file could not be removed")

	print("PHASE 4 RESULT: %d passed, %d failed" % [passes, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(1 if not failures.is_empty() else 0)

func check(condition: bool, label: String) -> void:
	if condition:
		passes += 1
		print("  PASS ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func _panel_content_fits(panel: Control) -> bool:
	var content := panel.get_child(0) as Control
	return content.size.y >= content.get_combined_minimum_size().y
