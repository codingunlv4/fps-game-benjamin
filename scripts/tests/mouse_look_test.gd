extends SceneTree

const PASS := 0
const FAIL := 1

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var level: Node3D = load("res://scenes/levels/level_01_warehouse.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame

	var player: CharacterBody3D = get_first_node_in_group("player")
	if player == null:
		printerr("Mouse look test failed: player not found")
		quit(FAIL)
		return

	var head: Node3D = player.get_node("Head")
	var camera: Camera3D = player.get_node("Head/Camera3D")
	if not camera.current:
		printerr("Mouse look test failed: camera is not current")
		quit(FAIL)
		return

	var start_head_x: float = head.rotation.x
	var start_body_y: float = player.rotation.y

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.enable_look()

	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(120, -60)
	player._input(motion)
	await process_frame

	var yaw_changed: bool = not is_equal_approx(player.rotation.y, start_body_y)
	var pitch_changed: bool = not is_equal_approx(head.rotation.x, start_head_x)

	if not yaw_changed:
		printerr("Mouse look test failed: yaw did not change (y=%f)" % player.rotation.y)
		quit(FAIL)
		return

	if not pitch_changed:
		printerr("Mouse look test failed: pitch did not change (x=%f)" % head.rotation.x)
		quit(FAIL)
		return

	# Ensure HUD does not block mouse motion from reaching the player via GUI.
	var hud: CanvasLayer = level.get_node_or_null("HUD")
	if hud:
		var margin: Control = hud.get_node("MarginContainer")
		if margin.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			printerr("Mouse look test failed: HUD still captures mouse input")
			quit(FAIL)
			return

	print("Mouse look test passed")
	quit(PASS)
