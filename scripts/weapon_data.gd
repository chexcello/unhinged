extends Resource
class_name WeaponData

@export var id: StringName
@export var display_name: String
@export var pattern: StringName = &"single"
@export var automatic: bool = false
@export var damage: int = 1
@export var projectile_speed: float = 540.0
@export var cooldown: float = 0.25
@export var magazine_size: int = 12
@export var reserve_size: int = 60
@export var reload_time: float = 0.85
@export var projectile_color: Color = Color("ffe77c")
@export var projectile_radius: float = 4.0
@export var range: float = 420.0
@export var description: String = ""
@export var rarity: String = "COMMON"
@export var craft_scrap: int = 0
@export var craft_crystals: int = 0
@export var craft_wood: int = 0
@export var craft_stone: int = 0
