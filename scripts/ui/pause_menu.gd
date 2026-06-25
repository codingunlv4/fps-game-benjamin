extends CanvasLayer

@onready var panel: Panel = $Panel
@onready var resume_button: Button = $Panel/VBox/ResumeButton
@onready var menu_button: Button = $Panel/VBox/MenuButton

func _ready() -> void:
	add_to_group("pause_menu")
	panel.visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

func toggle_pause() -> void:
	panel.visible = not panel.visible
	get_tree().paused = panel.visible
	var player := get_tree().get_first_node_in_group("player")
	if player:
		if panel.visible:
			player.disable_look()
		else:
			player.enable_look()

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	GameManager.return_to_menu()
