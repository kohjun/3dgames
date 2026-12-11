extends Node3D

## Adorable PEAK/BOMBANANA Sculpted GLB Mart Staff & Checkout Clerk NPCs!
## - Loads sculpted beveled mart_staff.glb / mart_clerk.glb with warm cel shading
## - Playful hop-waddle walk cycle & squash-and-stretch animation (zero stiff robot pills!)
## - Emits dynamic red floor footstep vibrations for LEGS's GPU acoustic sonar floor
## - Clean minimal comic '?' / '!' pop indicators + GPUParticles3D alert sparks (ZERO walls of floating text!)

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
var _spark_cd: float = 0.0

var _visual: Node3D
var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D
var _status_label: Label3D
var _alert_level: float = 0.0
var _is_walking: bool = false


func setup(p_name: String, p_is_clerk: bool, p_waypoints: Array, _p_shirt_color: Color) -> void:
	npc_name = p_name
	is_clerk = p_is_clerk
	waypoints.clear()
	for wp in p_waypoints:
		waypoints.append(wp as Vector3)
	if waypoints.size() > 0:
		global_position = waypoints[0]
	_build_visual()


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	var glb_path: String = "res://assets/models/mart_clerk.glb" if is_clerk else "res://assets/models/mart_staff.glb"
	var model: Node3D = VisualAssets.instantiate_glb(glb_path)
	if model != null:
		_visual.add_child(model)
		VisualAssets.stylize_glb_tree(model, 1)
	else:
		# Fallback stylized bean silhouette
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.34
		cap.height = 1.4
		body.mesh = cap
		body.position.y = 0.85
		body.layers = 1
		body.material_override = VisualAssets.make_toon_mat(Color(0.24, 0.78, 0.62), 0.45)
		_visual.add_child(body)

	# Soft translucent floor sight cone (Layer 1 ONLY — HEAD reads staff patrol directions at a glance!)
	if not is_clerk:
		_cone = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 2.45
		cm.height = 5.0
		_cone.mesh = cm
		_cone.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_cone.position = Vector3(0.0, 0.05, -2.75)
		_cone.layers = 1
		_cone_mat = StandardMaterial3D.new()
		_cone_mat.albedo_color = Color(1.0, 0.88, 0.32, 0.14)
		_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cone.material_override = _cone_mat
		add_child(_cone)

	# Ultra-clean comic pop indicator ('?' / '!') ONLY when actively alerted!
	_status_label = Label3D.new()
	_status_label.text = ""
	_status_label.font_size = 76
	_status_label.pixel_size = 0.009
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.outline_size = 16
	_status_label.outline_modulate = Color(0.16, 0.13, 0.11)
	_status_label.position = Vector3(0.0, 2.38, 0.0)
	_status_label.layers = 1
	add_child(_status_label)


func set_clerk_prompt_bubble(text: String) -> void:
	# Keep clerk bubble super concise & iconic (only short cue like "결제!" / "OK!")
	if is_clerk and _status_label != null:
		_status_label.text = text
		_status_label.modulate = Color(1.0, 0.92, 0.36)


func evaluate_player(player_pos: Vector3, face_weirdness: float, suspicious_hands: bool, delta: float) -> Dictionary:
	_time += delta
	_spark_cd = maxf(0.0, _spark_cd - delta)
	_update_patrol(delta)
	_animate_bouncy_walk()

	# Emit periodic floor footstep vibration ripples for LEGS's GPU sonar floor!
	_step_pulse_timer -= delta
	if _is_walking and _step_pulse_timer <= 0.0:
		_step_pulse_timer = 0.58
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
		_alert_level = minf(1.0, _alert_level + delta * 1.55)
		if not is_clerk:
			var target_yaw: float = atan2(-to_player.x, -to_player.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 3.6))
		if _alert_level > 0.60 and _spark_cd <= 0.0 and get_parent() != null:
			_spark_cd = 1.45
			VfxManager.spawn_alert_sparks(get_parent() as Node3D, global_position + Vector3(0.0, 2.25, 0.0))
	else:
		_alert_level = maxf(0.0, _alert_level - delta * 1.15)

	_update_visual_feedback(suspicion_rate > 0.5)
	return {
		"suspicion_rate": suspicion_rate,
		"looking_at_player": in_sight,
		"dist": dist,
	}


func _update_patrol(delta: float) -> void:
	_is_walking = false
	if is_clerk or waypoints.size() < 2:
		return

	if _wait_timer > 0.0:
		_wait_timer -= delta
		return

	var target: Vector3 = waypoints[_wp_idx]
	var diff: Vector3 = target - global_position
	diff.y = 0.0
	if diff.length() < 0.35:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		_wait_timer = 1.05
		return

	_is_walking = true
	var dir: Vector3 = diff.normalized()
	global_position += dir * move_speed * delta
	var desired_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 5.2))


func _animate_bouncy_walk() -> void:
	if _visual == null:
		return
	if _is_walking:
		# Cute PEAK / BOMBANANA squash-and-stretch bouncy waddle!
		var step: float = absf(sin(_time * 8.4))
		var tilt: float = sin(_time * 8.4) * 0.095
		_visual.position.y = step * 0.09
		_visual.rotation.z = tilt
		_visual.scale = Vector3(1.0 - step * 0.04, 1.0 + step * 0.06, 1.0 - step * 0.04)
	else:
		var breathe: float = sin(_time * 2.8) * 0.022
		_visual.position.y = 0.0
		_visual.rotation.z = 0.0
		_visual.scale = Vector3(1.0 - breathe * 0.5, 1.0 + breathe, 1.0 - breathe * 0.5)


func _update_visual_feedback(is_spotting: bool) -> void:
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(0.98, 0.30, 0.24, 0.30) if is_spotting else Color(1.0, 0.88, 0.32, 0.13)

	if _status_label == null or is_clerk:
		return
	if _alert_level > 0.65:
		_status_label.text = "!!"
		_status_label.modulate = Color(1.0, 0.30, 0.24)
		_status_label.position.y = 2.40 + sin(_time * 24.0) * 0.05
	elif _alert_level > 0.20:
		_status_label.text = "?"
		_status_label.modulate = Color(1.0, 0.88, 0.24)
		_status_label.position.y = 2.38
	else:
		_status_label.text = ""
