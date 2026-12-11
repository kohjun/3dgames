extends CharacterBody3D

## Stylized Toon 1st-Person 3-Alien Trenchcoat Rig (Finalized 1:1:1 Design):
## - [1] HEAD (상단): Full sunlit mart view + 3 hilarious 3D alien facial expression glitches
##       ([Q] slipping mustache, [E] bulging eye-stalks, [F] crooked alien grin) to fix in front of staff!
## - [2] TORSO (중앙): Cozy trenchcoat button-gap 1st-person view + 3-fingered green alien hands with tactile
##       color/shiver feedback + real 3D held item between hands + Grab/Pay (LMB/F), Place (RMB/G), Tuck (Shift).
## - [3] LEGS (하단): Pitch-black coat interior (cull_mask=2 + dark Environment) seeing ONLY Layer-2 Floor
##       Vibration Sonar ripples & glowing alien feet silhouettes + WASD movement + Space tiptoe + C/Ctrl crouch!

const ShopItemScript = preload("res://scripts/ShopItem.gd")

signal action_grab_or_pay_requested(grab_world_pos: Vector3, height_stance: String)
signal action_place_requested(place_world_pos: Vector3, height_stance: String)
signal face_glitch_fixed(glitch_kind: String)
signal bump_vibration(world_pos: Vector3)
signal footstep_vibration(world_pos: Vector3, loud: bool)

const MOVE_SPEED: float = 4.3
const SPRINT_MULT: float = 1.42
const TURN_SPEED: float = 2.35

# HEAD facial expression glitch levels (0.0 = perfect human poker face, 1.0 = full alien panic!)
var mustache_glitch: float = 0.0
var eye_glitch: float = 0.0
var mouth_glitch: float = 0.0

var height_offset: float = 0.0
var height_stance: String = "mid" # "high" | "mid" | "low"

var arm_reach: float = 0.0
var arms_tucked: bool = false
var held_item_spec: Dictionary = {} # empty if holding nothing

var head_yaw_offset: float = 0.0
var head_pitch: float = -0.05
var active_role_view: int = 0

var _tactile_mode: String = "none" # "none" | "cold" | "warm"
var _nervous_level: float = 0.0
var _staff_watching: bool = false
var _step_accum: float = 0.0
var _bump_cd: float = 0.0
var _glitch_trigger_cd: float = 2.8
var _time: float = 0.0

# Networked role input buffers (on Host)
var _net_legs_move: Vector2 = Vector2.ZERO
var _net_legs_sprint: bool = false
var _net_legs_stance: int = 0
var _net_arms_tucked: bool = false
var _net_head_yaw: float = 0.0

# Visual nodes
var _body_pivot: Node3D
var _coat_mesh: Node3D
var _head_pivot: Node3D
var _fp_mustache: Node3D
var _fp_eye_stalks: Node3D
var _fp_alien_grin: Node3D
var _fp_sweat_drop: MeshInstance3D
var _arms_view_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _held_item_holder: Node3D
var _alien_hand_mat: StandardMaterial3D
var _left_foot: Node3D
var _right_foot: Node3D
var _grab_point: Marker3D

# 3 True 1st-Person Cameras
var cam_head: Camera3D
var cam_arms: Camera3D
var cam_legs: Camera3D


func _ready() -> void:
	_build_collision()
	_build_visuals()
	_build_cameras()
	set_role_camera(0)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.12
	col.shape = cap
	col.position = Vector3(0.0, 1.06, 0.0)
	add_child(col)


func _build_visuals() -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	_coat_mesh = Node3D.new()
	_body_pivot.add_child(_coat_mesh)

	var coat_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.62,
		0.013,
		0.0,
		"res://assets/textures/trenchcoat_fabric.png",
		Vector3(2.0, 2.0, 1.0)
	)
	var button_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.28, 0.20, 0.12), 0.45, 0.006)
	_alien_hand_mat = VisualAssets.make_toon_mat(Color(0.38, 0.90, 0.44), 0.30, 0.010)
	var pad_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.74, 1.0, 0.68), 0.25, 0.006)
	var foot_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.28, 0.88, 0.50), 0.34, 0.011, 0.45)
	var claw_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.95, 0.98, 0.86), 0.28, 0.006, 0.35)
	var hat_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.28, 0.36), 0.52, 0.010)
	var ribbon_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.94, 0.60, 0.16), 0.42, 0.0)

	# Trenchcoat outer body (Layer 1 only)
	var coat := MeshInstance3D.new()
	var c_cyl := CylinderMesh.new()
	c_cyl.top_radius = 0.35
	c_cyl.bottom_radius = 0.52
	c_cyl.height = 1.50
	coat.mesh = c_cyl
	coat.position.y = 1.06
	coat.layers = 1
	coat.material_override = coat_mat
	_coat_mesh.add_child(coat)

	# --- LEGS 1st-person 3-Toed Alien Feet (Layer 3 = visible in BOTH Layer 1 & LEGS's Layer 2 dark void!) ---
	for side_idx in range(2):
		var sx: float = -0.23 if side_idx == 0 else 0.23
		var froot := Node3D.new()
		froot.position = Vector3(sx, 0.07, -0.58)
		_coat_mesh.add_child(froot)
		if side_idx == 0:
			_left_foot = froot
		else:
			_right_foot = froot

		var palm := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.20, 0.11, 0.28)
		palm.mesh = pm
		palm.layers = 3
		palm.material_override = foot_mat
		froot.add_child(palm)

		for toe_i in range(-1, 2):
			var toe := MeshInstance3D.new()
			var tm := CapsuleMesh.new()
			tm.radius = 0.042
			tm.height = 0.18
			toe.mesh = tm
			toe.rotation_degrees = Vector3(90.0, -toe_i * 18.0, 0.0)
			toe.position = Vector3(toe_i * 0.068, -0.01, -0.17)
			toe.layers = 3
			toe.material_override = foot_mat
			froot.add_child(toe)

			var claw := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 0.025
			cm.height = 0.06
			claw.mesh = cm
			claw.position = Vector3(toe_i * 0.082, -0.02, -0.26)
			claw.layers = 3
			claw.material_override = claw_mat
			froot.add_child(claw)

	# --- TORSO 1st-person Textured Sleeves + 3-Fingered Alien Hands + Held 3D Item Holder ---
	_arms_view_pivot = Node3D.new()
	_arms_view_pivot.position = Vector3(0.0, 1.32, -0.25)
	_coat_mesh.add_child(_arms_view_pivot)

	for arm_idx in range(2):
		var is_right: bool = (arm_idx == 1)
		var sx: float = 0.34 if is_right else -0.34
		var apivot := Node3D.new()
		apivot.position = Vector3(sx, -0.14, -0.10)
		_arms_view_pivot.add_child(apivot)
		if is_right:
			_right_arm_pivot = apivot
		else:
			_left_arm_pivot = apivot

		var sleeve := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.095
		sm.bottom_radius = 0.115
		sm.height = 0.66
		sleeve.mesh = sm
		sleeve.rotation_degrees.x = 90.0
		sleeve.position = Vector3(0.0, 0.0, -0.33)
		sleeve.layers = 1
		sleeve.material_override = coat_mat
		apivot.add_child(sleeve)

		var cuff_btn := MeshInstance3D.new()
		var cbm := CylinderMesh.new()
		cbm.top_radius = 0.024
		cbm.bottom_radius = 0.024
		cbm.height = 0.02
		cuff_btn.mesh = cbm
		cuff_btn.position = Vector3(0.0, 0.10, -0.58)
		cuff_btn.layers = 1
		cuff_btn.material_override = button_mat
		apivot.add_child(cuff_btn)

		var hand := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.105
		hm.height = 0.18
		hand.mesh = hm
		hand.position = Vector3(0.0, 0.0, -0.71)
		hand.layers = 1
		hand.material_override = _alien_hand_mat
		apivot.add_child(hand)

		for f_i in range(-1, 2):
			var finger := MeshInstance3D.new()
			var fm := CapsuleMesh.new()
			fm.radius = 0.028
			fm.height = 0.16
			finger.mesh = fm
			finger.rotation_degrees = Vector3(78.0, -f_i * 22.0, 0.0)
			finger.position = Vector3(f_i * 0.055, 0.01, -0.81)
			finger.layers = 1
			finger.material_override = _alien_hand_mat
			apivot.add_child(finger)

			var tip := MeshInstance3D.new()
			var tpm := SphereMesh.new()
			tpm.radius = 0.035
			tpm.height = 0.07
			tip.mesh = tpm
			tip.position = Vector3(f_i * 0.075, 0.02, -0.88)
			tip.layers = 1
			tip.material_override = pad_mat
			apivot.add_child(tip)

	# 3D Physically Carried Item Holder right between TORSO's two alien hands!
	_held_item_holder = Node3D.new()
	_held_item_holder.position = Vector3(0.0, -0.22, -0.92)
	_arms_view_pivot.add_child(_held_item_holder)

	_grab_point = Marker3D.new()
	_grab_point.position = Vector3(0.0, 0.0, -1.25)
	_arms_view_pivot.add_child(_grab_point)

	# --- HEAD 1st-person Fedora Brim + 3 Comical Alien Facial Glitch Props! ---
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 2.12, 0.0)
	_coat_mesh.add_child(_head_pivot)

	var brim := MeshInstance3D.new()
	var br_m := CylinderMesh.new()
	br_m.top_radius = 0.45
	br_m.bottom_radius = 0.48
	br_m.height = 0.036
	brim.mesh = br_m
	brim.position = Vector3(0.0, 0.27, -0.11)
	brim.rotation_degrees.x = 6.0
	brim.layers = 1
	brim.material_override = hat_mat
	_head_pivot.add_child(brim)

	var hat_ribbon := MeshInstance3D.new()
	var hr_m := CylinderMesh.new()
	hr_m.top_radius = 0.32
	hr_m.bottom_radius = 0.32
	hr_m.height = 0.04
	hat_ribbon.mesh = hr_m
	hat_ribbon.position = Vector3(0.0, 0.30, -0.06)
	hat_ribbon.layers = 1
	hat_ribbon.material_override = ribbon_mat
	_head_pivot.add_child(hat_ribbon)

	# Glitch Prop 1 [Q]: Slipping Fake Handlebar Mustache
	_fp_mustache = Node3D.new()
	_fp_mustache.position = Vector3(0.0, -0.16, -0.44)
	_head_pivot.add_child(_fp_mustache)
	var stache_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.15, 0.08), 0.72, 0.006)
	for side_s in [-1.0, 1.0]:
		var lobe := MeshInstance3D.new()
		var lm := CapsuleMesh.new()
		lm.radius = 0.032
		lm.height = 0.15
		lobe.mesh = lm
		lobe.position = Vector3(side_s * 0.062, 0.0, 0.0)
		lobe.rotation_degrees.z = 90.0 + side_s * 14.0
		lobe.layers = 1
		lobe.material_override = stache_mat
		_fp_mustache.add_child(lobe)

	# Glitch Prop 2 [E]: Bulging Green Alien Eye-Stalks creeping down upper corners of Head's view!
	_fp_eye_stalks = Node3D.new()
	_fp_eye_stalks.position = Vector3(0.0, 0.24, -0.42)
	_fp_eye_stalks.visible = false
	_head_pivot.add_child(_fp_eye_stalks)
	var stalk_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.36, 0.90, 0.42), 0.32, 0.008)
	var eyeball_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.99, 0.98, 0.90), 0.20, 0.006)
	var pupil_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.10, 0.10, 0.12), 0.20, 0.0)
	for side_e in [-1.0, 1.0]:
		var eye_b := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.056
		em.height = 0.112
		eye_b.mesh = em
		eye_b.position = Vector3(side_e * 0.20, -0.02, 0.0)
		eye_b.layers = 1
		eye_b.material_override = eyeball_mat
		_fp_eye_stalks.add_child(eye_b)

		var pup := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.024
		pm.height = 0.048
		pup.mesh = pm
		pup.position = Vector3(side_e * 0.20, -0.02, 0.046)
		pup.layers = 1
		pup.material_override = pupil_mat
		_fp_eye_stalks.add_child(pup)

		var lid := MeshInstance3D.new()
		var ldm := BoxMesh.new()
		ldm.size = Vector3(0.11, 0.024, 0.05)
		lid.mesh = ldm
		lid.position = Vector3(side_e * 0.20, 0.036, 0.02)
		lid.layers = 1
		lid.material_override = stalk_mat
		_fp_eye_stalks.add_child(lid)

	# Glitch Prop 3 [F]: Crooked Toothy Alien Grin creeping up bottom of Head's view!
	_fp_alien_grin = Node3D.new()
	_fp_alien_grin.position = Vector3(0.0, -0.25, -0.43)
	_fp_alien_grin.visible = false
	_head_pivot.add_child(_fp_alien_grin)
	var lip_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.92, 0.28, 0.34), 0.35, 0.006)
	var mouth_bar := MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(0.24, 0.055, 0.025)
	mouth_bar.mesh = mbm
	mouth_bar.layers = 1
	mouth_bar.material_override = lip_mat
	_fp_alien_grin.add_child(mouth_bar)
	for ti in range(-2, 3):
		var tooth := MeshInstance3D.new()
		var ttm := BoxMesh.new()
		ttm.size = Vector3(0.028, 0.034, 0.03)
		tooth.mesh = ttm
		tooth.position = Vector3(float(ti) * 0.046, 0.012, 0.01)
		tooth.layers = 1
		tooth.material_override = eyeball_mat
		_fp_alien_grin.add_child(tooth)

	# Nervous sweat drop when staff suspicion rises
	_fp_sweat_drop = MeshInstance3D.new()
	var sw_m := CapsuleMesh.new()
	sw_m.radius = 0.022
	sw_m.height = 0.075
	_fp_sweat_drop.mesh = sw_m
	_fp_sweat_drop.position = Vector3(0.25, 0.12, -0.44)
	_fp_sweat_drop.layers = 1
	_fp_sweat_drop.material_override = VisualAssets.make_toon_mat(Color(0.32, 0.82, 1.0), 0.15, 0.005, 0.45)
	_fp_sweat_drop.visible = false
	_head_pivot.add_child(_fp_sweat_drop)


func _build_cameras() -> void:
	cam_head = Camera3D.new()
	cam_head.fov = 76.0
	cam_head.cull_mask = 1
	cam_head.position = Vector3(0.0, 0.04, -0.12)
	_head_pivot.add_child(cam_head)

	# Keep 1st-person facial glitch props framed on HEAD's camera even when pitching up/down!
	for fp_node in [_fp_mustache, _fp_eye_stalks, _fp_alien_grin, _fp_sweat_drop]:
		if fp_node != null and fp_node.get_parent() != null:
			var p: Vector3 = fp_node.position
			fp_node.get_parent().remove_child(fp_node)
			cam_head.add_child(fp_node)
			fp_node.position = Vector3(p.x, p.y - 0.04, p.z + 0.12)

	cam_arms = Camera3D.new()
	cam_arms.fov = 72.0
	cam_arms.far = 7.2
	cam_arms.cull_mask = 1
	cam_arms.position = Vector3(0.0, 0.11, 0.03)
	_arms_view_pivot.add_child(cam_arms)

	# LEGS Camera: Completely Pitch-Black Inside Trenchcoat — Renders ONLY Layer 2 Vibration Sonar + Glowing Feet!
	cam_legs = Camera3D.new()
	cam_legs.fov = 78.0
	cam_legs.far = 26.0
	cam_legs.cull_mask = 2
	cam_legs.position = Vector3(0.0, 0.56, -0.16)
	cam_legs.rotation_degrees = Vector3(-18.0, 0.0, 0.0)

	var dark_env := Environment.new()
	dark_env.background_mode = Environment.BG_COLOR
	dark_env.background_color = Color(0.025, 0.022, 0.045)
	dark_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dark_env.ambient_light_color = Color(0.06, 0.05, 0.10)
	dark_env.ambient_light_energy = 0.55
	dark_env.glow_enabled = true
	dark_env.glow_intensity = 0.72
	cam_legs.environment = dark_env
	_coat_mesh.add_child(cam_legs)


func set_role_camera(role_idx: int) -> void:
	active_role_view = clampi(role_idx, 0, 2)
	cam_head.current = (active_role_view == 0)
	cam_arms.current = (active_role_view == 1)
	cam_legs.current = (active_role_view == 2)


func set_tactile_feedback(mode: String) -> void:
	if _tactile_mode == mode:
		return
	_tactile_mode = mode
	if _alien_hand_mat == null:
		return
	match mode:
		"cold":
			_alien_hand_mat.albedo_color = Color(0.44, 0.94, 1.0)
		"warm":
			_alien_hand_mat.albedo_color = Color(1.0, 0.62, 0.36)
		_:
			_alien_hand_mat.albedo_color = Color(0.38, 0.90, 0.44)


func set_held_item_visual(spec: Dictionary) -> void:
	held_item_spec = spec.duplicate()
	if _held_item_holder == null:
		return
	for c in _held_item_holder.get_children():
		c.queue_free()
	if spec.is_empty():
		return
	var visual := Node3D.new()
	_held_item_holder.add_child(visual)
	var col: Color = spec.get("color_tint", Color(0.3, 0.7, 1.0))
	var ckey: String = str(spec.get("color_key", "blue"))
	var skey: String = str(spec.get("shape_key", "carton"))
	var szkey: String = str(spec.get("size_key", "medium"))
	ShopItemScript.populate_product_meshes(visual, col, ckey, skey, szkey)
	visual.scale *= 0.72


func set_nervous_and_staff_watch(suspicion_pct: float, watched_now: bool) -> void:
	_nervous_level = clampf(suspicion_pct / 100.0, 0.0, 1.0)
	_staff_watching = watched_now


func get_face_weirdness() -> float:
	var w: float = 0.0
	if mustache_glitch > 0.35:
		w += mustache_glitch * 0.45
	if eye_glitch > 0.35:
		w += eye_glitch * 0.45
	if mouth_glitch > 0.35:
		w += mouth_glitch * 0.45
	return clampf(w, 0.0, 1.0)


func is_suspicious_hands() -> bool:
	return not arms_tucked and (arm_reach > 0.25 or not held_item_spec.is_empty())


func get_grab_world_position() -> Vector3:
	return _grab_point.global_position


func reset_rig(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	mustache_glitch = 0.0
	eye_glitch = 0.0
	mouth_glitch = 0.0
	height_offset = 0.0
	height_stance = "mid"
	arm_reach = 0.0
	arms_tucked = false
	head_yaw_offset = 0.0
	head_pitch = -0.05
	_glitch_trigger_cd = 2.6
	set_held_item_visual({})
	set_tactile_feedback("none")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var dragging_head: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		if dragging_head and NetworkManager.is_viewing_role(NetworkManager.Role.HEAD):
			head_yaw_offset = clampf(head_yaw_offset - event.relative.x * 0.0038, -1.35, 1.35)
			head_pitch = clampf(head_pitch - event.relative.y * 0.0032, -0.78, 0.52)


func _physics_process(delta: float) -> void:
	_time += delta
	_bump_cd = maxf(0.0, _bump_cd - delta)

	# --- 1. LEGS continuous input (WASD + Shift sprint + Space tiptoe + C/Ctrl crouch) ---
	var local_move := Vector2.ZERO
	var local_sprint: bool = false
	var local_stance: int = 0
	if NetworkManager.can_control_role(NetworkManager.Role.LEGS):
		if Input.is_key_pressed(KEY_W):
			local_move.y += 1.0
		if Input.is_key_pressed(KEY_S):
			local_move.y -= 1.0
		if Input.is_key_pressed(KEY_A):
			local_move.x -= 1.0
		if Input.is_key_pressed(KEY_D):
			local_move.x += 1.0
		if Input.is_key_pressed(KEY_SHIFT) and NetworkManager.is_viewing_role(NetworkManager.Role.LEGS):
			local_sprint = true
		if Input.is_key_pressed(KEY_SPACE):
			local_stance = 1
		elif Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL):
			local_stance = -1

		if not NetworkManager.is_host_or_solo():
			_rpc_send_legs_input.rpc_id(1, local_move, local_sprint, local_stance)

	# --- 2. TORSO continuous input (Shift tuck hands) ---
	var local_tucked: bool = false
	if NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		if Input.is_key_pressed(KEY_SHIFT) and NetworkManager.is_viewing_role(NetworkManager.Role.ARMS):
			local_tucked = true
		if not NetworkManager.is_host_or_solo():
			_rpc_send_arms_input.rpc_id(1, local_tucked)

	# --- 3. HEAD continuous look ---
	if NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		if Input.is_key_pressed(KEY_J):
			head_yaw_offset = clampf(head_yaw_offset + delta * 2.1, -1.35, 1.35)
		if Input.is_key_pressed(KEY_L):
			head_yaw_offset = clampf(head_yaw_offset - delta * 2.1, -1.35, 1.35)
		if not NetworkManager.is_host_or_solo():
			_rpc_send_head_yaw.rpc_id(1, head_yaw_offset)

	# --- 4. Host / Solo simulation ---
	if NetworkManager.is_host_or_solo():
		var use_move: Vector2 = local_move if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_move
		var use_sprint: bool = local_sprint if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_sprint
		var use_stance: int = local_stance if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_stance
		var use_tuck: bool = local_tucked if NetworkManager.can_control_role(NetworkManager.Role.ARMS) else _net_arms_tucked
		if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
			head_yaw_offset = _net_head_yaw

		_simulate_host(use_move, use_sprint, use_stance, use_tuck, delta)
		if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null:
			_rpc_sync_state.rpc(
				global_position,
				rotation.y,
				mustache_glitch,
				eye_glitch,
				mouth_glitch,
				height_offset,
				arm_reach,
				arms_tucked,
				head_yaw_offset
			)

	_animate_rig(delta)


func _simulate_host(move_in: Vector2, sprint_in: bool, stance_in: int, tucked: bool, delta: float) -> void:
	arms_tucked = tucked

	var target_h: float = 0.52 if stance_in > 0 else (-0.48 if stance_in < 0 else 0.0)
	height_offset = lerpf(height_offset, target_h, minf(1.0, delta * 8.0))
	if height_offset > 0.25:
		height_stance = "high"
	elif height_offset < -0.22:
		height_stance = "low"
	else:
		height_stance = "mid"

	var speed_mult: float = 0.58 if stance_in != 0 else (SPRINT_MULT if sprint_in else 1.0)
	rotation.y += (-move_in.x * TURN_SPEED) * delta

	var forward: Vector3 = -global_transform.basis.z
	var desired_vel: Vector3 = forward * move_in.y * MOVE_SPEED * speed_mult
	velocity.x = lerpf(velocity.x, desired_vel.x, minf(1.0, delta * 9.5))
	velocity.z = lerpf(velocity.z, desired_vel.z, minf(1.0, delta * 9.5))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 18.0 * delta

	var prev_pos: Vector3 = global_position
	move_and_slide()
	var moved_dist: float = (global_position - prev_pos).length()
	if moved_dist > 0.005:
		_step_accum += moved_dist
		if _step_accum > 0.92:
			_step_accum = 0.0
			SoundFX.play_step()
			footstep_vibration.emit(global_position, sprint_in)

	# Shelf / Wall Bump Sonar Ripple for LEGS!
	if get_slide_collision_count() > 0 and _bump_cd <= 0.0 and Vector2(move_in.x, move_in.y).length() > 0.15:
		var col_info: KinematicCollision3D = get_slide_collision(0)
		var hit_pos: Vector3 = col_info.get_position()
		_bump_cd = 0.48
		bump_vibration.emit(hit_pos)
		SoundFX.play_wobble()

	# Alien Facial Expression Glitches (accelerate when Mart Staff or Checkout Clerk stares at you!)
	var rate_mult: float = 2.6 if _staff_watching else 0.65
	_glitch_trigger_cd -= delta * rate_mult
	if _glitch_trigger_cd <= 0.0:
		_glitch_trigger_cd = randf_range(3.2, 5.4)
		var pick: int = randi() % 3
		if pick == 0:
			mustache_glitch = maxf(mustache_glitch, 0.55)
		elif pick == 1:
			eye_glitch = maxf(eye_glitch, 0.55)
		else:
			mouth_glitch = maxf(mouth_glitch, 0.55)

	if mustache_glitch > 0.05:
		mustache_glitch = minf(1.0, mustache_glitch + delta * 0.10 * rate_mult)
	if eye_glitch > 0.05:
		eye_glitch = minf(1.0, eye_glitch + delta * 0.10 * rate_mult)
	if mouth_glitch > 0.05:
		mouth_glitch = minf(1.0, mouth_glitch + delta * 0.10 * rate_mult)

	arm_reach = maxf(0.0, arm_reach - delta * 2.8)


func _animate_rig(delta: float) -> void:
	var walk_amp: float = clampf(Vector2(velocity.x, velocity.z).length() / MOVE_SPEED, 0.0, 1.0)
	var bob: float = sin(_time * 10.0) * 0.03 * walk_amp

	_head_pivot.position.y = 2.12 + height_offset + bob
	_arms_view_pivot.position.y = 1.32 + height_offset + bob * 0.7

	# Expressive 3-toed webbed feet waddling & tiptoeing (visible in LEGS's dark sonar view!)
	var stride: float = sin(_time * 12.0) * 0.18 * walk_amp
	var foot_pitch: float = -24.0 if height_stance == "high" else (12.0 if height_stance == "low" else 0.0)
	_left_foot.position.z = -0.58 + stride
	_right_foot.position.z = -0.58 - stride
	_left_foot.position.y = 0.07 + maxf(0.0, -stride * 0.45)
	_right_foot.position.y = 0.07 + maxf(0.0, stride * 0.45)
	_left_foot.rotation_degrees.x = foot_pitch
	_right_foot.rotation_degrees.x = foot_pitch

	# Head look + 3 animated alien facial expression glitches!
	_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, head_yaw_offset, minf(1.0, delta * 12.0))
	cam_head.rotation.x = head_pitch

	# 1. Mustache droop
	_fp_mustache.position.y = -0.16 - mustache_glitch * 0.10
	_fp_mustache.position.x = mustache_glitch * 0.08
	_fp_mustache.rotation_degrees.z = 2.0 + mustache_glitch * 38.0

	# 2. Bulging alien eye-stalks creeping into top frame
	_fp_eye_stalks.visible = (eye_glitch > 0.25 and active_role_view == 0)
	if _fp_eye_stalks.visible:
		_fp_eye_stalks.position.y = 0.25 - eye_glitch * 0.12 + sin(_time * 18.0) * 0.008

	# 3. Crooked toothy alien grin creeping up bottom frame
	_fp_alien_grin.visible = (mouth_glitch > 0.25 and active_role_view == 0)
	if _fp_alien_grin.visible:
		_fp_alien_grin.position.y = -0.26 + mouth_glitch * 0.10
		_fp_alien_grin.rotation_degrees.z = sin(_time * 14.0) * 8.0

	# Nervous sweat drop
	if _fp_sweat_drop != null:
		_fp_sweat_drop.visible = (_nervous_level > 0.45 and active_role_view == 0)
		if _fp_sweat_drop.visible:
			_fp_sweat_drop.position.y = 0.14 - fmod(_time * 1.4, 0.22)

	# Torso 1st-person alien hands + tactile shiver + carried item positioning!
	var holding: bool = not held_item_spec.is_empty()
	var tuck_y: float = -0.44 if (arms_tucked and not holding) else (-0.11 if holding else -0.14)
	var jitter_x: float = 0.0
	if _tactile_mode == "cold":
		jitter_x = sin(_time * 28.0) * 0.011
	elif _tactile_mode == "warm":
		jitter_x = sin(_time * 16.0) * 0.008

	var hand_inward: float = 0.24 if holding else 0.34
	_left_arm_pivot.position.x = lerpf(_left_arm_pivot.position.x, -hand_inward + jitter_x, minf(1.0, delta * 12.0))
	_right_arm_pivot.position.x = lerpf(_right_arm_pivot.position.x, hand_inward - jitter_x, minf(1.0, delta * 12.0))
	_left_arm_pivot.position.y = lerpf(_left_arm_pivot.position.y, tuck_y, minf(1.0, delta * 12.0))
	_right_arm_pivot.position.y = lerpf(_right_arm_pivot.position.y, tuck_y, minf(1.0, delta * 12.0))
	_left_arm_pivot.rotation.x = arm_reach * 0.65 + (0.14 if holding else 0.0)
	_right_arm_pivot.rotation.x = arm_reach * 0.55 + (0.14 if holding else 0.0)
	_left_arm_pivot.rotation.y = 0.28 if holding else 0.20
	_right_arm_pivot.rotation.y = -0.28 if holding else -0.20

	if _held_item_holder != null:
		_held_item_holder.position.y = -0.18 + sin(_time * 4.5) * 0.015


# --- Discrete Role Actions ---

func trigger_head_fix_face(glitch_kind: String) -> void:
	if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		return
	if NetworkManager.is_host_or_solo():
		_do_fix_face(glitch_kind)
	else:
		_rpc_fix_face.rpc_id(1, glitch_kind)


func trigger_arms_grab_or_pay() -> void:
	if arms_tucked and held_item_spec.is_empty():
		return
	if not NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		return
	if NetworkManager.is_host_or_solo():
		_do_arms_grab_or_pay()
	else:
		_rpc_arms_grab_or_pay.rpc_id(1)


func trigger_arms_place() -> void:
	if not NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		return
	if NetworkManager.is_host_or_solo():
		_do_arms_place()
	else:
		_rpc_arms_place.rpc_id(1)


func _do_fix_face(glitch_kind: String) -> void:
	match glitch_kind:
		"mustache":
			mustache_glitch = 0.0
		"eyes":
			eye_glitch = 0.0
		"mouth":
			mouth_glitch = 0.0
	SoundFX.play_mustache_fix()
	face_glitch_fixed.emit(glitch_kind)


func _do_arms_grab_or_pay() -> void:
	arm_reach = 1.0
	action_grab_or_pay_requested.emit(get_grab_world_position(), height_stance)


func _do_arms_place() -> void:
	arm_reach = 0.85
	action_place_requested.emit(get_grab_world_position(), height_stance)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_legs_input(mv: Vector2, spr: bool, stance_in: int) -> void:
	_net_legs_move = mv
	_net_legs_sprint = spr
	_net_legs_stance = stance_in


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_arms_input(tucked: bool) -> void:
	_net_arms_tucked = tucked


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_head_yaw(yaw: float) -> void:
	_net_head_yaw = yaw


@rpc("any_peer", "call_remote", "reliable")
func _rpc_fix_face(glitch_kind: String) -> void:
	if multiplayer.is_server():
		_do_fix_face(glitch_kind)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_arms_grab_or_pay() -> void:
	if multiplayer.is_server():
		_do_arms_grab_or_pay()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_arms_place() -> void:
	if multiplayer.is_server():
		_do_arms_place()


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_sync_state(
	pos: Vector3,
	yaw: float,
	m_g: float,
	e_g: float,
	mo_g: float,
	h_off: float,
	reach: float,
	tucked: bool,
	h_yaw: float
) -> void:
	global_position = pos
	rotation.y = yaw
	mustache_glitch = m_g
	eye_glitch = e_g
	mouth_glitch = mo_g
	height_offset = h_off
	height_stance = "high" if h_off > 0.25 else ("low" if h_off < -0.22 else "mid")
	arm_reach = reach
	arms_tucked = tucked
	if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		head_yaw_offset = h_yaw
