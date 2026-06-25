extends Node

signal level_changed(level_index: int)
signal game_over
signal game_won
signal coins_changed(coins: int)
signal weapon_changed(weapon_id: String)

const SAVE_DIR := "user://saves"

const LEVELS: Array[String] = [
	"res://scenes/levels/level_01_warehouse.tscn",
	"res://scenes/levels/level_02_facility.tscn",
	"res://scenes/levels/level_03_arena.tscn",
]

const LEVEL_NAMES: Array[String] = [
	"Warehouse District",
	"Abandoned Facility",
	"Final Arena",
]

const LEVEL_COIN_REWARDS: Array[int] = [50, 100, 200]

var current_level_index: int = 0
var total_kills: int = 0
var is_paused: bool = false
var coins: int = 0
var last_level_reward: int = 0
var owned_weapons: Array[String] = ["pistol"]
var equipped_weapon_id: String = "pistol"
var _current_user: String = ""

func _ready() -> void:
	_ensure_save_dir()


func get_save_path() -> String:
	if _current_user.is_empty():
		return SAVE_DIR + "/guest.save"
	return SAVE_DIR + "/%s.save" % _current_user


func load_user_progress(username: String) -> void:
	_current_user = username.strip_edges().to_lower()
	load_progress()


func reset_session_state() -> void:
	_current_user = ""
	current_level_index = 0
	total_kills = 0
	last_level_reward = 0
	coins = 0
	owned_weapons = ["pistol"]
	equipped_weapon_id = "pistol"
	coins_changed.emit(coins)
	weapon_changed.emit(equipped_weapon_id)


func start_new_game() -> void:
	current_level_index = 0
	total_kills = 0
	last_level_reward = 0
	coins_changed.emit(coins)
	weapon_changed.emit(equipped_weapon_id)
	load_level(0)


func load_level(index: int) -> void:
	if index < 0 or index >= LEVELS.size():
		return
	current_level_index = index
	get_tree().change_scene_to_file(LEVELS[index])
	level_changed.emit(index)


func complete_level() -> void:
	last_level_reward = _award_level_coins(current_level_index)
	get_tree().change_scene_to_file("res://scenes/ui/shop_screen.tscn")


func continue_after_shop() -> void:
	save_progress()
	next_level()


func next_level() -> void:
	var next := current_level_index + 1
	if next >= LEVELS.size():
		game_won.emit()
		get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")
	else:
		load_level(next)


func _award_level_coins(level_index: int) -> int:
	if level_index < 0 or level_index >= LEVEL_COIN_REWARDS.size():
		return 0
	var reward := LEVEL_COIN_REWARDS[level_index]
	coins += reward
	coins_changed.emit(coins)
	save_progress()
	return reward


func register_kill() -> void:
	total_kills += 1


func owns_weapon(weapon_id: String) -> bool:
	return weapon_id in owned_weapons


func buy_weapon(weapon_id: String) -> bool:
	if owns_weapon(weapon_id):
		return false
	var weapon := WeaponDatabase.get_weapon(weapon_id)
	var price: int = weapon["price"]
	if coins < price:
		return false
	coins -= price
	owned_weapons.append(weapon_id)
	coins_changed.emit(coins)
	save_progress()
	return true


func equip_weapon(weapon_id: String) -> bool:
	if not owns_weapon(weapon_id):
		return false
	equipped_weapon_id = weapon_id
	weapon_changed.emit(weapon_id)
	save_progress()
	return true


func get_level_name() -> String:
	if current_level_index >= 0 and current_level_index < LEVEL_NAMES.size():
		return LEVEL_NAMES[current_level_index]
	return "Unknown"


func get_equipped_weapon_name() -> String:
	return WeaponDatabase.get_weapon_name(equipped_weapon_id)


func get_owned_weapon_count() -> int:
	return owned_weapons.size()


func return_to_menu() -> void:
	save_progress()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func save_progress() -> void:
	if _current_user.is_empty():
		return
	_ensure_save_dir()
	var data := {
		"coins": coins,
		"owned_weapons": owned_weapons,
		"equipped_weapon_id": equipped_weapon_id,
	}
	var file := FileAccess.open(get_save_path(), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))


func load_progress() -> void:
	_ensure_defaults()
	if _current_user.is_empty():
		return
	if not FileAccess.file_exists(get_save_path()):
		_ensure_defaults()
		save_progress()
		return

	var file := FileAccess.open(get_save_path(), FileAccess.READ)
	if file == null:
		_ensure_defaults()
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_ensure_defaults()
		return

	coins = max(int(parsed.get("coins", 0)), 0)
	owned_weapons = _sanitize_weapon_list(parsed.get("owned_weapons", ["pistol"]))
	equipped_weapon_id = str(parsed.get("equipped_weapon_id", "pistol"))
	if not owns_weapon(equipped_weapon_id):
		equipped_weapon_id = "pistol"
	_ensure_defaults()
	coins_changed.emit(coins)
	weapon_changed.emit(equipped_weapon_id)


func _ensure_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_absolute(SAVE_DIR)


func _sanitize_weapon_list(raw_list: Variant) -> Array[String]:
	var cleaned: Array[String] = []
	if typeof(raw_list) == TYPE_ARRAY:
		for entry in raw_list:
			var weapon_id := str(entry)
			if weapon_id in WeaponDatabase.WEAPON_ORDER and weapon_id not in cleaned:
				cleaned.append(weapon_id)
	if "pistol" not in cleaned:
		cleaned.insert(0, "pistol")
	return cleaned


func _ensure_defaults() -> void:
	if "pistol" not in owned_weapons:
		owned_weapons.insert(0, "pistol")
	if not owns_weapon(equipped_weapon_id):
		equipped_weapon_id = "pistol"
