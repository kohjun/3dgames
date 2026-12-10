extends CharacterBody3D
class_name TrenchcoatRig

## The 3-Alien Trenchcoat Controller!
## - LEGS (bottom): WASD move + Q/E balance lean (peeks through coat button gap!)
## - ARMS (middle): E / Click to grab target shelf items & pay at checkout; J/L or mouse swings arms
## - HEAD (top): Mouse/Arrows look around + F 3D Ping + R "Totally Normal Human Greeting!" bluff
## - SOLO TEST MODE (default): Tab toggles All-in-One 3rd-person view vs individual role views (1/2/3).

signal action_grab_requested(grab_world_pos: Vector3)
signal bluff_triggered(line: String)
signal ping_dropped(world_pos: Vector3)
signal collapsed_event

const MOVE_SPEED: float = 4.6
const TURN_SPEED: float = 2.4
const WOBBLE_LIMIT: float = 1.0

const BLUFF_LINES := [
	"안녕하십니까 동료 인간! 오늘 산소가 참 신선하군요!",
	"하하! 저는 세금을 납부하는 평범한 성인 지구인입니다!",
	"이 초록 피부는... 야채를 많이 먹어서 그렇습니다!",
	"코트 안에서 나는 소리는 그냥 제 뱃속 꼬르륵 소리입니다!",
	"실례합니다, 저는 키가 2미터인 아주 정상적인 어른입니다!",
]

var wobble: float = 0.0 # -1.0 (left) .. +1.0 (right)
var wobble_vel: float = 0.0
var is_collapsed: bool = false
var collapse_timer: float = 0.0
var arm_reach: float = 0.0
var arms_flailing: bool = false
var bluff_cooldown: float = 0.0
var _step_accum: float = 0.0
var _wobble_sfx_cd: float = 0.0
var _time: float = 0.0

var head_yaw_offset: float = 0.0
var head_pitch: float = -0.08
var view_mode: int = 3 # 0=HEAD, 1=ARMS, 2=LEGS, 3=OVERVIEW_3RD

# Networked input buffers (on Host)
var _net_legs_move: Vector2 = Vector2.ZERO
var _net_legs_balance: float = 0.0
var _net_head_yaw: float = 0.0

# Visual nodes
var _body_pivot: Node3D
var _coat_mesh: Node3D
var _head_alien: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _basket_items_root: Node3D
var _left_foot: MeshInstance3D
var _right_foot: MeshInstance3D
var _collapsed_group: Node3D
var _grab_point: Marker3D

# Cameras
var cam_overview: Camera3D
var cam_head: Camera3D
var cam_arms: Camera3D
var cam_legs: Camera3D


func _ready() -> void:
	_build_collision()
	_build_visuals()
	_build_cameras()
	set_view_mode(3)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.48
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

	# --- Standing Trenchcoat & 3 Stacked Aliens ---
	_coat_mesh = Node3D.new()
	_body_pivot.add_child(_coat_mesh)

	var coat_mat := _mat(Color(0.77, 0.61, 0.39), 0.65)
	var dark_coat := _mat(Color(0.45, 0.32, 0.18), 0.7)
	var alien_head_mat := _mat(Color(0.38, 0.90, 0.48), 0.32)
	var alien_hand_mat := _mat(Color(0.48, 0.94, 0.40), 0.32)
	var alien_foot_mat := _mat(Color(0.28, 0.80, 0.46), 0.35)
	var eye_mat := _mat(Color(0.06, 0.08, 0.12), 0.15)
	var hat_mat := _mat(Color(0.26, 0.31, 0.39), 0.6)

	# Main tapered trenchcoat torso
	var coat := MeshInstance3D.new()
	var c_cyl := CylinderMesh.new()
	c_cyl.top_radius = 0.36
	c_cyl.bottom_radius = 0.54
	c_cyl.height = 1.56
	coat.mesh = c_cyl
	coat.position.y = 1.06
	coat.material_override = coat_mat
	_coat_mesh.add_child(coat)

	# Trenchcoat belt
	var belt := MeshInstance3D.new()
	var b_cyl := CylinderMesh.new()
	b_cyl.top_radius = 0.45
	b_cyl.bottom_radius = 0.46
	b_cyl.height = 0.12
	belt.mesh = b_cyl
	belt.position.y = 1.08
	belt.material_override = dark_coat
	_coat_mesh.add_child(belt)

	# Buttons down the front (where Legs alien peeks out!)
	for by in [0.72, 1.02, 1.32, 1.60]:
		var btn := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.045
		bm.height = 0.09
		btn.mesh = bm
		btn.position = Vector3(0.08, by, -0.42 - (1.6 - by) * 0.08)
		btn.material_override = dark_coat
		_coat_mesh.add_child(btn)

	# Little peeking eyes of the bottom alien through coat button gap!
	for ex in [-0.04, 0.04]:
		var peek_eye := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.032
		pm.height = 0.064
		peek_eye.mesh = pm
		peek_eye.position = Vector3(ex, 0.88, -0.47)
		peek_eye.material_override = _mat(Color(0.95, 1.0, 0.55), 0.2, 0.8)
		_coat_mesh.add_child(peek_eye)

	# Collar lapels
	var collar := MeshInstance3D.new()
	var col_m := CylinderMesh.new()
	col_m.top_radius = 0.42
	col_m.bottom_radius = 0.37
	col_m.height = 0.22
	collar.mesh = col_m
	collar.position.y = 1.84
	collar.material_override = dark_coat
	_coat_mesh.add_child(collar)

	# Bottom Alien Feet (waddling underneath)
	var foot_mesh := BoxMesh.new()
	foot_mesh.size = Vector3(0.20, 0.14, 0.34)
	_left_foot = MeshInstance3D.new()
	_left_foot.mesh = foot_mesh
	_left_foot.position = Vector3(-0.20, 0.09, -0.05)
	_left_foot.material_override = alien_foot_mat
	_coat_mesh.add_child(_left_foot)

	_right_foot = MeshInstance3D.new()
	_right_foot.mesh = foot_mesh
	_right_foot.position = Vector3(0.20, 0.09, -0.05)
	_right_foot.material_override = alien_foot_mat
	_coat_mesh.add_child(_right_foot)

	# --- Middle Alien Arms (left grab arm + right basket arm) ---
	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.position = Vector3(-0.42, 1.48, -0.05)
	_coat_mesh.add_child(_left_arm_pivot)

	var sleeve_mesh := BoxMesh.new()
	sleeve_mesh.size = Vector3(0.18, 0.18, 0.62)
	var l_sleeve := MeshInstance3D.new()
	l_sleeve.mesh = sleeve_mesh
	l_sleeve.position = Vector3(0, 0, -0.28)
	l_sleeve.material_override = coat_mat
	_left_arm_pivot.add_child(l_sleeve)

	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.12
	hand_mesh.height = 0.24
	var l_hand := MeshInstance3D.new()
	l_hand.mesh = hand_mesh
	l_hand.position = Vector3(0, 0, -0.64)
	l_hand.material_override = alien_hand_mat
	_left_arm_pivot.add_child(l_hand)

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.position = Vector3(0.42, 1.48, -0.05)
	_coat_mesh.add_child(_right_arm_pivot)

	var r_sleeve := MeshInstance3D.new()
	r_sleeve.mesh = sleeve_mesh
	r_sleeve.position = Vector3(0, 0, -0.28)
	r_sleeve.material_override = coat_mat
	_right_arm_pivot.add_child(r_sleeve)

	var r_hand := MeshInstance3D.new()
	r_hand.mesh = hand_mesh
	r_hand.position = Vector3(0, 0, -0.64)
	r_hand.material_override = alien_hand_mat
	_right_arm_pivot.add_child(r_hand)

	# Cute red shopping basket dangling from right hand
	var basket := MeshInstance3D.new()
	var bk_m := BoxMesh.new()
	bk_m.size = Vector3(0.44, 0.28, 0.36)
	basket.mesh = bk_m
	basket.position = Vector3(0.05, -0.26, -0.64)
	basket.material_override = _mat(Color(0.92, 0.26, 0.24), 0.45)
	_right_arm_pivot.add_child(basket)

	_basket_items_root = Node3D.new()
	_basket_items_root.position = Vector3(0.05, -0.10, -0.64)
	_right_arm_pivot.add_child(_basket_items_root)

	# Grab check marker in front of the coat
	_grab_point = Marker3D.new()
	_grab_point.position = Vector3(0, 1.25, -1.25)
	_coat_mesh.add_child(_grab_point)

	# --- Top Alien Head + Fedora + Fake Mustache ---
	_head_alien = Node3D.new()
	_head_alien.position = Vector3(0, 2.12, 0)
	_coat_mesh.add_child(_head_alien)

	var skull := MeshInstance3D.new()
	var sk_m := SphereMesh.new()
	sk_m.radius = 0.30
	sk_m.height = 0.56
	skull.mesh = sk_m
	skull.material_override = alien_head_mat
	_head_alien.add_child(skull)

	# Big glossy alien eyes
	for side in [-0.11, 0.11]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.08
		em.height = 0.19
		eye.mesh = em
		eye.position = Vector3(side, 0.04, -0.25)
		eye.material_override = eye_mat
		_head_alien.add_child(eye)

		# Little wobbly antenna peeking under hat
		var ant := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.02
		am.bottom_radius = 0.025
		am.height = 0.22
		ant.mesh = am
		ant.position = Vector3(side * 1.9, 0.24, 0.04)
		ant.rotation_degrees.z = -24.0 if side > 0 else 24.0
		ant.material_override = alien_head_mat
		_head_alien.add_child(ant)

	# Goofy fake mustache (slightly crooked!)
	var stache := MeshInstance3D.new()
	var st_m := BoxMesh.new()
	st_m.size = Vector3(0.34, 0.08, 0.07)
	stache.mesh = st_m
	stache.position = Vector3(0.01, -0.09, -0.29)
	stache.rotation_degrees.z = 5.0
	stache.material_override = _mat(Color(0.24, 0.16, 0.10), 0.8)
	_head_alien.add_child(stache)

	# Classic detective fedora hat
	var brim := MeshInstance3D.new()
	var br_m := CylinderMesh.new()
	br_m.top_radius = 0.46
	br_m.bottom_radius = 0.48
	br_m.height = 0.05
	brim.mesh = br_m
	brim.position.y = 0.24
	brim.material_override = hat_mat
	_head_alien.add_child(brim)

	var crown := MeshInstance3D.new()
	var cr_m := CylinderMesh.new()
	cr_m.top_radius = 0.26
	cr_m.bottom_radius = 0.31
	cr_m.height = 0.24
	crown.mesh = cr_m
	crown.position.y = 0.36
	crown.material_override = hat_mat
	_head_alien.add_child(crown)

	var hat_band := MeshInstance3D.new()
	var hb_m := CylinderMesh.new()
	hb_m.top_radius = 0.315
	hb_m.bottom_radius = 0.315
	hb_m.height = 0.06
	hat_band.mesh = hb_m
	hat_band.position.y = 0.29
	hat_band.material_override = _mat(Color(0.86, 0.48, 0.12), 0.5)
	_head_alien.add_child(hat_band)

	# --- Collapsed Visual: 3 Tiny Aliens Popping Out of Flat Coat! ---
	_collapsed_group = Node3D.new()
	_collapsed_group.visible = false
	add_child(_collapsed_group)

	var flat_coat := MeshInstance3D.new()
	var fc_m := BoxMesh.new()
	fc_m.size = Vector3(1.25, 0.12, 1.55)
	flat_coat.mesh = fc_m
	flat_coat.position = Vector3(0, 0.07, 0)
	flat_coat.material_override = coat_mat
	_collapsed_group.add_child(flat_coat)

	var pop_offsets := [Vector3(-0.55, 0.35, -0.3), Vector3(0.58, 0.35, -0.2), Vector3(0.0, 0.35, 0.55)]
	var pop_colors := [Color(0.38, 0.90, 0.48), Color(0.50, 0.94, 0.38), Color(0.28, 0.82, 0.54)]
	for i in range(3):
		var a := MeshInstance3D.new()
		var am := CapsuleMesh.new()
		am.radius = 0.22
		am.height = 0.55
		a.mesh = am
		a.position = pop_offsets[i]
		a.material_override = _mat(pop_colors[i], 0.32)
		_collapsed_group.add_child(a)


func _build_cameras() -> void:
	# 1. Overview 3rd-person camera (default for Solo testing — shows full funny trenchcoat!)
	cam_overview = Camera3D.new()
	cam_overview.fov = 66.0
	cam_overview.position = Vector3(0.0, 4.3, 5.4)
	cam_overview.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	add_child(cam_overview)

	# 2. Head Alien camera (high vantage over shelves!)
	cam_head = Camera3D.new()
	cam_head.fov = 74.0
	cam_head.position = Vector3(0.0, 0.12, -0.34)
	_head_alien.add_child(cam_head)

	# 3. Arms Alien camera (over-shoulder view aimed at hands & shelves)
	cam_arms = Camera3D.new()
	cam_arms.fov = 72.0
	cam_arms.position = Vector3(0.95, 1.75, 1.35)
	cam_arms.rotation_degrees = Vector3(-12.0, 14.0, 0.0)
	_coat_mesh.add_child(cam_arms)

	# 4. Legs Alien camera (peeking through front trenchcoat button gap!)
	cam_legs = Camera3D.new()
	cam_legs.fov = 62.0
	cam_legs.position = Vector3(0.0, 0.92, -0.45)
	cam_legs.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	_coat_mesh.add_child(cam_legs)


func set_view_mode(mode: int) -> void:
	view_mode = clampi(mode, 0, 3)
	cam_head.current = (view_mode == 0)
	cam_arms.current = (view_mode == 1)
	cam_legs.current = (view_mode == 2)
	cam_overview.current = (view_mode == 3)


func add_visual_basket_item(color: Color) -> void:
	var idx := _basket_items_root.get_child_count()
	var cube := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.18, 0.18)
	cube.mesh = bm
	cube.position = Vector3(-0.11 + idx * 0.11, 0.04, 0.0)
	cube.material_override = _mat(color, 0.35)
	_basket_items_root.add_child(cube)


func clear_visual_basket() -> void:
	for c in _basket_items_root.get_children():
		c.queue_free()


func reset_rig(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	wobble = 0.0
	wobble_vel = 0.0
	is_collapsed = false
	collapse_timer = 0.0
	arm_reach = 0.0
	bluff_cooldown = 0.0
	head_yaw_offset = 0.0
	_coat_mesh.visible = true
	_collapsed_group.visible = false
	clear_visual_basket()


func get_grab_world_position() -> Vector3:
	return _grab_point.global_position


func get_wobble_ratio() -> float:
	return clampf(absf(wobble) / WOBBLE_LIMIT, 0.0, 1.0)


func trigger_collapse() -> void:
	if is_collapsed:
		return
	is_collapsed = true
	collapse_timer = 2.2
	wobble = 0.0
	wobble_vel = 0.0
	_coat_mesh.visible = false
	_collapsed_group.visible = true
	SoundFX.play_collapse()
	collapsed_event.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if NetworkManager.can_control_role(NetworkManager.Role.HEAD):
			head_yaw_offset = clampf(head_yaw_offset - event.relative.x * 0.0032, -1.25, 1.25)
			head_pitch = clampf(head_pitch - event.relative.y * 0.0028, -0.75, 0.55)


func _physics_process(delta: float) -> void:
	_time += delta
	bluff_cooldown = maxf(0.0, bluff_cooldown - delta)
	_wobble_sfx_cd = maxf(0.0, _wobble_sfx_cd - delta)

	# Gather local player's role inputs
	var local_move := Vector2.ZERO
	var local_balance := 0.0
	if NetworkManager.can_control_role(NetworkManager.Role.LEGS):
		if Input.is_key_pressed(KEY_W):
			local_move.y += 1.0
		if Input.is_key_pressed(KEY_S):
			local_move.y -= 1.0
		if Input.is_key_pressed(KEY_A):
			local_move.x -= 1.0
		if Input.is_key_pressed(KEY_D):
			local_move.x += 1.0
		if Input.is_key_pressed(KEY_Q):
			local_balance -= 1.0
		if Input.is_key_pressed(KEY_E) and not NetworkManager.solo_all_in_one:
			local_balance += 1.0
		if Input.is_key_pressed(KEY_LEFT):
			local_balance -= 1.0
		if Input.is_key_pressed(KEY_RIGHT):
			local_balance += 1.0

		if not NetworkManager.is_host_or_solo():
			_rpc_send_legs_input.rpc_id(1, local_move, local_balance)

	if NetworkManager.can_control_role(NetworkManager.Role.HEAD):
		if Input.is_key_pressed(KEY_J):
			head_yaw_offset = clampf(head_yaw_offset + delta * 1.8, -1.25, 1.25)
		if Input.is_key_pressed(KEY_L):
			head_yaw_offset = clampf(head_yaw_offset - delta * 1.8, -1.25, 1.25)
		if not NetworkManager.is_host_or_solo():
			_rpc_send_head_yaw.rpc_id(1, head_yaw_offset)

	if NetworkManager.is_host_or_solo():
		var use_move := local_move if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_move
		var use_bal := local_balance if NetworkManager.can_control_role(NetworkManager.Role.LEGS) else _net_legs_balance
		if not NetworkManager.can_control_role(NetworkManager.Role.HEAD):
			head_yaw_offset = _net_head_yaw
		_simulate_host(use_move, use_bal, delta)
		if not NetworkManager.is_solo:
			_rpc_sync_state.rpc(global_position, rotation.y, wobble, arm_reach, is_collapsed, head_yaw_offset)

	_animate_rig(delta)


func _simulate_host(move_in: Vector2, balance_in: float, delta: float) -> void:
	if is_collapsed:
		collapse_timer -= delta
		velocity = Vector3.ZERO
		move_and_slide()
		if collapse_timer <= 0.0:
			is_collapsed = false
			_coat_mesh.visible = true
			_collapsed_group.visible = false
		return

	# Turning & forward walking
	var turn_amount := -move_in.x * TURN_SPEED
	rotation.y += turn_amount * delta

	var forward := -global_transform.basis.z
	var speed := MOVE_SPEED * (1.28 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	var desired_vel := forward * move_in.y * speed
	velocity.x = lerpf(velocity.x, desired_vel.x, minf(1.0, delta * 9.0))
	velocity.z = lerpf(velocity.z, desired_vel.z, minf(1.0, delta * 9.0))
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	var prev_pos := global_position
	move_and_slide()
	var moved_dist := (global_position - prev_pos).length()

	# Footstep cadence
	if moved_dist > 0.005:
		_step_accum += moved_dist
		if _step_accum > 0.92:
			_step_accum = 0.0
			SoundFX.play_step()

	# Trenchcoat Wobble Physics (centrifugal tilt when turning fast + gentle alien sway!)
	var centrifugal := move_in.x * (0.45 + absf(move_in.y) * 0.85)
	var alien_sway := sin(_time * 3.1) * (0.14 if absf(move_in.y) > 0.1 else 0.04)
	wobble_vel += (centrifugal + alien_sway + balance_in * 1.55) * delta
	# Natural slight instability when tilted far, gentle centering near 0
	if absf(wobble) < 0.25:
		wobble_vel -= wobble * 2.2 * delta
	else:
		wobble_vel += signf(wobble) * (absf(wobble) - 0.25) * 0.65 * delta
	wobble_vel *= exp(-2.4 * delta)
	wobble += wobble_vel * delta

	# Wall bump shock
	if get_slide_collision_count() > 0 and absf(move_in.y) > 0.3:
		wobble_vel += (1.0 if randf() > 0.5 else -1.0) * 0.55 * delta

	if absf(wobble) > 0.68 and _wobble_sfx_cd <= 0.0:
		_wobble_sfx_cd = 0.55
		SoundFX.play_wobble()

	if absf(wobble) >= WOBBLE_LIMIT:
		trigger_collapse()

	arm_reach = maxf(0.0, arm_reach - delta * 2.8)
	arms_flailing = absf(wobble) > 0.65 or arm_reach > 0.55


func _animate_rig(delta: float) -> void:
	if is_collapsed:
		return

	# Tilt whole trenchcoat with wobble!
	_body_pivot.rotation.z = -wobble * 0.42
	_body_pivot.rotation.x = clampf(velocity.length() * 0.025, 0.0, 0.12)

	# Waddling alien feet
	var walk_amp := clampf(Vector2(velocity.x, velocity.z).length() / MOVE_SPEED, 0.0, 1.0)
	var stride := sin(_time * 12.0) * 0.16 * walk_amp
	_left_foot.position.z = -0.05 + stride
	_right_foot.position.z = -0.05 - stride
	_left_foot.position.y = 0.09 + maxf(0.0, -stride * 0.4)
	_right_foot.position.y = 0.09 + maxf(0.0, stride * 0.4)

	# Head yaw + nervous wobble
	_head_alien.rotation.y = lerpf(_head_alien.rotation.y, head_yaw_offset, minf(1.0, delta * 12.0))
	cam_head.rotation.x = head_pitch

	# Arms reach forward on grab or flail for balance when wobbling
	var flail := sin(_time * 14.0) * 0.55 * maxf(0.0, absf(wobble) - 0.35)
	_left_arm_pivot.rotation.x = arm_reach * 0.85 + flail
	_left_arm_pivot.rotation.z = -absf(wobble) * 0.65
	_right_arm_pivot.rotation.x = arm_reach * 0.35 - flail * 0.6
	_right_arm_pivot.rotation.z = absf(wobble) * 0.45


func trigger_arms_grab() -> void:
	if is_collapsed:
		return
	if not NetworkManager.can_control_role(NetworkManager.Role.ARMS):
		return
	if NetworkManager.is_host_or_solo():
		_do_arms_grab()
	else:
		_rpc_arms_grab.rpc_id(1)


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


func _do_arms_grab() -> void:
	arm_reach = 1.0
	wobble_vel += randf_range(-0.32, 0.32)
	action_grab_requested.emit(get_grab_world_position())


func _do_head_bluff() -> void:
	bluff_cooldown = 4.5
	var line: String = BLUFF_LINES[randi() % BLUFF_LINES.size()]
	SoundFX.play_alien_bluff()
	bluff_triggered.emit(line)


func _do_head_ping(pos: Vector3) -> void:
	SoundFX.play_ping()
	ping_dropped.emit(pos)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_legs_input(mv: Vector2, bal: float) -> void:
	_net_legs_move = mv
	_net_legs_balance = bal


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_send_head_yaw(yaw: float) -> void:
	_net_head_yaw = yaw


@rpc("any_peer", "call_remote", "reliable")
func _rpc_arms_grab() -> void:
	if multiplayer.is_server():
		_do_arms_grab()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_head_bluff() -> void:
	if multiplayer.is_server():
		_do_head_bluff()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_head_ping(pos: Vector3) -> void:
	if multiplayer.is_server():
		_do_head_ping(pos)


@rpc("authority", "call_remote", "unreliable")
func _rpc_sync_state(pos: Vector3, yaw: float, p_wobble: float, p_reach: float, p_collapsed: bool, p_head_yaw: float) -> void:
	global_position = global_position.lerp(pos, 0.45)
	rotation.y = lerp_angle(rotation.y, yaw, 0.45)
	wobble = p_wobble
	arm_reach = p_reach
	head_yaw_offset = p_head_yaw
	if is_collapsed != p_collapsed:
		is_collapsed = p_collapsed
		_coat_mesh.visible = not is_collapsed
		_collapsed_group.visible = is_collapsed
