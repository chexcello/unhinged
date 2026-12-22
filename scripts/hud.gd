extends Control
const UnhingedPlayer := preload("res://scripts/player.gd")
const UpgradeData := preload("res://scripts/upgrade_data.gd")
const WeaponData := preload("res://scripts/weapon_data.gd")

const PixelFrameScript := preload("res://scripts/pixel_frame.gd")
const WORLD_SIZE := Vector2(7168,5376)
const WORLD_SCALE := Vector2(4096.0/2880.0,3072.0/1920.0)
const FOG_COLS := 112
const FOG_ROWS := 84
const UI_INK := Color("10151d")
const UI_PANEL := Color("1a2530")
const UI_SURFACE := Color("263542")
const UI_SURFACE_ALT := Color("202c37")
const UI_HOVER := Color("354957")
const UI_RAISED := Color("2b3c47")
const UI_FRAME := Color("748796")
const UI_GOLD := Color("ffc66d")
const UI_MINT := Color("8ce0b4")
const UI_TEXT := Color("f4eddf")
const UI_MUTED := Color("b7c4c8")

signal upgrade_selected(upgrade: UpgradeData)
signal craft_selected(weapon_id: StringName)
signal tutorial_closed
signal menu_selected(menu_id: String, row_id: String)
signal menu_closed
signal play_requested
signal new_game_requested
signal pause_requested
signal resume_requested
signal save_requested
signal keybinds_requested
signal keybinds_closed
signal reset_requested
signal main_menu_requested
signal respawn_requested
signal world_setup_selected(mode: String, character_id: String)

const ItemDB := preload("res://scripts/item_db.gd")
const Biomes := preload("res://scripts/biomes.gd")
const BIOME_COLORS := {"grassland": Color("4f8a4a"), "forest": Color("2f5f3c"), "mines": Color("7a6a5a"), "caves": Color("3b3550"), "ruins": Color("8a8070"), "gloomfen": Color("44523e"), "desert": Color("c49a59"), "highlands": Color("77727c"), "frostlands": Color("9fb8c7"), "mushroom_wilds": Color("68516d"), "unhinged_reach": Color("554a7d")}
const BUFF_LABELS := {"speed": ["SPEED", Color("8be9ad")], "regen": ["REGEN", Color("ff8fb0")], "combat": ["POWER", Color("ffb45d")], "gather": ["GATHER", Color("e7d278")], "luck": ["LUCK", Color("fff3a8")]}
const MAP_PONDS := [
	{"at": Vector2(560, 1180), "r": Vector2(150, 92)},
	{"at": Vector2(2310, 1220), "r": Vector2(180, 112)},
	{"at": Vector2(900, 420), "r": Vector2(104, 72)},
	{"at": Vector2(260, 1220), "r": Vector2(104, 68)},
	{"at": Vector2(940, 1470), "r": Vector2(132, 84)},
	{"at": Vector2(1960, 310), "r": Vector2(126, 76)},
	{"at": Vector2(2690, 1320), "r": Vector2(112, 74)},
	{"at": Vector2(670, 420), "r": Vector2(76, 50)},
	{"at": Vector2(1980, 1510), "r": Vector2(104, 66)},
	{"at": Vector2(2700, 1060), "r": Vector2(64, 44)},
]

var world_info: Dictionary = {}
var menu_panel: PanelContainer
var current_menu := ""
var banner_title := ""
var banner_sub := ""
var banner_timer := 0.0
var journal_page := 0
var journal_data: Dictionary = {}
var map_data: Dictionary = {}
var biome_grid: Array = []
var fx_clock := 0.0

var pixel_font := FontFile.new()
var player: UnhingedPlayer
var health := 5
var max_health := 5
var ammo_loaded := 12
var ammo_reserve := 60
var weapon_name := "POCKET PISTOL"
var weapon_description := "Manual · balanced shots"
var ammo_text := "12/060  R RELOAD"
var stamina := 100.0
var max_stamina := 100.0
var dash_ready := true
var weapon_number := 1
var weapon_total := 8
var nearby_treasure := ""
var kills := 0
var xp_total := 0
var level := 1
var level_xp := 0
var next_level_xp := 5
var wave := 1
var wave_message := ""
var ended := false
var choice_panel: PanelContainer
var craft_panel: PanelContainer
var tutorial_panel: PanelContainer
var main_menu_panel: Control
var pause_panel: PanelContainer
var keybinds_panel: PanelContainer
var reset_panel: PanelContainer
var world_setup_panel: PanelContainer
var world_setup_overlay: Control
var settings_panel: PanelContainer
var game_over_panel: PanelContainer
var hud_pause_btn: Button
var hud_keys_btn: Button
var main_menu_open := false
var pause_open := false
var keybinds_open := false
var reset_open := false
var settings_open := false
var reset_context := ""
var world_setup_open := false
var rebind_action := ""
var rebind_button: Button
var tutorial_open := false
var inventory_open := false
var map_open := false
var inventory: Dictionary = {}
var map_player := Vector2.ZERO
var map_home := Vector2(2048,1536)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font_error := pixel_font.load_bitmap_font("res://fonts/unhinged_pixel.fnt")
	if font_error != OK:
		push_error("Could not load UNHINGED pixel font: %s" % error_string(font_error))
	_build_hud_buttons()

func _input(event: InputEvent) -> void:
	if not rebind_action.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				_cancel_rebind()
			elif GameAudio.rebind_action(rebind_action, event):
				_finish_rebind()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed:
			if GameAudio.rebind_action(rebind_action, event):
				_finish_rebind()
			get_viewport().set_input_as_handled()
			return
	if settings_open and event.is_action_pressed("ui_cancel"):
		close_settings()
		get_viewport().set_input_as_handled()
	elif world_setup_open and event.is_action_pressed("ui_cancel"):
		close_world_setup()
		get_viewport().set_input_as_handled()

func _build_hud_buttons() -> void:
	hud_pause_btn = _make_pixel_button("PAUSE", UI_PANEL, Color("b48cff"), 8, Vector2(96, 30))
	hud_pause_btn.position = Vector2(730, 88)
	hud_pause_btn.pressed.connect(func(): pause_requested.emit())
	add_child(hud_pause_btn)
	hud_keys_btn = _make_pixel_button("KEYS", UI_PANEL, UI_MINT, 8, Vector2(104, 30))
	hud_keys_btn.position = Vector2(844, 88)
	hud_keys_btn.pressed.connect(func(): keybinds_requested.emit())
	add_child(hud_keys_btn)

func _update_hud_button_visibility() -> void:
	if not is_instance_valid(hud_pause_btn) or not is_instance_valid(hud_keys_btn): return
	var blocked := main_menu_open or ended or tutorial_open or pause_open or keybinds_open or reset_open or settings_open or world_setup_open or inventory_open or map_open or journal_page > 0 or not current_menu.is_empty() or is_instance_valid(choice_panel) or is_instance_valid(craft_panel)
	hud_pause_btn.visible = not blocked
	hud_keys_btn.visible = not blocked
	var countdown := int(world_info.get("countdown", -1))
	var show_warn := countdown >= 0 and not bool(world_info.get("in_home", false))
	var btn_y := 138.0 if show_warn else 108.0
	hud_pause_btn.position.y = btn_y
	hud_keys_btn.position.y = btn_y

func bind_player(target: UnhingedPlayer) -> void:
	player = target
	player.health_changed.connect(_on_health_changed)
	player.ammo_changed.connect(_on_ammo_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	player.stamina_changed.connect(_on_stamina_changed)
	_on_health_changed(target.health, target.max_health)
	_on_stamina_changed(target.stamina, target.max_stamina, target.stamina >= UnhingedPlayer.DASH_STAMINA_COST)
	var controller := player.weapons
	var weapon_list: Array = controller.get("weapons")
	var selected_index: int = controller.get("weapon_index")
	var unlocked_list: Array = controller.get("unlocked")
	if selected_index >= 0 and selected_index < weapon_list.size():
		var current: WeaponData = weapon_list[selected_index]
		_on_weapon_changed(current.display_name, current.description, controller.call("selected_owned_rank"), unlocked_list.count(true))
		var loaded_list: Array = controller.get("loaded")
		var reserve_list: Array = controller.get("reserve")
		_on_ammo_changed(loaded_list[selected_index], reserve_list[selected_index], current.display_name)
	queue_redraw()

func _on_health_changed(current: int, maximum: int) -> void:
	health = current
	max_health = maximum
	queue_redraw()

func _on_ammo_changed(loaded: int, reserve: int, name: String) -> void:
	if name == "MELEE": ammo_text = "BARE HANDS - CLICK TO PUNCH"
	else:
		ammo_loaded = loaded
		ammo_reserve = reserve
		ammo_text = "%02d/%03d  R RELOAD" % [loaded, reserve]
	queue_redraw()

func _on_stamina_changed(current: float, maximum: float, ready: bool) -> void:
	stamina = current
	max_stamina = maximum
	dash_ready = ready
	queue_redraw()

func set_inventory(items: Dictionary) -> void:
	inventory = items.duplicate()
	queue_redraw()

func set_inventory_open(open: bool, items: Dictionary) -> void:
	inventory_open = open
	inventory = items.duplicate()
	queue_redraw()

func set_map_open(open: bool) -> void:
	map_open = open
	queue_redraw()

func set_map_player(world_position: Vector2, is_inside: bool) -> void:
	map_player = map_home if is_inside else world_position
	queue_redraw()

func _on_weapon_changed(name: String, description: String, number: int, total: int) -> void:
	weapon_name = name
	weapon_description = description
	weapon_number = number
	weapon_total = total
	queue_redraw()

func set_run_stats(kill_count: int, experience: int, current_level: int, current_xp: int, threshold: int, current_wave: int, status: String) -> void:
	kills = kill_count
	xp_total = experience
	level = current_level
	level_xp = current_xp
	next_level_xp = threshold
	wave = current_wave
	wave_message = status
	queue_redraw()

func set_nearby_treasure(prompt: String) -> void:
	if nearby_treasure == prompt: return
	nearby_treasure = prompt
	queue_redraw()

func show_upgrade_choices(options: Array[UpgradeData]) -> void:
	if is_instance_valid(choice_panel): choice_panel.queue_free()
	choice_panel = PanelContainer.new()
	choice_panel.position = Vector2(120, 70)
	choice_panel.size = Vector2(720, 400)
	choice_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = UI_PANEL
	panel_style.border_color = Color("ad81f5")
	panel_style.set_border_width_all(0)
	panel_style.set_corner_radius_all(0)
	panel_style.content_margin_left = 44.0
	panel_style.content_margin_right = 44.0
	panel_style.content_margin_top = 20.0
	panel_style.content_margin_bottom = 20.0
	choice_panel.add_theme_stylebox_override("panel", panel_style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	choice_panel.add_child(content)
	var title := Label.new()
	title.text = "LEVEL UP!  CHOOSE ONE UPGRADE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 34.0
	title.add_theme_color_override("font_color", Color("e3bdff"))
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 10)
	content.add_child(title)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 300.0
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	for upgrade in options:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 300)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var button_style := StyleBoxFlat.new()
		button_style.bg_color = UI_SURFACE
		button_style.border_color = upgrade.icon_color
		button_style.set_border_width_all(0)
		button_style.set_corner_radius_all(0)
		button_style.content_margin_left = 16.0
		button_style.content_margin_right = 16.0
		button_style.content_margin_top = 12.0
		button_style.content_margin_bottom = 12.0
		button.add_theme_stylebox_override("normal", button_style)
		var hover_style := button_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = UI_HOVER
		button.add_theme_stylebox_override("hover", hover_style)
		button.add_theme_stylebox_override("pressed", hover_style)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card := VBoxContainer.new()
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.offset_left = 20.0
		card.offset_top = 16.0
		card.offset_right = -20.0
		card.offset_bottom = -16.0
		card.add_theme_constant_override("separation", 12)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var heading := Label.new()
		heading.text = upgrade.display_name.to_upper()
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		heading.custom_minimum_size.y = 56.0
		heading.add_theme_font_override("font", pixel_font)
		heading.add_theme_font_size_override("font_size", 10)
		heading.add_theme_color_override("font_color", Color("fff2be"))
		card.add_child(heading)
		var divider := ColorRect.new()
		divider.custom_minimum_size.y = 2.0
		divider.color = upgrade.icon_color
		card.add_child(divider)
		var description := Label.new()
		description.text = upgrade.description.to_upper()
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_font_override("font", pixel_font)
		description.add_theme_font_size_override("font_size", 9)
		description.add_theme_color_override("font_color", Color("f1eaff"))
		card.add_child(description)
		var call_to_action := Label.new()
		call_to_action.text = "CLICK TO TAKE"
		call_to_action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		call_to_action.add_theme_font_override("font", pixel_font)
		call_to_action.add_theme_font_size_override("font_size", 8)
		call_to_action.add_theme_color_override("font_color", upgrade.icon_color)
		card.add_child(call_to_action)
		button.add_child(card)
		_attach_pixel_frame(button, upgrade.icon_color)
		button.pressed.connect(_pick_upgrade.bind(upgrade))
		row.add_child(button)
	_attach_pixel_frame(choice_panel, Color("ad81f5"))
	add_child(choice_panel)
	_update_hud_button_visibility()

func _pick_upgrade(upgrade: UpgradeData) -> void:
	upgrade_selected.emit(upgrade)
	if is_instance_valid(choice_panel): choice_panel.queue_free()
	choice_panel = null
	_update_hud_button_visibility()

func close_upgrade_choices() -> void:
	if is_instance_valid(choice_panel): choice_panel.queue_free()
	choice_panel = null
	_update_hud_button_visibility()

func show_craft_choices(options: Array[Dictionary], scrap: int, crystals: int) -> void:
	close_craft_choices()
	craft_panel = PanelContainer.new()
	craft_panel.position = Vector2(160, 94)
	craft_panel.size = Vector2(640, 352)
	craft_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = UI_PANEL
	style.border_color = Color("d2ae68")
	style.set_border_width_all(0)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	craft_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	craft_panel.add_child(column)
	var title := Label.new()
	title.text = "HOME WORKBENCH  -  SCRAP %d  CRYSTALS %d" % [scrap, crystals]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color("ffe6a1"))
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 250)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var craft_rows := VBoxContainer.new()
	craft_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_rows.add_theme_constant_override("separation", 12)
	scroll.add_child(craft_rows)
	for item in options:
		var button := Button.new()
		button.custom_minimum_size.y = 60.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not bool(item.ready)
		var cost_text: String = str(item.recipe) if item.has("recipe") else "%d SCRAP  %d CRYSTALS" % [int(item.scrap), int(item.crystals)]
		button.text = ""
		var row_style := StyleBoxFlat.new()
		row_style.bg_color = UI_SURFACE
		row_style.set_border_width_all(0)
		row_style.set_corner_radius_all(0)
		row_style.content_margin_left = 12.0
		row_style.content_margin_right = 12.0
		row_style.content_margin_top = 10.0
		row_style.content_margin_bottom = 10.0
		button.add_theme_stylebox_override("normal",row_style)
		var hover_row := row_style.duplicate() as StyleBoxFlat
		hover_row.bg_color = UI_HOVER
		var disabled_row := row_style.duplicate() as StyleBoxFlat
		disabled_row.bg_color = UI_SURFACE_ALT.darkened(0.18)
		button.add_theme_stylebox_override("hover",hover_row)
		button.add_theme_stylebox_override("pressed",hover_row)
		button.add_theme_stylebox_override("disabled",disabled_row)
		button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW
		button.add_theme_font_override("font", pixel_font)
		button.add_theme_font_size_override("font_size", 8)
		button.add_theme_color_override("font_color", Color("f4edff"))
		button.add_theme_color_override("font_disabled_color", Color("c1b6d6"))
		var row_content := VBoxContainer.new()
		row_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_content.offset_left = 14.0
		row_content.offset_top = 10.0
		row_content.offset_right = -14.0
		row_content.offset_bottom = -10.0
		row_content.add_theme_constant_override("separation", 2)
		row_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var item_label := Label.new()
		item_label.text = "%s  [%s]" % [str(item.name), str(item.rarity)]
		item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_label.add_theme_font_override("font", pixel_font)
		item_label.add_theme_font_size_override("font_size", 8)
		item_label.add_theme_color_override("font_color", Color("fff0c0"))
		row_content.add_child(item_label)
		var cost_label := Label.new()
		cost_label.text = cost_text + ("" if item.ready else " - NEED MATERIALS")
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost_label.add_theme_font_override("font", pixel_font)
		cost_label.add_theme_font_size_override("font_size", 8)
		cost_label.add_theme_color_override("font_color", Color("e3d9f6"))
		row_content.add_child(cost_label)
		button.add_child(row_content)
		button.pressed.connect(func(): craft_selected.emit(item.id); close_craft_choices())
		_attach_pixel_frame(button, Color("a88bd4"))
		craft_rows.add_child(button)
	var hint := Label.new()
	hint.text = "ESC TO LEAVE WORKBENCH"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", pixel_font)
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_color_override("font_color", Color("c4b8dc"))
	column.add_child(hint)
	_attach_pixel_frame(craft_panel, Color("d2ae68"))
	add_child(craft_panel)
	_update_hud_button_visibility()

func close_craft_choices() -> void:
	if is_instance_valid(craft_panel): craft_panel.queue_free()
	craft_panel = null
	_update_hud_button_visibility()

func show_tutorial() -> void:
	if is_instance_valid(tutorial_panel): tutorial_panel.queue_free()
	tutorial_open = true
	tutorial_panel = PanelContainer.new()
	tutorial_panel.position = Vector2(120,40)
	tutorial_panel.size = Vector2(720,460)
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = UI_PANEL
	style.set_border_width_all(0)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	tutorial_panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	tutorial_panel.add_child(column)
	var title := Label.new()
	title.text = "WELCOME TO GREENHOLLOW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 34
	title.add_theme_font_override("font",pixel_font)
	title.add_theme_font_size_override("font_size",10)
	title.add_theme_color_override("font_color",Color("ffe6a1"))
	column.add_child(title)
	var intro := Label.new()
	intro.text = "Gather, make a home, and get ready before nightfall. Your progress saves as you play."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size.y = 40
	intro.add_theme_font_override("font",pixel_font)
	intro.add_theme_font_size_override("font_size",9)
	intro.add_theme_color_override("font_color",Color("d9d0eb"))
	column.add_child(intro)
	for line in ["WASD MOVE  |  LEFT CLICK ATTACK  |  RIGHT CLICK USE TOOL (CHOP, MINE, TILL, WATER, FISH)", "E TALK / INTERACT / HARVEST  |  C POCKET CRAFTING  |  B BUILD MODE", "SHIFT RUN  |  SPACE DASH  |  Q NEXT WEAPON  |  R RELOAD", "I INVENTORY  |  M MAP  |  J JOURNAL  |  F EAT  |  T CHANGE SEEDS", "Make a stone axe and pickaxe (C), then visit Bramblewick village to the east.", "Nights grow harder. Build walls and torches, cook food, and craft better gear."]:
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.y = 34
		label.add_theme_font_override("font",pixel_font)
		label.add_theme_font_size_override("font_size",9)
		label.add_theme_color_override("font_color",Color("f2ecff"))
		column.add_child(label)
	var accept := _make_pixel_button("GOT IT - LET'S GO", Color("3d3166"), Color("ffe6a1"), 12, Vector2(0, 40))
	accept.pressed.connect(_close_tutorial)
	column.add_child(accept)
	_attach_pixel_frame(tutorial_panel, Color("d2ae68"))
	add_child(tutorial_panel)
	_update_hud_button_visibility()

func _close_tutorial() -> void:
	tutorial_open = false
	if is_instance_valid(tutorial_panel): tutorial_panel.queue_free()
	tutorial_panel = null
	_update_hud_button_visibility()
	tutorial_closed.emit()

func show_game_over(kill_count: int, experience: int) -> void:
	ended = true
	kills = kill_count
	xp_total = experience
	if is_instance_valid(game_over_panel): game_over_panel.queue_free()
	game_over_panel = _make_pixel_panel(UI_PANEL, Color("ff6f8f"), Vector2(480, 248), Vector2(240, 146))
	var game_over_style := game_over_panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	game_over_style.content_margin_left = 32.0
	game_over_style.content_margin_right = 32.0
	game_over_style.content_margin_top = 28.0
	game_over_style.content_margin_bottom = 28.0
	game_over_panel.add_theme_stylebox_override("panel", game_over_style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	game_over_panel.add_child(col)
	col.add_child(_make_label("OUT OF LUCK", 14, Color("ff779b")))
	col.add_child(_make_label("KNOCKED OUT ON DAY %d\nMONSTERS BONKED: %d  |  XP: %d" % [wave, kills, xp_total], 10, Color("eee1ff")))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 4
	col.add_child(spacer)
	var respawn_btn := _make_pixel_button("WAKE UP AT HOME  [SPACE]", Color("4a3269"), Color("ffe6a1"), 11, Vector2(0, 38))
	respawn_btn.pressed.connect(func(): respawn_requested.emit())
	col.add_child(respawn_btn)
	var menu_btn := _make_pixel_button("MAIN MENU", UI_SURFACE_ALT, Color("a99be6"), 10, Vector2(0, 32))
	menu_btn.pressed.connect(func(): main_menu_requested.emit())
	col.add_child(menu_btn)
	add_child(game_over_panel)
	_update_hud_button_visibility()
	queue_redraw()

func clear_game_over() -> void:
	ended = false
	if is_instance_valid(game_over_panel): game_over_panel.queue_free()
	game_over_panel = null
	_update_hud_button_visibility()
	queue_redraw()

func show_main_menu(has_save: bool, summary: String = "") -> void:
	close_settings()
	close_world_setup()
	close_main_menu()
	close_pause_menu()
	close_keybinds()
	close_reset_confirm()
	main_menu_open = true
	main_menu_panel = Control.new()
	main_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.055, 0.07, 0.78)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.add_child(bg)
	var card_size := Vector2(720, 380)
	var card := _make_pixel_panel(UI_PANEL, UI_GOLD, card_size, Vector2.ZERO)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -card_size.x * 0.5
	card.offset_top = -card_size.y * 0.5
	card.offset_right = card_size.x * 0.5
	card.offset_bottom = card_size.y * 0.5
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 28)
	card.add_child(layout)

	var brand := VBoxContainer.new()
	brand.custom_minimum_size.x = 270
	brand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", 10)
	layout.add_child(brand)
	var edition := _make_label("A WILD LITTLE SURVIVAL", 8, UI_MINT, HORIZONTAL_ALIGNMENT_LEFT)
	brand.add_child(edition)
	var logo_box := PanelContainer.new()
	var logo_style := StyleBoxFlat.new()
	logo_style.bg_color = UI_RAISED
	logo_style.set_border_width_all(0)
	logo_style.content_margin_left = 18
	logo_style.content_margin_right = 18
	logo_style.content_margin_top = 28
	logo_style.content_margin_bottom = 28
	logo_box.add_theme_stylebox_override("panel", logo_style)
	logo_box.custom_minimum_size.y = 144
	var logo_col := VBoxContainer.new()
	logo_col.add_theme_constant_override("separation", 14)
	logo_col.add_child(_make_label("UNHINGED", 22, UI_GOLD))
	logo_col.add_child(_make_label("COZY DAYS.\nCHAOTIC NIGHTS.", 10, UI_TEXT))
	logo_box.add_child(logo_col)
	_attach_pixel_frame(logo_box, UI_MINT)
	brand.add_child(logo_box)
	brand.add_child(_make_label("Home in Greenhollow.\nGather. Build. Survive.", 8, UI_MUTED))
	if has_save and not summary.is_empty():
		var save_card := _make_pixel_panel(UI_SURFACE_ALT, UI_MINT, Vector2.ZERO, Vector2.ZERO)
		var save_style := save_card.get_theme_stylebox("panel") as StyleBoxFlat
		save_style.content_margin_left = 12.0
		save_style.content_margin_right = 12.0
		save_style.content_margin_top = 8.0
		save_style.content_margin_bottom = 8.0
		save_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_card.add_child(_make_label(summary, 8, UI_MINT))
		brand.add_child(save_card)
	else:
		var features := _make_label("GATHER  /  FARM  /  BUILD\nEXPLORE  /  SURVIVE", 8, UI_MUTED)
		brand.add_child(features)
	var controls_hint := _make_label("WASD MOVE  /  LMB ATTACK\nE INTERACT  /  I BAG", 7, Color("91a2ae"))
	controls_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	controls_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brand.add_child(controls_hint)

	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 10)
	layout.add_child(actions)
	actions.add_child(_make_label("YOUR STORY", 10, UI_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	actions.add_child(_make_label("Build a home before the sun goes down.", 8, UI_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var play_btn := _make_pixel_button("CONTINUE JOURNEY" if has_save else "BEGIN YOUR JOURNEY", Color("315740"), UI_MINT, 11, Vector2(0, 48))
	play_btn.pressed.connect(func(): play_requested.emit())
	actions.add_child(play_btn)
	var new_btn := _make_pixel_button("START A NEW WORLD" if has_save else "WORLD OPTIONS", UI_SURFACE, UI_GOLD, 9, Vector2(0, 38))
	new_btn.pressed.connect(func(): new_game_requested.emit())
	actions.add_child(new_btn)
	var keys_btn := _make_pixel_button("CONTROLS & KEYBINDS  [K]", UI_SURFACE_ALT, UI_MINT, 9, Vector2(0, 38))
	keys_btn.pressed.connect(func(): keybinds_requested.emit())
	actions.add_child(keys_btn)
	var settings_btn := _make_pixel_button("SETTINGS", UI_SURFACE_ALT, UI_GOLD, 9, Vector2(0, 38))
	settings_btn.pressed.connect(show_settings)
	actions.add_child(settings_btn)
	var reset_btn := _make_pixel_button("RESET WORLD", Color("482b37"), Color("ff8a86"), 9, Vector2(0, 38))
	reset_btn.disabled = not has_save
	reset_btn.pressed.connect(func(): reset_requested.emit())
	actions.add_child(reset_btn)
	var footer := _make_label("PROGRESS SAVES LOCALLY", 7, Color("91a2ae"))
	footer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	footer.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	actions.add_child(footer)
	main_menu_panel.add_child(card)
	add_child(main_menu_panel)
	_update_hud_button_visibility()
	queue_redraw()

func close_main_menu() -> void:
	main_menu_open = false
	close_settings()
	close_world_setup()
	if is_instance_valid(main_menu_panel): main_menu_panel.queue_free()
	main_menu_panel = null
	_update_hud_button_visibility()
	queue_redraw()

func show_world_setup(current_mode: String, current_character: String) -> void:
	close_world_setup()
	world_setup_open = true
	world_setup_overlay = Control.new()
	world_setup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_setup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.035, 0.045, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	world_setup_overlay.add_child(backdrop)
	world_setup_panel = _make_pixel_panel(UI_PANEL, UI_GOLD, Vector2(640, 420), Vector2(160, 60))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	world_setup_panel.add_child(col)
	col.add_child(_make_label("SET UP A NEW WORLD", 14, UI_GOLD))
	col.add_child(_make_label("RULES AND STARTING PLAYSTYLE ARE SAVED WITH THIS WORLD.", 8, UI_MUTED))

	var mode_detail := _make_label("", 8, UI_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	mode_detail.custom_minimum_size.y = 34
	mode_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 12)
	var mode_label := _make_label("WORLD RULES", 8, UI_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	mode_label.custom_minimum_size.x = 150
	mode_row.add_child(mode_label)
	var mode_option := OptionButton.new()
	mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_option.add_theme_font_override("font", pixel_font)
	mode_option.add_theme_font_size_override("font_size", 8)
	var modes := [
		["standard", "STANDARD"],
		["relaxed", "RELAXED"],
		["veteran", "VETERAN"],
	]
	var selected_mode := 0
	for i in modes.size():
		mode_option.add_item(str(modes[i][1]))
		mode_option.set_item_metadata(i, str(modes[i][0]))
		if str(modes[i][0]) == current_mode: selected_mode = i
	mode_option.select(selected_mode)
	var mode_descriptions := {
		"standard": "THE ORIGINAL NIGHT PRESSURE AND REWARD PACE.",
		"relaxed": "FEWER NIGHT FOES AND FEWER ELITES; BOSSES AND EXPLORATION STAY INTACT.",
		"veteran": "MORE FOES AND MORE ELITES; ENEMY HEALTH AND DAMAGE ARE NOT INFLATED.",
	}
	mode_detail.text = str(mode_descriptions[str(modes[selected_mode][0])])
	mode_option.item_selected.connect(func(index: int):
		mode_detail.text = str(mode_descriptions[str(mode_option.get_item_metadata(index))])
	)
	mode_row.add_child(mode_option)
	col.add_child(mode_row)
	col.add_child(mode_detail)

	var character_detail := _make_label("", 8, UI_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	character_detail.custom_minimum_size.y = 48
	character_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var character_row := HBoxContainer.new()
	character_row.add_theme_constant_override("separation", 12)
	var character_label := _make_label("STARTING STYLE", 8, UI_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	character_label.custom_minimum_size.x = 150
	character_row.add_child(character_label)
	var character_option := OptionButton.new()
	character_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	character_option.add_theme_font_override("font", pixel_font)
	character_option.add_theme_font_size_override("font_size", 8)
	var characters := [
		["wayfarer", "WAYFARER"],
		["scout", "SCOUT"],
		["forager", "FORAGER"],
		["guardian", "GUARDIAN"],
	]
	var selected_character := 0
	for i in characters.size():
		character_option.add_item(str(characters[i][1]))
		character_option.set_item_metadata(i, str(characters[i][0]))
		if str(characters[i][0]) == current_character: selected_character = i
	character_option.select(selected_character)
	var character_descriptions := {
		"wayfarer": "BALANCED START: 10 HEALTH, NO SPECIALIST BONUS.",
		"scout": "8 HEALTH, BUT 16% MORE MOVE SPEED AND A LARGER PICKUP REACH.",
		"forager": "9 HEALTH AND STARTER STONE AXE/PICKAXE; EARLY GATHERING, LESS DURABILITY.",
		"guardian": "12 HEALTH, BUT 10% LESS MOVE SPEED.",
	}
	character_detail.text = str(character_descriptions[str(characters[selected_character][0])])
	character_option.item_selected.connect(func(index: int):
		character_detail.text = str(character_descriptions[str(character_option.get_item_metadata(index))])
	)
	character_row.add_child(character_option)
	col.add_child(character_row)
	col.add_child(character_detail)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	var back_btn := _make_pixel_button("BACK", UI_SURFACE, UI_MUTED, 9, Vector2(0, 36))
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.pressed.connect(close_world_setup)
	actions.add_child(back_btn)
	var start_btn := _make_pixel_button("CONTINUE", Color("315740"), UI_MINT, 10, Vector2(0, 36))
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.pressed.connect(func():
		var mode := str(mode_option.get_item_metadata(mode_option.selected))
		var character_id := str(character_option.get_item_metadata(character_option.selected))
		close_world_setup()
		world_setup_selected.emit(mode, character_id)
	)
	actions.add_child(start_btn)
	col.add_child(actions)
	world_setup_overlay.add_child(world_setup_panel)
	add_child(world_setup_overlay)
	_update_hud_button_visibility()

func close_world_setup() -> void:
	world_setup_open = false
	if is_instance_valid(world_setup_overlay): world_setup_overlay.queue_free()
	elif is_instance_valid(world_setup_panel): world_setup_panel.queue_free()
	world_setup_panel = null
	world_setup_overlay = null
	_update_hud_button_visibility()

func show_pause_menu() -> void:
	close_pause_menu()
	pause_open = true
	pause_panel = _make_pixel_panel(UI_PANEL, Color("ad81f5"), Vector2(400, 420), Vector2(280, 60), false)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	pause_panel.add_child(col)
	col.add_child(_make_label("PAUSED", 16, Color("ffe6a1")))
	col.add_child(_make_label("DAY %d  |  LEVEL %d  |  KILLS %d\n%s / %s" % [
		int(world_info.get("day", 1)), level, kills,
		str(world_info.get("world_mode", "standard")).to_upper(),
		str(world_info.get("character_id", "wayfarer")).to_upper(),
	], 8, Color("c4b8dc")))
	var resume_btn := _make_pixel_button("RESUME  [ESC]", Color("315740"), Color("8be9ad"), 12, Vector2(0, 40))
	resume_btn.pressed.connect(func(): resume_requested.emit())
	col.add_child(resume_btn)
	var keys_btn := _make_pixel_button("KEYBINDS  [K]", UI_SURFACE_ALT, UI_MINT, 11, Vector2(0, 38))
	keys_btn.pressed.connect(func(): keybinds_requested.emit())
	col.add_child(keys_btn)
	var settings_btn := _make_pixel_button("SETTINGS", UI_SURFACE_ALT, UI_GOLD, 11, Vector2(0, 38))
	settings_btn.pressed.connect(show_settings)
	col.add_child(settings_btn)
	var save_btn := _make_pixel_button("SAVE GAME", UI_SURFACE, UI_GOLD, 11, Vector2(0, 38))
	save_btn.pressed.connect(func(): save_requested.emit())
	col.add_child(save_btn)
	var reset_btn := _make_pixel_button("RESET PROGRESS", Color("482b37"), Color("ff779b"), 11, Vector2(0, 38))
	reset_btn.pressed.connect(func(): reset_requested.emit())
	col.add_child(reset_btn)
	var menu_btn := _make_pixel_button("MAIN MENU", UI_SURFACE_ALT, Color("a99be6"), 11, Vector2(0, 38))
	menu_btn.pressed.connect(func(): main_menu_requested.emit())
	col.add_child(menu_btn)
	add_child(pause_panel)
	_update_hud_button_visibility()
	queue_redraw()

func show_settings() -> void:
	if is_instance_valid(settings_panel):
		close_settings()
		return
	settings_open = true
	settings_panel = _make_pixel_panel(UI_PANEL, UI_MINT, Vector2(560, 428), Vector2(200, 56))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	settings_panel.add_child(col)
	col.add_child(_make_label("SETTINGS", 14, UI_GOLD))
	col.add_child(_make_label("AUDIO", 9, UI_MINT, HORIZONTAL_ALIGNMENT_LEFT))
	_add_settings_slider(col, "MASTER VOLUME", "master")
	_add_settings_slider(col, "MUSIC VOLUME", "music")
	_add_settings_slider(col, "SOUND EFFECTS", "sfx")
	_add_settings_slider(col, "AMBIENCE", "ambience")
	col.add_child(_make_label("DISPLAY", 9, UI_MINT, HORIZONTAL_ALIGNMENT_LEFT))
	var display_row := HBoxContainer.new()
	display_row.add_theme_constant_override("separation", 12)
	var resolution_label := _make_label("WINDOW SIZE", 8, UI_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	resolution_label.custom_minimum_size.x = 180
	display_row.add_child(resolution_label)
	var resolution := OptionButton.new()
	resolution.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution.add_theme_font_override("font", pixel_font)
	resolution.add_theme_font_size_override("font_size", 8)
	var sizes: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	var selected_size := 1
	for i in sizes.size():
		var size := sizes[i]
		resolution.add_item("%d x %d" % [size.x, size.y])
		resolution.set_item_metadata(i, size)
		if size.x == int(GameAudio.get_setting("width")) and size.y == int(GameAudio.get_setting("height")):
			selected_size = i
	resolution.select(selected_size)
	resolution.item_selected.connect(func(index: int):
		var chosen: Vector2i = resolution.get_item_metadata(index)
		GameAudio.set_resolution(chosen.x, chosen.y)
	)
	display_row.add_child(resolution)
	col.add_child(display_row)
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 18)
	var fullscreen_toggle := CheckButton.new()
	fullscreen_toggle.text = "FULLSCREEN"
	fullscreen_toggle.button_pressed = bool(GameAudio.get_setting("fullscreen"))
	fullscreen_toggle.add_theme_font_override("font", pixel_font)
	fullscreen_toggle.add_theme_font_size_override("font_size", 8)
	fullscreen_toggle.toggled.connect(func(enabled: bool): GameAudio.set_fullscreen(enabled))
	toggles.add_child(fullscreen_toggle)
	var vsync_toggle := CheckButton.new()
	vsync_toggle.text = "VSYNC"
	vsync_toggle.button_pressed = bool(GameAudio.get_setting("vsync"))
	vsync_toggle.add_theme_font_override("font", pixel_font)
	vsync_toggle.add_theme_font_size_override("font_size", 8)
	vsync_toggle.toggled.connect(func(enabled: bool): GameAudio.set_vsync(enabled))
	toggles.add_child(vsync_toggle)
	col.add_child(toggles)
	var close_btn := _make_pixel_button("CLOSE  [ESC]", UI_SURFACE, UI_MINT, 10, Vector2(0, 36))
	close_btn.pressed.connect(close_settings)
	col.add_child(close_btn)
	add_child(settings_panel)
	_update_hud_button_visibility()

func _add_settings_slider(parent: VBoxContainer, title: String, setting: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 30
	row.add_theme_constant_override("separation", 10)
	var label := _make_label(title, 8, UI_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	label.custom_minimum_size.x = 180
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = float(GameAudio.get_setting(setting)) * 100.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var percent := _make_label("%d%%" % int(slider.value), 8, UI_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	percent.custom_minimum_size.x = 44
	row.add_child(percent)
	slider.value_changed.connect(func(value: float):
		percent.text = "%d%%" % int(value)
		GameAudio.set_volume(setting, value / 100.0)
	)
	parent.add_child(row)

func close_settings() -> void:
	settings_open = false
	if is_instance_valid(settings_panel): settings_panel.queue_free()
	settings_panel = null
	_update_hud_button_visibility()

func close_pause_menu() -> void:
	pause_open = false
	if is_instance_valid(pause_panel): pause_panel.queue_free()
	pause_panel = null
	_update_hud_button_visibility()
	queue_redraw()

func show_keybinds() -> void:
	close_keybinds()
	keybinds_open = true
	keybinds_panel = _make_pixel_panel(UI_PANEL, UI_MINT, Vector2(760, 474), Vector2(100, 32))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	keybinds_panel.add_child(col)
	col.add_child(_make_label("KEYBINDS & CONTROLS", 14, Color("ffe6a1")))
	col.add_child(_make_label("CLICK A BINDING, THEN PRESS A KEY OR MOUSE BUTTON. ESC CANCELS.", 7, UI_MUTED))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)
	var left_actions := [
		["move_up", "MOVE UP"], ["move_down", "MOVE DOWN"], ["move_left", "MOVE LEFT"],
		["move_right", "MOVE RIGHT"], ["sprint", "SPRINT"], ["dash", "DASH"],
		["fire", "ATTACK"], ["use_tool", "USE TOOL"], ["interact", "INTERACT"],
		["eat", "EAT FOOD"], ["build_mode", "BUILD MODE"], ["craft_menu", "CRAFTING"],
		["cycle_seed", "CYCLE SEEDS"],
	]
	var right_actions := [
		["switch_weapon", "NEXT WEAPON"], ["reload", "RELOAD"],
		["weapon_1", "WEAPON SLOT 1"], ["weapon_2", "WEAPON SLOT 2"],
		["weapon_3", "WEAPON SLOT 3"], ["weapon_4", "WEAPON SLOT 4"],
		["weapon_5", "WEAPON SLOT 5"], ["weapon_6", "WEAPON SLOT 6"],
		["weapon_7", "WEAPON SLOT 7"], ["weapon_8", "WEAPON SLOT 8"],
		["inventory", "INVENTORY"], ["map", "MAP"], ["journal", "JOURNAL"],
		["keybinds", "KEYBINDS"], ["ui_cancel", "PAUSE / BACK"],
	]
	for actions in [left_actions, right_actions]:
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		cols.add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", 5)
		scroll.add_child(rows)
		for binding in actions:
			var action := str(binding[0])
			var row_panel := PanelContainer.new()
			var row_style := StyleBoxFlat.new()
			row_style.bg_color = UI_SURFACE_ALT
			row_style.content_margin_left = 8.0
			row_style.content_margin_right = 8.0
			row_style.content_margin_top = 4.0
			row_style.content_margin_bottom = 4.0
			row_panel.add_theme_stylebox_override("panel", row_style)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var name_label := _make_label(str(binding[1]), 8, UI_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(name_label)
			var binding_button := _make_pixel_button(GameAudio.get_binding_text(action), UI_SURFACE, UI_GOLD, 8, Vector2(124, 30))
			binding_button.pressed.connect(func(): _begin_rebind(action, binding_button))
			row.add_child(binding_button)
			row_panel.add_child(row)
			_attach_pixel_frame(row_panel, UI_FRAME)
			rows.add_child(row_panel)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	var reset_btn := _make_pixel_button("RESTORE DEFAULTS", UI_SURFACE_ALT, Color("ffb58b"), 9, Vector2(0, 36))
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(func():
		GameAudio.reset_bindings()
		show_keybinds()
	)
	footer.add_child(reset_btn)
	var close_btn := _make_pixel_button("CLOSE  [ESC / K]", UI_SURFACE, UI_MINT, 9, Vector2(0, 36))
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(func(): close_keybinds(true))
	footer.add_child(close_btn)
	col.add_child(footer)
	add_child(keybinds_panel)
	_update_hud_button_visibility()
	queue_redraw()

func _begin_rebind(action: String, button: Button) -> void:
	rebind_action = action
	rebind_button = button
	button.text = "PRESS A KEY"

func _finish_rebind() -> void:
	if is_instance_valid(rebind_button):
		rebind_button.text = GameAudio.get_binding_text(rebind_action)
	rebind_action = ""
	rebind_button = null

func _cancel_rebind() -> void:
	if is_instance_valid(rebind_button):
		rebind_button.text = GameAudio.get_binding_text(rebind_action)
	rebind_action = ""
	rebind_button = null

func close_keybinds(emit: bool = false) -> void:
	var was_open := keybinds_open
	rebind_action = ""
	rebind_button = null
	keybinds_open = false
	if is_instance_valid(keybinds_panel): keybinds_panel.queue_free()
	keybinds_panel = null
	_update_hud_button_visibility()
	queue_redraw()
	if emit and was_open: keybinds_closed.emit()

func show_reset_confirm(context: String, on_confirm: Callable) -> void:
	close_reset_confirm()
	reset_open = true
	reset_context = context
	reset_panel = _make_pixel_panel(UI_PANEL, Color("ff6f8f"), Vector2(500, 252), Vector2(230, 144))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	reset_panel.add_child(col)
	col.add_child(_make_label("RESET ALL PROGRESS?", 13, Color("ff779b")))
	col.add_child(_make_label("THIS ERASES YOUR SAVED WORLD, ITEMS, UPGRADES, AND QUESTS PERMANENTLY.", 9, Color("f2e6ff")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var yes_btn := _make_pixel_button("YES, ERASE ALL", Color("7a263e"), Color("ff8fa8"), 10, Vector2(0, 42))
	yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes_btn.pressed.connect(func():
		close_reset_confirm()
		on_confirm.call()
	)
	var no_btn := _make_pixel_button("CANCEL", UI_SURFACE, Color("8be9ad"), 10, Vector2(0, 42))
	no_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no_btn.pressed.connect(func(): close_reset_confirm())
	row.add_child(yes_btn)
	row.add_child(no_btn)
	col.add_child(row)
	add_child(reset_panel)
	_update_hud_button_visibility()
	queue_redraw()

func close_reset_confirm() -> void:
	reset_open = false
	reset_context = ""
	if is_instance_valid(reset_panel): reset_panel.queue_free()
	reset_panel = null
	_update_hud_button_visibility()
	queue_redraw()

func _make_pixel_panel(bg: Color, border: Color, panel_size: Vector2, pos: Vector2, draw_border: bool = true) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	panel.size = panel_size
	panel.custom_minimum_size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", style)
	if draw_border: _attach_pixel_frame(panel, border)
	return panel

func _make_pixel_button(text: String, bg: Color, accent: Color, font_size: int = 10, min_size: Vector2 = Vector2(0, 36)) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = min_size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", pixel_font)
	button.add_theme_font_size_override("font_size", mini(font_size, 11))
	button.add_theme_color_override("font_color", UI_TEXT)
	button.add_theme_color_override("font_hover_color", Color("ffffff"))
	button.add_theme_color_override("font_pressed_color", Color("ffe6a1"))
	button.add_theme_color_override("font_disabled_color", Color("7a7091"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(0)
	normal.set_border_width_all(0)
	normal.content_margin_left = 5
	normal.content_margin_right = 5
	normal.content_margin_top = 3
	normal.content_margin_bottom = 3
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.22)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.18)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = UI_SURFACE_ALT
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_attach_pixel_frame(button, accent)
	button.pressed.connect(func(): GameAudio.play_sfx(&"ui"))
	return button

func set_world_info(info: Dictionary) -> void:
	world_info = info

func set_map_data(data: Dictionary) -> void:
	map_data = data

func set_journal(page: int, data: Dictionary) -> void:
	journal_page = page
	journal_data = data

func show_banner(title: String, sub: String) -> void:
	banner_title = title
	banner_sub = sub
	banner_timer = 3.6

func _make_label(text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", pixel_font)
	label.add_theme_font_size_override("font_size", mini(font_size, 16))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func show_menu(menu_id: String, title: String, body: String, rows: Array, hint: String) -> void:
	var keep_scroll := 0
	if is_instance_valid(menu_panel) and current_menu == menu_id:
		var old_scroll := menu_panel.find_child("Rows", true, false)
		if old_scroll: keep_scroll = (old_scroll as ScrollContainer).scroll_vertical
	close_menu(false)
	current_menu = menu_id
	menu_panel = PanelContainer.new()
	menu_panel.position = Vector2(130, 50)
	menu_panel.size = Vector2(700, 440)
	menu_panel.custom_minimum_size = Vector2(700, 440)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = UI_PANEL
	style.set_border_width_all(0)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 40.0
	style.content_margin_bottom = 24.0
	menu_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	menu_panel.add_child(column)
	var title_label := _make_label(title, 8, Color("ffe6a1"))
	title_label.custom_minimum_size.y = 26.0
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(title_label)
	if not body.is_empty(): column.add_child(_make_label(body, 8, Color("d9d0eb")))
	var scroll := ScrollContainer.new()
	scroll.name = "Rows"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	for row in rows:
		var ready := bool(row.get("ready", true))
		# Each row is a MarginContainer so it grows with its wrapped text; the
		# Button fills it behind the labels and still receives every click.
		var row_box := MarginContainer.new()
		row_box.custom_minimum_size = Vector2(0, 58)
		row_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var row_style := StyleBoxFlat.new()
		row_style.bg_color = UI_SURFACE if ready else UI_SURFACE_ALT
		row_style.set_border_width_all(0)
		var hover_style := row_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = UI_HOVER if ready else UI_SURFACE_ALT
		button.add_theme_stylebox_override("normal", row_style)
		button.add_theme_stylebox_override("hover", hover_style)
		button.add_theme_stylebox_override("pressed", hover_style)
		button.add_theme_stylebox_override("disabled", row_style)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.disabled = not ready
		row_box.add_child(button)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_left", 16)
		pad.add_theme_constant_override("margin_right", 16)
		pad.add_theme_constant_override("margin_top", 9)
		pad.add_theme_constant_override("margin_bottom", 9)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var content := VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 4)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag := str(row.get("tag", ""))
		content.add_child(_make_label(str(row.get("name", "")) + ("   [" + tag + "]" if not tag.is_empty() else ""), 8, Color("fff0c0") if ready else Color("9c91b4"), HORIZONTAL_ALIGNMENT_LEFT))
		var detail := str(row.get("detail", ""))
		if not detail.is_empty(): content.add_child(_make_label(detail, 7, Color("e3d9f6") if ready else Color("8c82a3"), HORIZONTAL_ALIGNMENT_LEFT))
		pad.add_child(content)
		row_box.add_child(pad)
		var row_id := str(row.get("id", ""))
		var menu := menu_id
		button.pressed.connect(func(): menu_selected.emit(menu, row_id))
		_attach_pixel_frame(button, Color("a88bd4") if ready else Color("5a4f74"))
		list.add_child(row_box)
	column.add_child(_make_label(hint, 8, Color("c4b8dc")))
	_attach_pixel_frame(menu_panel, Color("d2ae68"))
	add_child(menu_panel)
	_update_hud_button_visibility()
	if keep_scroll > 0:
		await get_tree().process_frame
		if is_instance_valid(scroll): scroll.scroll_vertical = keep_scroll

func close_menu(emit: bool = false) -> void:
	if is_instance_valid(menu_panel): menu_panel.queue_free()
	menu_panel = null
	current_menu = ""
	_update_hud_button_visibility()
	if emit: menu_closed.emit()

func _draw() -> void:
	if main_menu_open:
		return
	if inventory_open:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.035,0.045,0.90))
		_draw_inventory()
		return
	if map_open:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.035,0.045,0.90))
		_draw_map()
		return
	_draw_weather()
	_draw_pixel_panel(Rect2(12, 12, 260, 56), UI_PANEL, UI_FRAME)
	var total_hearts := mini(int(ceil(float(max_health) / 2.0)), 10)
	for i in total_hearts:
		var row := i / 5
		var col := i % 5
		var hx := 22.0 + col * 16.0
		var hy := (20.0 + row * 10.0) if total_hearts > 5 else 24.0
		_draw_heart(Vector2(hx, hy), clampi(health - i * 2, 0, 2), 2.5)
	_draw_box_text("HP %.1f/%.1f" % [float(health)/2.0,float(max_health)/2.0], Rect2(112, 18, 146, 24), 9, Color("ffe0eb"))
	var stamina_box := Rect2(78, 46, 124, 8)
	draw_rect(stamina_box, Color("373249"))
	var stamina_color := Color("8be9ad") if dash_ready else (Color("e7d278") if stamina >= UnhingedPlayer.DASH_STAMINA_COST else Color("ed7187"))
	draw_rect(Rect2(stamina_box.position, Vector2(stamina_box.size.x * stamina / maxf(max_stamina,1.0), stamina_box.size.y)), stamina_color)
	_pixel_frame(stamina_box.grow(2), Color("514670"))
	_draw_box_text("DASH",Rect2(20, 41, 48, 20),9,stamina_color)
	_draw_box_text("%d%%" % roundi(stamina / maxf(max_stamina,1.0) * 100.0),Rect2(208, 41, 52, 20),9,stamina_color)
	_draw_pixel_panel(Rect2(12, 72, 320, 56), UI_PANEL, UI_FRAME)
	draw_rect(Rect2(13, 82, 3, 36), UI_GOLD)
	_draw_weapon_icon(Rect2(22, 84, 34, 30), weapon_name)
	_draw_box_text("%d/%d %s" % [weapon_number, weapon_total, weapon_name], Rect2(62, 76, 258, 20), 9, UI_TEXT)
	var ammo_label := "CLICK TO PUNCH [Q]" if ammo_text.begins_with("BARE HANDS") else ammo_text.replace("  R RELOAD", " [R]") + " Q NEXT"
	_draw_box_text(ammo_label, Rect2(62, 100, 258, 20), 9, UI_GOLD)
	_draw_world_panel()
	var bar := Rect2(344, 14, 272, 11)
	draw_rect(bar, UI_SURFACE_ALT)
	var ratio := clampf(float(level_xp) / maxf(1.0, float(next_level_xp)), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color("a67aff"))
	if ratio > 0.02:
		draw_rect(Rect2(bar.position + Vector2(3, 2), Vector2(maxf(0.0, bar.size.x * ratio - 6), 2)), Color("d3baff"))
	for i in range(1, 23):
		draw_rect(Rect2(bar.position.x + i * 12, bar.position.y + 2, 1, 7), Color("10151d", 0.42))
	_pixel_frame(bar, UI_FRAME)
	_draw_box_text("LV %d   XP %d/%d" % [level, level_xp, next_level_xp], Rect2(344, 27, 272, 20), 9, UI_TEXT)
	if not wave_message.is_empty() and not bool(world_info.get("build", false)):
		var toast := Rect2(170, 486, 620, 32)
		_draw_pixel_panel(toast, UI_PANEL, UI_MINT)
		_draw_box_text(wave_message.replace("·", "-").to_upper(), Rect2(toast.position.x + 12, toast.position.y + 4, toast.size.x - 24, toast.size.y - 8), 11, Color("ffe9a1"))
	if not nearby_treasure.is_empty() and not bool(world_info.get("build", false)):
		var prompt_box := Rect2(140, 442, 680, 30)
		_draw_pixel_panel(prompt_box, UI_PANEL, UI_GOLD)
		_draw_box_text(nearby_treasure.to_upper(), Rect2(prompt_box.position.x + 12, prompt_box.position.y + 4, prompt_box.size.x - 24, prompt_box.size.y - 8), 8, Color("fff1a5"))
	_draw_status_extras()
	if journal_page > 0:
		draw_rect(Rect2(0,0,960,540),Color(0.015,0.035,0.045,0.84))
		_draw_journal()
	if banner_timer > 0.0 and not banner_title.is_empty():
		var alpha := clampf(banner_timer / 0.5, 0.0, 1.0)
		var banner := Rect2(166, 214, 628, 70)
		_draw_pixel_panel(banner, Color(UI_PANEL, 0.96 * alpha), Color(UI_GOLD, alpha))
		_draw_box_text(banner_title, Rect2(182, 224, 596, 24), 14, Color(1.0, 0.9, 0.63, alpha))
		_draw_box_text(banner_sub, Rect2(182, 250, 596, 24), 9, Color(0.9, 0.86, 1.0, alpha))
	var show_crosshair := not (ended or pause_open or keybinds_open or reset_open or tutorial_open or not current_menu.is_empty() or is_instance_valid(choice_panel) or is_instance_valid(craft_panel) or journal_page > 0)
	if show_crosshair:
		var mouse := get_viewport().get_mouse_position()
		if not _crosshair_over_ui(mouse):
			for segment in [Rect2(mouse + Vector2(-10, -2), Vector2(5, 4)), Rect2(mouse + Vector2(5, -2), Vector2(5, 4)), Rect2(mouse + Vector2(-2, -10), Vector2(4, 5)), Rect2(mouse + Vector2(-2, 5), Vector2(4, 5))]:
				draw_rect(segment, Color("120f20"))
				draw_rect(segment.grow(-1), Color("fff6cf"))
	if ended:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.018, 0.035, 0.05, 0.74))
	if tutorial_open or pause_open or keybinds_open or reset_open or not current_menu.is_empty() or is_instance_valid(choice_panel) or is_instance_valid(craft_panel):
		draw_rect(Rect2(0, 0, 960, 540), Color(0.025, 0.035, 0.045, 0.78))

func _draw_pixel_panel(rect: Rect2, fill: Color, frame: Color) -> void:
	draw_rect(Rect2(rect.position + Vector2(3, 3), rect.size), Color("0a1016", 0.82 * fill.a))
	draw_rect(rect, fill)
	draw_rect(Rect2(rect.position + Vector2(4, 4), Vector2(maxf(0.0, rect.size.x - 8), 1)), Color("ffffff", 0.08 * fill.a))
	_pixel_frame(rect, frame)


func _draw_weapon_icon(rect: Rect2, name: String) -> void:
	draw_rect(rect, UI_SURFACE_ALT)
	_pixel_frame(rect, UI_FRAME)
	var c := rect.get_center() + Vector2(0, 2)
	var n := name.to_upper()
	var outline := Color("2a2438")
	if n.find("FIST") != -1 or n.find("BARE") != -1:
		draw_rect(Rect2(c + Vector2(-7, -4), Vector2(12, 8)), outline)
		draw_rect(Rect2(c + Vector2(-6, -3), Vector2(10, 6)), Color("f1c39f"))
		draw_rect(Rect2(c + Vector2(-4, -2), Vector2(3, 4)), Color("ffd9c2"))
	elif n.find("SWORD") != -1 or n.find("CLEAVER") != -1:
		draw_rect(Rect2(c + Vector2(-2, -10), Vector2(4, 16)), outline)
		draw_rect(Rect2(c + Vector2(-1, -9), Vector2(2, 14)), Color("c8d4de"))
		draw_rect(Rect2(c + Vector2(-5, 4), Vector2(10, 3)), Color("d8b46a"))
		draw_rect(Rect2(c + Vector2(-2, 6), Vector2(4, 5)), Color("8a5a3a"))
	elif n.find("ROCKET") != -1 or n.find("ANGER") != -1:
		draw_rect(Rect2(c + Vector2(-10, -4), Vector2(20, 8)), outline)
		draw_rect(Rect2(c + Vector2(-9, -3), Vector2(18, 6)), Color("bd654c"))
		draw_rect(Rect2(c + Vector2(8, -2), Vector2(4, 4)), Color("f2bb6d"))
	elif n.find("SHOTGUN") != -1 or n.find("DOOR") != -1:
		draw_rect(Rect2(c + Vector2(-10, -3), Vector2(20, 5)), outline)
		draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 3)), Color("8a97a6"))
		draw_rect(Rect2(c + Vector2(-9, 0), Vector2(7, 5)), Color("8a5a3a"))
	elif n.find("SNIPER") != -1 or n.find("LONG") != -1:
		draw_rect(Rect2(c + Vector2(-12, -2), Vector2(24, 4)), outline)
		draw_rect(Rect2(c + Vector2(-11, -1), Vector2(22, 2)), Color("b8c4cf"))
		draw_rect(Rect2(c + Vector2(-4, -6), Vector2(5, 3)), Color("8a7aa0"))
	elif n.find("LASER") != -1:
		draw_rect(Rect2(c + Vector2(-10, -3), Vector2(20, 6)), outline)
		draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 4)), Color("7a5d95"))
		draw_rect(Rect2(c + Vector2(-4, -1), Vector2(12, 2)), Color("ff9fee"))
	elif n.find("ZAPPER") != -1 or n.find("BUG") != -1:
		draw_rect(Rect2(c + Vector2(-10, -4), Vector2(20, 7)), outline)
		draw_rect(Rect2(c + Vector2(-9, -3), Vector2(18, 5)), Color("2e6488"))
		draw_rect(Rect2(c + Vector2(6, -2), Vector2(4, 3)), Color("8df4ff"))
	elif n.find("FLAM") != -1 or n.find("SPICY") != -1:
		draw_rect(Rect2(c + Vector2(-10, -4), Vector2(18, 7)), outline)
		draw_rect(Rect2(c + Vector2(-9, -3), Vector2(16, 5)), Color("69737f"))
		draw_rect(Rect2(c + Vector2(7, -2), Vector2(6, 3)), Color("ff9a4a"))
	elif n.find("WAND") != -1 or n.find("MOON") != -1:
		draw_rect(Rect2(c + Vector2(-10, -1), Vector2(18, 3)), outline)
		draw_rect(Rect2(c + Vector2(-9, 0), Vector2(16, 1)), Color("d3b0e8"))
		draw_rect(Rect2(c + Vector2(7, -4), Vector2(5, 5)), Color("c9d4ff"))
	elif n.find("BOOMERANG") != -1 or n.find("RETURN") != -1:
		draw_rect(Rect2(c + Vector2(-8, -2), Vector2(16, 4)), outline)
		draw_rect(Rect2(c + Vector2(-7, -1), Vector2(14, 2)), Color("8da5ed"))
		draw_rect(Rect2(c + Vector2(-9, -5), Vector2(4, 4)), Color("8da5ed"))
		draw_rect(Rect2(c + Vector2(5, 1), Vector2(4, 4)), Color("8da5ed"))
	elif n.find("CROSSBOW") != -1 or n.find("BOLT") != -1:
		draw_rect(Rect2(c + Vector2(-10, -2), Vector2(20, 4)), outline)
		draw_rect(Rect2(c + Vector2(-9, -1), Vector2(18, 2)), Color("8a5a3a"))
		draw_line(c + Vector2(2, -8), c + Vector2(10, 0), Color("d7dde3"), 2.0)
		draw_line(c + Vector2(2, 8), c + Vector2(10, 0), Color("d7dde3"), 2.0)
	else:
		draw_rect(Rect2(c + Vector2(-10, -3), Vector2(20, 6)), outline)
		draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 4)), Color("9aa7b5"))
		draw_rect(Rect2(c + Vector2(-9, 0), Vector2(7, 4)), Color("8a5a3a"))
func _crosshair_over_ui(mouse: Vector2) -> bool:
	var cursor_bounds := Rect2(mouse - Vector2(10, 10), Vector2(20, 20))
	for button in [hud_pause_btn, hud_keys_btn]:
		if is_instance_valid(button) and button.visible and cursor_bounds.intersects(button.get_global_rect()):
			return true
	var countdown := int(world_info.get("countdown", -1))
	var show_warning := countdown >= 0 and not bool(world_info.get("in_home", false))
	var rects: Array[Rect2] = [
		Rect2(12, 12, 260, 56),
		Rect2(12, 72, 320, 56),
		Rect2(344, 14, 272, 30),
		Rect2(702, 14, 246, 130 if show_warning else 100),
	]
	var buffs: Dictionary = world_info.get("buffs", {})
	for i in buffs.size():
		rects.append(Rect2(12 + i * 124, 136, 116, 26))
	var boss_info: Dictionary = world_info.get("boss", {})
	if not boss_info.is_empty():
		rects.append(Rect2(322, 52, 316, 54))
	var fishing_info: Dictionary = world_info.get("fishing", {})
	if not fishing_info.is_empty():
		rects.append(Rect2(320, 376, 320, 56))
	if bool(world_info.get("build", false)):
		rects.append(Rect2(142, 468, 676, 66))
	elif not str(world_info.get("seed", "")).is_empty() and not bool(world_info.get("in_home", false)):
		rects.append(Rect2(16, 144 if buffs.is_empty() else 166, 260, 18))
	if not wave_message.is_empty():
		rects.append(Rect2(170, 486, 620, 32))
	if not nearby_treasure.is_empty():
		rects.append(Rect2(140, 442, 680, 30))
	if banner_timer > 0.0:
		rects.append(Rect2(166, 214, 628, 70))
	for rect in rects:
		if cursor_bounds.intersects(rect):
			return true
	return false

func _pixel_frame(rect: Rect2, color: Color) -> void:
	var x := int(rect.position.x)
	var y := int(rect.position.y)
	var w := int(rect.size.x)
	var h := int(rect.size.y)
	if w < 8 or h < 8: return
	var b := 1
	var t := 2
	var outer := Color("0a1016", color.a)
	draw_rect(Rect2(x + b, y, w - b * 2, b), outer)
	draw_rect(Rect2(x + b, y + h - b, w - b * 2, b), outer)
	draw_rect(Rect2(x, y + b, b, h - b * 2), outer)
	draw_rect(Rect2(x + w - b, y + b, b, h - b * 2), outer)
	draw_rect(Rect2(x + b, y + b, w - b * 2, t), color)
	draw_rect(Rect2(x + b, y + h - b - t, w - b * 2, t), color.darkened(0.28))
	draw_rect(Rect2(x + b, y + b + t, t, h - (b + t) * 2), color)
	draw_rect(Rect2(x + w - b - t, y + b + t, t, h - (b + t) * 2), color.darkened(0.22))
	var hi := color.lightened(0.32)
	hi.a = color.a
	draw_rect(Rect2(x + b, y + b, w - b * 2, 1), hi)
	draw_rect(Rect2(x + b, y + b, 4, 2), hi)
	draw_rect(Rect2(x + w - b - 4, y + b, 3, 2), color)
	draw_rect(Rect2(x + b, y + h - b - 2, 3, 2), color.darkened(0.22))
	draw_rect(Rect2(x + w - b - 2, y + h - b - 2, 2, 2), color.darkened(0.35))

func _draw_fit(text: String, pos: Vector2, width: float, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var fitted_size := _fit_font_size(text, width, font_size)
	draw_string(pixel_font, pos, text, alignment, width, fitted_size, color)

func _draw_box_text(text: String, box: Rect2, font_size: int, color: Color) -> void:
	var fitted_size := _fit_font_size(text, box.size.x, font_size)
	var rendered_size := pixel_font.fixed_size if pixel_font.fixed_size > 0 else fitted_size
	var ascent := pixel_font.get_ascent(rendered_size)
	var baseline := box.position.y + (box.size.y + ascent) * 0.5
	draw_string(pixel_font, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, fitted_size, color)

func _fit_font_size(text: String, width: float, font_size: int) -> int:
	var fitted_size := mini(maxi(1, font_size), 9)
	while fitted_size > 1 and pixel_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted_size).x > width:
		fitted_size -= 1
	return fitted_size

func _attach_pixel_frame(target: Control, color: Color) -> void:
	if target is PanelContainer:
		var panel_style := target.get_theme_stylebox("panel")
		if panel_style is StyleBoxFlat:
			var framed_style := (panel_style as StyleBoxFlat).duplicate() as StyleBoxFlat
			framed_style.border_color = color
			framed_style.set_border_width_all(2)
			framed_style.set_corner_radius_all(0)
			target.add_theme_stylebox_override("panel", framed_style)
			return
	var frame := Control.new()
	frame.set_script(PixelFrameScript)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.call("set_color", color)
	target.add_child(frame)

func _draw_inventory() -> void:
	var panel := Rect2(60,40,840,460)
	_draw_pixel_panel(panel, UI_PANEL, UI_GOLD)
	_draw_fit("FIELD PACK",Vector2(84,74),300,13,UI_GOLD)
	_draw_fit("INVENTORY   /   I TO CLOSE",Vector2(500,74),370,8,UI_MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(82, 81, 796, 1), UI_FRAME)
	var ids := ItemDB.sorted_ids(inventory)
	var index := 0
	for id in ids:
		if index >= 32: break
		var col := index % 2
		var row := index / 2
		var box := Rect2(80 + col * 288, 88 + row * 24.5, 282, 22)
		draw_rect(box, UI_SURFACE)
		draw_rect(Rect2(box.position + Vector2(5,5), Vector2(12,12)), ItemDB.item_color(id))
		_draw_fit(ItemDB.item_name(id), box.position + Vector2(24,17), 174, 12, Color("f3edff"))
		_draw_fit("%d" % int(inventory[id]), box.position + Vector2(204,17), 64, 12, Color("ffe6a1"), HORIZONTAL_ALIGNMENT_RIGHT)
		index += 1
	if ids.size() > 32: _draw_fit("+%d MORE IN STORAGE ORDER" % (ids.size() - 32), Vector2(80, 490), 560, 12, Color("c4b8dc"))
	# Equipment column
	var gear := Rect2(660, 88, 224, 396)
	_draw_pixel_panel(gear, UI_SURFACE_ALT, UI_FRAME)
	_draw_fit("LOADOUT", Vector2(676, 112), 192, 10, UI_GOLD)
	draw_rect(Rect2(676, 119, 190, 1), UI_FRAME)
	var tools: Dictionary = world_info.get("tools", {})
	var y := 136.0
	for tool in ["axe", "pickaxe", "hoe", "can", "rod"]:
		var tier := int(tools.get(tool, 0))
		_draw_fit(ItemDB.tool_name(tool, tier), Vector2(676, y), 192, 9, Color("f3edff") if tier > 0 else Color("8c82a3"))
		y += 22.0
	_draw_fit(ItemDB.tool_name("armor", int(world_info.get("armor", 0))), Vector2(676, y), 192, 9, Color("9ee2a2") if int(world_info.get("armor", 0)) > 0 else Color("8c82a3"))
	y += 22.0
	_draw_fit("HOME LEVEL %d" % int(world_info.get("home_level", 1)), Vector2(676, y), 192, 9, Color("ffcf72"))
	y += 30.0
	for line in ["RMB  USE TOOL", "C  POCKET CRAFT", "B  BUILD MODE", "T  SWAP SEEDS", "F  EAT FOOD", "J  JOURNAL"]:
		_draw_fit(line, Vector2(676, y), 192, 12, Color("c4b8dc"))
		y += 22.0

func _ensure_biome_grid() -> void:
	if not biome_grid.is_empty(): return
	for r in FOG_ROWS:
		for c in FOG_COLS:
			biome_grid.append(Biomes.biome_at(Vector2((c + 0.5) / float(FOG_COLS) * WORLD_SIZE.x, (r + 0.5) / float(FOG_ROWS) * WORLD_SIZE.y)))

func _draw_map() -> void:
	_ensure_biome_grid()
	var panel := Rect2(112,28,736,484)
	_draw_pixel_panel(panel, UI_PANEL, UI_MINT)
	_draw_fit("GREENHOLLOW   /   THE FRONTIERS",Vector2(132,56),430,10,UI_MINT)
	var explored: PackedByteArray = map_data.get("explored", PackedByteArray())
	var ratio := 0.0
	if explored.size() > 0: ratio = float(explored.count(1)) / float(explored.size())
	_draw_fit("EXPLORED %d%%" % int(ratio * 100.0),Vector2(610,56),214,12,Color("c4b8dc"),HORIZONTAL_ALIGNMENT_RIGHT)
	var map_rect := Rect2(132,68,696,400)
	draw_rect(map_rect,UI_INK)
	var cw := map_rect.size.x / float(FOG_COLS)
	var ch := map_rect.size.y / float(FOG_ROWS)
	for r in FOG_ROWS:
		for c in FOG_COLS:
			var index := r * FOG_COLS + c
			var seen := explored.size() == 0 or explored[index] == 1
			if not seen: continue
			draw_rect(Rect2(map_rect.position + Vector2(c * cw, r * ch), Vector2(cw + 0.6, ch + 0.6)), BIOME_COLORS.get(biome_grid[index], Color("4f8a4a")))
	var river_map_width := int(2710.0 * WORLD_SCALE.x / WORLD_SIZE.x * map_rect.size.x)
	for x in range(0, river_map_width, 4):
		var world_x := float(x) / map_rect.size.x * WORLD_SIZE.x
		var ry := Biomes.river_y(world_x / WORLD_SCALE.x) * WORLD_SCALE.y
		var at := _map_point(Vector2(world_x, ry), map_rect)
		var c := clampi(int(world_x / WORLD_SIZE.x * FOG_COLS), 0, FOG_COLS - 1)
		var r := clampi(int(ry / WORLD_SIZE.y * FOG_ROWS), 0, FOG_ROWS - 1)
		if explored.size() == 0 or explored[r * FOG_COLS + c] == 1: draw_rect(Rect2(at - Vector2(0, 2), Vector2(4, 5)), Color("2e86b2"))
	for pond in MAP_PONDS:
		var wp: Vector2 = pond.at * WORLD_SCALE
		var c := clampi(int(wp.x / WORLD_SIZE.x * FOG_COLS), 0, FOG_COLS - 1)
		var r := clampi(int(wp.y / WORLD_SIZE.y * FOG_ROWS), 0, FOG_ROWS - 1)
		if explored.size() > 0 and explored[r * FOG_COLS + c] == 0: continue
		var mp := _map_point(wp, map_rect)
		var mr := Vector2(pond.r.x / 2880.0 * map_rect.size.x, pond.r.y / 1920.0 * map_rect.size.y)
		var pts := PackedVector2Array()
		for i in 12:
			var a := TAU * float(i) / 12.0
			pts.append(mp + Vector2(cos(a) * mr.x, sin(a) * mr.y))
		draw_colored_polygon(pts, Color("2e86b2"))
	for at in map_data.get("structures", []):
		draw_rect(Rect2(_map_point(at, map_rect) - Vector2(1,1), Vector2(3,3)), Color("d39a55"))
	var home_map := _map_point(map_home, map_rect)
	draw_rect(Rect2(home_map-Vector2(5,5),Vector2(10,10)),Color("ffcf72"))
	for cache in map_data.get("caches", []):
		var at := _map_point(cache.at, map_rect)
		draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),Color("6a5f80") if cache.opened else Color("e69cff"))
	var night_cache: Vector2 = map_data.get("night_cache", Vector2.INF)
	if night_cache != Vector2.INF:
		var at := _map_point(night_cache, map_rect)
		if int(fx_clock * 3.0) % 2 == 0: draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),Color("c9d4ff"))
	var hovered_name := ""
	var hovered_at := Vector2.ZERO
	var nearest_poi_distance := 46.0
	for poi in map_data.get("pois", []):
		var at := _map_point(poi.at, map_rect)
		var color := Color("ff6f6f") if poi.kind == "lair" else (Color("9ee2a2") if poi.kind == "village" else Color("ffe6a1"))
		if poi.get("done", false): color = Color("8c82a3")
		draw_rect(Rect2(at-Vector2(3,3),Vector2(7,7)),UI_INK)
		draw_rect(Rect2(at-Vector2(2,2),Vector2(5,5)),color)
		var distance := get_local_mouse_position().distance_to(at)
		if distance < nearest_poi_distance:
			nearest_poi_distance = distance
			hovered_name = str(poi.name)
			hovered_at = at
	if not hovered_name.is_empty():
		var label_x := clampf(hovered_at.x - 120.0, map_rect.position.x + 4.0, map_rect.end.x - 244.0)
		var label_y := clampf(hovered_at.y - 10.0, map_rect.position.y + 18.0, map_rect.end.y - 9.0)
		var tooltip := Rect2(label_x, label_y - 17.0, 240.0, 24.0)
		draw_rect(tooltip, Color("17152b", 0.94))
		_pixel_frame(tooltip, Color("a88bd4"))
		_draw_fit(hovered_name, Vector2(label_x + 6.0, label_y), 228.0, 10, Color("fff4df"), HORIZONTAL_ALIGNMENT_CENTER)
	var player_at := _map_point(map_player, map_rect)
	draw_rect(Rect2(player_at-Vector2(4,4),Vector2(8,8)),UI_INK)
	draw_rect(Rect2(player_at-Vector2(3,3),Vector2(6,6)),Color("fff4df") if int(fx_clock * 4.0) % 2 == 0 else Color("ffe681"))
	_pixel_frame(map_rect, UI_FRAME)
	var legend := [["HOME", Color("ffcf72")], ["YOU", Color("fff4df")], ["CACHE", Color("e69cff")], ["LAIR", Color("ff6f6f")], ["PLACE", Color("ffe6a1")]]
	for i in legend.size():
		var lx := 138.0 + i * 138.0
		draw_rect(Rect2(lx, 480, 9, 9), legend[i][1])
		_draw_fit(str(legend[i][0]), Vector2(lx + 14, 491), 104, 12, Color("e7e0f3"))

func _map_point(world: Vector2, rect: Rect2) -> Vector2:
	return rect.position + Vector2(world.x / WORLD_SIZE.x * rect.size.x, world.y / WORLD_SIZE.y * rect.size.y)

func _draw_world_panel() -> void:
	if world_info.is_empty(): return
	var panel := Rect2(720, 12, 228, 88)
	var night := bool(world_info.get("night", false))
	_draw_pixel_panel(panel, UI_PANEL, Color("b0667a") if world_info.get("night_kind", "") == "blood" and night else UI_FRAME)
	var season := str(world_info.get("season", "")).to_upper().substr(0, 3)
	_draw_box_text("D%d %s" % [int(world_info.get("day", 1)), season], Rect2(728, 16, 128, 18), 9, UI_GOLD)
	_draw_box_text(str(world_info.get("clock", "")), Rect2(858, 16, 82, 18), 9, Color("c9d4ff") if night else Color("fff1a5"))
	var weather := str(world_info.get("weather", "clear")).to_upper()
	if weather == "THUNDERSTORM": weather = "STORM"
	elif weather == "PARTLY CLOUDY": weather = "CLOUDY"
	var weather_label := ("NIGHT " if night else "DAY ") + weather
	_draw_box_text(weather_label, Rect2(728, 34, 136, 18), 9, UI_TEXT)
	var coins := int(world_info.get("coins", 0))
	var coin_label := "%dc" % coins if coins < 10000 else "%dK" % int(coins / 1000)
	_draw_box_text(coin_label, Rect2(872, 34, 68, 18), 9, UI_GOLD)
	var danger := int(world_info.get("danger", 0))
	var biome := str(world_info.get("biome", ""))
	var colors := [UI_MINT, Color("e4d59d"), Color("ffb45d"), Color("ff6f8f")]
	_draw_box_text(biome.to_upper() + ("" if danger < 2 else (" !" if danger == 2 else " !!")), Rect2(728, 52, 212, 20), 9, colors[clampi(danger, 0, 3)])
	var factor: Dictionary = world_info.get("unhinged", {})
	var factor_text := "WORLD FEELS NORMAL"
	var factor_color := UI_MUTED
	if bool(factor.get("revealed", false)):
		factor_text = "UNHINGED %d/5 - %s" % [int(factor.get("level", 1)), str(factor.get("label", "NORMAL-ISH"))]
		factor_color = Color("ff9f91") if int(factor.get("level", 1)) >= 4 else Color("d7b4ff")
	_draw_box_text(factor_text, Rect2(728, 70, 212, 18), 8, factor_color)
	var countdown := int(world_info.get("countdown", -1))
	if countdown >= 0 and not bool(world_info.get("in_home", false)):
		var warn := Rect2(720, 104, 228, 24)
		_draw_pixel_panel(warn, Color("422b32"), Color("ff8a6f") if countdown % 2 == 0 else Color("b0667a"))
		_draw_box_text("DUSK IN %02ds" % countdown, Rect2(728, 106, 212, 20), 9, Color("ffcf9a"))

func _draw_weather() -> void:
	if world_info.is_empty() or bool(world_info.get("in_home", false)): return
	var weather := str(world_info.get("weather", "clear"))
	var night := bool(world_info.get("night", false))
	var biome := str(world_info.get("biome", "")).to_lower()
	if night:
		if biome.contains("fen") or biome.contains("cave"):
			draw_rect(Rect2(0, 0, 960, 540), Color("28344b", 0.055))
		for i in 16:
			var phase := fx_clock * (0.32 + float(i % 5) * 0.035) + float(i) * 1.73
			var x := fposmod(float(i) * 173.0 + sin(phase) * 30.0, 960.0)
			var y := fposmod(float(i) * 107.0 + cos(phase * 0.8) * 19.0, 540.0)
			var glow := 0.35 + (sin(phase * 1.7) + 1.0) * 0.22
			var firefly := Color("a6f2bb", glow) if biome.contains("fen") else Color("f5dc8c", glow)
			draw_rect(Rect2(x, y, 3, 3), Color(firefly, glow * 0.3))
			draw_rect(Rect2(x + 1, y + 1, 1, 1), firefly)
	if weather == "clear": return
	for i in 72:
		var drift := 34.0 if weather == "snow" else 112.0
		var fall := 56.0 if weather == "snow" else 490.0
		var x := fposmod(float(i) * 97.0 + fx_clock * drift, 980.0) - 10.0
		var y := fposmod(float(i) * 61.0 + fx_clock * fall, 560.0) - 10.0
		if weather == "rain":
			draw_rect(Rect2(x - 3.0, y, 2, 10), Color(0.7, 0.8, 1.0, 0.28))
		else:
			var sway := sin(fx_clock * 0.8 + float(i)) * 6.0
			var flake_size := 2.0 if i % 4 == 0 else 3.0
			draw_rect(Rect2(x + sway, y, flake_size, flake_size), Color(1, 1, 1, 0.62))

func _draw_status_extras() -> void:
	if world_info.is_empty(): return
	# Active food buffs (positioned cleanly below the weapon panel).
	var buffs: Dictionary = world_info.get("buffs", {})
	var x := 12.0
	for buff in buffs.keys():
		var info: Array = BUFF_LABELS.get(buff, [str(buff).to_upper(), Color.WHITE])
		var box := Rect2(x, 136, 116, 26)
		draw_rect(box, UI_INK)
		_pixel_frame(box, info[1])
		_draw_box_text("%s %d" % [info[0], int(buffs[buff])], Rect2(x + 3, 139, 110, 20), 9, info[1])
		x += 124.0
	# Boss health bar.
	var boss: Dictionary = world_info.get("boss", {})
	if not boss.is_empty():
		var panel := Rect2(322, 52, 316, 54)
		_draw_pixel_panel(panel, UI_PANEL, UI_GOLD)
		var bar := Rect2(334, 84, 292, 12)
		draw_rect(bar, Color("3a2238"))
		var fill := clampf(float(boss.hp) / maxf(1.0, float(boss.max)), 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), Color("ff577d") if int(boss.phase) != 2 else Color("ff9a3c"))
		_pixel_frame(bar, Color("8a5568"))
		var label := str(boss.name).to_upper().replace("THE ", "")
		if int(boss.phase) > 0: label += " P%d" % int(boss.phase)
		_draw_box_text(label.substr(0, 22), Rect2(334, 55, 292, 20), 9, Color("ffe6a1"))
	# Fishing minigame.
	var fishing: Dictionary = world_info.get("fishing", {})
	if not fishing.is_empty():
		var box := Rect2(320, 376, 320, 56)
		_draw_pixel_panel(box, UI_PANEL, Color("7fc8e8"))
		match str(fishing.get("state", "")):
			"wait":
				_draw_fit("WAITING FOR A BITE" + ".".repeat(int(fx_clock * 2.0) % 4), Vector2(334, 410), 292, 11, Color("c9e8f5"), HORIZONTAL_ALIGNMENT_CENTER)
			"bite":
				_draw_fit("!! BITE - CLICK !!", Vector2(334, 412), 292, 12, Color("ffe27a") if int(fx_clock * 8.0) % 2 == 0 else Color("ff8a6f"), HORIZONTAL_ALIGNMENT_CENTER)
			"reel":
				var meter := Rect2(336, 404, 288, 16)
				draw_rect(meter, UI_SURFACE_ALT)
				var zone := float(fishing.get("zone", 0.5))
				var width := float(fishing.get("width", 0.13))
				draw_rect(Rect2(meter.position.x + (zone - width) * meter.size.x, meter.position.y, width * 2.0 * meter.size.x, meter.size.y), Color("5fbf6f"))
				draw_rect(Rect2(meter.position.x + float(fishing.get("needle", 0.0)) * meter.size.x - 2, meter.position.y - 4, 4, meter.size.y + 8), Color("fff4df"))
				_pixel_frame(meter, Color("7fc8e8"))
				_draw_fit("CLICK IN THE GREEN!", Vector2(334, 396), 292, 8, Color("c9e8f5"), HORIZONTAL_ALIGNMENT_CENTER)
	# Build palette.
	if bool(world_info.get("build", false)):
		var kinds: Array = world_info.get("build_list", [])
		var bar := Rect2(142, 474, 676, 60)
		_draw_pixel_panel(bar, UI_PANEL, UI_GOLD)
		_draw_fit("LMB PLACE  RMB TAKE  Q SWITCH  R ROTATE  B EXIT", Vector2(158, 492), 644, 8, Color("ffe6a1"), HORIZONTAL_ALIGNMENT_CENTER)
		if kinds.is_empty():
			_draw_fit("NOTHING TO PLACE - CRAFT STRUCTURES AT A WORKBENCH", Vector2(158, 518), 644, 8, Color("c4b8dc"), HORIZONTAL_ALIGNMENT_CENTER)
		var selected := str(world_info.get("build_kind", ""))
		var sel_index := maxi(0, kinds.find(selected))
		var start := clampi(sel_index - 2, 0, maxi(0, kinds.size() - 5))
		for i in range(start, mini(kinds.size(), start + 5)):
			var slot := Rect2(158 + (i - start) * 130, 498, 124, 28)
			var kind := str(kinds[i])
			draw_rect(slot, UI_HOVER if kind == selected else UI_SURFACE_ALT)
			if kind == selected: _pixel_frame(slot, Color("ffd46f"))
			draw_rect(Rect2(slot.position + Vector2(6, 8), Vector2(12, 12)), ItemDB.item_color(kind))
			var short_name := ItemDB.item_name(kind).split(" ")[-1] if kind.ends_with("wall") or kind.ends_with("floor") else ItemDB.item_name(kind).split(" ")[0]
			if kind.ends_with("wall") or kind.ends_with("floor"): short_name = ItemDB.item_name(kind).split(" ")[0].substr(0, 1) + "." + short_name
			_draw_fit("%s %d" % [short_name, int(inventory.get(kind, 0))], slot.position + Vector2(22, 19), 94, 11, Color("f3edff"))
		if kinds.size() > 0: _draw_fit(ItemDB.item_name(selected), Vector2(158, 468), 644, 12, Color("fff1a5"), HORIZONTAL_ALIGNMENT_CENTER)
	elif not str(world_info.get("seed", "")).is_empty() and not bool(world_info.get("in_home", false)):
		_draw_fit("T: " + str(world_info.seed), Vector2(16, 178 if not buffs.is_empty() else 156), 260, 9, Color("e4d59d"))

func _draw_journal() -> void:
	var panel := Rect2(106, 32, 748, 476)
	_draw_pixel_panel(panel, UI_PANEL, UI_GOLD)
	var titles := ["", "JOURNAL - QUESTS", "JOURNAL - ACHIEVEMENTS", "JOURNAL - STATS & FRIENDS", "FIELD GUIDE & WORLD TRIALS"]
	_draw_fit(titles[journal_page], Vector2(130, 68), 420, 13, Color("ffe6a1"))
	_draw_fit("J NEXT  %d/4" % journal_page, Vector2(600, 68), 226, 12, Color("c4b8dc"), HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(130, 77, 700, 1), UI_FRAME)
	var y := 96.0
	match journal_page:
		1:
			var quests: Array = journal_data.get("quests", [])
			_draw_fit("QUESTS DONE: %d / 15" % int(journal_data.get("done_count", 0)), Vector2(134, 94), 690, 10, Color("c4b8dc"))
			if quests.is_empty():
				_draw_fit("NO QUESTS - VISIT BRAMBLEWICK, LOOK FOR !", Vector2(134, 140), 690, 9, Color("d9d0eb"))
			for i in mini(quests.size(), 16):
				var quest: Dictionary = quests[i]
				var col := i % 2
				var row := i / 2
				var box := Rect2(130 + col * 354, 104 + row * 48, 346, 44)
				draw_rect(box, UI_SURFACE)
				_pixel_frame(box, Color("9ee2a2") if quest.ready else Color("7863a0"))
				_draw_fit("%s - %s" % [quest.title, quest.giver], box.position + Vector2(10, 16), 226, 10, Color("fff0c0"))
				_draw_fit("READY!" if quest.ready else "%d/%d" % [int(quest.progress), int(quest.count)], box.position + Vector2(242, 16), 94, 10, Color("9ee2a2") if quest.ready else Color("c4b8dc"), HORIZONTAL_ALIGNMENT_RIGHT)
				_draw_fit(str(quest.goal), box.position + Vector2(10, 34), 326, 9, Color("e3d9f6"))
			if quests.size() > 16:
				_draw_fit("+%d MORE ACTIVE QUESTS" % (quests.size() - 16), Vector2(134, 494), 690, 9, Color("c4b8dc"))
		2:
			var list: Array = journal_data.get("achievements", [])
			for i in list.size():
				var entry: Dictionary = list[i]
				var col := i % 2
				var row := i / 2
				var box := Rect2(130 + col * 354, y - 4 + row * 39, 346, 36)
				draw_rect(box, UI_HOVER if entry.done else UI_SURFACE_ALT)
				if entry.done: _pixel_frame(box, Color("ffd46f"))
				_draw_fit(("* " if entry.done else "") + str(entry.title), box.position + Vector2(12, 15), 218, 11, Color("ffe6a1") if entry.done else Color("b3a8cc"))
				_draw_fit("%d/%d" % [int(entry.progress), int(entry.goal)], box.position + Vector2(232, 15), 102, 11, Color("9ee2a2") if entry.done else Color("b3a8cc"), HORIZONTAL_ALIGNMENT_RIGHT)
				_draw_fit(str(entry.desc), box.position + Vector2(12, 29), 322, 10, Color("e3d9f6") if entry.done else Color("8c82a3"))
		3:
			var stats: Array = journal_data.get("stats", [])
			for i in stats.size():
				var col := i % 2
				var row := i / 2
				_draw_fit(str(stats[i][0]), Vector2(134 + col * 232, y + 8 + row * 34), 224, 12, Color("c4b8dc"))
				_draw_fit("%d%s" % [int(stats[i][1]), "%" if stats[i][0] == "MAP EXPLORED" else ""], Vector2(134 + col * 232, y + 24 + row * 34), 224, 12, Color("f3edff"))
			_draw_fit("FRIENDS", Vector2(600, y + 8), 220, 11, Color("ffe6a1"))
			var friends: Array = journal_data.get("friends", [])
			for i in friends.size():
				var friend: Dictionary = friends[i]
				_draw_fit(str(friend.name), Vector2(600, y + 34 + i * 44), 230, 12, Color("f3edff"))
				for h in 10:
					draw_rect(Rect2(600 + h * 14, y + 42 + i * 44, 10, 9), Color("ff577d") if h < int(friend.hearts) else Color("39354f"))
		4:
			_draw_field_guide()

func _draw_field_guide() -> void:
	var collections: Dictionary = journal_data.get("collections", {})
	var fish: Array = journal_data.get("fish", [])
	var landmarks: Array = journal_data.get("landmarks", [])
	var bosses: Array = journal_data.get("bosses", [])
	var weapons: Array = journal_data.get("weapons", [])
	var trials: Array = journal_data.get("trials", [])
	var fish_box := Rect2(130, 94, 342, 144)
	var boss_box := Rect2(484, 94, 342, 144)
	var landmark_box := Rect2(130, 248, 342, 136)
	var weapon_box := Rect2(484, 248, 342, 136)
	var trial_box := Rect2(130, 394, 696, 98)
	var boxes := [
		[fish_box, "FISH - %d/%d" % [int(collections.get("fish_found", 0)), int(collections.get("fish_total", 0))]],
		[boss_box, "BOSS RECORDS"],
		[landmark_box, "LANDMARKS - %d/%d" % [int(collections.get("landmarks_found", 0)), int(collections.get("landmarks_total", 0))]],
		[weapon_box, "ARMORY - %d/%d" % [int(collections.get("weapons_found", 0)), int(collections.get("weapons_total", 0))]],
		[trial_box, "OPTIONAL WORLD TRIALS"],
	]
	for pair in boxes:
		var box: Rect2 = pair[0]
		draw_rect(box, UI_SURFACE_ALT)
		_pixel_frame(box, UI_FRAME)
		_draw_fit(str(pair[1]), box.position + Vector2(10, 16), box.size.x - 20, 10, Color("ffe6a1"))
	for i in mini(fish.size(), 8):
		var fish_entry: Dictionary = fish[i]
		var fish_pos := fish_box.position + Vector2(12 + (i / 4) * 166, 38 + (i % 4) * 21)
		_draw_fit(("%s " % ("*" if fish_entry.found else "-")) + (str(fish_entry.name) if fish_entry.found else "???"), fish_pos, 154, 9, Color("9ee2a2") if fish_entry.found else UI_MUTED)
	for i in mini(bosses.size(), 6):
		var boss_entry: Dictionary = bosses[i]
		_draw_fit(("%s " % ("*" if boss_entry.defeated else "-")) + str(boss_entry.name), boss_box.position + Vector2(12, 35 + i * 16), 314, 8, Color("ff9f91") if boss_entry.defeated else UI_MUTED)
	var landmark_row := 0
	for entry_value in landmarks:
		var landmark: Dictionary = entry_value
		if not bool(landmark.found): continue
		if landmark_row >= 5: break
		_draw_fit("* " + str(landmark.name), landmark_box.position + Vector2(12, 37 + landmark_row * 17), 314, 8, Color("9ee2a2"))
		landmark_row += 1
	if landmark_row == 0:
		_draw_fit("NO LANDMARKS RECORDED", landmark_box.position + Vector2(12, 44), 314, 8, UI_MUTED)
	if landmark_row < int(collections.get("landmarks_found", 0)):
		_draw_fit("+%d MORE IN YOUR ATLAS" % (int(collections.landmarks_found) - landmark_row), landmark_box.position + Vector2(12, 37 + landmark_row * 17), 314, 8, UI_MUTED)
	var weapon_row := 0
	for entry_value in weapons:
		var weapon_entry: Dictionary = entry_value
		if not bool(weapon_entry.unlocked): continue
		if weapon_row >= 5: break
		_draw_fit("* " + str(weapon_entry.name), weapon_box.position + Vector2(12, 37 + weapon_row * 17), 314, 8, Color("d4c3ff"))
		weapon_row += 1
	if weapon_row == 0:
		_draw_fit("FIND BLUEPRINTS AND CRAFT WEAPONS", weapon_box.position + Vector2(12, 45), 314, 8, UI_MUTED)
	if weapon_row < int(collections.get("weapons_found", 0)):
		_draw_fit("+%d MORE IN YOUR ARMORY" % (int(collections.weapons_found) - weapon_row), weapon_box.position + Vector2(12, 37 + weapon_row * 17), 314, 8, UI_MUTED)
	for i in mini(trials.size(), 3):
		var trial: Dictionary = trials[i]
		var col_x := trial_box.position.x + 12 + i * 228
		_draw_fit(("* " if trial.done else "") + str(trial.title), Vector2(col_x, 426), 214, 9, Color("9ee2a2") if trial.done else Color("fff0c0"))
		_draw_fit(str(trial.description), Vector2(col_x, 444), 214, 8, UI_MUTED)
		_draw_fit("COMPLETE" if trial.done else "%d/%d" % [int(trial.progress), int(trial.goal)], Vector2(col_x, 463), 214, 9, Color("9ee2a2") if trial.done else Color("c4b8dc"))

func _world_to_map(point: Vector2) -> Vector2:
	return Vector2(318.0+point.x/WORLD_SIZE.x*324.0,128.0+point.y/WORLD_SIZE.y*264.0)

func _base_world_to_map(point: Vector2) -> Vector2:
	return _world_to_map(point * WORLD_SCALE)

func _draw_heart(pos: Vector2, amount: int, pixel: float) -> void:
	var cells := [Vector2(0, 0), Vector2(1, 0), Vector2(3, 0), Vector2(4, 0), Vector2(0, 1), Vector2(1, 1), Vector2(2, 1), Vector2(3, 1), Vector2(4, 1), Vector2(1, 2), Vector2(2, 2), Vector2(3, 2), Vector2(2, 3)]
	for cell in cells:
		draw_rect(Rect2(pos + cell * pixel, Vector2(pixel, pixel)), Color("39354f"))
		if amount >= 2 or (amount == 1 and cell.x <= 2):
			draw_rect(Rect2(pos + cell * pixel, Vector2(pixel, pixel)), Color("ff577d"))

func _process(delta: float) -> void:
	fx_clock += delta
	banner_timer = maxf(0.0, banner_timer - delta)
	_update_hud_button_visibility()
	queue_redraw()
