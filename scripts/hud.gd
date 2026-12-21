extends Control

const PixelFrameScript := preload("res://scripts/pixel_frame.gd")
const WORLD_SIZE := Vector2(4096,3072)
const WORLD_SCALE := Vector2(4096.0/2880.0,3072.0/1920.0)

signal upgrade_selected(upgrade: UpgradeData)
signal craft_selected(weapon_id: StringName)
signal tutorial_closed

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

func bind_player(target: UnhingedPlayer) -> void:
	player = target
	player.health_changed.connect(_on_health_changed)
	player.ammo_changed.connect(_on_ammo_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	player.stamina_changed.connect(_on_stamina_changed)
	_on_health_changed(target.health, target.max_health)
	_on_stamina_changed(target.stamina, target.max_stamina, target.stamina >= 35.0)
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
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 14.0
	panel_style.content_margin_bottom = 14.0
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
	title.add_theme_font_size_override("font_size", 16)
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
		var card := VBoxContainer.new()
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.offset_left = 10.0
		card.offset_top = 10.0
		card.offset_right = -10.0
		card.offset_bottom = -10.0
		card.add_theme_constant_override("separation", 9)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var heading := Label.new()
		heading.text = upgrade.display_name.to_upper()
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		heading.custom_minimum_size.y = 50.0
		heading.add_theme_font_override("font", pixel_font)
		heading.add_theme_font_size_override("font_size", 16)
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
		description.add_theme_font_size_override("font_size", 16)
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

func _pick_upgrade(upgrade: UpgradeData) -> void:
	upgrade_selected.emit(upgrade)
	if is_instance_valid(choice_panel): choice_panel.queue_free()
	choice_panel = null

func close_upgrade_choices() -> void:
	if is_instance_valid(choice_panel): choice_panel.queue_free()
	choice_panel = null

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
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	craft_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	craft_panel.add_child(column)
	var title := Label.new()
	title.text = "HOME WORKBENCH  -  SCRAP %d  CRYSTALS %d" % [scrap, crystals]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 13)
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
		button.custom_minimum_size.y = 50.0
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
		button.add_theme_stylebox_override("hover",row_style)
		button.add_theme_stylebox_override("disabled",row_style)
		button.add_theme_font_override("font", pixel_font)
		button.add_theme_font_size_override("font_size", 8)
		button.add_theme_color_override("font_color", Color("f4edff"))
		button.add_theme_color_override("font_disabled_color", Color("c1b6d6"))
		var row_content := VBoxContainer.new()
		row_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_content.offset_left = 10.0
		row_content.offset_top = 5.0
		row_content.offset_right = -10.0
		row_content.offset_bottom = -5.0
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

func close_craft_choices() -> void:
	if is_instance_valid(craft_panel): craft_panel.queue_free()
	craft_panel = null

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
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	tutorial_panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",6)
	tutorial_panel.add_child(column)
	var title := Label.new()
	title.text = "WELCOME TO GREENHOLLOW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 34
	title.add_theme_font_override("font",pixel_font)
	title.add_theme_font_size_override("font_size",18)
	title.add_theme_color_override("font_color",Color("ffe6a1"))
	column.add_child(title)
	var intro := Label.new()
	intro.text = "Gather, make a home, and get ready before nightfall. Your progress saves as you play."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size.y = 40
	intro.add_theme_font_override("font",pixel_font)
	intro.add_theme_font_size_override("font_size",10)
	intro.add_theme_color_override("font_color",Color("d9d0eb"))
	column.add_child(intro)
	for line in ["WASD  MOVE     |     LEFT CLICK  PUNCH, GATHER, OR ATTACK", "E  USE THE NEARBY DOOR, BED, BENCH, COOKER, CROP, OR WATER", "SHIFT  RUN AND SPACE  DASH - BOTH SPEND STAMINA; RELEASE TO REFILL", "I  INVENTORY     |     M  WORLD MAP     |     Q  NEXT WEAPON", "F  EAT COOKED FOOD     |     R  RELOAD RANGED WEAPONS", "Punch trees for wood and rocks for stone. Craft at the home workbench."]:
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.y = 34
		label.add_theme_font_override("font",pixel_font)
		label.add_theme_font_size_override("font_size",10)
		label.add_theme_color_override("font_color",Color("f2ecff"))
		column.add_child(label)
	var accept := Button.new()
	accept.text = "GOT IT - LET'S GO"
	accept.custom_minimum_size.y = 38
	accept.add_theme_font_override("font",pixel_font)
	accept.add_theme_font_size_override("font_size",12)
	accept.pressed.connect(_close_tutorial)
	column.add_child(accept)
	_attach_pixel_frame(tutorial_panel,Color("d2ae68"))
	add_child(tutorial_panel)

func _close_tutorial() -> void:
	tutorial_open = false
	if is_instance_valid(tutorial_panel): tutorial_panel.queue_free()
	tutorial_panel = null
	tutorial_closed.emit()

func show_game_over(kill_count: int, experience: int) -> void:
	ended = true
	kills = kill_count
	xp_total = experience
	queue_redraw()

func _draw() -> void:
	if inventory_open:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.02,0.06,0.82))
		_draw_inventory()
		return
	if map_open:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.02,0.06,0.82))
		_draw_map()
		return
	# Pixel-aligned HUD panels use square corners and the bundled BMFont at integer scales.
	draw_rect(Rect2(12, 12, 270, 56), Color("17152b"))
	_pixel_frame(Rect2(12, 12, 270, 56), Color("76649c"))
	for i in mini(int(ceil(float(max_health) / 2.0)), 6):
		var x := 21.0 + i * 18.0
		_draw_heart(Vector2(x, 22), clampi(health - i * 2, 0, 2), 3.0)
	_draw_fit("HP %.1f/%.1f" % [float(health)/2.0,float(max_health)/2.0], Vector2(145, 39), 126, 12, Color("ffe0eb"))
	var stamina_box := Rect2(86, 44, 142, 8)
	draw_rect(stamina_box, Color("373249"))
	var stamina_color := Color("8be9ad") if dash_ready else (Color("e7d278") if stamina >= 35.0 else Color("ed7187"))
	draw_rect(Rect2(stamina_box.position, Vector2(stamina_box.size.x * stamina / maxf(max_stamina,1.0), stamina_box.size.y)), stamina_color)
	_draw_fit("RUN/DASH",Vector2(20,56),64,7,stamina_color)
	_draw_fit("%d%%" % roundi(stamina / maxf(max_stamina,1.0) * 100.0),Vector2(234,56),38,7,stamina_color,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(12, 68, 300, 58), Color("17152b"))
	_pixel_frame(Rect2(12, 68, 300, 58), Color("76649c"))
	_draw_fit("%s [%d/%d]" % [weapon_name, weapon_number, weapon_total], Vector2(22, 88), 280, 14, Color("e9defe"))
	_draw_fit(ammo_text + "  Q NEXT", Vector2(22, 113), 280, 12, Color("ffe681"))
	var right_panel := Rect2(798, 12, 150, 48)
	draw_rect(right_panel, Color("17152b"))
	_pixel_frame(right_panel, Color("76649c"))
	_draw_fit("CYCLE %02d" % wave, Vector2(808, 32), 132, 12, Color("ffcf72"))
	_draw_fit("K%02d  XP%03d" % [kills, xp_total], Vector2(808, 52), 132, 12, Color("f2dfff"))
	var bar := Rect2(330, 13, 438, 9)
	draw_rect(bar, Color("2a2541"))
	var ratio := clampf(float(level_xp) / maxf(1.0, float(next_level_xp)), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color("a67aff"))
	_pixel_frame(bar, Color("9a84c0"))
	_draw_fit("LEVEL %d   XP %d / %d" % [level, level_xp, next_level_xp], Vector2(332, 43), 438, 12, Color("e6ddf6"))
	if not wave_message.is_empty():
		var toast := Rect2(306, 486, 348, 30)
		draw_rect(toast, Color("17152b"))
		_pixel_frame(toast, Color("b48cff"))
		_draw_fit(wave_message.replace("·", "-").to_upper(), Vector2(toast.position.x + 8, toast.position.y + 20), toast.size.x - 16, 11, Color("ffe9a1"), HORIZONTAL_ALIGNMENT_CENTER)
	if not nearby_treasure.is_empty():
		var prompt_box := Rect2(326, 442, 308, 28)
		draw_rect(prompt_box, Color("17152b"))
		_pixel_frame(prompt_box, Color("ffd46f"))
		_draw_fit(nearby_treasure.to_upper(), Vector2(prompt_box.position.x + 8, prompt_box.position.y + 19), prompt_box.size.x - 16, 8, Color("fff1a5"), HORIZONTAL_ALIGNMENT_CENTER)
	var mouse := get_viewport().get_mouse_position()
	for segment in [Rect2(mouse + Vector2(-10, -2), Vector2(5, 4)), Rect2(mouse + Vector2(5, -2), Vector2(5, 4)), Rect2(mouse + Vector2(-2, -10), Vector2(4, 5)), Rect2(mouse + Vector2(-2, 5), Vector2(4, 5))]:
		draw_rect(segment, Color("fff6cf"))
	if ended:
		draw_rect(Rect2(0, 0, 960, 540), Color(0.035, 0.025, 0.07, 0.80))
		draw_string(pixel_font, Vector2(0, 244), "OUT OF LUCK", HORIZONTAL_ALIGNMENT_CENTER, 960, 32, Color("ff779b"))
		draw_string(pixel_font, Vector2(0, 278), "GREMLINS BONKED: %d  -  XP: %d  -  WAVE: %d" % [kills, xp_total, wave], HORIZONTAL_ALIGNMENT_CENTER, 960, 13, Color("eee1ff"))
		draw_string(pixel_font, Vector2(0, 310), "SPACE TO SCRAMBLE AGAIN", HORIZONTAL_ALIGNMENT_CENTER, 960, 12, Color("c39cff"))
	if tutorial_open:
		draw_rect(Rect2(0,0,960,540),Color(0.025,0.02,0.06,0.78))

func _pixel_frame(rect: Rect2, color: Color) -> void:
	var pixel := 3.0
	for x in range(int(rect.position.x), int(rect.end.x), 9):
		draw_rect(Rect2(x, rect.position.y, minf(pixel, rect.end.x-x), pixel), color)
		draw_rect(Rect2(x, rect.end.y-pixel, minf(pixel, rect.end.x-x), pixel), color)
	for y in range(int(rect.position.y)+3, int(rect.end.y)-3, 9):
		draw_rect(Rect2(rect.position.x, y, pixel, minf(pixel, rect.end.y-y)), color)
		draw_rect(Rect2(rect.end.x-pixel, y, pixel, minf(pixel, rect.end.y-y)), color)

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
	var panel := Rect2(170,86,620,368)
	draw_rect(panel,Color("211d39"))
	_pixel_frame(panel,Color("d2ae68"))
	_draw_fit("BACKPACK - STORED MATERIALS",Vector2(194,122),570,18,Color("ffe6a1"))
	var labels := [
		["wood", "WOOD"], ["stone", "STONE"], ["seeds", "SEEDS"], ["produce", "PRODUCE"],
		["raw_meat", "RAW MEAT"], ["cooked_meat", "COOKED MEAT"], ["scrap", "SCRAP"]
	]
	if int(inventory.get("crystals", 0)) > 0:
		labels.append(["crystals", "CRYSTALS"])
	var index := 0
	for entry in labels:
		var key: String = entry[0]
		var col := index % 2
		var row := index / 2
		var box := Rect2(198 + col * 284, 148 + row * 58, 258, 44)
		draw_rect(box,Color("342a55"))
		_pixel_frame(box,Color("7863a0"))
		_draw_fit("%s   x %d" % [entry[1],int(inventory.get(key,0))],box.position+Vector2(13,28),240,12,Color("f3edff"))
		index += 1
	_draw_fit("PUNCH TREES FOR WOOD. PUNCH ROCKS FOR STONE.",Vector2(198,414),570,10,Color("9ee2a2"))
	_draw_fit("FIND SEEDS IN THE STARTER CACHE OR CRAFT THEM.",Vector2(198,436),570,10,Color("e4d59d"))

func _draw_map() -> void:
	var panel := Rect2(290,82,380,374)
	draw_rect(panel,Color("211d39"))
	_pixel_frame(panel,Color("83d5bd"))
	_draw_fit("THE GREENHOLLOW - WORLD MAP",Vector2(310,112),344,12,Color("e5ffda"))
	var map_rect := Rect2(318,128,324,264)
	draw_rect(map_rect,Color("427642"))
	# Main paths and the winding river are simplified for a readable map.
	draw_rect(Rect2(318,254,324,9),Color("9a7950"))
	draw_rect(Rect2(475,128,10,264),Color("9a7950"))
	for x in range(326,636,4):
		var river_y := 128.0 + 120.0 + sin(float(x)/42.0)*24.0
		draw_rect(Rect2(x,river_y,4,7),Color("397c8b"))
	for base_pond in [Vector2(560,1180),Vector2(2310,1220),Vector2(900,420),Vector2(260,1220),Vector2(940,1470),Vector2(1960,390),Vector2(2690,1320),Vector2(740,420),Vector2(1980,1510)]:
		var pond := _base_world_to_map(base_pond)
		draw_rect(Rect2(pond,Vector2(10,7)),Color("4b9aa0"))
	var home_map := _world_to_map(map_home)
	draw_rect(Rect2(home_map-Vector2(5,5),Vector2(10,10)),Color("ffcf72"))
	for cache in [Vector2(360,320),Vector2(1270,400),Vector2(2520,340),Vector2(360,1580),Vector2(2520,1580),Vector2(1440,280),Vector2(1440,1640),Vector2(700,960),Vector2(2180,960),Vector2(2380,980)]:
		var at := _base_world_to_map(cache)
		draw_rect(Rect2(at-Vector2(2,2),Vector2(4,4)),Color("e69cff"))
	var player_at := _world_to_map(map_player)
	draw_rect(Rect2(player_at-Vector2(4,4),Vector2(8,8)),Color("fff4df"))
	_draw_fit("GOLD: HOME   BLUE: WATER   PINK: TREASURE",Vector2(318,423),344,9,Color("e7e0f3"))
	_draw_fit("YOU ARE THE WHITE MARKER",Vector2(318,442),344,9,Color("fff4df"))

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

func _process(_delta: float) -> void:
	queue_redraw()
