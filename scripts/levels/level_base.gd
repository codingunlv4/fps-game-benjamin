extends Node3D

@onready var spawn_point: Marker3D = $SpawnPoint

var enemies_remaining: int = 0
var level_complete: bool = false
var enemies_remaining_label: Label

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const PAUSE_MENU_SCENE := preload("res://scenes/ui/pause_menu.tscn")

func _ready() -> void:
	add_to_group("level")
	_spawn_player()
	_add_ui()
	_count_enemies()
	_update_enemy_count()

func _spawn_player() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	player.global_position = spawn_point.global_position
	player.global_rotation = spawn_point.global_rotation

func _add_ui() -> void:
	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	var pause_menu := PAUSE_MENU_SCENE.instantiate()
	add_child(pause_menu)
	_add_level_overlay()

func _add_level_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "LevelOverlay"
	var label := Label.new()
	label.name = "EnemiesLabel"
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.offset_top = 60.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	add_child(canvas)
	enemies_remaining_label = label

func _count_enemies() -> void:
	enemies_remaining = get_tree().get_nodes_in_group("enemies").size()

func on_enemy_killed() -> void:
	enemies_remaining -= 1
	_update_enemy_count()
	if enemies_remaining <= 0 and not level_complete:
		level_complete = true
		_on_level_complete()

func _update_enemy_count() -> void:
	if enemies_remaining_label:
		enemies_remaining_label.text = "Enemies: %d" % max(enemies_remaining, 0)

func _on_level_complete() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("heal"):
		player.heal(30)

	await get_tree().create_timer(2.0).timeout
	GameManager.complete_level()
