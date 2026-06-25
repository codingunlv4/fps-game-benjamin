extends Control

@onready var stats_label: Label = $VBox/StatsLabel
@onready var menu_button: Button = $VBox/MenuButton

func _ready() -> void:
	stats_label.text = "Total Kills: %d\nCoins Earned: %d\nAll levels cleared!" % [
		GameManager.total_kills, GameManager.coins
	]
	menu_button.pressed.connect(_on_menu_pressed)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_menu_pressed() -> void:
	GameManager.return_to_menu()
