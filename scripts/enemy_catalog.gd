extends RefCounted

const EnemyDataScript := preload("res://scripts/enemy_data.gd")

static func create_for_wave(type_name: String, wave: int) -> Resource:
	var data: Variant = EnemyDataScript.new()
	data.id = StringName(type_name)
	data.display_name = type_name.capitalize()
	match type_name:
		"ranged":
			data.max_health = 3 + int(wave / 4)
			data.move_speed = 48.0 + wave * 1.2
			data.attack_range = 195.0
			data.attack_cooldown = 1.65
			data.xp_reward = 2
		"fast":
			data.max_health = 2 + int(wave / 5)
			data.move_speed = 112.0 + wave * 2.0
			data.attack_range = 25.0
			data.attack_cooldown = 0.82
		"heavy":
			data.max_health = mini(40, 9 + wave * 2)
			data.move_speed = 38.0 + wave
			data.attack_range = 33.0
			data.attack_cooldown = 1.2
			data.attack_damage = 2
			data.xp_reward = 3
		"explosive":
			data.max_health = 3 + wave
			data.move_speed = 88.0 + wave
			data.attack_range = 29.0
			data.attack_cooldown = 0.1
			data.xp_reward = 2
		"flying":
			data.max_health = 4 + wave
			data.move_speed = 82.0 + wave
			data.attack_range = 28.0
			data.attack_cooldown = 1.1
			data.xp_reward = 2
		"summoner":
			data.max_health = mini(40, 7 + wave)
			data.move_speed = 42.0 + wave
			data.attack_range = 175.0
			data.attack_cooldown = 1.7
			data.attack_damage = 1
			data.xp_reward = 3
		_:
			data.id = &"melee"
			data.display_name = "Melee"
			data.max_health = 3 + int(wave / 4)
			data.move_speed = 62.0 + wave * 1.4
			data.attack_range = 27.0
			data.attack_cooldown = 1.0
	return data
