extends Node2D
## A Bramblewick villager who follows a daily schedule: plaza stroll in the morning, minding
## their stall during the day, chatting in the evening and sleeping indoors at night.

const NpcDB := preload("res://scripts/npc_db.gd")
const SPEED := 46.0

var npc_id := "bertha"
var village_center := Vector2.ZERO
var target := Vector2.ZERO
var activity := "plaza"
var indoors := false
var bob := 0.0
var facing := 1.0
var marker := ""     # "!" quest available, "?" quest ready to hand in
var idle_offset := Vector2.ZERO
var idle_timer := 0.0
var interaction_time := 0.0

func setup(id: String, center: Vector2) -> void:
	npc_id = id
	village_center = center
	position = center + Vector2(NpcDB.npc(id).plaza)
	target = position

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("villagers")
	z_index = 2

func data() -> Dictionary:
	return NpcDB.npc(npc_id)

func display_name() -> String:
	return str(data().get("name", "VILLAGER"))

func can_talk() -> bool:
	return not indoors and visible

func is_shop_open() -> bool:
	return activity == "stall"

func play_interaction(player_position: Vector2) -> void:
	var toward_player := player_position - global_position
	if absf(toward_player.x) > 2.0: facing = signf(toward_player.x)
	interaction_time = 0.62
	queue_redraw()

func update_schedule(hour: float) -> void:
	var d := data()
	var next := "home"
	if hour >= 6.0 and hour < 8.5: next = "plaza"
	elif hour >= 8.5 and hour < 17.0: next = "stall"
	elif hour >= 17.0 and hour < 20.0: next = "plaza"
	if next != activity:
		activity = next
		idle_offset = Vector2.ZERO
	match activity:
		"plaza": target = village_center + Vector2(d.plaza) + idle_offset
		"stall": target = village_center + Vector2(d.stall) + Vector2(0, 16)
		_: target = village_center + Vector2(d.house) + Vector2(0, 34)

func _process(delta: float) -> void:
	bob += delta
	interaction_time = maxf(0.0, interaction_time - delta)
	idle_timer -= delta
	if activity == "plaza" and idle_timer <= 0.0:
		idle_timer = randf_range(2.5, 5.0)
		idle_offset = Vector2(randf_range(-40, 40), randf_range(-24, 24))
	var to_target := target - position
	if to_target.length() > 3.0:
		var step := to_target.normalized() * SPEED * delta
		if step.length() > to_target.length(): step = to_target
		position += step
		if absf(step.x) > 0.05: facing = signf(step.x)
	var now_indoors := activity == "home" and to_target.length() <= 4.0
	if now_indoors != indoors:
		indoors = now_indoors
		visible = not indoors
	queue_redraw()

func _draw() -> void:
	var d := data()
	var moving := (target - position).length() > 3.0
	var hop := absf(sin(bob * 9.0)) * 2.0 if moving else sin(bob * 2.0) * 0.6
	draw_rect(Rect2(-10, 9, 20, 6), Color(0.12, 0.12, 0.19, 0.45))
	draw_set_transform(Vector2(0, -hop), 0.0, Vector2(facing, 1.0))
	var stride := sin(bob * 9.0) * 2.0 if moving else 0.0
	var working := activity == "stall"
	var interaction_progress := 1.0 - interaction_time / 0.62
	var head_nod := sin(interaction_progress * PI) * 2.0 if interaction_time > 0.0 else 0.0
	var shirt: Color = d.get("shirt", Color("7a6aa0"))
	var hair: Color = d.get("hair", Color("3a2a2a"))
	var skin: Color = d.get("skin", Color("f1c39f"))
	draw_rect(Rect2(-7, -2 + stride, 5, 13), Color("2f2b3f"))
	draw_rect(Rect2(2, -2 - stride, 5, 13), Color("2f2b3f"))
	draw_rect(Rect2(-8, 9 + stride, 6, 3), Color("58434a"))
	draw_rect(Rect2(2, 9 - stride, 6, 3), Color("58434a"))
	var arm_swing := sin(bob * (5.0 if working else 9.0)) * (3.0 if working else absf(stride))
	draw_rect(Rect2(-10, -7 + arm_swing, 3, 10), skin.darkened(0.1))
	draw_rect(Rect2(7, -7 - arm_swing, 3, 10), skin)
	draw_rect(Rect2(-9, -8, 18, 12), shirt)
	draw_rect(Rect2(-6, -16 - head_nod, 12, 9), skin)
	draw_rect(Rect2(-7, -19 - head_nod, 14, 5), hair)
	draw_rect(Rect2(1, -13 - head_nod, 2, 2), Color("261c35"))
	match npc_id:
		"bertha":
			draw_rect(Rect2(-9, -21, 18, 3), Color("d8a6c8"))
			draw_rect(Rect2(-9, 0, 18, 4), Color("f6e9c8"))
		"grizzle":
			draw_rect(Rect2(-7, -6, 14, 14), Color("4a3a32"))
			draw_rect(Rect2(-6, -10, 12, 4), hair)
		"vex":
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -18), Vector2(10, -18), Vector2(2, -34)]), Color("3a2a5a"))
			draw_rect(Rect2(-12, -19, 24, 3), Color("3a2a5a"))
			draw_rect(Rect2(-2, -24, 4, 3), Color("ffd46f"))
		"reel":
			draw_rect(Rect2(-8, -22, 16, 4), Color("2f5f80"))
			draw_rect(Rect2(4, -20, 7, 2), Color("2f5f80"))
			draw_rect(Rect2(-7, -9, 14, 3), Color("f6e9c8"))
		"pip":
			draw_rect(Rect2(-5, -22, 4, 4), hair)
			draw_rect(Rect2(8, -10, 3, 14), Color("8a6444"))
	if interaction_time > 0.0:
		var wave := sin(interaction_progress * TAU * 1.5) * 2.0
		draw_rect(Rect2(7, -13 + wave, 4, 8), skin)
		draw_rect(Rect2(9, -17 + wave, 3, 5), skin.lightened(0.08))
	elif working:
		var work_reach := sin(bob * 5.0) * 3.0
		draw_rect(Rect2(7, -5 + work_reach, 4, 9), skin)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not marker.is_empty():
		var y := -34.0 - absf(sin(bob * 3.0)) * 3.0
		draw_rect(Rect2(-5, y - 2, 10, 14), Color("29283d"))
		draw_rect(Rect2(-3, y, 6, 10), Color("ffd46f") if marker == "!" else Color("8be9ad"))
		draw_rect(Rect2(-1, y + 2, 2, 4), Color("29283d"))
		draw_rect(Rect2(-1, y + 7, 2, 2), Color("29283d"))
