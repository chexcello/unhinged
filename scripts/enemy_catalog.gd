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
		# --- Phase 3 biome & night enemies ---
		"slime":
			data.max_health = 5 + wave
			data.move_speed = 70.0 + wave
			data.attack_range = 26.0
			data.attack_cooldown = 0.9
			data.xp_reward = 2
		"slimelet":
			data.max_health = 2 + int(wave / 3)
			data.move_speed = 95.0 + wave
			data.attack_range = 22.0
			data.attack_cooldown = 0.8
		"bat":
			data.max_health = 3 + int(wave / 2)
			data.move_speed = 120.0 + wave * 2.0
			data.attack_range = 24.0
			data.attack_cooldown = 0.75
			data.xp_reward = 2
		"golem":
			data.max_health = mini(60, 14 + wave * 2)
			data.move_speed = 32.0 + wave * 0.6
			data.attack_range = 210.0
			data.attack_cooldown = 2.1
			data.attack_damage = 2
			data.xp_reward = 4
		"skeleton":
			data.max_health = 4 + int(wave / 2)
			data.move_speed = 58.0 + wave
			data.attack_range = 230.0
			data.attack_cooldown = 1.35
			data.xp_reward = 2
		"lurker":
			data.max_health = 6 + wave
			data.move_speed = 54.0 + wave
			data.attack_range = 28.0
			data.attack_cooldown = 0.9
			data.attack_damage = 2
			data.xp_reward = 3
		"wraith":
			data.max_health = 5 + wave
			data.move_speed = 72.0 + wave * 1.5
			data.attack_range = 28.0
			data.attack_cooldown = 1.0
			data.xp_reward = 3
		"hound":
			data.max_health = 4 + int(wave / 2)
			data.move_speed = 105.0 + wave * 2.0
			data.attack_range = 26.0
			data.attack_cooldown = 0.7
			data.xp_reward = 2
		"warden":
			data.display_name = "Grave Warden"
			data.max_health = 12 + wave
			data.move_speed = 44.0 + wave
			data.attack_range = 32.0
			data.attack_cooldown = 1.25
			data.attack_damage = 2
			data.xp_reward = 5
		"stalker":
			data.display_name = "Fen Stalker"
			data.max_health = 6 + int(wave / 2)
			data.move_speed = 96.0 + wave * 1.4
			data.attack_range = 38.0
			data.attack_cooldown = 1.0
			data.attack_damage = 2
			data.xp_reward = 4
		"shieldbearer":
			data.display_name = "Shieldbearer"
			data.max_health = 6 + int(wave / 2)
			data.move_speed = 50.0 + wave
			data.attack_range = 30.0
			data.attack_cooldown = 1.1
			data.attack_damage = 2
			data.xp_reward = 4
		"drummer":
			data.display_name = "War Drummer"
			data.max_health = 5 + int(wave / 3)
			data.move_speed = 58.0 + wave
			data.attack_range = 170.0
			data.attack_cooldown = 3.0
			data.xp_reward = 4
		"leech":
			data.display_name = "Bog Leech"
			data.max_health = 3 + int(wave / 4)
			data.move_speed = 118.0 + wave * 1.5
			data.attack_range = 22.0
			data.attack_cooldown = 1.4
			data.xp_reward = 3
		"ember":
			data.display_name = "Ember Hex"
			data.max_health = 5 + int(wave / 2)
			data.move_speed = 74.0 + wave
			data.attack_range = 240.0
			data.attack_cooldown = 2.0
			data.attack_damage = 1
			data.xp_reward = 4
		"rootmaw":
			data.display_name = "Rootmaw"
			data.max_health = 80 + wave * 6
			data.move_speed = 44.0
			data.attack_range = 300.0
			data.attack_cooldown = 3.0
			data.attack_damage = 2
			data.xp_reward = 30
		"crag_golem":
			data.display_name = "Crag Golem"
			data.max_health = 120 + wave * 7
			data.move_speed = 36.0
			data.attack_range = 320.0
			data.attack_cooldown = 2.2
			data.attack_damage = 2
			data.xp_reward = 40
		"bog_mother":
			data.display_name = "Bog Mother"
			data.max_health = 105 + wave * 7
			data.move_speed = 40.0
			data.attack_range = 300.0
			data.attack_cooldown = 2.6
			data.attack_damage = 2
			data.xp_reward = 40
		_:
			data.id = &"melee"
			data.display_name = "Melee"
			data.max_health = 3 + int(wave / 4)
			data.move_speed = 62.0 + wave * 1.4
			data.attack_range = 27.0
			data.attack_cooldown = 1.0
	return data
