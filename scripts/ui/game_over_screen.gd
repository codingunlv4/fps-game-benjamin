extends Control

@onready var retry_button: Button = $VBox/RetryButton
@onready var menu_button: Button = $VBox/MenuButton
@onready var stats_label: Label = $VBox/StatsLabel

func _ready() -> void:
	stats_label.text = "Kills: %d" % GameManager.total_kills
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_retry_pressed() -> void:
	GameManager.start_new_game()

func _on_menu_pressed() -> void:
	GameManager.return_to_menu()
