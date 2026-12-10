extends CharacterBody3D

## True 1st-Person 3-Alien Trenchcoat Rig!
## Every alien is locked to their own 1st-person body section with balanced, interdependent actions:
## - [1] HEAD (상단): Full sight + Mouse/J-L look + [E] Fix slipping fake mustache + [R] Clumsy human greeting + [F] 3D Ping
## - [2] ARMS (중앙): 1st-person alien hands + [Q/E] Arm counter-balance + [Shift] Tuck hands (hide!) + [Click/F] Grab + [Z/X/C] Pocket cards
## - [3] LEGS (하단): Floor-level hem view + [WASD] Move + [Left/Right] Balance + [Space] Tiptoe (High shelf) + [C] Crouch (Low shelf)

signal action_grab_requested(grab_world_pos: Vector3, height_stance: String)
signal card_presented(card_id: String)
signal bluff_triggered(line: String)
signal mustache_fixed
signal ping_dropped(world_pos: Vector3)
signal collapsed_event

const MOVE_SPEED: float = 4.4
const TURN_SPEED: float = 2.25
const WOBBLE_LIMIT: float = 1.0

const BLUFF_LINES := [
	"안녕하십니까 동료 인간! 오늘 산소가 참 맛있군요!",
	"하하! 저는 세금을 내는 평범한 성인 지구인입니다!",
	"이 초록 피부는... 시금치를 너무 많이 먹어서 그렇습니다!",
	"코트 속 소리는 그냥 제 내장이 박수 치는 소리입니다!",
	"저는 키 2미터의 지극히 정상적인 인간 고객입니다!",
]

var wobble: float = 0.0
var wobble_vel: float = 0.0
var mustache_slip: float = 0.0 # 0.0 (neat) .. 1.0 (hanging off face — guard suspicion!)
var height_offset: float = 0.0 # -0.48 (crouch) .. 0.0 (normal) .. +0.52 (tiptoe)
var height_stance: String = "mid" # "low" | "mid" | "high"

var is_collapsed: bool = false
var collapse_timer: float = 0.0
var arm_reach: float = 0.0
var arms_tucked: bool = false
var arms_balance_assist: float = 0.0
var bluff_cooldown: float = 0.0

var head_yaw_offset: float = 0.0
var head_pitch: float = -0.06
var active_role_view: int = 0 # 0=HEAD, 1=ARMS, 2=LEGS

var _step_accum: float = 0.0
var _wobble_sfx_cd: float = 0.0
var _slip_cooldown: float = 0.0
var _time: float = 0.0

# Networked role input buffers (on Host)
var _net_legs_move: Vector2 = Vector2.ZERO
var _net_legs_balance: float = 0.0
var _net_legs_stance: int = 0 # -1 crouch, 0 mid, +1 tiptoe
var _net_arms_balance: float = 0.0
var _net_arms_tucked: bool = false
var _net_head_yaw: float = 0.0

# Visual nodes
var _body_pivot: Node3D
var _coat_mesh: Node3D
var _head_pivot: Node3D
var _fp_mustache: MeshInstance3D
var _arms_view_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _left_foot: MeshInstance3D
var _right_foot: MeshInstance3D
var _collapsed_group: Node3D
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
	cap.radius = 0.46
	cap.height = 2.15
	col.shape = cap
	col.position = Vector3(0, 1.08, 0)
	add_child(col)


func _mat(color: Color, roughness: float = 0.48, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


func _build_visuals() -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	_coat_mesh = Node3D.new()
	_body_pivot.add_child(_coat_mesh)

	var coat_mat := _mat(Color(0.76, 0.60, 0.38), 0.68)
	var dark_coat := _mat(Color(0.42, 0.30, 0.17), 0.72)
	var alien_hand_mat := _mat(Color(0.42, 0.94, 0.42), 0.32)
	var alien_foot_mat := _mat(Color(0.28, 0.82, 0.46), 0.35)
	var hat_mat := _mat(Color(0.24, 0.30, 0.38), 0.6)

	# Coat lower shell (around torso)
	var coat := MeshInstance3D.new()
	var c_cyl := CylinderMesh.new()
	c_cyl.top_radius = 0.35
	c_cyl.bottom_radius = 0.52
	c_cyl.height = 1.48
	coat.mesh = c_cyl
	coat.position.y = 1.06
	coat.material_override = coat_mat
	_coat_mesh.add_child(coat)

	# Bottom alien waddling feet (visible in Legs 1st-person view!)
	var foot_mesh := BoxMesh.new()
	foot_mesh.size = Vector3(0.20, 0.14, 0.38)
	_left_foot = MeshInstance3D.new()
	_left_foot.mesh = foot_mesh
	_left_foot.position = Vector3(-0.22, 0.08, -0.58)
	_left_foot.material_override = alien_foot_mat
	_coat_mesh.add_child(_left_foot)

	_right_foot = MeshInstance3D.new()
	_right_foot.mesh = foot_mesh
	_right_foot.position = Vector3(0.22, 0.08, -0.58)
	_right_foot.material_override = alien_foot_mat
	_coat_mesh.add_child(_right_foot)

	# --- ARMS 1st-person viewmodel (visible from CamArms!) ---
	_arms_view_pivot = Node3D.new()
	_arms_view_pivot.position = Vector3(0.0, 1.32, -0.25)
	_coat_mesh.add_child(_arms_view_pivot)

	var sleeve_mesh := BoxMesh.new()
	sleeve_mesh.size = Vector3(0.16, 0.16, 0.68)
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.11
	hand_mesh.height = 0.22

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.position = Vector3(-0.34, -0.14, -0.10)
	_arms_view_pivot.add_child(_left_arm_pivot)

	var l_sleeve := MeshInstance3D.new()
	l_sleeve.mesh = sleeve_mesh
	l_sleeve.position = Vector3(0, 0, -0.34)
	l_sleeve.material_override = coat_mat
	_left_arm_pivot.add_child(l_sleeve)

	var l_hand := MeshInstance3D.new()
	l_hand.mesh = hand_mesh
	l_hand.position = Vector3(0, 0, -0.72)
	l_hand.material_override = alien_hand_mat
	_left_arm_pivot.add_child(l_hand)

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.position = Vector3(0.34, -0.14, -0.10)
	_arms_view_pivot.add_child(_right_arm_pivot)

	var r_sleeve := MeshInstance3D.new()
	r_sleeve.mesh = sleeve_mesh
	r_sleeve.position = Vector3(0, 0, -0.34)
	r_sleeve.material_override = coat_mat
	_right_arm_pivot.add_child(r_sleeve)

	var r_hand := MeshInstance3D.new()
	r_hand.mesh = hand_mesh
	r_hand.position = Vector3(0, 0, -0.72)
	r_hand.material_override = alien_hand_mat
	_right_arm_pivot.add_child(r_hand)

	_grab_point = Marker3D.new()
	_grab_point.position = Vector3(0, 0.0, -1.25)
	_arms_view_pivot.add_child(_grab_point)

	# --- HEAD 1st-person rig (fedora brim + slipping fake mustache!) ---
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 2.12, 0)
	_coat_mesh.add_child(_head_pivot)

	# Fedora brim overhead (gives authentic 1st-person detective hat framing!)
	var brim := MeshInstance3D.new()
	var br_m := CylinderMesh.new()
	br_m.top_radius = 0.44
	br_m.bottom_radius = 0.46
	br_m.height = 0.04
	brim.mesh = br_m
	brim.position = Vector3(0, 0.28, -0.10)
	brim.material_override = hat_mat
	_head_pivot.add_child(brim)

	# 1st-person goofy fake mustache right under Head's nose — slides & tilts when wobbling!
	_fp_mustache = MeshInstance3D.new()
	var st_m := BoxMesh.new()
	st_m.size = Vector3(0.24, 0.055, 0.03)
	_fp_mustache.mesh = st_m
	_fp_mustache.position = Vector3(0.0, -0.14, -0.44)
	_fp_mustache.material_override = _mat(Color(0.22, 0.14, 0.08), 0.85)
	_head_pivot.add_child(_fp_mustache)

	# Collapsed flat coat + 3 green aliens popping out
	_collapsed_group = Node3D.new()
	_collapsed_group.visible = false
	add_child(_collapsed_group)

	var flat_coat := MeshInstance3D.new()
	var fc_m := BoxMesh.new()
	fc_m.size = Vector3(1.25, 0.12, 1.55)
	flat_coat.mesh = fc_m
	flat_coat.position = Vector3(0, 0.07, 0)
	flat_coat.material_override = dark_coat
	_collapsed_group.add_child(flat_coat)


func _build_cameras() -> void:
	# [1] HEAD 1st-person camera (high over shelves, sees fedora brim & mustache!)
	cam_head = Camera3D.new()
	cam_head.fov = 76.0
	cam_head.position = Vector3(0.0, 0.04, -0.12)
	_head_pivot.add_child(cam_head)

	# [2] ARMS 1st-person camera (chest/sleeve level looking straight at green hands + close shelves!)
	cam_arms = Camera3D.new()
	cam_arms.fov = 74.0
	cam_arms.far = 6.2 # Near-sighted inside coat collar — cannot see guards across mart!
	cam_arms.position = Vector3(0.0, 0.10, 0.02)
	_arms_view_pivot.add_child(cam_arms)

	# [3] LEGS 1st-person camera (low under coat hem, sees feet + floor puddles/bananas!)
	cam_legs = Camera3D.new()
	cam_legs.fov = 70.0
	cam_legs.far = 8.0
	cam_legs.position = Vector3(0.0, 0.46, -0.20)
	cam_legs.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	_coat_mesh.add_child(cam_legs)


func set_role_camera(role_idx: int) -> void:
	active_role_view = clampi(role_idx, 0, 2)
	cam_head.current = (active_role_view == 0)
	cam_arms.current = (active_role_view == 1)
	cam_legs.current = (active_role_view == 2)


func reset_rig(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	wobble = 0.0
	wobble_vel = 0.0
	mustache_slip = 0.0
	height_offset = 0.0
	height_stance = "mid"
	is_collapsed = false
	collapse_timer = 0.0
	arm_reach = 0.0
	arms_tucked = false
	arms_balance_assist = 0.0
	bluff_cooldown = 0.0
	head_yaw_offset = 0.0
	head_pitch = -0.06
	_coat_mesh.visible = true
	_collapsed_group.visible = false


func get_grab_world_position() -> Vector3:
	return _grab_point.global_position


func get_wobble_ratio() -> float:
	return clampf(absf(wobble) / WOBBLE_LIMIT, 0.0, 1.0)


func is_suspicious_hands() -> bool:
	return not arms_tucked and (arm_reach > 0.25 or absf(arms_balance_assist) > 0.2)


func apply_floor_slip(kind: String) -> void:
	if _slip_cooldown > 0.0 or is_collapsed:
		return
	_slip_cooldown = 1.6
	var push: float = (0.78 if kind == "banana" else 0.52) * (1.0 if randf() > 0.5 else -1.0)
	wobble_vel += push
	mustache_slip = minf(1.0, mustache_slip + 0.35)
	SoundFX.play_wobble()


func trigger_collapse() -> void:
	if is_collapsed:
		return
	is_collapsed = true
	collapse_timer = 2.2
	wobble = 0.0
	wobble_vel = 0.0
	mustache_slip = 0.85
	_coat_mesh.visible = false
	_collapsed_group.visible = true
	SoundFX.play_collapse()
	collapsed_event.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if NetworkManager.is_viewing_role(NetworkManager.Role.HEAD):
			head_yaw_offset = clampf(head_yaw_offset - event.relative.x * 0.0032, -1.35, 1.35)
			head_pitch = clampf(head_pitch - event.relative.y * 0.0028, -0.80, 0.55)


func _physics_process(delta: float) -> void:
	_time += delta
	bluff_cooldown = maxf(0.0, bluff_cooldown - delta)
	_wobble_sfx_cd = maxf(0.0, _wobble_sfx_cd - delta)
	_slip_cooldown = maxf(0.0, _slip_cooldown - delta)

	# --- 1. LEGS input (WASD move, Left/Right balance, Space tiptoe, C crouch) ---
	var local_move := Vector2.ZERO
	var local_legs_bal := 0.0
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
		if Input.is_key_pressed(KEY_LEFT):
			local_legs_bal -= 1.0
		if Input.is_key_pressed(KEY_RIGHT):
			local_legs_bal += 1.0
		if NetworkManager.is_viewing_role(NetworkManager.Role.LEGS):
			if Input.is_key_pressed(KEY_Q):
				local_legs_bal -= 1.0
			if Input.is_key_pressed(KEY_E):
				local_legs_bal += 1.0
		if Input.is_key_pressed(KEY_SPACE):
			local_stance = 1
		elif Input.is_key_pressed(KEY_C) and not NetworkManager.is_viewing_role(NetworkManager.Role.ARMS):
			local_stance = -1
		elif Input.is_key_pressed(KEY_CTRL):
			local_stance = -1

		if not NetworkManager.is_host_or_solo():
			_rpc_send_legs_input.rpc_id(1, local_move, local_legs_bal, local_stance)

	# --- 2. ARMS continuous input (Q/E arm counter-balance, Shift tuck arms!) ---
	var local_arms_bal := 0.0
	var local_tucked := false
	if NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		if Input.is_key_pressed(KEY_SHIFT):
			local_tucked = true
		elif NetworkManager.is_viewing_role(NetworkManager.Role.ARMS):
			if Input.is_key_pressed(KEY_Q):
				local_arms_bal -= 1.0
			if Input.is_key_pressed(KEY_E):
				local_arms_bal += 1.0
		if not NetworkManager.is_host_or_solo():
			_rpc_send_arms_input.rpc_id(1, local_arms_bal, local_tucked)

	# --- 3. HEAD continuous look ---
	if NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		if Input.is_key_pressed(KEY_J):
			head_yaw_offset = clampf(head_yaw_offset + delta * 2.0, -1.35, 1.35)
		if Input.is_key_pressed(KEY_L):
			head_yaw_offset = clampf(head_yaw_offset - delta * 2.0, -1.35, 1.35)
		if not NetworkManager.is_host_or_solo():
			_rpc_send_head_yaw.rpc_id(1, head_yaw_offset)

	# --- 4. Host / Solo physics simulation ---
	if NetworkManager.is_host_or_solo():
		var use_move: Vector2 = local_move if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_move
		var use_lbal: float = local_legs_bal if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_balance
		var use_stance: int = local_stance if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_stance
		var use_abal: float = local_arms_bal if NetworkManager.can_control_role(NetworkManager.Role.ARMS) else _net_arms_balance
		var use_tuck: bool = local_tucked if NetworkManager.can_control_role(NetworkManager.Role.ARMS) else _net_arms_tucked
		if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
			head_yaw_offset = _net_head_yaw

		_simulate_host(use_move, use_lbal, use_stance, use_abal, use_tuck, delta)
		if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null:
			_rpc_sync_state.rpc(
				global_position,
				rotation.y,
				wobble,
				mustache_slip,
				height_offset,
				arm_reach,
				arms_tucked,
				arms_balance_assist,
				is_collapsed,
				head_yaw_offset
			)

	_animate_rig(delta)


func _simulate_host(move_in: Vector2, legs_bal: float, stance_in: int, arms_bal: float, tucked: bool, delta: float) -> void:
	if is_collapsed:
		collapse_timer -= delta
		velocity = Vector3.ZERO
		move_and_slide()
		if collapse_timer <= 0.0:
			is_collapsed = false
			_coat_mesh.visible = true
			_collapsed_group.visible = false
		return

	arms_tucked = tucked
	arms_balance_assist = 0.0 if tucked else arms_bal

	# Stance height (Tiptoe +0.52m for HIGH shelves, Crouch -0.48m for LOW shelves)
	var target_h: float = 0.52 if stance_in > 0 else (-0.48 if stance_in < 0 else 0.0)
	height_offset = lerpf(height_offset, target_h, minf(1.0, delta * 7.5))
	if height_offset > 0.26:
		height_stance = "high"
	elif height_offset < -0.22:
		height_stance = "low"
	else:
		height_stance = "mid"

	var speed_mult: float = 0.55 if stance_in != 0 else 1.0
	rotation.y += (-move_in.x * TURN_SPEED) * delta

	var forward := -global_transform.basis.z
	var desired_vel := forward * move_in.y * MOVE_SPEED * speed_mult
	velocity.x = lerpf(velocity.x, desired_vel.x, minf(1.0, delta * 9.0))
	velocity.z = lerpf(velocity.z, desired_vel.z, minf(1.0, delta * 9.0))
	velocity.y = 0.0 if is_on_floor() else velocity.y - 18.0 * delta

	var prev_pos := global_position
	move_and_slide()
	var moved_dist := (global_position - prev_pos).length()
	if moved_dist > 0.005:
		_step_accum += moved_dist
		if _step_accum > 0.90:
			_step_accum = 0.0
			SoundFX.play_step()

	# Shared Coat Balance: BOTH Legs (feet) AND Arms (spreading arms) stabilize the coat!
	var tiptoe_instability: float = 1.65 if height_stance == "high" else 1.0
	var centrifugal := move_in.x * (0.42 + absf(move_in.y) * 0.78) * tiptoe_instability
	var alien_sway := sin(_time * 3.2) * (0.16 if absf(move_in.y) > 0.1 or height_stance == "high" else 0.03)
	var combined_balance := legs_bal * 1.45 + arms_balance_assist * 1.25
	wobble_vel += (centrifugal + alien_sway + combined_balance) * delta

	if absf(wobble) < 0.25:
		wobble_vel -= wobble * 2.2 * delta
	else:
		wobble_vel += signf(wobble) * (absf(wobble) - 0.25) * 0.60 * delta
	wobble_vel *= exp(-2.3 * delta)
	wobble += wobble_vel * delta

	# Mustache slowly slips off Head's face when coat wobbles!
	if absf(wobble) > 0.30 or moved_dist > 0.04:
		mustache_slip = minf(1.0, mustache_slip + (0.04 + absf(wobble) * 0.24) * delta)

	if get_slide_collision_count() > 0 and absf(move_in.y) > 0.3:
		wobble_vel += (1.0 if randf() > 0.5 else -1.0) * 0.52 * delta

	if absf(wobble) > 0.68 and _wobble_sfx_cd <= 0.0:
		_wobble_sfx_cd = 0.55
		SoundFX.play_wobble()

	if absf(wobble) >= WOBBLE_LIMIT:
		trigger_collapse()

	arm_reach = maxf(0.0, arm_reach - delta * 2.6)


func _animate_rig(delta: float) -> void:
	if is_collapsed:
		return

	_body_pivot.rotation.z = -wobble * 0.38
	_head_pivot.position.y = 2.12 + height_offset
	_arms_view_pivot.position.y = 1.32 + height_offset

	var walk_amp := clampf(Vector2(velocity.x, velocity.z).length() / MOVE_SPEED, 0.0, 1.0)
	var stride := sin(_time * 12.0) * 0.16 * walk_amp
	_left_foot.position.z = -0.58 + stride
	_right_foot.position.z = -0.58 - stride

	# Head look & 1st-person fake mustache sliding down!
	_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, head_yaw_offset, minf(1.0, delta * 12.0))
	cam_head.rotation.x = head_pitch
	_fp_mustache.position.y = -0.14 - mustache_slip * 0.11
	_fp_mustache.position.x = mustache_slip * 0.07
	_fp_mustache.rotation_degrees.z = 3.0 + mustache_slip * 34.0

	# 1st-person Arms animation (tucked inside coat vs reaching vs balancing!)
	var tuck_y: float = -0.42 if arms_tucked else -0.14
	var spread: float = arms_balance_assist * 0.38
	_left_arm_pivot.position.y = lerpf(_left_arm_pivot.position.y, tuck_y, minf(1.0, delta * 12.0))
	_right_arm_pivot.position.y = lerpf(_right_arm_pivot.position.y, tuck_y, minf(1.0, delta * 12.0))
	_left_arm_pivot.rotation.x = arm_reach * 0.72
	_right_arm_pivot.rotation.x = arm_reach * 0.45
	_left_arm_pivot.rotation.y = 0.25 + spread
	_right_arm_pivot.rotation.y = -0.25 + spread


# --- Discrete Role Actions ---

func trigger_head_fix_mustache() -> void:
	if is_collapsed:
		return
	if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		return
	if NetworkManager.is_host_or_solo():
		_do_fix_mustache()
	else:
		_rpc_fix_mustache.rpc_id(1)


func trigger_head_bluff() -> void:
	if is_collapsed or bluff_cooldown > 0.0:
		return
	if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		return
	if NetworkManager.is_host_or_solo():
		_do_head_bluff()
	else:
		_rpc_head_bluff.rpc_id(1)


func trigger_head_ping() -> void:
	if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		return
	var target_pos := global_position - global_transform.basis.z * 4.5
	target_pos.y = 0.1
	if NetworkManager.is_host_or_solo():
		_do_head_ping(target_pos)
	else:
		_rpc_head_ping.rpc_id(1, target_pos)


func trigger_arms_grab() -> void:
	if is_collapsed or arms_tucked:
		return
	if not NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		return
	if NetworkManager.is_host_or_solo():
		_do_arms_grab()
	else:
		_rpc_arms_grab.rpc_id(1)


func trigger_arms_card(card_id: String) -> void:
	if is_collapsed:
		return
	if not NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		return
	if NetworkManager.is_host_or_solo():
		_do_arms_card(card_id)
	else:
		_rpc_arms_card.rpc_id(1, card_id)


func _do_fix_mustache() -> void:
	mustache_slip = 0.0
	SoundFX.play_grab()
	mustache_fixed.emit()


func _do_head_bluff() -> void:
	bluff_cooldown = 4.2
	var line: String = BLUFF_LINES[randi() % BLUFF_LINES.size()]
	SoundFX.play_alien_bluff()
	bluff_triggered.emit(line)


func _do_head_ping(pos: Vector3) -> void:
	SoundFX.play_ping()
	ping_dropped.emit(pos)


func _do_arms_grab() -> void:
	arm_reach = 1.0
	wobble_vel += randf_range(-0.24, 0.24)
	action_grab_requested.emit(get_grab_world_position(), height_stance)


func _do_arms_card(card_id: String) -> void:
	arm_reach = 0.9
	card_presented.emit(card_id)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_legs_input(mv: Vector2, bal: float, stance_in: int) -> void:
	_net_legs_move = mv
	_net_legs_balance = bal
	_net_legs_stance = stance_in


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_arms_input(bal: float, tucked: bool) -> void:
	_net_arms_balance = bal
	_net_arms_tucked = tucked


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_head_yaw(yaw: float) -> void:
	_net_head_yaw = yaw


@rpc("any_peer", "call_remote", "reliable")
func _rpc_fix_mustache() -> void:
	if multiplayer.is_server():
		_do_fix_mustache()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_head_bluff() -> void:
	if multiplayer.is_server():
		_do_head_bluff()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_head_ping(pos: Vector3) -> void:
	if multiplayer.is_server():
		_do_head_ping(pos)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_arms_grab() -> void:
	if multiplayer.is_server():
		_do_arms_grab()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_arms_card(card_id: String) -> void:
	if multiplayer.is_server():
		_do_arms_card(card_id)


@rpc("authority", "call_remote", "unreliable")
func _rpc_sync_state(
	pos: Vector3,
	yaw: float,
	p_wobble: float,
	p_mustache: float,
	p_height: float,
	p_reach: float,
	p_tucked: bool,
	p_abal: float,
	p_collapsed: bool,
	p_head_yaw: float
) -> void:
	global_position = global_position.lerp(pos, 0.45)
	rotation.y = lerp_angle(rotation.y, yaw, 0.45)
	wobble = p_wobble
	mustache_slip = p_mustache
	height_offset = p_height
	arm_reach = p_reach
	arms_tucked = p_tucked
	arms_balance_assist = p_abal
	head_yaw_offset = p_head_yaw
	if is_collapsed != p_collapsed:
		is_collapsed = p_collapsed
		_coat_mesh.visible = not is_collapsed
		_collapsed_group.visible = is_collapsed
