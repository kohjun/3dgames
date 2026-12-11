extends Node3D

## Cheerful PEAK/BOMBANANA-styled 3D Mart Staff & Checkout Clerk NPCs!
## - Patrolling Mart Staff wear bright polo + sunny apron + clipboard (zero dark security guard vibe!)
## - Checkout Clerk wears bright coral apron + store visor
## - Detects HEAD's alien facial expression glitches & TORSO's exposed green hands
## - Emits floor footstep vibrations so LEGS senses staff approaching in pitch darkness!

signal footstep_vibration(world_pos: Vector3, is_clerk: bool)

@export var npc_name: String = "마트 직원"
@export var is_clerk: bool = false
@export var move_speed: float = 2.35
@export var view_distance: float = 8.4
@export var view_half_angle_deg: float = 44.0

var waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _wait_timer: float = 0.0
var _time: float = 0.0
var _step_pulse_timer: float = 0.0

var _visual: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_brow: MeshInstance3D
var _right_brow: MeshInstance3D
var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D
var _status_label: Label3D
var _alert_level: float = 0.0
var _is_walking: bool = false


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

	var shirt_mat: StandardMaterial3D = VisualAssets.make_toon_mat(shirt_color, 0.46, 0.014)
	var apron_col: Color = Color(0.92, 0.34, 0.28) if is_clerk else Color(0.96, 0.78, 0.26)
	var apron_mat: StandardMaterial3D = VisualAssets.make_toon_mat(apron_col, 0.48, 0.011)
	var pants_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.32, 0.42), 0.56, 0.013)
	var shoe_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.92, 0.90, 0.85), 0.44, 0.011)
	var skin_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.98, 0.82, 0.68), 0.40, 0.013)
	var dark_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.16, 0.13, 0.11), 0.35, 0.0)
	var wood_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.74, 0.52, 0.28), 0.52, 0.008)

	# Torso + Cheerful Mart Apron + Name Tag
	var torso := MeshInstance3D.new()
	var t_mesh := CapsuleMesh.new()
	t_mesh.radius = 0.34
	t_mesh.height = 1.00
	torso.mesh = t_mesh
	torso.position.y = 0.96
	torso.layers = 1
	torso.material_override = shirt_mat
	_visual.add_child(torso)

	var apron := MeshInstance3D.new()
	var ap_m := BoxMesh.new()
	ap_m.size = Vector3(0.46, 0.66, 0.14)
	apron.mesh = ap_m
	apron.position = Vector3(0.0, 0.88, -0.27)
	apron.layers = 1
	apron.material_override = apron_mat
	_visual.add_child(apron)

	var nametag := MeshInstance3D.new()
	var ntm := BoxMesh.new()
	ntm.size = Vector3(0.16, 0.08, 0.04)
	nametag.mesh = ntm
	nametag.position = Vector3(-0.12, 1.12, -0.34)
	nametag.layers = 1
	nametag.material_override = VisualAssets.make_toon_mat(Color(0.99, 0.97, 0.90), 0.3, 0.006)
	_visual.add_child(nametag)

	# Articulated Legs + Sneakers
	for i in range(2):
		var side: float = -0.15 if i == 0 else 0.15
		var hip := Node3D.new()
		hip.position = Vector3(side, 0.60, 0.0)
		_visual.add_child(hip)
		if i == 0:
			_left_leg = hip
		else:
			_right_leg = hip

		var leg := MeshInstance3D.new()
		var l_mesh := CapsuleMesh.new()
		l_mesh.radius = 0.11
		l_mesh.height = 0.56
		leg.mesh = l_mesh
		leg.position.y = -0.28
		leg.layers = 1
		leg.material_override = pants_mat
		hip.add_child(leg)

		var shoe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.20, 0.13, 0.32)
		shoe.mesh = sm
		shoe.position = Vector3(0.0, -0.53, -0.05)
		shoe.layers = 1
		shoe.material_override = shoe_mat
		hip.add_child(shoe)

	# Articulated Arms + Clipboard (patrolling Mart Staff!)
	for i in range(2):
		var side: float = -0.42 if i == 0 else 0.42
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side, 1.24, 0.0)
		_visual.add_child(shoulder)
		if i == 0:
			_left_arm = shoulder
		else:
			_right_arm = shoulder

		var arm := MeshInstance3D.new()
		var am := CapsuleMesh.new()
		am.radius = 0.095
		am.height = 0.52
		arm.mesh = am
		arm.position.y = -0.22
		arm.layers = 1
		arm.material_override = shirt_mat
		shoulder.add_child(arm)

		var hand := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.092
		hm.height = 0.18
		hand.mesh = hm
		hand.position.y = -0.48
		hand.layers = 1
		hand.material_override = skin_mat
		shoulder.add_child(hand)

		if i == 1 and not is_clerk:
			var board := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.24, 0.03, 0.32)
			board.mesh = bm
			board.position = Vector3(0.0, -0.46, -0.15)
			board.rotation_degrees.x = 18.0
			board.layers = 1
			board.material_override = wood_mat
			shoulder.add_child(board)

	# Expressive Cartoon Head + Nose + Eyes + Eyebrows + Mart Visor Cap
	var head := MeshInstance3D.new()
	var h_mesh := SphereMesh.new()
	h_mesh.radius = 0.29
	h_mesh.height = 0.58
	head.mesh = h_mesh
	head.position.y = 1.72
	head.layers = 1
	head.material_override = skin_mat
	_visual.add_child(head)

	var nose := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.064
	nm.height = 0.13
	nose.mesh = nm
	nose.position = Vector3(0.0, 1.70, -0.29)
	nose.layers = 1
	nose.material_override = VisualAssets.make_toon_mat(Color(0.96, 0.68, 0.56), 0.42, 0.008)
	_visual.add_child(nose)

	var white_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.99, 0.99, 1.0), 0.2, 0.0)
	for i in range(2):
		var side: float = -0.105 if i == 0 else 0.105
		var sclera := MeshInstance3D.new()
		var scm := SphereMesh.new()
		scm.radius = 0.065
		scm.height = 0.14
		sclera.mesh = scm
		sclera.position = Vector3(side, 1.75, -0.23)
		sclera.layers = 1
		sclera.material_override = white_mat
		_visual.add_child(sclera)

		var pupil := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.036
		pm.height = 0.072
		pupil.mesh = pm
		pupil.position = Vector3(side, 1.75, -0.278)
		pupil.layers = 1
		pupil.material_override = dark_mat
		_visual.add_child(pupil)

		var brow := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(0.12, 0.032, 0.04)
		brow.mesh = brm
		brow.position = Vector3(side, 1.84, -0.265)
		brow.layers = 1
		brow.material_override = dark_mat
		_visual.add_child(brow)
		if i == 0:
			_left_brow = brow
		else:
			_right_brow = brow

	# Cheerful Mart Visor Cap (coral for clerk, mint-green for patrolling staff)
	var cap_col: Color = Color(0.90, 0.28, 0.26) if is_clerk else Color(0.18, 0.72, 0.54)
	var cap_mat: StandardMaterial3D = VisualAssets.make_toon_mat(cap_col, 0.44, 0.012)
	var cap_crown := MeshInstance3D.new()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.28
	ccm.bottom_radius = 0.29
	ccm.height = 0.16
	cap_crown.mesh = ccm
	cap_crown.position = Vector3(0.0, 1.95, 0.0)
	cap_crown.layers = 1
	cap_crown.material_override = cap_mat
	_visual.add_child(cap_crown)

	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.42, 0.048, 0.28)
	visor.mesh = vm
	visor.position = Vector3(0.0, 1.88, -0.20)
	visor.rotation_degrees.x = 10.0
	visor.layers = 1
	visor.material_override = cap_mat
	_visual.add_child(visor)

	# Floor vision cone indicator (Layer 1 ONLY — HEAD sees where staff are looking!)
	if not is_clerk:
		_cone = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 2.55
		cm.height = 5.2
		_cone.mesh = cm
		_cone.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_cone.position = Vector3(0.0, 0.06, -2.8)
		_cone.layers = 1
		_cone_mat = StandardMaterial3D.new()
		_cone_mat.albedo_color = Color(1.0, 0.86, 0.30, 0.16)
		_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cone.material_override = _cone_mat
		add_child(_cone)

	_status_label = Label3D.new()
	_status_label.text = ""
	_status_label.font_size = 56
	_status_label.pixel_size = 0.008
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.outline_size = 12
	_status_label.position = Vector3(0.0, 2.48, 0.0)
	_status_label.layers = 1
	add_child(_status_label)


func set_clerk_prompt_bubble(text: String) -> void:
	if is_clerk and _status_label != null:
		_status_label.text = text
		_status_label.modulate = Color(1.0, 0.94, 0.56)


func evaluate_player(player_pos: Vector3, face_weirdness: float, suspicious_hands: bool, delta: float) -> Dictionary:
	_time += delta
	_update_patrol(delta)
	_animate_limbs()

	# Emit periodic footstep vibration pulses on floor for LEGS's dark vibration sonar!
	_step_pulse_timer -= delta
	if _is_walking and _step_pulse_timer <= 0.0:
		_step_pulse_timer = 0.62
		footstep_vibration.emit(global_position, false)
	elif is_clerk and _step_pulse_timer <= 0.0:
		_step_pulse_timer = 1.65
		footstep_vibration.emit(global_position, true)

	var to_player: Vector3 = player_pos - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	var in_sight: bool = false
	var effective_dist: float = 5.4 if is_clerk else view_distance
	if dist < effective_dist and dist > 0.01:
		var dir: Vector3 = to_player / dist
		var cos_ang: float = forward.dot(dir)
		if cos_ang > cos(deg_to_rad(view_half_angle_deg)) or dist < 2.6:
			in_sight = true

	var suspicion_rate: float = 0.0
	if in_sight:
		if face_weirdness > 0.15:
			suspicion_rate += 10.0 + face_weirdness * 22.0
		if suspicious_hands:
			suspicion_rate += 9.5

	if suspicion_rate > 0.5:
		_alert_level = minf(1.0, _alert_level + delta * 1.5)
		if not is_clerk:
			var target_yaw: float = atan2(-to_player.x, -to_player.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 3.4))
	else:
		_alert_level = maxf(0.0, _alert_level - delta * 1.1)

	_update_visual_feedback(suspicion_rate > 0.5)
	return {
		"suspicion_rate": suspicion_rate,
		"looking_at_player": in_sight,
		"dist": dist,
	}


func _update_patrol(delta: float) -> void:
	_is_walking = false
	if is_clerk or waypoints.size() < 2:
		if _visual != null:
			_visual.position.y = sin(_time * 2.4) * 0.022
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		return

	var target: Vector3 = waypoints[_wp_idx]
	var diff: Vector3 = target - global_position
	diff.y = 0.0
	if diff.length() < 0.35:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		_wait_timer = 1.1
		return

	_is_walking = true
	var dir: Vector3 = diff.normalized()
	global_position += dir * move_speed * delta
	var desired_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 5.0))
	if _visual != null:
		_visual.position.y = absf(sin(_time * 8.2)) * 0.055


func _animate_limbs() -> void:
	var swing: float = sin(_time * 8.2) * (0.46 if _is_walking else 0.04)
	if _left_leg != null and _right_leg != null:
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
	if _left_arm != null and _right_arm != null:
		_left_arm.rotation.x = -swing * 0.72
		_right_arm.rotation.x = (-0.42 if not is_clerk else 0.0) + swing * 0.38
	if _left_brow != null and _right_brow != null:
		var frown: float = _alert_level * 26.0
		_left_brow.rotation_degrees.z = -frown
		_right_brow.rotation_degrees.z = frown


func _update_visual_feedback(is_spotting: bool) -> void:
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(0.95, 0.30, 0.25, 0.32) if is_spotting else Color(1.0, 0.86, 0.30, 0.16)

	if _status_label == null or is_clerk:
		return
	if _alert_level > 0.65:
		_status_label.text = "[ ! ] 저 손님 표정이 이상한데?!"
		_status_label.modulate = Color(1.0, 0.38, 0.26)
	elif _alert_level > 0.18:
		_status_label.text = "[ ? ]"
		_status_label.modulate = Color(1.0, 0.90, 0.30)
	else:
		_status_label.text = ""
