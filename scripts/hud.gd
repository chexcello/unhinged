extends Control

const PixelFrameScript := preload("res://scripts/pixel_frame.gd")
const WORLD_SIZE := Vector2(4096,3072)
const WORLD_SCALE := Vector2(4096.0/2880.0,3072.0/1920.0)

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

const ItemDB := preload("res://scripts/item_db.gd")
const Biomes := preload("res://scripts/biomes.gd")
const BIOME_COLORS := {"grassland": Color("4f8a4a"), "forest": Color("2f5f3c"), "mines": Color("7a6a5a"), "caves": Color("3b3550"), "ruins": Color("8a8070"), "gloomfen": Color("44523e")}
const BUFF_LABELS := {"speed": ["SPEED", Color("8be9ad")], "regen": ["REGEN", Color("ff8fb0")], "combat": ["POWER", Color("ffb45d")], "gather": ["GATHER", Color("e7d278")]}
const MAP_PONDS := [
	{"at": Vector2(560, 1180), "r": Vector2(150, 92)},
	{"at": Vector2(2310, 1220), "r": Vector2(180, 112)},
	{"at": Vector2(900, 420), "r": Vector2(104, 72)},
	{"at": Vector2(260, 1220), "r": Vector2(104, 68)},
	{"at": Vector2(940, 1470), "r": Vector2(132, 84)},
	{"at": Vector2(1960, 390), "r": Vector2(126, 76)},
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
var game_over_panel: PanelContainer
var hud_pause_btn: Button
var hud_keys_btn: Button
var main_menu_open := false
var pause_open := false
var keybinds_open := false
var reset_open := false
var reset_context := ""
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

func _build_hud_buttons() -> void:
	hud_pause_btn = _make_pixel_button("II PAUSE", Color("241f3f"), Color("b48cff"), 10, Vector2(122, 30))
	hud_pause_btn.position = Vector2(696, 90)
	hud_pause_btn.pressed.connect(func(): pause_requested.emit())
	add_child(hud_pause_btn)
	hud_keys_btn = _make_pixel_button("? KEYS", Color("241f3f"), Color("83d5bd"), 10, Vector2(122, 30))
	hud_keys_btn.position = Vector2(826, 90)
	hud_keys_btn.pressed.connect(func(): keybinds_requested.emit())
	add_child(hud_keys_btn)

func _update_hud_button_visibility() -> void:
	if not is_instance_valid(hud_pause_btn) or not is_instance_valid(hud_keys_btn): return
	var blocked := main_menu_open or ended or tutorial_open or pause_open or keybinds_open or reset_open or inventory_open or map_open or journal_page > 0 or not current_menu.is_empty() or is_instance_valid(choice_panel) or is_instance_valid(craft_panel)
	hud_pause_btn.visible = not blocked
	hud_keys_btn.visible = not blocked
	var countdown := int(world_info.get("countdown", -1))
	var show_warn := countdown >= 0 and not bool(world_info.get("in_home", false))
	var btn_y := 120.0 if show_warn else 90.0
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
	choice_panel.position = Vector2(160, 78)
	choice_panel.size = Vector2(640, 384)
	choice_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("211d39")
	panel_style.border_color = Color("ad81f5")
	panel_style.set_border_width_all(0)
	panel_style.set_corner_radius_all(0)
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_top = 18.0
	panel_style.content_margin_bottom = 18.0
	choice_panel.add_theme_stylebox_override("panel", panel_style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	choice_panel.add_child(content)
	var title := Label.new()
	title.text = "LEVEL UP!  CHOOSE ONE UPGRADE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 30.0
	title.add_theme_color_override("font_color", Color("e3bdff"))
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 13)
	content.add_child(title)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 292.0
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	for upgrade in options:
		var button := Button.new()
		button.custom_minimum_size = Vector2(185, 292)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var button_style := StyleBoxFlat.new()
		button_style.bg_color = Color("342a55")
		button_style.border_color = upgrade.icon_color
		button_style.set_border_width_all(0)
		button_style.set_corner_radius_all(0)
		button_style.content_margin_left = 12.0
		button_style.content_margin_right = 12.0
		button_style.content_margin_top = 12.0
		button_style.content_margin_bottom = 12.0
		button.add_theme_stylebox_override("normal", button_style)
		var hover_style := button_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = Color("4b3a72")
		button.add_theme_stylebox_override("hover", hover_style)
		button.add_theme_stylebox_override("pressed", hover_style)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card := VBoxContainer.new()
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.offset_left = 14.0
		card.offset_top = 14.0
		card.offset_right = -14.0
		card.offset_bottom = -14.0
		card.add_theme_constant_override("separation", 9)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var heading := Label.new()
		heading.text = upgrade.display_name.to_upper()
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		heading.custom_minimum_size.y = 50.0
		heading.add_theme_font_override("font", pixel_font)
		heading.add_theme_font_size_override("font_size", 13)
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
		description.add_theme_font_size_override("font_size", 11)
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
	craft_panel.position = Vector2(180, 124)
	craft_panel.size = Vector2(600, 316)
	craft_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("211d39")
	style.border_color = Color("d2ae68")
	style.set_border_width_all(0)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	craft_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	craft_panel.add_child(column)
	var title := Label.new()
	title.text = "HOME WORKBENCH  -  SCRAP %d  CRYSTALS %d" % [scrap, crystals]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("ffe6a1"))
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 218)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var craft_rows := VBoxContainer.new()
	craft_rows.add_theme_constant_override("separation", 5)
	scroll.add_child(craft_rows)
	for item in options:
		var button := Button.new()
		button.custom_minimum_size.y = 54.0
		button.disabled = not bool(item.ready)
		var cost_text: String = str(item.recipe) if item.has("recipe") else "%d SCRAP  %d CRYSTALS" % [int(item.scrap), int(item.crystals)]
		button.text = ""
		var row_style := StyleBoxFlat.new()
		row_style.bg_color = Color("342a55")
		row_style.set_border_width_all(0)
		row_style.set_corner_radius_all(0)
		row_style.content_margin_left = 12.0
		row_style.content_margin_right = 12.0
		row_style.content_margin_top = 7.0
		row_style.content_margin_bottom = 7.0
		button.add_theme_stylebox_override("normal",row_style)
		var hover_row := row_style.duplicate() as StyleBoxFlat
		hover_row.bg_color = Color("4a3b78")
		var disabled_row := row_style.duplicate() as StyleBoxFlat
		disabled_row.bg_color = Color("26203c")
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
		row_content.offset_top = 8.0
		row_content.offset_right = -14.0
		row_content.offset_bottom = -8.0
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
	tutorial_panel.position = Vector2(140,48)
	tutorial_panel.size = Vector2(680,444)
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("211d39")
	style.set_border_width_all(0)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	tutorial_panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",6)
	tutorial_panel.add_child(column)
	var title := Label.new()
	title.text = "WELCOME TO GREENHOLLOW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 34
	title.add_theme_font_override("font",pixel_font)
	title.add_theme_font_size_override("font_size",14)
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
	game_over_panel = _make_pixel_panel(Color("19152e"), Color("ff6f8f"), Vector2(480, 248), Vector2(240, 146))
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
	var menu_btn := _make_pixel_button("MAIN MENU", Color("2d264a"), Color("b48cff"), 10, Vector2(0, 32))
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
	close_main_menu()
	close_pause_menu()
	close_keybinds()
	close_reset_confirm()
	main_menu_open = true
	main_menu_panel = Control.new()
	main_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# Subtle dark vignette tint over the live pixel-art world.
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.025, 0.07, 0.56)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.add_child(bg)
	# Center card
	var card := _make_pixel_panel(Color("19152e"), Color("d2ae68"), Vector2(468, 436), Vector2(246, 52))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	# Title logo block
	var logo_box := PanelContainer.new()
	var logo_style := StyleBoxFlat.new()
	logo_style.bg_color = Color("282047")
	logo_style.content_margin_left = 18
	logo_style.content_margin_right = 18
	logo_style.content_margin_top = 14
	logo_style.content_margin_bottom = 14
	logo_box.add_theme_stylebox_override("panel", logo_style)
	var logo_col := VBoxContainer.new()
	logo_col.add_theme_constant_override("separation", 4)
	logo_box.add_child(logo_col)
	logo_col.add_child(_make_label("UNHINGED", 22, Color("ffcf72")))
	logo_col.add_child(_make_label("COZY DAYS. CHAOTIC NIGHTS.", 9, Color("e3bdff")))
	_attach_pixel_frame(logo_box, Color("ad81f5"))
	col.add_child(logo_box)
	if has_save and not summary.is_empty():
		col.add_child(_make_label(summary, 9, Color("8be9ad")))
	else:
		col.add_child(_make_label("GATHER, BUILD, FARM & SURVIVE THE NIGHT", 8, Color("c4b8dc")))
	var play_btn := _make_pixel_button("CONTINUE GAME" if has_save else "PLAY GAME", Color("3e6648"), Color("8be9ad"), 12, Vector2(0, 42))
	play_btn.pressed.connect(func(): play_requested.emit())
	col.add_child(play_btn)
	if has_save:
		var new_btn := _make_pixel_button("NEW GAME", Color("342a55"), Color("ffe6a1"), 11, Vector2(0, 34))
		new_btn.pressed.connect(func(): new_game_requested.emit())
		col.add_child(new_btn)
	var keys_btn := _make_pixel_button("KEYBINDS  [K]", Color("2c2f55"), Color("83d5bd"), 11, Vector2(0, 34))
	keys_btn.pressed.connect(func(): keybinds_requested.emit())
	col.add_child(keys_btn)
	var reset_btn := _make_pixel_button("RESET PROGRESS", Color("4d2336"), Color("ff779b"), 11, Vector2(0, 34))
	reset_btn.disabled = not has_save
	reset_btn.pressed.connect(func(): reset_requested.emit())
	col.add_child(reset_btn)
	col.add_child(_make_label("SAVED LOCALLY PER PLAYER", 7, Color("9c91b4")))
	main_menu_panel.add_child(card)
	add_child(main_menu_panel)
	_update_hud_button_visibility()
	queue_redraw()

func close_main_menu() -> void:
	main_menu_open = false
	if is_instance_valid(main_menu_panel): main_menu_panel.queue_free()
	main_menu_panel = null
	_update_hud_button_visibility()
	queue_redraw()

func show_pause_menu() -> void:
	close_pause_menu()
	pause_open = true
	pause_panel = _make_pixel_panel(Color("19152e"), Color("ad81f5"), Vector2(368, 366), Vector2(296, 87))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	pause_panel.add_child(col)
	col.add_child(_make_label("PAUSED", 16, Color("ffe6a1")))
	col.add_child(_make_label("DAY %d  |  LEVEL %d  |  KILLS %d" % [int(world_info.get("day", 1)), level, kills], 8, Color("c4b8dc")))
	var resume_btn := _make_pixel_button("RESUME  [ESC]", Color("3e6648"), Color("8be9ad"), 12, Vector2(0, 36))
	resume_btn.pressed.connect(func(): resume_requested.emit())
	col.add_child(resume_btn)
	var keys_btn := _make_pixel_button("KEYBINDS  [K]", Color("2c2f55"), Color("83d5bd"), 11, Vector2(0, 34))
	keys_btn.pressed.connect(func(): keybinds_requested.emit())
	col.add_child(keys_btn)
	var save_btn := _make_pixel_button("SAVE GAME", Color("342a55"), Color("ffe6a1"), 11, Vector2(0, 34))
	save_btn.pressed.connect(func(): save_requested.emit())
	col.add_child(save_btn)
	var reset_btn := _make_pixel_button("RESET PROGRESS", Color("4d2336"), Color("ff779b"), 11, Vector2(0, 34))
	reset_btn.pressed.connect(func(): reset_requested.emit())
	col.add_child(reset_btn)
	var menu_btn := _make_pixel_button("MAIN MENU", Color("2d264a"), Color("b48cff"), 11, Vector2(0, 34))
	menu_btn.pressed.connect(func(): main_menu_requested.emit())
	col.add_child(menu_btn)
	add_child(pause_panel)
	_update_hud_button_visibility()
	queue_redraw()

func close_pause_menu() -> void:
	pause_open = false
	if is_instance_valid(pause_panel): pause_panel.queue_free()
	pause_panel = null
	_update_hud_button_visibility()
	queue_redraw()

func show_keybinds() -> void:
	close_keybinds()
	keybinds_open = true
	keybinds_panel = _make_pixel_panel(Color("19152e"), Color("83d5bd"), Vector2(760, 448), Vector2(100, 46))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	keybinds_panel.add_child(col)
	col.add_child(_make_label("KEYBINDS & CONTROLS", 14, Color("ffe6a1")))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)
	var left_groups := [
		["MOVEMENT & COMBAT", [
			["WASD / ARROWS", "MOVE"],
			["SHIFT", "SPRINT"],
			["SPACE", "DASH / RESPAWN"],
			["LEFT CLICK", "ATTACK / FIRE"],
			["Q", "NEXT WEAPON"],
			["1 - 8", "SELECT WEAPON"],
			["R", "RELOAD WEAPON"],
		]],
	]
	var right_groups := [
		["WORLD & MENUS", [
			["RIGHT CLICK", "USE TOOL / FISH"],
			["E", "INTERACT / HARVEST"],
			["F", "EAT FOOD"],
			["T", "CYCLE SEEDS"],
			["B", "BUILD MODE (Q/R/LMB/RMB)"],
			["C", "POCKET CRAFTING"],
			["I / M / J", "BAG / MAP / JOURNAL"],
			["K / ESC", "KEYBINDS / PAUSE"],
		]],
	]
	for group_list in [left_groups, right_groups]:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 4)
		cols.add_child(box)
		for g in group_list:
			box.add_child(_make_label(str(g[0]), 10, Color("83d5bd"), HORIZONTAL_ALIGNMENT_LEFT))
			for pair in g[1]:
				var row_panel := PanelContainer.new()
				var rs := StyleBoxFlat.new()
				rs.bg_color = Color("2a2346")
				rs.content_margin_left = 12
				rs.content_margin_right = 12
				rs.content_margin_top = 7
				rs.content_margin_bottom = 7
				row_panel.add_theme_stylebox_override("panel", rs)
				var hb := HBoxContainer.new()
				hb.add_theme_constant_override("separation", 8)
				var k_lbl := _make_label(str(pair[0]), 9, Color("ffe6a1"), HORIZONTAL_ALIGNMENT_LEFT)
				k_lbl.custom_minimum_size.x = 146
				k_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
				hb.add_child(k_lbl)
				var d_lbl := _make_label(str(pair[1]), 8, Color("eee6ff"), HORIZONTAL_ALIGNMENT_RIGHT)
				d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(d_lbl)
				row_panel.add_child(hb)
				_attach_pixel_frame(row_panel, Color("5a4b82"))
				box.add_child(row_panel)
	var close_btn := _make_pixel_button("CLOSE  [ESC / K]", Color("342a55"), Color("83d5bd"), 11, Vector2(0, 36))
	close_btn.pressed.connect(func(): close_keybinds(true))
	col.add_child(close_btn)
	add_child(keybinds_panel)
	_update_hud_button_visibility()
	queue_redraw()

func close_keybinds(emit: bool = false) -> void:
	var was_open := keybinds_open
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
	reset_panel = _make_pixel_panel(Color("21152b"), Color("ff6f8f"), Vector2(480, 232), Vector2(240, 154))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	reset_panel.add_child(col)
	col.add_child(_make_label("RESET ALL PROGRESS?", 13, Color("ff779b")))
	col.add_child(_make_label("THIS ERASES YOUR SAVED WORLD, ITEMS, UPGRADES, AND QUESTS PERMANENTLY.", 9, Color("f2e6ff")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var yes_btn := _make_pixel_button("YES, ERASE ALL", Color("7a263e"), Color("ff8fa8"), 10, Vector2(0, 38))
	yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes_btn.pressed.connect(func():
		close_reset_confirm()
		on_confirm.call()
	)
	var no_btn := _make_pixel_button("CANCEL", Color("342a55"), Color("8be9ad"), 10, Vector2(0, 38))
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

func _make_pixel_panel(bg: Color, border: Color, panel_size: Vector2, pos: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	panel.size = panel_size
	panel.custom_minimum_size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_border_width_all(0)
	style.set_corner_radius_all(0)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	_attach_pixel_frame(panel, border)
	return panel

func _make_pixel_button(text: String, bg: Color, accent: Color, font_size: int = 10, min_size: Vector2 = Vector2(0, 36)) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", pixel_font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("fff4df"))
	button.add_theme_color_override("font_hover_color", Color("ffffff"))
	button.add_theme_color_override("font_pressed_color", Color("ffe6a1"))
	button.add_theme_color_override("font_disabled_color", Color("7a7091"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(0)
	normal.set_border_width_all(0)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.18)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.18)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("231e36")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_attach_pixel_frame(button, accent)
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
	label.add_theme_font_size_override("font_size", font_size)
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
	menu_panel.position = Vector2(150, 58)
	menu_panel.size = Vector2(660, 424)
	menu_panel.custom_minimum_size = Vector2(660, 424)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color("211d39")
	style.set_border_width_all(0)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	menu_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	menu_panel.add_child(column)
	column.add_child(_make_label(title, 12, Color("ffe6a1")))
	if not body.is_empty(): column.add_child(_make_label(body, 8, Color("d9d0eb")))
	var scroll := ScrollContainer.new()
	scroll.name = "Rows"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for row in rows:
		var ready := bool(row.get("ready", true))
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row_style := StyleBoxFlat.new()
		row_style.bg_color = Color("342a55") if ready else Color("29233f")
		row_style.set_border_width_all(0)
		var hover_style := row_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = Color("4a3b78") if ready else Color("29233f")
		button.add_theme_stylebox_override("normal", row_style)
		button.add_theme_stylebox_override("hover", hover_style)
		button.add_theme_stylebox_override("pressed", hover_style)
		button.add_theme_stylebox_override("disabled", row_style)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.disabled = not ready
		var content := VBoxContainer.new()
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 14.0
		content.offset_right = -14.0
		content.offset_top = 7.0
		content.offset_bottom = -7.0
		content.add_theme_constant_override("separation", 2)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag := str(row.get("tag", ""))
		content.add_child(_make_label(str(row.get("name", "")) + ("   [" + tag + "]" if not tag.is_empty() else ""), 8, Color("fff0c0") if ready else Color("9c91b4"), HORIZONTAL_ALIGNMENT_LEFT))
		var detail := str(row.get("detail", ""))
		if not detail.is_empty(): content.add_child(_make_label(detail, 7, Color("e3d9f6") if ready else Color("8c82a3"), HORIZONTAL_ALIGNMENT_LEFT))
		button.add_child(content)
		var row_id := str(row.get("id", ""))
		var menu := menu_id
		button.pressed.connect(func(): menu_selected.emit(menu, row_id))
		_attach_pixel_frame(button, Color("a88bd4") if ready else Color("5a4f74"))
		list.add_child(button)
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
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.02,0.06,0.82))
		_draw_inventory()
		return
	if map_open:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.02,0.06,0.82))
		_draw_map()
		return
	# Pixel-aligned HUD panels use crisp solid beveled borders and generous text padding.
	draw_rect(Rect2(12, 12, 286, 62), Color("17152b"))
	_pixel_frame(Rect2(12, 12, 286, 62), Color("76649c"))
	var total_hearts := mini(int(ceil(float(max_health) / 2.0)), 10)
	for i in total_hearts:
		var row := i / 5
		var col := i % 5
		var hx := 23.0 + col * 18.0
		var hy := (20.0 + row * 12.0) if total_hearts > 5 else 24.0
		_draw_heart(Vector2(hx, hy), clampi(health - i * 2, 0, 2), 2.5 if total_hearts > 5 else 3.0)
	_draw_fit("HP %.1f/%.1f" % [float(health)/2.0,float(max_health)/2.0], Vector2(138, 38), 148, 10, Color("ffe0eb"), HORIZONTAL_ALIGNMENT_RIGHT)
	var stamina_box := Rect2(86, 49, 156, 10)
	draw_rect(stamina_box, Color("373249"))
	var stamina_color := Color("8be9ad") if dash_ready else (Color("e7d278") if stamina >= UnhingedPlayer.DASH_STAMINA_COST else Color("ed7187"))
	draw_rect(Rect2(stamina_box.position, Vector2(stamina_box.size.x * stamina / maxf(max_stamina,1.0), stamina_box.size.y)), stamina_color)
	_pixel_frame(stamina_box.grow(2), Color("514670"))
	_draw_fit("DASH",Vector2(24,59),56,8,stamina_color)
	_draw_fit("%d%%" % roundi(stamina / maxf(max_stamina,1.0) * 100.0),Vector2(248,59),40,8,stamina_color,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(12, 78, 300, 58), Color("17152b"))
	_pixel_frame(Rect2(12, 78, 300, 58), Color("76649c"))
	_draw_fit("%s [%d/%d]" % [weapon_name, weapon_number, weapon_total], Vector2(24, 99), 276, 12, Color("e9defe"))
	_draw_fit(ammo_text + "  Q NEXT", Vector2(24, 122), 276, 10, Color("ffe681"))
	_draw_weather()
	_draw_world_panel()
	var bar := Rect2(330, 14, 350, 14)
	draw_rect(bar, Color("2a2541"))
	var ratio := clampf(float(level_xp) / maxf(1.0, float(next_level_xp)), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color("a67aff"))
	if ratio > 0.02:
		draw_rect(Rect2(bar.position + Vector2(3, 3), Vector2(maxf(0.0, bar.size.x * ratio - 6), 2)), Color("d3baff"))
	_pixel_frame(bar, Color("9a84c0"))
	_draw_fit("LEVEL %d   XP %d / %d" % [level, level_xp, next_level_xp], Vector2(332, 48), 346, 10, Color("e6ddf6"), HORIZONTAL_ALIGNMENT_CENTER)
	if not wave_message.is_empty():
		var toast := Rect2(170, 486, 620, 32)
		draw_rect(toast, Color("17152b"))
		_pixel_frame(toast, Color("b48cff"))
		_draw_fit(wave_message.replace("·", "-").to_upper(), Vector2(toast.position.x + 12, toast.position.y + 21), toast.size.x - 24, 11, Color("ffe9a1"), HORIZONTAL_ALIGNMENT_CENTER)
	if not nearby_treasure.is_empty():
		var prompt_box := Rect2(226, 442, 508, 30)
		draw_rect(prompt_box, Color("17152b"))
		_pixel_frame(prompt_box, Color("ffd46f"))
		_draw_fit(nearby_treasure.to_upper(), Vector2(prompt_box.position.x + 12, prompt_box.position.y + 20), prompt_box.size.x - 24, 8, Color("fff1a5"), HORIZONTAL_ALIGNMENT_CENTER)
	_draw_status_extras()
	if journal_page > 0:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.02,0.06,0.82))
		_draw_journal()
	if banner_timer > 0.0 and not banner_title.is_empty():
		var alpha := clampf(banner_timer / 0.5, 0.0, 1.0)
		var banner := Rect2(166, 148, 628, 70)
		draw_rect(banner, Color(0.09, 0.08, 0.17, 0.92 * alpha))
		_pixel_frame(banner, Color(1.0, 0.83, 0.43, alpha))
		_draw_fit(banner_title, Vector2(182, 182), 596, 14, Color(1.0, 0.9, 0.63, alpha), HORIZONTAL_ALIGNMENT_CENTER)
		_draw_fit(banner_sub, Vector2(182, 206), 596, 9, Color(0.9, 0.86, 1.0, alpha), HORIZONTAL_ALIGNMENT_CENTER)
	var show_crosshair := not (ended or pause_open or keybinds_open or reset_open or tutorial_open or not current_menu.is_empty() or is_instance_valid(choice_panel) or is_instance_valid(craft_panel) or journal_page > 0)
	if show_crosshair:
		var mouse := get_viewport().get_mouse_position()
		for segment in [Rect2(mouse + Vector2(-10, -2), Vector2(5, 4)), Rect2(mouse + Vector2(5, -2), Vector2(5, 4)), Rect2(mouse + Vector2(-2, -10), Vector2(4, 5)), Rect2(mouse + Vector2(-2, 5), Vector2(4, 5))]:
			draw_rect(segment, Color("120f20"))
			draw_rect(segment.grow(-1), Color("fff6cf"))
	if ended:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.035, 0.025, 0.07, 0.72))
	if tutorial_open or pause_open or keybinds_open or reset_open:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.025, 0.02, 0.06, 0.72))

func _pixel_frame(rect: Rect2, color: Color) -> void:
	var x := int(rect.position.x)
	var y := int(rect.position.y)
	var w := int(rect.size.x)
	var h := int(rect.size.y)
	if w < 8 or h < 8: return
	var b := 1
	var t := 2
	var outer := Color(0.07, 0.06, 0.12, color.a)
	# Sleek solid retro pixel frame (3px total) with 1px dark outer trim and corner highlights.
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
	draw_rect(Rect2(x + b, y + b, 2, 2), hi)
	draw_rect(Rect2(x + w - b - 2, y + h - b - 2, 2, 2), color.darkened(0.35))

func _draw_fit(text: String, pos: Vector2, width: float, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var fitted_size := maxi(1, font_size)
	while fitted_size > 1 and pixel_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted_size).x > width:
		fitted_size -= 1
	draw_string(pixel_font, pos, text, alignment, width, fitted_size, color)

func _attach_pixel_frame(target: Control, color: Color) -> void:
	var frame := Control.new()
	frame.set_script(PixelFrameScript)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.call("set_color", color)
	target.add_child(frame)

func _draw_inventory() -> void:
	var panel := Rect2(60,40,840,460)
	draw_rect(panel,Color("211d39"))
	_pixel_frame(panel,Color("d2ae68"))
	_draw_fit("BACKPACK",Vector2(84,74),300,14,Color("ffe6a1"))
	_draw_fit("I TO CLOSE",Vector2(300,74),330,12,Color("c4b8dc"),HORIZONTAL_ALIGNMENT_RIGHT)
	var ids := ItemDB.sorted_ids(inventory)
	var index := 0
	for id in ids:
		if index >= 32: break
		var col := index % 2
		var row := index / 2
		var box := Rect2(80 + col * 288, 88 + row * 24.5, 282, 22)
		draw_rect(box, Color("342a55"))
		draw_rect(Rect2(box.position + Vector2(5,5), Vector2(12,12)), ItemDB.item_color(id))
		_draw_fit(ItemDB.item_name(id), box.position + Vector2(24,17), 196, 12, Color("f3edff"))
		_draw_fit("%d" % int(inventory[id]), box.position + Vector2(212,17), 62, 12, Color("ffe6a1"), HORIZONTAL_ALIGNMENT_RIGHT)
		index += 1
	if ids.size() > 32: _draw_fit("+%d MORE IN STORAGE ORDER" % (ids.size() - 32), Vector2(80, 490), 560, 12, Color("c4b8dc"))
	# Equipment column
	var gear := Rect2(660, 88, 224, 396)
	draw_rect(gear, Color("2a2448"))
	_pixel_frame(gear, Color("7863a0"))
	_draw_fit("EQUIPMENT", Vector2(676, 112), 192, 12, Color("ffe6a1"))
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
	for r in 48:
		for c in 64:
			biome_grid.append(Biomes.biome_at(Vector2((c + 0.5) / 64.0 * WORLD_SIZE.x, (r + 0.5) / 48.0 * WORLD_SIZE.y)))

func _draw_map() -> void:
	_ensure_biome_grid()
	var panel := Rect2(150,28,660,484)
	draw_rect(panel,Color("211d39"))
	_pixel_frame(panel,Color("83d5bd"))
	_draw_fit("WORLD MAP - HOVER A MARKER",Vector2(170,56),400,12,Color("e5ffda"))
	var explored: PackedByteArray = map_data.get("explored", PackedByteArray())
	var ratio := 0.0
	if explored.size() > 0: ratio = float(explored.count(1)) / float(explored.size())
	_draw_fit("EXPLORED %d%%" % int(ratio * 100.0),Vector2(560,56),230,12,Color("c4b8dc"),HORIZONTAL_ALIGNMENT_RIGHT)
	var map_rect := Rect2(170,68,620,400)
	draw_rect(map_rect,Color("12101f"))
	var cw := map_rect.size.x / 64.0
	var ch := map_rect.size.y / 48.0
	for r in 48:
		for c in 64:
			var index := r * 64 + c
			var seen := explored.size() == 0 or explored[index] == 1
			if not seen: continue
			draw_rect(Rect2(map_rect.position + Vector2(c * cw, r * ch), Vector2(cw + 0.6, ch + 0.6)), BIOME_COLORS.get(biome_grid[index], Color("4f8a4a")))
	for x in range(0, 620, 4):
		var world_x := float(x) / 620.0 * WORLD_SIZE.x
		var ry := Biomes.river_y(world_x / WORLD_SCALE.x) * WORLD_SCALE.y
		var at := _map_point(Vector2(world_x, ry), map_rect)
		var c := int(world_x / WORLD_SIZE.x * 64.0)
		var r := clampi(int(ry / WORLD_SIZE.y * 48.0), 0, 47)
		if explored.size() == 0 or explored[r * 64 + c] == 1: draw_rect(Rect2(at - Vector2(0, 2), Vector2(4, 5)), Color("2e86b2"))
	for pond in MAP_PONDS:
		var wp: Vector2 = pond.at * WORLD_SCALE
		var c := clampi(int(wp.x / WORLD_SIZE.x * 64.0), 0, 63)
		var r := clampi(int(wp.y / WORLD_SIZE.y * 48.0), 0, 47)
		if explored.size() > 0 and explored[r * 64 + c] == 0: continue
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
		draw_rect(Rect2(at-Vector2(3,3),Vector2(7,7)),Color("17152b"))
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
	draw_rect(Rect2(player_at-Vector2(4,4),Vector2(8,8)),Color("17152b"))
	draw_rect(Rect2(player_at-Vector2(3,3),Vector2(6,6)),Color("fff4df") if int(fx_clock * 4.0) % 2 == 0 else Color("ffe681"))
	var legend := [["HOME", Color("ffcf72")], ["YOU", Color("fff4df")], ["CACHE", Color("e69cff")], ["LAIR", Color("ff6f6f")], ["PLACE", Color("ffe6a1")]]
	for i in legend.size():
		var lx := 176.0 + i * 124.0
		draw_rect(Rect2(lx, 480, 9, 9), legend[i][1])
		_draw_fit(str(legend[i][0]), Vector2(lx + 14, 491), 104, 12, Color("e7e0f3"))

func _map_point(world: Vector2, rect: Rect2) -> Vector2:
	return rect.position + Vector2(world.x / WORLD_SIZE.x * rect.size.x, world.y / WORLD_SIZE.y * rect.size.y)

func _draw_world_panel() -> void:
	if world_info.is_empty(): return
	var panel := Rect2(696, 12, 252, 74)
	draw_rect(panel, Color("17152b"))
	var night := bool(world_info.get("night", false))
	_pixel_frame(panel, Color("b0667a") if world_info.get("night_kind", "") == "blood" and night else Color("76649c"))
	_draw_fit("DAY %d %s" % [int(world_info.get("day", 1)), str(world_info.get("season", ""))], Vector2(708, 34), 156, 12, Color("ffcf72"))
	_draw_fit(str(world_info.get("clock", "")), Vector2(864, 34), 72, 12, Color("c9d4ff") if night else Color("fff1a5"), HORIZONTAL_ALIGNMENT_RIGHT)
	var weather := str(world_info.get("weather", "clear")).to_upper()
	_draw_fit(("NIGHT " if night else "DAY ") + weather, Vector2(708, 54), 130, 12, Color("e9defe"))
	_draw_fit("%dc" % int(world_info.get("coins", 0)), Vector2(836, 54), 100, 12, Color("ffd46f"), HORIZONTAL_ALIGNMENT_RIGHT)
	var danger := int(world_info.get("danger", 0))
	var biome := str(world_info.get("biome", ""))
	var colors := [Color("9ee2a2"), Color("e4d59d"), Color("ffb45d"), Color("ff6f8f")]
	_draw_fit(biome + ("" if danger < 2 else (" !" if danger == 2 else " !!")), Vector2(708, 74), 228, 12, colors[clampi(danger, 0, 3)])
	var countdown := int(world_info.get("countdown", -1))
	if countdown >= 0 and not bool(world_info.get("in_home", false)):
		var warn := Rect2(696, 90, 252, 26)
		draw_rect(warn, Color("3a1f33"))
		_pixel_frame(warn, Color("ff8a6f") if countdown % 2 == 0 else Color("b0667a"))
		_draw_fit("NIGHT IN %ds" % countdown, Vector2(708, 108), 228, 12, Color("ffcf9a"), HORIZONTAL_ALIGNMENT_CENTER)

func _draw_weather() -> void:
	if world_info.is_empty() or bool(world_info.get("in_home", false)): return
	var weather := str(world_info.get("weather", "clear"))
	if weather == "clear": return
	for i in 90:
		var x := fposmod(i * 97.0 + fx_clock * (40.0 if weather == "snow" else 120.0), 980.0) - 10.0
		var y := fposmod(i * 61.0 + fx_clock * (60.0 if weather == "snow" else 520.0), 560.0) - 10.0
		if weather == "rain": draw_rect(Rect2(x, y, 2, 10), Color(0.7, 0.8, 1.0, 0.35))
		else: draw_rect(Rect2(x + sin(fx_clock + i) * 6.0, y, 3, 3), Color(1, 1, 1, 0.7))

func _draw_status_extras() -> void:
	if world_info.is_empty(): return
	# Active food buffs (positioned cleanly below the weapon panel).
	var buffs: Dictionary = world_info.get("buffs", {})
	var x := 12.0
	for buff in buffs.keys():
		var info: Array = BUFF_LABELS.get(buff, [str(buff).to_upper(), Color.WHITE])
		var box := Rect2(x, 140, 108, 26)
		draw_rect(box, Color("17152b"))
		_pixel_frame(box, info[1])
		_draw_fit("%s %d" % [info[0], int(buffs[buff])], Vector2(x + 10, 158), 88, 11, info[1])
		x += 112.0
	# Boss health bar.
	var boss: Dictionary = world_info.get("boss", {})
	if not boss.is_empty():
		var panel := Rect2(322, 54, 366, 46)
		draw_rect(panel, Color("17152b"))
		_pixel_frame(panel, Color("ffcf72"))
		var bar := Rect2(332, 78, 346, 14)
		draw_rect(bar, Color("3a2238"))
		var fill := clampf(float(boss.hp) / maxf(1.0, float(boss.max)), 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), Color("ff577d") if int(boss.phase) != 2 else Color("ff9a3c"))
		_pixel_frame(bar, Color("8a5568"))
		var label := str(boss.name) + ("   PHASE %d" % int(boss.phase) if int(boss.phase) > 0 else "")
		_draw_fit(label, Vector2(332, 72), 346, 11, Color("ffe6a1"), HORIZONTAL_ALIGNMENT_CENTER)
	# Fishing minigame.
	var fishing: Dictionary = world_info.get("fishing", {})
	if not fishing.is_empty():
		var box := Rect2(320, 376, 320, 56)
		draw_rect(box, Color("17152b"))
		_pixel_frame(box, Color("7fc8e8"))
		match str(fishing.get("state", "")):
			"wait":
				_draw_fit("WAITING FOR A BITE" + ".".repeat(int(fx_clock * 2.0) % 4), Vector2(334, 410), 292, 11, Color("c9e8f5"), HORIZONTAL_ALIGNMENT_CENTER)
			"bite":
				_draw_fit("!! BITE - CLICK !!", Vector2(334, 412), 292, 12, Color("ffe27a") if int(fx_clock * 8.0) % 2 == 0 else Color("ff8a6f"), HORIZONTAL_ALIGNMENT_CENTER)
			"reel":
				var meter := Rect2(336, 404, 288, 16)
				draw_rect(meter, Color("2a2541"))
				var zone := float(fishing.get("zone", 0.5))
				var width := 0.13
				draw_rect(Rect2(meter.position.x + (zone - width) * meter.size.x, meter.position.y, width * 2.0 * meter.size.x, meter.size.y), Color("5fbf6f"))
				draw_rect(Rect2(meter.position.x + float(fishing.get("needle", 0.0)) * meter.size.x - 2, meter.position.y - 4, 4, meter.size.y + 8), Color("fff4df"))
				_pixel_frame(meter, Color("7fc8e8"))
				_draw_fit("CLICK IN THE GREEN!", Vector2(334, 396), 292, 8, Color("c9e8f5"), HORIZONTAL_ALIGNMENT_CENTER)
	# Build palette.
	if bool(world_info.get("build", false)):
		var kinds: Array = world_info.get("build_list", [])
		var bar := Rect2(142, 474, 676, 60)
		draw_rect(bar, Color("17152b"))
		_pixel_frame(bar, Color("ffe6a1"))
		_draw_fit("LMB PLACE  RMB TAKE  Q SWITCH  R ROTATE  B EXIT", Vector2(158, 492), 644, 8, Color("ffe6a1"), HORIZONTAL_ALIGNMENT_CENTER)
		if kinds.is_empty():
			_draw_fit("NOTHING TO PLACE - CRAFT STRUCTURES AT A WORKBENCH", Vector2(158, 518), 644, 8, Color("c4b8dc"), HORIZONTAL_ALIGNMENT_CENTER)
		var selected := str(world_info.get("build_kind", ""))
		var sel_index := maxi(0, kinds.find(selected))
		var start := clampi(sel_index - 2, 0, maxi(0, kinds.size() - 5))
		for i in range(start, mini(kinds.size(), start + 5)):
			var slot := Rect2(158 + (i - start) * 130, 498, 124, 28)
			var kind := str(kinds[i])
			draw_rect(slot, Color("4a3b78") if kind == selected else Color("2a2448"))
			if kind == selected: _pixel_frame(slot, Color("ffd46f"))
			draw_rect(Rect2(slot.position + Vector2(6, 8), Vector2(12, 12)), ItemDB.item_color(kind))
			var short_name := ItemDB.item_name(kind).split(" ")[-1] if kind.ends_with("wall") or kind.ends_with("floor") else ItemDB.item_name(kind).split(" ")[0]
			if kind.ends_with("wall") or kind.ends_with("floor"): short_name = ItemDB.item_name(kind).split(" ")[0].substr(0, 1) + "." + short_name
			_draw_fit("%s %d" % [short_name, int(inventory.get(kind, 0))], slot.position + Vector2(22, 19), 94, 11, Color("f3edff"))
		if kinds.size() > 0: _draw_fit(ItemDB.item_name(selected), Vector2(158, 468), 644, 12, Color("fff1a5"), HORIZONTAL_ALIGNMENT_CENTER)
	elif not str(world_info.get("seed", "")).is_empty() and not bool(world_info.get("in_home", false)):
		_draw_fit("T: " + str(world_info.seed), Vector2(16, 184 if not buffs.is_empty() else 156), 300, 12, Color("e4d59d"))

func _draw_journal() -> void:
	var panel := Rect2(106, 32, 748, 476)
	draw_rect(panel, Color("211d39"))
	_pixel_frame(panel, Color("d2ae68"))
	var titles := ["", "JOURNAL - QUESTS", "JOURNAL - ACHIEVEMENTS", "JOURNAL - STATS & FRIENDS"]
	_draw_fit(titles[journal_page], Vector2(130, 68), 420, 13, Color("ffe6a1"))
	_draw_fit("J NEXT  %d/3" % journal_page, Vector2(600, 68), 226, 12, Color("c4b8dc"), HORIZONTAL_ALIGNMENT_RIGHT)
	var y := 96.0
	match journal_page:
		1:
			var quests: Array = journal_data.get("quests", [])
			if quests.is_empty():
				_draw_fit("NO QUESTS - VISIT BRAMBLEWICK, LOOK FOR !", Vector2(134, y + 10), 690, 9, Color("d9d0eb"))
			for quest in quests:
				var box := Rect2(130, y, 700, 50)
				draw_rect(box, Color("342a55"))
				_pixel_frame(box, Color("9ee2a2") if quest.ready else Color("7863a0"))
				_draw_fit("%s - %s" % [quest.title, quest.giver], box.position + Vector2(14, 20), 548, 12, Color("fff0c0"))
				_draw_fit("READY!" if quest.ready else "%d/%d" % [int(quest.progress), int(quest.count)], box.position + Vector2(562, 20), 124, 12, Color("9ee2a2") if quest.ready else Color("c4b8dc"), HORIZONTAL_ALIGNMENT_RIGHT)
				_draw_fit(str(quest.goal), box.position + Vector2(14, 39), 672, 12, Color("e3d9f6"))
				y += 56.0
			_draw_fit("QUESTS DONE: %d / 15" % int(journal_data.get("done_count", 0)), Vector2(134, 484), 690, 12, Color("c4b8dc"))
		2:
			var list: Array = journal_data.get("achievements", [])
			for i in list.size():
				var entry: Dictionary = list[i]
				var col := i % 2
				var row := i / 2
				var box := Rect2(130 + col * 354, y - 4 + row * 39, 346, 36)
				draw_rect(box, Color("3d3466") if entry.done else Color("2a2448"))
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
