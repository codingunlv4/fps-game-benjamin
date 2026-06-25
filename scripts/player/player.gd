extends CharacterBody3D

const MOVE_SPEED := 6.0
const SPRINT_SPEED := 9.0
const JUMP_VELOCITY := 5.5
const MOUSE_SENSITIVITY := 0.002
const MAX_HEALTH := 100

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var raycast: RayCast3D = $Head/Camera3D/RayCast3D
@onready var muzzle_flash: OmniLight3D = $Head/Camera3D/GunModel/MuzzleFlash
@onready var gun_model: Node3D = $Head/Camera3D/GunModel
@onready var viewmodel_gun: Node3D = $Head/Camera3D/GunModel/ViewmodelGun
@onready var shoot_sound: AudioStreamPlayer3D = $ShootSound
@onready var reload_sound: AudioStreamPlayer3D = $ReloadSound
@onready var hurt_sound: AudioStreamPlayer3D = $HurtSound

var health: int = MAX_HEALTH
var ammo: int = 30
var max_ammo: int = 30
var damage: int = 25
var fire_rate: float = 0.12
var reload_time: float = 1.4
var can_shoot: bool = true
var is_reloading: bool = false
var look_enabled: bool = false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	camera.current = true
	muzzle_flash.light_energy = 0.0
	add_to_group("player")
	apply_weapon(GameManager.equipped_weapon_id)
	if not GameManager.weapon_changed.is_connected(_on_weapon_changed):
		GameManager.weapon_changed.connect(_on_weapon_changed)
	call_deferred("enable_look")

func apply_weapon(weapon_id: String) -> void:
	var weapon := WeaponDatabase.get_weapon(weapon_id)
	max_ammo = weapon["mag_size"]
	ammo = max_ammo
	damage = weapon["damage"]
	fire_rate = weapon["fire_rate"]
	reload_time = weapon["reload_time"]
	is_reloading = false
	can_shoot = true
	_update_gun_visual(weapon)

func _on_weapon_changed(weapon_id: String) -> void:
	apply_weapon(weapon_id)

func _update_gun_visual(weapon: Dictionary) -> void:
	gun_model.scale = weapon["gun_scale"]

func enable_look() -> void:
	if get_tree().paused:
		return
	look_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func disable_look() -> void:
	look_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return

	if event is InputEventMouseButton and event.pressed:
		if not look_enabled:
			enable_look()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and look_enabled:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		head.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()

	if event.is_action_pressed("reload") and not is_reloading and ammo < max_ammo:
		_reload()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else MOVE_SPEED

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()

	if Input.is_action_pressed("shoot") and can_shoot and not is_reloading:
		_shoot()

func _shoot() -> void:
	if ammo <= 0:
		return

	ammo -= 1
	can_shoot = false
	_flash_muzzle()
	shoot_sound.play()

	raycast.force_raycast_update()
	if raycast.is_colliding():
		var collider := raycast.get_collider()
		if collider and collider.has_method("take_damage"):
			collider.take_damage(damage)

	if not is_inside_tree():
		return
	await get_tree().create_timer(fire_rate).timeout
	if is_inside_tree():
		can_shoot = true

func _flash_muzzle() -> void:
	muzzle_flash.light_energy = 3.0
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.05).timeout
	if is_inside_tree():
		muzzle_flash.light_energy = 0.0

func _reload() -> void:
	is_reloading = true
	reload_sound.play()
	if not is_inside_tree():
		return
	await get_tree().create_timer(reload_time).timeout
	if is_inside_tree():
		ammo = max_ammo
		is_reloading = false

func take_damage(amount: int) -> void:
	health = max(health - amount, 0)
	hurt_sound.play()
	if health <= 0:
		_die()

func heal(amount: int) -> void:
	health = min(health + amount, MAX_HEALTH)

func _die() -> void:
	disable_look()
	GameManager.game_over.emit()
	get_tree().change_scene_to_file("res://scenes/ui/game_over_screen.tscn")

func _toggle_pause() -> void:
	var pause_menu := get_tree().get_first_node_in_group("pause_menu")
	if pause_menu:
		pause_menu.toggle_pause()
