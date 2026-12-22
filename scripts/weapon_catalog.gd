extends RefCounted
const WeaponData := preload("res://scripts/weapon_data.gd")

const WeaponDataScript := preload("res://scripts/weapon_data.gd")

static func create_weapons() -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	result.append(_weapon("fists", "BARE HANDS", "fist", false, 2, 0.0, 0.34, 0, 0, 0.0, Color("ffe77c"), 0.0, 68.0, "Melee · punch trees and creatures"))
	result.append(_weapon("sword", "ROUGH SWORD", "sword", false, 3, 0.0, 0.34, 0, 0, 0.0, Color("e7e1d3"), 0.0, 78.0, "Crafted · wide melee swing"))
	result.append(_weapon("pistol", "POCKET PISTOL", "single", false, 2, 590.0, 0.26, 12, 60, 0.85, Color("ffe77c"), 4.0, 520.0, "Manual · balanced shots"))
	result.append(_weapon("zapper", "BUG ZAPPER", "single", true, 1, 480.0, 0.145, 36, 180, 1.15, Color("76e7ff"), 3.0, 300.0, "Auto · nearest gremlin"))
	result.append(_weapon("shotgun", "DOOR KICKER", "shotgun", false, 1, 500.0, 0.72, 6, 48, 1.0, Color("ffb45d"), 4.0, 290.0, "Manual · 7 pellet spread"))
	result.append(_weapon("rifle", "PANIC SPRAYER", "single", false, 1, 620.0, 0.105, 30, 150, 1.1, Color("9aff8d"), 3.0, 620.0, "Manual · rapid fire"))
	result.append(_weapon("sniper", "LONG BONK", "single", false, 6, 1000.0, 0.95, 5, 35, 1.25, Color("f3eaff"), 5.0, 1000.0, "Manual · pierces targets"))
	result.append(_weapon("rocket", "ANGER TUBE", "rocket", false, 4, 340.0, 0.95, 4, 28, 1.4, Color("ff745b"), 7.0, 520.0, "Manual · splash damage"))
	result.append(_weapon("laser", "LASER POINTER", "laser", false, 2, 1300.0, 0.32, 18, 90, 1.0, Color("ff74ec"), 3.0, 860.0, "Manual · pierces targets"))
	result.append(_weapon("boomerang", "RETURN TO SENDER", "boomerang", false, 3, 420.0, 0.68, 1, 1, 1.0, Color("a7b9ff"), 6.0, 500.0, "Manual · curves home"))
	# Phase 3 forged weapons (crafted at the anvil from bars and boss materials).
	result.append(_weapon("cleaver", "IRON CLEAVER", "sword", false, 5, 0.0, 0.38, 0, 0, 0.0, Color("d6d3de"), 0.0, 88.0, "Forged · heavy wide swing"))
	result.append(_weapon("crossbow", "BOLT FLINGER", "pierce", false, 4, 760.0, 0.55, 8, 64, 1.1, Color("e8c48a"), 4.0, 700.0, "Manual · bolts pierce lines of foes"))
	result.append(_weapon("flamer", "SPICY HOSE", "flame", true, 1, 300.0, 0.06, 60, 240, 1.4, Color("ff8a3c"), 5.0, 170.0, "Auto · short-range fire cone"))
	result.append(_weapon("wand", "MOON WAND", "homing", false, 3, 420.0, 0.22, 20, 160, 0.9, Color("c9d4ff"), 5.0, 600.0, "Manual · homing moonbolts"))
	result.append(_weapon("obsidian_blade", "OBSIDIAN EDGE", "sword", false, 7, 0.0, 0.30, 0, 0, 0.0, Color("ff9a55"), 0.0, 104.0, "Boss relic · heavy burning arc"))
	var rarities := ["STARTER", "CRAFTED", "STARTER", "COMMON", "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "EPIC", "FORGED", "FORGED", "FORGED", "MYTHIC", "RELIC"]
	var scrap_costs := [0, 0, 0, 4, 4, 7, 10, 15, 22, 12, 0, 0, 0, 0, 0]
	var crystal_costs := [0, 0, 0, 0, 0, 1, 2, 3, 5, 2, 0, 0, 0, 0, 5]
	for i in result.size():
		result[i].rarity = rarities[i]
		result[i].craft_scrap = scrap_costs[i]
		result[i].craft_crystals = crystal_costs[i]
	return result

static func _weapon(weapon_id: String, name: String, attack_pattern: String, auto: bool, shot_damage: int, speed: float, rate: float, magazine: int, reserve: int, reload: float, color: Color, radius: float, distance: float, blurb: String) -> WeaponData:
	var data := WeaponDataScript.new() as WeaponData
	data.id = StringName(weapon_id)
	data.display_name = name
	data.pattern = StringName(attack_pattern)
	data.automatic = auto
	data.damage = shot_damage
	data.projectile_speed = speed
	data.cooldown = rate
	data.magazine_size = magazine
	data.reserve_size = reserve
	data.reload_time = reload
	data.projectile_color = color
	data.projectile_radius = radius
	data.range = distance
	data.description = blurb
	return data
