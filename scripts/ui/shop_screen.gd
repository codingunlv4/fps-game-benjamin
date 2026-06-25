extends Control

@onready var title_label: Label = $Panel/Margin/VBox/TitleLabel
@onready var reward_label: Label = $Panel/Margin/VBox/RewardLabel
@onready var coins_label: Label = $Panel/Margin/VBox/CoinsLabel
@onready var weapon_list: VBoxContainer = $Panel/Margin/VBox/WeaponList
@onready var continue_button: Button = $Panel/Margin/VBox/ContinueButton

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title_label.text = "Level Complete — %s" % GameManager.get_level_name()
	reward_label.text = "You earned %d coins!" % GameManager.last_level_reward
	_update_coins()
	_build_weapon_list()
	continue_button.pressed.connect(_on_continue_pressed)
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.weapon_changed.connect(_on_weapon_changed)

func _update_coins() -> void:
	coins_label.text = "Coins: %d" % GameManager.coins

func _on_coins_changed(_new_amount: int) -> void:
	_update_coins()
	_build_weapon_list()

func _on_weapon_changed(_weapon_id: String) -> void:
	_build_weapon_list()

func _build_weapon_list() -> void:
	for child in weapon_list.get_children():
		child.queue_free()

	for weapon_id in WeaponDatabase.WEAPON_ORDER:
		weapon_list.add_child(_create_weapon_row(weapon_id))

func _create_weapon_row(weapon_id: String) -> PanelContainer:
	var weapon := WeaponDatabase.get_weapon(weapon_id)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 72)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(hbox)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(info)

	var name_label := Label.new()
	name_label.text = weapon["name"]
	name_label.add_theme_font_size_override("font_size", 18)
	info.add_child(name_label)

	var stats_label := Label.new()
	stats_label.text = "DMG %d | Mag %d | %d coins" % [
		weapon["damage"], weapon["mag_size"], weapon["price"]
	]
	stats_label.add_theme_font_size_override("font_size", 13)
	stats_label.modulate = Color(0.8, 0.85, 0.9)
	info.add_child(stats_label)

	var desc_label := Label.new()
	desc_label.text = weapon["description"]
	desc_label.add_theme_font_size_override("font_size", 12)
	desc_label.modulate = Color(0.65, 0.7, 0.75)
	info.add_child(desc_label)

	var action_button := Button.new()
	action_button.custom_minimum_size = Vector2(110, 0)
	hbox.add_child(action_button)

	if GameManager.equipped_weapon_id == weapon_id:
		action_button.text = "Equipped"
		action_button.disabled = true
	elif GameManager.owns_weapon(weapon_id):
		action_button.text = "Equip"
		action_button.pressed.connect(_on_equip_pressed.bind(weapon_id))
	else:
		action_button.text = "Buy (%d)" % weapon["price"]
		action_button.disabled = GameManager.coins < weapon["price"]
		action_button.pressed.connect(_on_buy_pressed.bind(weapon_id))

	return panel

func _on_buy_pressed(weapon_id: String) -> void:
	if GameManager.buy_weapon(weapon_id):
		GameManager.equip_weapon(weapon_id)

func _on_equip_pressed(weapon_id: String) -> void:
	GameManager.equip_weapon(weapon_id)
	_build_weapon_list()

func _on_continue_pressed() -> void:
	GameManager.continue_after_shop()
