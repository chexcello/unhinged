extends RefCounted
const UpgradeData := preload("res://scripts/upgrade_data.gd")

const UpgradeDataScript := preload("res://scripts/upgrade_data.gd")

static func create_upgrades() -> Array[UpgradeData]:
	var result: Array[UpgradeData] = []
	_add(result, "hotter_lead", "HOTTER LEAD", "+1 damage with every weapon", "damage", 1.0, Color("ff8d75"))
	_add(result, "quick_hands", "QUICK HANDS", "Fire and reload 15% faster", "fire_rate", 0.15, Color("ffe47d"))
	_add(result, "extra_barrel", "EXTRA BARREL", "Manual weapons fire one extra projectile", "multishot", 1.0, Color("ffa76d"))
	_add(result, "springy_boots", "SPRINGY BOOTS", "Move 12% faster", "move_speed", 0.12, Color("8af0a0"))
	_add(result, "greased_dash", "GREASED DASH", "Dash cooldown reduced by 18%", "dash_cooldown", 0.18, Color("73eaff"))
	_add(result, "extra_heart", "SPARE HEART", "+1 maximum health and heal 1", "max_health", 1.0, Color("ff6387"))
	_add(result, "thick_skin", "THICK SKIN", "Take 1 less damage every third hit", "damage_reduction", 1.0, Color("c4a6ff"))
	_add(result, "vacuum_pockets", "VACUUM POCKETS", "Collect XP orbs from further away", "pickup_radius", 80.0, Color("7cf4cf"))
	_add(result, "spark_shot", "SPARK SHOT", "Hits zap a nearby second gremlin", "chain", 1.0, Color("84ddff"))
	_add(result, "boom_bullets", "BOOM BULLETS", "Pistol and rifle hits pop nearby foes", "explosive", 1.0, Color("ff925f"))
	_add(result, "lucky_slug", "LUCKY SLUG", "20% chance to deal double damage", "critical", 0.20, Color("fff080"))
	_add(result, "dash_blast", "DASH BLAST", "Dashing bumps nearby gremlins", "dash_blast", 1.0, Color("df81ff"))
	_add(result, "hearty_soup", "HEARTY SOUP", "Regain one health now", "heal", 1.0, Color("ff7fa4"))
	_add(result, "orbit_saws", "ORBITING SAWS", "+1 spinning saw circles you (max 4)", "orbit", 1.0, Color("e2dced"))
	_add(result, "vampire_snacks", "VAMPIRE SNACKS", "Kills have a 12% chance to heal half a heart", "lifesteal", 0.12, Color("ff4f6d"))
	_add(result, "frosty_tips", "FROSTY TIPS", "Hits chill and slow enemies", "frost", 1.0, Color("bfe6ff"))
	return result

static func _add(list: Array[UpgradeData], upgrade_id: String, title: String, blurb: String, key: String, value: float, color: Color) -> void:
	var data := UpgradeDataScript.new() as UpgradeData
	data.id = StringName(upgrade_id)
	data.display_name = title
	data.description = blurb
	data.stat = StringName(key)
	data.amount = value
	data.icon_color = color
	list.append(data)
