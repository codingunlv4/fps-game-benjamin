extends Control

@onready var username_field: LineEdit = $Panel/Margin/VBox/UsernameField
@onready var password_field: LineEdit = $Panel/Margin/VBox/PasswordField
@onready var status_label: Label = $Panel/Margin/VBox/StatusLabel
@onready var login_button: Button = $Panel/Margin/VBox/LoginButton
@onready var register_button: Button = $Panel/Margin/VBox/RegisterButton

func _ready() -> void:
	login_button.pressed.connect(_on_login_pressed)
	register_button.pressed.connect(_on_register_pressed)
	password_field.text_submitted.connect(_on_login_pressed)
	username_field.text_submitted.connect(_on_login_pressed)
	AuthManager.login_failed.connect(_on_auth_failed)
	AuthManager.register_failed.connect(_on_auth_failed)
	AuthManager.login_succeeded.connect(_on_login_succeeded)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if AuthManager.is_logged_in:
		_go_to_main_menu()

func _on_login_pressed() -> void:
	status_label.text = ""
	AuthManager.login(username_field.text, password_field.text)

func _on_register_pressed() -> void:
	status_label.text = ""
	if AuthManager.register(username_field.text, password_field.text):
		status_label.text = "Account created! Logging in..."
		status_label.modulate = Color(0.5, 1.0, 0.6)

func _on_auth_failed(reason: String) -> void:
	status_label.text = reason
	status_label.modulate = Color(1.0, 0.45, 0.45)

func _on_login_succeeded(_username: String) -> void:
	_go_to_main_menu()

func _go_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
