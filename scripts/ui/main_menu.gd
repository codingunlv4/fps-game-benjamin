extends Control

@onready var title_label: Label = $VBox/Title
@onready var user_label: Label = $VBox/UserLabel
@onready var start_button: Button = $VBox/StartButton
@onready var logout_button: Button = $VBox/LogoutButton
@onready var quit_button: Button = $VBox/QuitButton
@onready var progress_label: Label = $VBox/ProgressLabel

func _ready() -> void:
	if not AuthManager.is_logged_in:
		get_tree().change_scene_to_file("res://scenes/ui/login_screen.tscn")
		return
	start_button.pressed.connect(_on_start_pressed)
	logout_button.pressed.connect(_on_logout_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	_update_user_label()
	_update_progress_label()
	GameManager.coins_changed.connect(_on_progress_changed)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _update_user_label() -> void:
	user_label.text = "Logged in as: %s" % AuthManager.get_username()

func _update_progress_label() -> void:
	progress_label.text = "Coins: %d  |  Weapons owned: %d  |  Equipped: %s" % [
		GameManager.coins,
		GameManager.get_owned_weapon_count(),
		GameManager.get_equipped_weapon_name(),
	]

func _on_progress_changed(_amount: int) -> void:
	_update_progress_label()

func _on_start_pressed() -> void:
	GameManager.start_new_game()

func _on_logout_pressed() -> void:
	AuthManager.logout()

func _on_quit_pressed() -> void:
	GameManager.save_progress()
	get_tree().quit()
