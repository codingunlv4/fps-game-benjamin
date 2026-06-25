extends Node

const WEAPONS: Dictionary = {
	"pistol": {
		"name": "Pistol",
		"description": "Reliable starter sidearm",
		"price": 0,
		"damage": 25,
		"mag_size": 30,
		"fire_rate": 0.12,
		"reload_time": 1.4,
		"gun_color": Color(0.15, 0.15, 0.18),
		"gun_scale": Vector3.ONE,
	},
	"smg": {
		"name": "SMG",
		"description": "Fast fire, lower damage per shot",
		"price": 100,
		"damage": 15,
		"mag_size": 40,
		"fire_rate": 0.07,
		"reload_time": 1.8,
		"gun_color": Color(0.2, 0.35, 0.25),
		"gun_scale": Vector3(0.9, 0.9, 1.1),
	},
	"rifle": {
		"name": "Assault Rifle",
		"description": "High damage, medium fire rate",
		"price": 250,
		"damage": 40,
		"mag_size": 25,
		"fire_rate": 0.18,
		"reload_time": 2.0,
		"gun_color": Color(0.25, 0.28, 0.35),
		"gun_scale": Vector3(1.1, 1.0, 1.3),
	},
	"shotgun": {
		"name": "Shotgun",
		"description": "Massive damage, slow reload",
		"price": 400,
		"damage": 65,
		"mag_size": 8,
		"fire_rate": 0.75,
		"reload_time": 2.6,
		"gun_color": Color(0.4, 0.25, 0.12),
		"gun_scale": Vector3(1.2, 1.1, 0.9),
	},
}

const WEAPON_ORDER: Array[String] = ["pistol", "smg", "rifle", "shotgun"]


func get_weapon(weapon_id: String) -> Dictionary:
	return WEAPONS.get(weapon_id, WEAPONS["pistol"])


func get_weapon_name(weapon_id: String) -> String:
	return get_weapon(weapon_id)["name"]
