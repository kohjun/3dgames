extends Node3D
class_name GuardNPC

## Patrolling mart guard or stationary checkout clerk.
## Watches the TrenchcoatRig; builds suspicion when the aliens wobble, collapse, or act weird.

@export var npc_name: String = "마트 경비원"
@export var is_clerk: bool = false
@export var move_speed: float = 2.5
@export var view_distance: float = 8.5
@export var view_half_angle_deg: float = 42.0

var waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _wait_timer: float = 0.0
var _time: float = 0.0
var _calm_until: float = 0.0

var _visual: Node3D
var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D
var _status_label: Label3D
var _alert_level: float = 0.0 # 0..1 local visual state


func setup(p_name: String, p_is_clerk: bool, p_waypoints: Array, p_shirt_color: Color) -> void:
	npc_name = p_name
	is_clerk = p_is_clerk
	waypoints.clear()
	for wp in p_waypoints:
		waypoints.append(wp as Vector3)
	if waypoints.size() > 0:
		global_position = waypoints[0]
	_build_visual(p_shirt_color)


func _build_visual(shirt_color: Color) -> void:
	_visual = Node3D.new()
	add_child(_visual)

	# Torso
	var torso := MeshInstance3D.new()
	var t_mesh := CapsuleMesh.new()
	t_mesh.radius = 0.34
	t_mesh.height = 1.05
	torso.mesh = t_mesh
	torso.position.y = 0.92
	var t_mat := StandardMaterial3D.new()
	t_mat.albedo_color = shirt_color
	t_mat.roughness = 0.55
	torso.material_override = t_mat
	_visual.add_child(torso)

	# Legs
	for side in [-0.15, 0.15]:
		var leg := MeshInstance3D.new()
		var l_mesh := CylinderMesh.new()
		l_mesh.top_radius = 0.11
		l_mesh.bottom_radius = 0.10
		l_mesh.height = 0.62
		leg.mesh = l_mesh
		leg.position = Vector3(side, 0.31, 0)
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_color = Color(0.18, 0.22, 0.30)
		leg.material_override = l_mat
		_visual.add_child(leg)

	# Head
	var head := MeshInstance3D.new()
	var h_mesh := SphereMesh.new()
	h_mesh.radius = 0.27
	h_mesh.height = 0.54
	head.mesh = h_mesh
	head.position.y = 1.68
	var h_mat := StandardMaterial3D.new()
	h_mat.albedo_color = Color(0.96, 0.80, 0.68)
	h_mat.roughness = 0.45
	head.material_override = h_mat
	_visual.add_child(head)

	# Cap visor
	var cap := MeshInstance3D.new()
	var c_mesh := BoxMesh.new()
	c_mesh.size = Vector3(0.46, 0.12, 0.54)
	cap.mesh = c_mesh
	cap.position = Vector3(0, 1.90, -0.06)
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color(0.14, 0.22, 0.42) if not is_clerk else Color(0.86, 0.22, 0.22)
	cap.material_override = c_mat
	_visual.add_child(cap)

	# Eyes
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.08, 0.08, 0.10)
	for side in [-0.09, 0.09]:
		var eye := MeshInstance3D.new()
		var e_mesh := SphereMesh.new()
		e_mesh.radius = 0.04
		e_mesh.height = 0.08
		eye.mesh = e_mesh
		eye.position = Vector3(side, 1.70, -0.24)
		eye.material_override = eye_mat
		_visual.add_child(eye)

	# Floor vision cone indicator (only for patrolling guard)
	if not is_clerk:
		_cone = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.15
		cm.bottom_radius = 2.6
		cm.height = 5.4
		_cone.mesh = cm
		_cone.rotation_degrees = Vector3(90, 0, 0)
		_cone.position = Vector3(0, 0.08, -2.9)
		_cone_mat = StandardMaterial3D.new()
		_cone_mat.albedo_color = Color(1.0, 0.88, 0.28, 0.18)
		_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cone.material_override = _cone_mat
		add_child(_cone)

	# Floating ? / ! status label
	_status_label = Label3D.new()
	_status_label.text = ""
	_status_label.font_size = 56
	_status_label.pixel_size = 0.008
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.outline_size = 10
	_status_label.position = Vector3(0, 2.38, 0)
	add_child(_status_label)


func soothe(duration: float = 3.5) -> void:
	_calm_until = _time + duration
	_alert_level = 0.0
	if _status_label != null:
		_status_label.text = "오케이~ 좋은 하루!"
		_status_label.modulate = Color(0.45, 1.0, 0.65)


func evaluate_player(player_pos: Vector3, wobble_ratio: float, is_collapsed: bool, arms_flailing: bool, delta: float) -> float:
	_time += delta
	_update_patrol(delta)

	var to_player := player_pos - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	var in_sight := false
	if dist < view_distance and dist > 0.01:
		var dir := to_player / dist
		var cos_ang := forward.dot(dir)
		if cos_ang > cos(deg_to_rad(view_half_angle_deg)) or dist < 2.2:
			in_sight = true

	var suspicion_rate: float = 0.0
	if _time < _calm_until:
		if _cone_mat != null:
			_cone_mat.albedo_color = Color(0.35, 0.95, 0.62, 0.15)
		return 0.0

	if in_sight:
		if is_collapsed:
			suspicion_rate = 38.0
		elif wobble_ratio > 0.48:
			suspicion_rate = 14.0 + (wobble_ratio - 0.48) * 32.0
		elif arms_flailing:
			suspicion_rate = 12.0
		elif dist < 3.6 and not is_clerk:
			# Close scrutiny — Head should use R bluff or keep walking smoothly!
			suspicion_rate = 4.5

	if suspicion_rate > 0.5:
		_alert_level = minf(1.0, _alert_level + delta * 1.4)
		if not is_clerk:
			# Turn slightly toward suspicious trenchcoat
			var target_yaw := atan2(-to_player.x, -to_player.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 3.5))
	else:
		_alert_level = maxf(0.0, _alert_level - delta * 0.9)

	_update_visual_feedback(suspicion_rate > 0.5, is_collapsed)
	return suspicion_rate


func _update_patrol(delta: float) -> void:
	if is_clerk or waypoints.size() < 2:
		if _visual != null:
			_visual.position.y = sin(_time * 2.4) * 0.03
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		return

	var target := waypoints[_wp_idx]
	var diff := target - global_position
	diff.y = 0.0
	if diff.length() < 0.35:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		_wait_timer = 1.1
		return

	var dir := diff.normalized()
	global_position += dir * move_speed * delta
	var desired_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 5.0))
	if _visual != null:
		_visual.position.y = absf(sin(_time * 8.0)) * 0.07


func _update_visual_feedback(is_spotting: bool, is_collapsed: bool) -> void:
	if _cone_mat != null:
		if is_spotting:
			_cone_mat.albedo_color = Color(1.0, 0.25, 0.22, 0.32)
		else:
			_cone_mat.albedo_color = Color(1.0, 0.88, 0.28, 0.16)

	if _status_label == null:
		return
	if _time < _calm_until:
		return
	if is_collapsed and is_spotting:
		_status_label.text = "!!! 외계인이다!!"
		_status_label.modulate = Color(1.0, 0.25, 0.25)
	elif _alert_level > 0.55:
		_status_label.text = "?! 수상한데..."
		_status_label.modulate = Color(1.0, 0.52, 0.22)
	elif _alert_level > 0.15:
		_status_label.text = "?"
		_status_label.modulate = Color(1.0, 0.92, 0.30)
	else:
		_status_label.text = ""
