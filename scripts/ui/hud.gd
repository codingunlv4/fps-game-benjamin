extends CanvasLayer

@onready var health_bar: ProgressBar = $MarginContainer/VBox/HealthBar
@onready var ammo_label: Label = $MarginContainer/VBox/AmmoLabel
@onready var level_label: Label = $MarginContainer/VBox/LevelLabel
@onready var kills_label: Label = $MarginContainer/VBox/KillsLabel
@onready var coins_label: Label = $MarginContainer/VBox/CoinsLabel
@onready var weapon_label: Label = $MarginContainer/VBox/WeaponLabel

func _ready() -> void:
	level_label.text = GameManager.get_level_name()
	_update_kills()
	_update_coins()
	_update_weapon()
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.weapon_changed.connect(_on_weapon_changed)

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		health_bar.value = player.health
		ammo_label.text = "Ammo: %d / %d" % [player.ammo, player.max_ammo]
	_update_kills()

func _update_kills() -> void:
	kills_label.text = "Kills: %d" % GameManager.total_kills

func _update_coins() -> void:
	coins_label.text = "Coins: %d" % GameManager.coins

func _update_weapon() -> void:
	weapon_label.text = "Weapon: %s" % GameManager.get_equipped_weapon_name()

func _on_coins_changed(_amount: int) -> void:
	_update_coins()

func _on_weapon_changed(_weapon_id: String) -> void:
	_update_weapon()
