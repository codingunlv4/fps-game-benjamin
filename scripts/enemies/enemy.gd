extends CharacterBody3D

enum State { IDLE, PATROL, CHASE, ATTACK }

const MOVE_SPEED := 3.5
const CHASE_SPEED := 5.0
const ATTACK_RANGE := 2.0
const DETECT_RANGE := 18.0
const ATTACK_DAMAGE := 12
const ATTACK_COOLDOWN := 1.2
const MAX_HEALTH := 50

@export var patrol_points: Array[Vector3] = []
@export var start_position: Vector3 = Vector3.ZERO

@onready var mesh: MeshInstance3D = $Body
@onready var hit_sound: AudioStreamPlayer3D = $HitSound
@onready var death_sound: AudioStreamPlayer3D = $DeathSound

var health: int = MAX_HEALTH
var state: State = State.IDLE
var target: Node3D = null
var patrol_index: int = 0
var attack_cooldown: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _idle_timer: float = 0.0
var _is_dead: bool = false

func _ready() -> void:
	add_to_group("enemies")
	if start_position == Vector3.ZERO:
		start_position = global_position
	if patrol_points.is_empty():
		patrol_points = [
			start_position + Vector3(3, 0, 0),
			start_position + Vector3(-3, 0, 0),
			start_position + Vector3(0, 0, 3),
		]

func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	if attack_cooldown > 0.0:
		attack_cooldown = max(attack_cooldown - delta, 0.0)

	if not is_on_floor():
		velocity.y -= gravity * delta

	_find_target()
	_update_state()
	_execute_state(delta)
	move_and_slide()

func _find_target() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		target = null
		return
	var player: Node3D = players[0]
	var dist := global_position.distance_to(player.global_position)
	if dist <= DETECT_RANGE:
		target = player
	elif state != State.ATTACK:
		target = null

func _update_state() -> void:
	if target == null:
		state = State.PATROL if patrol_points.size() > 0 else State.IDLE
		return

	var dist := global_position.distance_to(target.global_position)
	if dist <= ATTACK_RANGE:
		state = State.ATTACK
	elif dist <= DETECT_RANGE:
		state = State.CHASE
	else:
		state = State.PATROL

func _execute_state(delta: float) -> void:
	match state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED)
			velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED)
			_idle_timer -= delta
			if _idle_timer <= 0.0:
				state = State.PATROL
				_idle_timer = randf_range(1.0, 3.0)

		State.PATROL:
			var point := patrol_points[patrol_index]
			var dir := (point - global_position)
			dir.y = 0.0
			if dir.length() < 0.5:
				patrol_index = (patrol_index + 1) % patrol_points.size()
			else:
				dir = dir.normalized()
				velocity.x = dir.x * MOVE_SPEED
				velocity.z = dir.z * MOVE_SPEED
				look_at(global_position + dir, Vector3.UP)

		State.CHASE:
			var dir := (target.global_position - global_position)
			dir.y = 0.0
			dir = dir.normalized()
			velocity.x = dir.x * CHASE_SPEED
			velocity.z = dir.z * CHASE_SPEED
			look_at(global_position + dir, Vector3.UP)

		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, CHASE_SPEED)
			velocity.z = move_toward(velocity.z, 0.0, CHASE_SPEED)
			if target:
				var dir := target.global_position - global_position
				dir.y = 0.0
				if dir.length_squared() > 0.01:
					look_at(global_position + dir.normalized(), Vector3.UP)
			if attack_cooldown <= 0.0 and target and target.has_method("take_damage"):
				_attack()

func _attack() -> void:
	attack_cooldown = ATTACK_COOLDOWN
	target.take_damage(ATTACK_DAMAGE)

func take_damage(amount: int) -> void:
	if _is_dead:
		return
	health -= amount
	hit_sound.play()
	_flash_red()
	if health <= 0:
		_die()

func _flash_red() -> void:
	var mat := mesh.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	var original := mat.albedo_color
	mat.albedo_color = Color(1.0, 0.2, 0.2)
	var tween := create_tween()
	tween.tween_interval(0.1)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mat):
			mat.albedo_color = original
	)

func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	GameManager.register_kill()
	death_sound.play()
	var level := get_tree().get_first_node_in_group("level")
	if level and level.has_method("on_enemy_killed"):
		level.on_enemy_killed()
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ZERO, 0.3)
	tween.finished.connect(queue_free)
