extends Node3D

## Stylized cartoon 3D Mart Security Guard & Checkout Clerk with cel-shading, ink outlines,
## articulated walking limbs, expressive eyebrows, security badge/apron, and flashlight!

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

	var shirt_mat: StandardMaterial3D = VisualAssets.make_toon_mat(shirt_color, 0.50, 0.014)
	var pants_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.16, 0.20, 0.28), 0.58, 0.013)
	var shoe_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.11, 0.12, 0.15), 0.45, 0.012)
	var skin_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.97, 0.80, 0.67), 0.42, 0.013)
	var gold_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.96, 0.78, 0.20), 0.25, 0.008, 0.25)
	var dark_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.10, 0.11, 0.14), 0.35, 0.0)

	# Torso
	var torso := MeshInstance3D.new()
	var t_mesh := CapsuleMesh.new()
	t_mesh.radius = 0.34
	t_mesh.height = 1.02
	torso.mesh = t_mesh
	torso.position.y = 0.96
	torso.material_override = shirt_mat
	_visual.add_child(torso)

	if is_clerk:
		# Cute green mart apron on Checkout Clerk
		var apron := MeshInstance3D.new()
		var ap_m := BoxMesh.new()
		ap_m.size = Vector3(0.46, 0.62, 0.16)
		apron.mesh = ap_m
		apron.position = Vector3(0, 0.90, -0.26)
		apron.material_override = VisualAssets.make_toon_mat(Color(0.24, 0.76, 0.48), 0.5, 0.010)
		_visual.add_child(apron)
	else:
		# Utility belt + gold security buckle + chest badge
		var belt := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.35
		bm.bottom_radius = 0.35
		bm.height = 0.10
		belt.mesh = bm
		belt.position.y = 0.68
		belt.material_override = shoe_mat
		_visual.add_child(belt)

		var buckle := MeshInstance3D.new()
		var bkm := BoxMesh.new()
		bkm.size = Vector3(0.14, 0.11, 0.08)
		buckle.mesh = bkm
		buckle.position = Vector3(0, 0.68, -0.34)
		buckle.material_override = gold_mat
		_visual.add_child(buckle)

		var badge := MeshInstance3D.new()
		var bgm := CylinderMesh.new()
		bgm.top_radius = 0.065
		bgm.bottom_radius = 0.055
		bgm.height = 0.03
		badge.mesh = bgm
		badge.rotation_degrees.x = 90.0
		badge.position = Vector3(-0.14, 1.16, -0.32)
		badge.material_override = gold_mat
		_visual.add_child(badge)

	# Articulated Legs + Shoes
	for i in range(2):
		var side: float = -0.15 if i == 0 else 0.15
		var hip := Node3D.new()
		hip.position = Vector3(side, 0.60, 0)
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
		leg.material_override = pants_mat
		hip.add_child(leg)

		var shoe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.20, 0.13, 0.32)
		shoe.mesh = sm
		shoe.position = Vector3(0, -0.53, -0.05)
		shoe.material_override = shoe_mat
		hip.add_child(shoe)

	# Articulated Arms + Hands (+ Security Flashlight on right hand)
	for i in range(2):
		var side: float = -0.42 if i == 0 else 0.42
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side, 1.24, 0)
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
		arm.material_override = shirt_mat
		shoulder.add_child(arm)

		var hand := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.095
		hm.height = 0.19
		hand.mesh = hm
		hand.position.y = -0.48
		hand.material_override = skin_mat
		shoulder.add_child(hand)

		if i == 1 and not is_clerk:
			var torch := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.055
			tm.bottom_radius = 0.04
			tm.height = 0.26
			torch.mesh = tm
			torch.rotation_degrees.x = 90.0
			torch.position = Vector3(0, -0.48, -0.14)
			torch.material_override = shoe_mat
			shoulder.add_child(torch)

	# Stylized Cartoon Head + Nose + Ears
	var head := MeshInstance3D.new()
	var h_mesh := SphereMesh.new()
	h_mesh.radius = 0.29
	h_mesh.height = 0.58
	head.mesh = h_mesh
	head.position.y = 1.72
	head.material_override = skin_mat
	_visual.add_child(head)

	var nose := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.065
	nm.height = 0.13
	nose.mesh = nm
	nose.position = Vector3(0, 1.70, -0.29)
	nose.material_override = VisualAssets.make_toon_mat(Color(0.95, 0.66, 0.56), 0.45, 0.008)
	_visual.add_child(nose)

	# Expressive Sclera + Pupils + Dynamic Eyebrows!
	var white_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.98, 0.99, 1.0), 0.2, 0.0)
	for i in range(2):
		var side: float = -0.105 if i == 0 else 0.105
		var sclera := MeshInstance3D.new()
		var scm := SphereMesh.new()
		scm.radius = 0.065
		scm.height = 0.14
		sclera.mesh = scm
		sclera.position = Vector3(side, 1.75, -0.23)
		sclera.material_override = white_mat
		_visual.add_child(sclera)

		var pupil := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.036
		pm.height = 0.072
		pupil.mesh = pm
		pupil.position = Vector3(side, 1.75, -0.278)
		pupil.material_override = dark_mat
		_visual.add_child(pupil)

		var brow := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(0.12, 0.032, 0.04)
		brow.mesh = brm
		brow.position = Vector3(side, 1.84, -0.265)
		brow.material_override = dark_mat
		_visual.add_child(brow)
		if i == 0:
			_left_brow = brow
		else:
			_right_brow = brow

	# Guard Peaked Cap / Clerk Visor Hat
	var cap_col := Color(0.14, 0.24, 0.46) if not is_clerk else Color(0.88, 0.24, 0.24)
	var cap_mat: StandardMaterial3D = VisualAssets.make_toon_mat(cap_col, 0.48, 0.012)
	var cap_crown := MeshInstance3D.new()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.29
	ccm.bottom_radius = 0.28
	ccm.height = 0.18
	cap_crown.mesh = ccm
	cap_crown.position = Vector3(0, 1.96, 0.0)
	cap_crown.material_override = cap_mat
	_visual.add_child(cap_crown)

	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.44, 0.05, 0.30)
	visor.mesh = vm
	visor.position = Vector3(0, 1.89, -0.20)
	visor.rotation_degrees.x = 10.0
	visor.material_override = shoe_mat if not is_clerk else cap_mat
	_visual.add_child(visor)

	# Floor vision cone indicator (for patrolling guards)
	if not is_clerk:
		_cone = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 2.65
		cm.height = 5.4
		_cone.mesh = cm
		_cone.rotation_degrees = Vector3(90, 0, 0)
		_cone.position = Vector3(0, 0.06, -2.9)
		_cone_mat = StandardMaterial3D.new()
		_cone_mat.albedo_color = Color(1.0, 0.88, 0.28, 0.18)
		_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cone.material_override = _cone_mat
		add_child(_cone)

	_status_label = Label3D.new()
	_status_label.text = ""
	_status_label.font_size = 58
	_status_label.pixel_size = 0.008
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.outline_size = 12
	_status_label.position = Vector3(0, 2.46, 0)
	add_child(_status_label)


func soothe(duration: float = 3.5) -> void:
	_calm_until = _time + duration
	_alert_level = 0.0
	if _status_label != null:
		_status_label.text = "😊 좋은 하루 되세요~!"
		_status_label.modulate = Color(0.45, 1.0, 0.65)


func set_clerk_prompt_bubble(text: String) -> void:
	if is_clerk and _status_label != null and _time >= _calm_until:
		_status_label.text = text
		_status_label.modulate = Color(1.0, 0.94, 0.52)


func evaluate_player(player_pos: Vector3, wobble_ratio: float, is_collapsed: bool, suspicious_body: bool, delta: float) -> float:
	_time += delta
	_update_patrol(delta)
	_animate_limbs()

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
		elif suspicious_body:
			suspicion_rate = 12.0
		elif dist < 3.5 and not is_clerk:
			suspicion_rate = 4.2

	if suspicion_rate > 0.5:
		_alert_level = minf(1.0, _alert_level + delta * 1.4)
		if not is_clerk:
			var target_yaw := atan2(-to_player.x, -to_player.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 3.5))
	else:
		_alert_level = maxf(0.0, _alert_level - delta * 0.9)

	_update_visual_feedback(suspicion_rate > 0.5, is_collapsed)
	return suspicion_rate


func _update_patrol(delta: float) -> void:
	_is_walking = false
	if is_clerk or waypoints.size() < 2:
		if _visual != null:
			_visual.position.y = sin(_time * 2.4) * 0.025
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		return

	var target := waypoints[_wp_idx]
	var diff := target - global_position
	diff.y = 0.0
	if diff.length() < 0.35:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		_wait_timer = 1.0
		return

	_is_walking = true
	var dir := diff.normalized()
	global_position += dir * move_speed * delta
	var desired_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 5.2))
	if _visual != null:
		_visual.position.y = absf(sin(_time * 8.5)) * 0.06


func _animate_limbs() -> void:
	var swing := sin(_time * 8.5) * (0.48 if _is_walking else 0.04)
	if _left_leg != null and _right_leg != null:
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
	if _left_arm != null and _right_arm != null:
		_left_arm.rotation.x = -swing * 0.75
		_right_arm.rotation.x = (-0.45 if not is_clerk else 0.0) + swing * 0.45
	if _left_brow != null and _right_brow != null:
		var frown := _alert_level * 26.0
		_left_brow.rotation_degrees.z = -frown
		_right_brow.rotation_degrees.z = frown


func _update_visual_feedback(is_spotting: bool, is_collapsed: bool) -> void:
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(1.0, 0.25, 0.22, 0.34) if is_spotting else Color(1.0, 0.88, 0.28, 0.16)

	if _status_label == null or _time < _calm_until or is_clerk:
		return
	if is_collapsed and is_spotting:
		_status_label.text = "🚨 외계인이다!!"
		_status_label.modulate = Color(1.0, 0.25, 0.25)
	elif _alert_level > 0.55:
		_status_label.text = "🤨 저 손님 수상한데?!"
		_status_label.modulate = Color(1.0, 0.52, 0.22)
	elif _alert_level > 0.15:
		_status_label.text = "❓"
		_status_label.modulate = Color(1.0, 0.92, 0.30)
	else:
		_status_label.text = ""
