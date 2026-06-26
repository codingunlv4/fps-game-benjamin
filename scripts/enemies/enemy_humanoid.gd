extends Node3D

const TORSO_Y := 1.05
const HEAD_Y := 1.62

var _torso: MeshInstance3D
var _head: Node3D
var _hood: MeshInstance3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _eye_meshes: Array[MeshInstance3D] = []
var _body_materials: Array[StandardMaterial3D] = []
var _walk_phase: float = 0.0
var _idle_phase: float = randf() * TAU
var _attack_busy: bool = false
var _base_torso_rot_x: float = -0.08


func _ready() -> void:
	_build_humanoid()


func _build_humanoid() -> void:
	var cloth := _make_material(Color(0.06, 0.05, 0.07), 0.0)
	var skin := _make_material(Color(0.34, 0.28, 0.26), 0.04)
	var hood_mat := _make_material(Color(0.03, 0.02, 0.03), 0.0)
	var eye_mat := _make_material(Color(1.0, 0.12, 0.05, 1.0), 3.0, true)

	_torso = _add_box_mesh("Torso", Vector3(0.46, 0.62, 0.2), Vector3(0.0, TORSO_Y, 0.0), cloth)
	_torso.rotation.x = _base_torso_rot_x

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, HEAD_Y, 0.02)
	add_child(_head)

	var head_mesh := _add_mesh_to(_head, "HeadMesh", SphereMesh.new(), skin)
	var sphere := head_mesh.mesh as SphereMesh
	sphere.radius = 0.19
	sphere.height = 0.38
	head_mesh.position = Vector3.ZERO

	_hood = _add_mesh_to(_head, "Hood", BoxMesh.new(), hood_mat)
	var hood_box := _hood.mesh as BoxMesh
	hood_box.size = Vector3(0.44, 0.22, 0.4)
	_hood.position = Vector3(0.0, 0.12, -0.04)
	_hood.rotation.x = -0.2

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.name = "Eye" if side < 0.0 else "EyeR"
		var eye_sphere := SphereMesh.new()
		eye_sphere.radius = 0.035
		eye_sphere.height = 0.07
		eye.mesh = eye_sphere
		eye.material_override = eye_mat
		eye.position = Vector3(0.07 * side, 0.02, -0.15)
		_head.add_child(eye)
		_eye_meshes.append(eye)

	_left_leg = _build_limb("LeftLeg", Vector3(-0.13, 0.72, 0.0), Vector3(0.13, 0.38, 0.13), cloth, -0.36)
	_right_leg = _build_limb("RightLeg", Vector3(0.13, 0.72, 0.0), Vector3(0.13, 0.38, 0.13), cloth, -0.36)
	_left_arm = _build_limb("LeftArm", Vector3(-0.3, 1.28, 0.0), Vector3(0.1, 0.34, 0.1), skin, -0.55)
	_right_arm = _build_limb("RightArm", Vector3(0.3, 1.28, 0.0), Vector3(0.1, 0.34, 0.1), skin, -0.55)

	var aura := OmniLight3D.new()
	aura.name = "EvilAura"
	aura.light_color = Color(0.9, 0.08, 0.04, 1.0)
	aura.light_energy = 0.35
	aura.omni_range = 2.2
	aura.position = Vector3(0.0, 1.0, 0.0)
	add_child(aura)


func _build_limb(
	limb_name: String,
	pivot_pos: Vector3,
	size: Vector3,
	mat: StandardMaterial3D,
	mesh_offset_y: float
) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = pivot_pos
	add_child(pivot)
	_add_mesh_to(pivot, limb_name + "Mesh", BoxMesh.new(), mat, Vector3(0.0, mesh_offset_y, 0.0), size)
	return pivot


func _add_box_mesh(
	node_name: String,
	size: Vector3,
	pos: Vector3,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	add_child(mesh_inst)
	_body_materials.append(mat)
	return mesh_inst


func _add_mesh_to(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	mat: StandardMaterial3D,
	pos: Vector3 = Vector3.ZERO,
	size: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	if mesh is BoxMesh and size != Vector3.ZERO:
		(mesh as BoxMesh).size = size
	mesh_inst.mesh = mesh
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)
	_body_materials.append(mat)
	return mesh_inst


func _make_material(color: Color, emission_energy: float, is_eye: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85 if not is_eye else 0.2
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
	return mat


func update_pose(delta: float, horizontal_speed: float, state_name: String) -> void:
	_idle_phase += delta
	var moving := horizontal_speed > 0.25
	var chasing := state_name == "CHASE" or state_name == "INVESTIGATE"
	var attacking := state_name == "ATTACK"

	if moving and not _attack_busy:
		_walk_phase += delta * horizontal_speed * 1.35
		var swing := sin(_walk_phase) * 0.5
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		_left_arm.rotation.x = -swing * 0.55
		if not _attack_busy:
			_right_arm.rotation.x = swing * 0.55
		_torso.position.y = TORSO_Y + abs(sin(_walk_phase * 2.0)) * 0.035
	elif not _attack_busy:
		_left_leg.rotation.x = move_toward(_left_leg.rotation.x, 0.0, delta * 4.0)
		_right_leg.rotation.x = move_toward(_right_leg.rotation.x, 0.0, delta * 4.0)
		_left_arm.rotation.x = move_toward(_left_arm.rotation.x, 0.0, delta * 4.0)
		_right_arm.rotation.x = move_toward(_right_arm.rotation.x, 0.0, delta * 4.0)
		_torso.position.y = TORSO_Y
		_torso.scale.y = 1.0 + sin(_idle_phase * 1.4) * 0.018
		_head.rotation.y = sin(_idle_phase * 0.65) * 0.22
		_head.rotation.x = sin(_idle_phase * 0.9) * 0.04

	var lean := -0.08
	if chasing:
		lean = -0.18
	if attacking:
		lean = -0.12
	_torso.rotation.x = move_toward(_torso.rotation.x, lean, delta * 3.0)

	var pulse := 2.5 + sin(_idle_phase * 4.0) * 0.8
	if chasing or attacking:
		pulse = 4.0 + sin(_idle_phase * 8.0) * 1.2
	for eye in _eye_meshes:
		var eye_mat := eye.material_override as StandardMaterial3D
		if eye_mat:
			eye_mat.emission_energy_multiplier = pulse


func play_attack(on_strike: Callable) -> void:
	if _attack_busy:
		return
	_attack_busy = true
	var tween := create_tween()
	tween.tween_property(_right_arm, "rotation:x", -1.4, 0.22).set_trans(Tween.TRANS_BACK)
	tween.tween_property(_right_arm, "rotation:x", 0.85, 0.1).set_trans(Tween.TRANS_EXPO)
	tween.tween_callback(func() -> void:
		on_strike.call()
	)
	tween.tween_property(_right_arm, "rotation:x", 0.0, 0.25)
	tween.finished.connect(func() -> void:
		_attack_busy = false
	)


func flash_damage() -> void:
	for mat in _body_materials:
		var original := mat.albedo_color
		mat.albedo_color = Color(0.85, 0.15, 0.12)
		var tween := create_tween()
		tween.tween_interval(0.08)
		tween.tween_callback(func() -> void:
			if is_instance_valid(mat):
				mat.albedo_color = original
		)


func play_death(on_finished: Callable) -> void:
	_attack_busy = true
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "rotation:x", -1.2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position:y", position.y - 0.35, 0.45)
	for eye in _eye_meshes:
		var eye_mat := eye.material_override as StandardMaterial3D
		if eye_mat:
			tween.tween_property(eye_mat, "emission_energy_multiplier", 0.0, 0.35)
	tween.set_parallel(false)
	tween.tween_interval(0.15)
	tween.tween_callback(on_finished)
