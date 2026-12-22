extends Node

const SETTINGS_PATH := "user://unhinged_settings.cfg"
const SAMPLE_RATE := 22050
const MUSIC_SECONDS := 8.0
const SFX_VOICES := 8
const REBIND_ACTIONS := [
	"move_up", "move_down", "move_left", "move_right", "sprint", "dash", "fire",
	"use_tool", "interact", "eat", "switch_weapon", "reload", "weapon_1", "weapon_2",
	"weapon_3", "weapon_4", "weapon_5", "weapon_6", "weapon_7", "weapon_8",
	"inventory", "map", "journal", "build_mode", "craft_menu", "cycle_seed", "keybinds", "ui_cancel",
]
const MUSIC_NOTES := {
	"menu": [261.63, 329.63, 392.0, 329.63, 293.66, 349.23, 440.0, 392.0, 261.63, 329.63, 392.0, 523.25, 440.0, 392.0, 329.63, 293.66],
	"day": [392.0, 440.0, 523.25, 440.0, 349.23, 392.0, 493.88, 440.0, 329.63, 392.0, 440.0, 523.25, 587.33, 523.25, 440.0, 392.0],
	"night": [196.0, 233.08, 261.63, 233.08, 174.61, 220.0, 261.63, 220.0, 196.0, 233.08, 293.66, 261.63, 174.61, 196.0, 233.08, 220.0],
	"combat": [293.66, 349.23, 392.0, 523.25, 293.66, 349.23, 440.0, 523.25, 261.63, 329.63, 392.0, 493.88, 293.66, 349.23, 440.0, 587.33],
}

var master_volume := 0.8
var music_volume := 0.35
var sfx_volume := 0.75
var ambience_volume := 0.45
var fullscreen := false
var vsync := true
var window_width := 1280
var window_height := 720
var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var music_transition: Tween
var ambience_transition: Tween
var music_cache: Dictionary = {}
var ambience_cache: Dictionary = {}
var sfx_cache: Dictionary = {}
var default_bindings: Dictionary = {}
var custom_bindings: Dictionary = {}
var current_music := ""
var current_ambience := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	for action in REBIND_ACTIONS:
		if InputMap.has_action(action):
			default_bindings[action] = InputMap.action_get_events(action).duplicate()
	_apply_saved_bindings()
	music_player = AudioStreamPlayer.new()
	music_player.name = "Music"
	add_child(music_player)
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "Ambience"
	add_child(ambience_player)
	for i in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "SFX_%d" % i
		add_child(voice)
		sfx_players.append(voice)
	apply_settings()
	set_music_state("menu")

func _exit_tree() -> void:
	stop_all_audio()
	music_cache.clear()
	ambience_cache.clear()
	sfx_cache.clear()

func stop_all_audio() -> void:
	for transition in [music_transition, ambience_transition]:
		if is_instance_valid(transition):
			transition.kill()
	for player in [music_player, ambience_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	for player in sfx_players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

func get_setting(key: String) -> Variant:
	match key:
		"master": return master_volume
		"music": return music_volume
		"sfx": return sfx_volume
		"ambience": return ambience_volume
		"fullscreen": return fullscreen
		"vsync": return vsync
		"width": return window_width
		"height": return window_height
	return null

func set_volume(bus: String, value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	match bus:
		"master": master_volume = clamped
		"music": music_volume = clamped
		"sfx": sfx_volume = clamped
		"ambience": ambience_volume = clamped
		_: return
	_apply_audio_levels()
	_save_settings()

func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_display_settings()
	_save_settings()

func set_vsync(enabled: bool) -> void:
	vsync = enabled
	_apply_display_settings()
	_save_settings()

func set_resolution(width: int, height: int) -> void:
	window_width = maxi(width, 640)
	window_height = maxi(height, 360)
	_apply_display_settings()
	_save_settings()

func rebind_action(action: String, event: InputEvent) -> bool:
	if not REBIND_ACTIONS.has(action) or not InputMap.has_action(action):
		return false
	var spec: Dictionary
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
		if code == KEY_NONE: return false
		spec = {"type": "key", "code": int(code), "text": key_event.as_text()}
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		spec = {"type": "mouse", "code": mouse_event.button_index, "text": mouse_event.as_text()}
	else:
		return false
	custom_bindings[action] = spec
	_apply_binding(action, spec)
	_save_settings()
	return true

func get_binding_text(action: String) -> String:
	if custom_bindings.has(action):
		return str(custom_bindings[action].get("text", "UNBOUND"))
	if not InputMap.has_action(action): return "UNBOUND"
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			return event.as_text()
	return "UNBOUND"

func reset_bindings() -> void:
	custom_bindings.clear()
	for action in default_bindings:
		_restore_default_binding(action)
	_save_settings()

func apply_settings() -> void:
	_apply_audio_levels()
	_apply_display_settings()

func set_music_state(state: String) -> void:
	if not MUSIC_NOTES.has(state): state = "day"
	if current_music == state and music_player.playing: return
	if not music_cache.has(state):
		music_cache[state] = _make_music(state)
	if not music_player.playing:
		current_music = state
		music_player.stream = music_cache[state]
		music_player.play()
		return
	if is_instance_valid(music_transition): music_transition.kill()
	current_music = state
	music_transition = create_tween()
	music_transition.tween_property(music_player, "volume_db", -70.0, 0.24)
	music_transition.tween_callback(func():
		if current_music == state:
			music_player.stream = music_cache[state]
			music_player.play()
	)
	music_transition.tween_property(music_player, "volume_db", linear_to_db(maxf(music_volume, 0.0001)), 0.38)

func set_ambience(weather: String, nighttime: bool) -> void:
	var weather_key := weather if weather in ["rain", "snow", "indoor"] else "clear"
	var state := weather_key + ("_night" if nighttime else "_day")
	if current_ambience == state and ambience_player.playing: return
	if not ambience_cache.has(state):
		ambience_cache[state] = _make_ambience(weather_key, nighttime)
	if not ambience_player.playing:
		current_ambience = state
		ambience_player.stream = ambience_cache[state]
		ambience_player.play()
		return
	if is_instance_valid(ambience_transition): ambience_transition.kill()
	current_ambience = state
	ambience_transition = create_tween()
	ambience_transition.tween_property(ambience_player, "volume_db", -70.0, 0.22)
	ambience_transition.tween_callback(func():
		ambience_player.stream = ambience_cache[state]
		ambience_player.play()
	)
	ambience_transition.tween_property(ambience_player, "volume_db", linear_to_db(maxf(ambience_volume, 0.0001)), 0.34)

func play_sfx(kind: StringName) -> void:
	var key := String(kind)
	if not sfx_cache.has(key):
		sfx_cache[key] = _make_sfx(key)
	var voice: AudioStreamPlayer
	for candidate in sfx_players:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		voice = sfx_players[0]
		for candidate in sfx_players:
			if candidate.get_playback_position() > voice.get_playback_position():
				voice = candidate
	voice.stream = sfx_cache[key]
	voice.play()

func _apply_audio_levels() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	if is_instance_valid(music_player):
		if is_instance_valid(music_transition):
			if music_transition.is_running():
				music_transition.kill()
				if music_cache.has(current_music):
					music_player.stream = music_cache[current_music]
					music_player.play()
			music_transition = null
		music_player.volume_db = linear_to_db(maxf(music_volume, 0.0001))
	if is_instance_valid(ambience_player):
		if is_instance_valid(ambience_transition):
			if ambience_transition.is_running():
				ambience_transition.kill()
				if ambience_cache.has(current_ambience):
					ambience_player.stream = ambience_cache[current_ambience]
					ambience_player.play()
			ambience_transition = null
		ambience_player.volume_db = linear_to_db(maxf(ambience_volume, 0.0001))
	for voice in sfx_players:
		voice.volume_db = linear_to_db(maxf(sfx_volume, 0.0001))

func _apply_display_settings() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if not fullscreen:
		DisplayServer.window_set_size(Vector2i(window_width, window_height))

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK: return
	master_volume = clampf(float(config.get_value("audio", "master", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	ambience_volume = clampf(float(config.get_value("audio", "ambience", ambience_volume)), 0.0, 1.0)
	fullscreen = bool(config.get_value("display", "fullscreen", fullscreen))
	vsync = bool(config.get_value("display", "vsync", vsync))
	window_width = maxi(int(config.get_value("display", "width", window_width)), 640)
	window_height = maxi(int(config.get_value("display", "height", window_height)), 360)
	if config.has_section("bindings"):
		for action in config.get_section_keys("bindings"):
			var binding: Variant = config.get_value("bindings", action)
			if binding is Dictionary:
				custom_bindings[action] = binding

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "ambience", ambience_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "vsync", vsync)
	config.set_value("display", "width", window_width)
	config.set_value("display", "height", window_height)
	for action in custom_bindings:
		config.set_value("bindings", action, custom_bindings[action])
	var error := config.save(SETTINGS_PATH)
	if error != OK: push_error("Could not save settings: %s" % error_string(error))

func _apply_saved_bindings() -> void:
	for action in custom_bindings:
		_apply_binding(action, custom_bindings[action])

func _apply_binding(action: String, spec: Dictionary) -> void:
	if not default_bindings.has(action) or not InputMap.has_action(action): return
	var new_event: InputEvent
	match str(spec.get("type", "")):
		"key":
			var key_event := InputEventKey.new()
			key_event.physical_keycode = int(spec.get("code", KEY_NONE))
			new_event = key_event
		"mouse":
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = int(spec.get("code", MOUSE_BUTTON_LEFT))
			new_event = mouse_event
		_: return
	InputMap.action_erase_events(action)
	for original in default_bindings[action]:
		InputMap.action_add_event(action, original.duplicate())
	for existing in InputMap.action_get_events(action):
		if (new_event is InputEventKey and existing is InputEventKey) or (new_event is InputEventMouseButton and existing is InputEventMouseButton):
			InputMap.action_erase_event(action, existing)
	InputMap.action_add_event(action, new_event)

func _restore_default_binding(action: String) -> void:
	if not default_bindings.has(action) or not InputMap.has_action(action): return
	InputMap.action_erase_events(action)
	for original in default_bindings[action]:
		InputMap.action_add_event(action, original.duplicate())

func _make_music(state: String) -> AudioStreamWAV:
	var frame_count := int(SAMPLE_RATE * MUSIC_SECONDS)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	var notes: Array = MUSIC_NOTES[state]
	for frame in frame_count:
		var time := float(frame) / SAMPLE_RATE
		var note_index := int(time / 0.5) % notes.size()
		var note_time := fmod(time, 0.5)
		var envelope := minf(1.0, note_time / 0.035) * minf(1.0, (0.5 - note_time) / 0.045)
		var melody_frequency: float = notes[note_index]
		var bass_frequency: float = notes[(note_index / 2 + 3) % notes.size()] * 0.5
		var lead := sin(TAU * melody_frequency * time) * 0.095
		var bass := sin(TAU * bass_frequency * time) * 0.11
		var harmony := sin(TAU * melody_frequency * 2.0 * time) * 0.025
		var sample := clampi(roundi((lead + bass + harmony) * envelope * 32767.0), -32768, 32767)
		bytes.encode_s16(frame * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.data = bytes
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frame_count
	return stream

func _make_sfx(kind: String) -> AudioStreamWAV:
	var duration := 0.12
	var start_frequency := 520.0
	var end_frequency := 340.0
	var volume := 0.22
	match kind:
		"ui": start_frequency = 880.0; end_frequency = 660.0; duration = 0.075; volume = 0.12
		"hit": start_frequency = 170.0; end_frequency = 75.0; duration = 0.16
		"death": start_frequency = 190.0; end_frequency = 48.0; duration = 0.42; volume = 0.28
		"enemy_hit": start_frequency = 240.0; end_frequency = 110.0; duration = 0.12
		"boss_hit": start_frequency = 130.0; end_frequency = 55.0; duration = 0.22; volume = 0.3
		"boss": start_frequency = 90.0; end_frequency = 190.0; duration = 0.46; volume = 0.28
		"dash": start_frequency = 310.0; end_frequency = 780.0; duration = 0.2
		"shot": start_frequency = 620.0; end_frequency = 200.0; duration = 0.1
		"shotgun": start_frequency = 220.0; end_frequency = 90.0; duration = 0.18; volume = 0.3
		"flame": start_frequency = 360.0; end_frequency = 190.0; duration = 0.17; volume = 0.16
		"zap": start_frequency = 1200.0; end_frequency = 280.0; duration = 0.13; volume = 0.16
		"boom": start_frequency = 100.0; end_frequency = 42.0; duration = 0.32; volume = 0.32
		"reload": start_frequency = 420.0; end_frequency = 660.0; duration = 0.12; volume = 0.14
		"collect": start_frequency = 660.0; end_frequency = 990.0; duration = 0.16
		"level_up": start_frequency = 440.0; end_frequency = 1320.0; duration = 0.48; volume = 0.24
		"upgrade": start_frequency = 520.0; end_frequency = 1040.0; duration = 0.30; volume = 0.22
		"build": start_frequency = 280.0; end_frequency = 420.0; duration = 0.13
		"craft": start_frequency = 440.0; end_frequency = 880.0; duration = 0.22
		"water": start_frequency = 780.0; end_frequency = 520.0; duration = 0.14; volume = 0.14
		"fish": start_frequency = 520.0; end_frequency = 980.0; duration = 0.18
		"plant": start_frequency = 360.0; end_frequency = 540.0; duration = 0.13; volume = 0.14
		"chop": start_frequency = 300.0; end_frequency = 90.0; duration = 0.15; volume = 0.24
		"mine": start_frequency = 780.0; end_frequency = 240.0; duration = 0.12; volume = 0.18
		"gather": start_frequency = 480.0; end_frequency = 250.0; duration = 0.1; volume = 0.16
	var frame_count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for frame in frame_count:
		var time := float(frame) / SAMPLE_RATE
		var progress := float(frame) / frame_count
		var frequency := lerpf(start_frequency, end_frequency, progress)
		var envelope := pow(1.0 - progress, 2.2)
		var tone := sin(TAU * frequency * time)
		var sample := clampi(roundi(tone * envelope * volume * 32767.0), -32768, 32767)
		bytes.encode_s16(frame * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.data = bytes
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	return stream

func _make_ambience(weather: String, nighttime: bool) -> AudioStreamWAV:
	var frame_count := SAMPLE_RATE * 6
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(weather + ("_night" if nighttime else "_day")))
	var held_noise := 0.0
	var filtered_noise := 0.0
	for frame in frame_count:
		var time := float(frame) / SAMPLE_RATE
		if frame % 28 == 0: held_noise = rng.randf_range(-1.0, 1.0)
		filtered_noise = lerpf(filtered_noise, rng.randf_range(-1.0, 1.0), 0.018)
		var sample_value := 0.0
		if weather == "rain":
			sample_value = filtered_noise * 0.045 + held_noise * 0.018
		elif weather == "snow":
			sample_value = filtered_noise * 0.034 + sin(TAU * 74.0 * time) * 0.006
		elif weather == "indoor":
			sample_value = filtered_noise * 0.006 + sin(TAU * 92.0 * time) * 0.003
		elif nighttime:
			var chirp := maxf(0.0, sin(TAU * 2.4 * time + sin(time * 0.7))) ** 10.0
			sample_value = filtered_noise * 0.012 + sin(TAU * 1850.0 * time) * chirp * 0.025
		else:
			var bird_call := maxf(0.0, sin(TAU * 1.3 * time + sin(time * 0.45))) ** 16.0
			sample_value = filtered_noise * 0.014 + sin(TAU * 1320.0 * time) * bird_call * 0.018
		var edge := minf(1.0, minf(float(frame) / (SAMPLE_RATE * 0.08), float(frame_count - frame) / (SAMPLE_RATE * 0.08)))
		var sample := clampi(roundi(sample_value * edge * 32767.0), -32768, 32767)
		bytes.encode_s16(frame * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.data = bytes
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frame_count
	return stream
