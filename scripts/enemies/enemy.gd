extends CharacterBody3D

enum State { IDLE, PATROL, CHASE, INVESTIGATE, ATTACK }

const MOVE_SPEED := 3.2
const CHASE_SPEED := 5.8
const INVESTIGATE_SPEED := 4.2
const ATTACK_RANGE := 2.2
const DETECT_RANGE := 20.0
const ATTACK_DAMAGE := 14
const ATTACK_COOLDOWN := 1.1
const MAX_HEALTH := 55
const LOST_SIGHT_TIME := 4.0
const INVESTIGATE_STOP_DIST := 1.2
const EYE_HEIGHT := 1.55

@export var patrol_points: Array[Vector3] = []
@export var start_position: Vector3 = Vector3.ZERO

@onready var humanoid: Node3D = $Humanoid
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
var _attack_winding: bool = false
var _lost_sight_timer: float = 0.0
var _last_known_position: Vector3 = Vector3.ZERO
var _has_last_known: bool = false


func _ready() -> void:
	add_to_group("enemies")
	if start_position == Vector3.ZERO:
		start_position = global_position
	if patrol_points.is_empty():
		patrol_points = [
			start_position + Vector3(4, 0, 0),
			start_position + Vector3(-4, 0, 2),
			start_position + Vector3(0, 0, -4),
		]
	_idle_timer = randf_range(0.5, 2.0)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	if attack_cooldown > 0.0:
		attack_cooldown = max(attack_cooldown - delta, 0.0)

	if not is_on_floor():
		velocity.y -= gravity * delta

	_find_target(delta)
	_update_state()
	_execute_state(delta)
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if humanoid and humanoid.has_method("update_pose"):
		humanoid.update_pose(delta, horizontal_speed, State.keys()[state])


func _find_target(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		target = null
		_has_last_known = false
		return

	var player: Node3D = players[0]
	var dist := global_position.distance_to(player.global_position)
	var can_see := _has_line_of_sight(player)

	if can_see and dist <= DETECT_RANGE:
		target = player
		_last_known_position = player.global_position
		_has_last_known = true
		_lost_sight_timer = 0.0
	elif target != null:
		if can_see:
			_last_known_position = player.global_position
			_has_last_known = true
			_lost_sight_timer = 0.0
		else:
			_lost_sight_timer += delta
			if _lost_sight_timer >= LOST_SIGHT_TIME:
				target = null


func _has_line_of_sight(player: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, EYE_HEIGHT, 0.0)
	var to := player.global_position + Vector3(0.0, 1.4, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var result := space.intersect_ray(query)
	if result.is_empty():
		return true
	var collider: Object = result.get("collider")
	if collider == null:
		return false
	if collider == player:
		return true
	if collider is Node:
		return player.is_ancestor_of(collider as Node)
	return false


func _update_state() -> void:
	if target == null:
		if _has_last_known and global_position.distance_to(_last_known_position) > INVESTIGATE_STOP_DIST:
			state = State.INVESTIGATE
		else:
			_has_last_known = false
			state = State.PATROL if patrol_points.size() > 0 else State.IDLE
		return

	var dist := global_position.distance_to(target.global_position)
	if dist <= ATTACK_RANGE:
		state = State.ATTACK
	elif dist <= DETECT_RANGE and _has_line_of_sight(target):
		state = State.CHASE
	elif _has_last_known:
		state = State.INVESTIGATE
	else:
		state = State.PATROL


func _execute_state(delta: float) -> void:
	match state:
		State.IDLE:
			_dampen_horizontal(MOVE_SPEED)
			_idle_timer -= delta
			if _idle_timer <= 0.0:
				state = State.PATROL
				_idle_timer = randf_range(1.5, 4.0)

		State.PATROL:
			var point := patrol_points[patrol_index]
			var dir := point - global_position
			dir.y = 0.0
			if dir.length() < 0.6:
				patrol_index = (patrol_index + 1) % patrol_points.size()
				_idle_timer = randf_range(0.4, 1.2)
				state = State.IDLE
			else:
				_move_in_direction(dir.normalized(), MOVE_SPEED)

		State.CHASE:
			var dir := target.global_position - global_position
			dir.y = 0.0
			_move_in_direction(dir.normalized(), CHASE_SPEED)

		State.INVESTIGATE:
			var dir := _last_known_position - global_position
			dir.y = 0.0
			if dir.length() <= INVESTIGATE_STOP_DIST:
				_has_last_known = false
				state = State.PATROL
			else:
				_move_in_direction(dir.normalized(), INVESTIGATE_SPEED)
			if target and _has_line_of_sight(target):
				state = State.CHASE

		State.ATTACK:
			_dampen_horizontal(CHASE_SPEED)
			if target:
				_face_target(target.global_position)
			if attack_cooldown <= 0.0 and not _attack_winding and target:
				_begin_attack()


func _move_in_direction(dir: Vector3, speed: float) -> void:
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if dir.length_squared() > 0.01:
		_face_target(global_position + dir)


func _face_target(look_pos: Vector3) -> void:
	var dir := look_pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.01:
		look_at(global_position + dir.normalized(), Vector3.UP)


func _dampen_horizontal(rate: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, rate)
	velocity.z = move_toward(velocity.z, 0.0, rate)


func _begin_attack() -> void:
	if _attack_winding or humanoid == null:
		return
	_attack_winding = true
	if humanoid.has_method("play_attack"):
		humanoid.play_attack(_strike)
	else:
		_strike()


func _strike() -> void:
	_attack_winding = false
	attack_cooldown = ATTACK_COOLDOWN
	if target == null or not target.has_method("take_damage"):
		return
	var dist := global_position.distance_to(target.global_position)
	if dist <= ATTACK_RANGE * 1.25:
		target.take_damage(ATTACK_DAMAGE)


func take_damage(amount: int) -> void:
	if _is_dead:
		return
	health -= amount
	hit_sound.play()
	if humanoid and humanoid.has_method("flash_damage"):
		humanoid.flash_damage()
	if health <= 0:
		_die()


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
	if humanoid and humanoid.has_method("play_death"):
		humanoid.play_death(queue_free)
	else:
		queue_free()
