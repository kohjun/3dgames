extends Node3D

## Root game controller for Totally Earthling! — Full Visual, Shader & VFX Overhaul!
## - Bright sunlit PEAK sky, warm lighting, volumetric sunbeams & GPUParticles3D VFX
## - Live GPU Acoustic Floor Sonar sync for LEGS [3]
## - Juicy comic sparkle bursts, checkout confetti fountain, camera FOV kicks & screen shake!

const MartBuilderScript = preload("res://scripts/MartBuilder.gd")
const TrenchcoatRigScript = preload("res://scripts/TrenchcoatRig.gd")
const HudUIScript = preload("res://scripts/HudUI.gd")
const LobbyUIScript = preload("res://scripts/LobbyUI.gd")

const SPAWN_POS := Vector3(-4.5, 0.1, 8.8)

var mart: MartBuilderScript
var rig: TrenchcoatRigScript
var hud: HudUIScript
var lobby: LobbyUIScript

var playing: bool = false
var match_ended: bool = false
var item_on_belt: bool = false
var paid: bool = false
var suspicion: float = 0.0
var elapsed_sec: float = 0.0

var match_seed: int = 1
var target_spec: Dictionary = {}
var held_item_node: Node3D = null
var belt_item_node: Node3D = null

var _alert_sfx_cd: float = 0.0
var _staff_watching: bool = false
var _nearest_staff_dist: float = 99.0


func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_ui()
	NetworkManager.game_started.connect(_start_match)


func _setup_environment() -> void:
	# Bright warm sunlit PEAK-inspired sky, soft SSAO, bloom glow & clean atmosphere!
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.62, 0.98)
	sky_mat.sky_horizon_color = Color(0.86, 0.95, 1.0)
	sky_mat.ground_bottom_color = Color(0.46, 0.78, 0.44)
	sky_mat.sun_angle_max = 22.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.96
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 0.85
	env.ssao_intensity = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.14
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.96, 1.0)
	env.fog_density = 0.0022
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44.0, 26.0, 0.0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	add_child(sun)


func _setup_world() -> void:
	mart = MartBuilderScript.new()
	add_child(mart)
	target_spec = mart.build_mart(101)

	rig = TrenchcoatRigScript.new()
	add_child(rig)
	rig.reset_rig(SPAWN_POS)
	rig.action_grab_or_pay_requested.connect(_on_grab_or_pay_requested)
	rig.action_place_requested.connect(_on_place_requested)
	rig.face_glitch_fixed.connect(_on_face_glitch_fixed)
	rig.bump_vibration.connect(_on_rig_bump_vibration)
	rig.footstep_vibration.connect(_on_rig_footstep_vibration)


func _setup_ui() -> void:
	hud = HudUIScript.new()
	add_child(hud)
	hud.restart_requested.connect(_restart_match)
	hud.lobby_requested.connect(_return_to_lobby)
	hud.face_fix_clicked.connect(_on_hud_face_fix_clicked)

	lobby = LobbyUIScript.new()
	add_child(lobby)
	lobby.show_lobby()


func _start_match() -> void:
	if NetworkManager.is_host_or_solo():
		match_seed = int(Time.get_ticks_msec() % 1000000) + randi_range(1, 9999)
		_begin_match_with_seed(match_seed)
		if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null:
			_rpc_begin_match.rpc(match_seed)


@rpc("authority", "call_remote", "reliable")
func _rpc_begin_match(p_seed: int) -> void:
	_begin_match_with_seed(p_seed)


func _begin_match_with_seed(p_seed: int) -> void:
	match_seed = p_seed
	playing = true
	match_ended = false
	item_on_belt = false
	paid = false
	suspicion = 0.0
	elapsed_sec = 0.0
	held_item_node = null
	belt_item_node = null
	_staff_watching = false
	_nearest_staff_dist = 99.0

	target_spec = mart.build_mart(match_seed)
	rig.reset_rig(SPAWN_POS)
	rig.set_role_camera(NetworkManager.local_role)
	SoundFX.set_suspicion_tension(0.0)
	SoundFX.play_overlord_decree()

	hud.visible = true
	hud.hide_end_screen()
	hud.show_overlord_banner(
		"외계인 마왕 조르곤의 특급 지령!",
		"외형(머리) · 촉감(몸통) · 구역/높이(다리)를 합쳐 공물 1개를 계산대에 올려 결제하라!",
		4.8
	)


func _restart_match() -> void:
	if NetworkManager.is_solo:
		_start_match()
	elif multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_start_match()


func _return_to_lobby() -> void:
	playing = false
	hud.visible = false
	SoundFX.set_suspicion_tension(0.0)
	NetworkManager.leave_session()
	lobby.show_lobby()


func _on_hud_face_fix_clicked(glitch_kind: String) -> void:
	if playing and not match_ended:
		rig.trigger_head_fix_face(glitch_kind)


func _on_rig_bump_vibration(world_pos: Vector3) -> void:
	mart.spawn_vibration_ripple(world_pos, Color(0.95, 0.98, 1.0), 2.2, 0.90)


func _on_rig_footstep_vibration(world_pos: Vector3, loud: bool) -> void:
	mart.spawn_vibration_ripple(
		world_pos,
		Color(0.55, 1.0, 0.72) if loud else Color(0.32, 0.85, 0.62),
		1.75 if loud else 1.05,
		0.72
	)


func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var role: int = NetworkManager.local_role
		match event.keycode:
			KEY_1:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.HEAD
					rig.set_role_camera(0)
					hud.show_speech("머리 시점 — 외형 지령 · [Q/E/F] 표정 고치기", 1.8)
			KEY_2:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.ARMS
					rig.set_role_camera(1)
					hud.show_speech("몸통 시점 — 촉감 지령 · 냉기/온기 입자 감지!", 1.8)
			KEY_3:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.LEGS
					rig.set_role_camera(2)
					hud.show_speech("다리 시점 — 암흑 바닥 진동 소나", 1.8)
			KEY_TAB:
				if NetworkManager.is_solo:
					NetworkManager.solo_strict_controls = not NetworkManager.solo_strict_controls
					hud.show_speech("엄격 1인칭 모드" if NetworkManager.solo_strict_controls else "편의 테스트 모드(공용 WASD)", 1.8)
			KEY_Q:
				if role == NetworkManager.Role.HEAD:
					rig.trigger_head_fix_face("mustache")
			KEY_E:
				if role == NetworkManager.Role.HEAD:
					rig.trigger_head_fix_face("eyes")
			KEY_F:
				if role == NetworkManager.Role.HEAD:
					rig.trigger_head_fix_face("mouth")
				elif role == NetworkManager.Role.ARMS:
					rig.trigger_arms_grab_or_pay()
			KEY_G:
				if role == NetworkManager.Role.ARMS:
					rig.trigger_arms_place()
			KEY_M:
				var m: bool = SoundFX.toggle_mute()
				hud.show_speech("사운드 OFF" if m else "사운드 ON", 1.5)
			KEY_ESCAPE:
				if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				else:
					_return_to_lobby()
	elif event is InputEventMouseButton and event.pressed and not match_ended:
		if NetworkManager.local_role == NetworkManager.Role.ARMS:
			if event.button_index == MOUSE_BUTTON_LEFT:
				rig.trigger_arms_grab_or_pay()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				rig.trigger_arms_place()


func _process(delta: float) -> void:
	if not playing:
		return
	mart.update_sonar_player_pos(rig.global_position)
	if match_ended:
		return

	elapsed_sec += delta
	_alert_sfx_cd = maxf(0.0, _alert_sfx_cd - delta)

	var grab_pos: Vector3 = rig.get_grab_world_position()
	var nearest_item: Node3D = null
	var nearest_dist: float = 2.45
	for it in mart.shop_items:
		if not it.in_world or it.on_belt:
			continue
		var flat_d: float = Vector2(it.global_position.x - grab_pos.x, it.global_position.z - grab_pos.z).length()
		var is_near: bool = flat_d < nearest_dist
		it.set_highlighted(is_near and NetworkManager.local_role == NetworkManager.Role.ARMS and held_item_node == null)
		if is_near:
			nearest_dist = flat_d
			nearest_item = it

	if nearest_item != null and nearest_item.height_tier == rig.height_stance and held_item_node == null:
		rig.set_tactile_feedback(str(nearest_item.temp_key))
	else:
		rig.set_tactile_feedback("none")

	if belt_item_node != null and is_instance_valid(belt_item_node):
		var target_z: float = 5.30 if paid else 4.90
		belt_item_node.global_position.z = lerpf(belt_item_node.global_position.z, target_z, minf(1.0, delta * 2.5))

	var total_rate: float = 0.0
	var watched_any: bool = false
	var min_staff_d: float = 99.0
	var face_weird: float = rig.get_face_weirdness()
	var sus_hands: bool = rig.is_suspicious_hands()

	for npc in mart.staff_npcs:
		var res: Dictionary = npc.evaluate_player(rig.global_position, face_weird, sus_hands, delta)
		var rate: float = float(res["suspicion_rate"])
		var looking: bool = bool(res["looking_at_player"])
		var d: float = float(res["dist"])
		if not npc.is_clerk and d < min_staff_d:
			min_staff_d = d
		if looking:
			watched_any = true
		total_rate += rate

	_staff_watching = watched_any
	_nearest_staff_dist = min_staff_d

	if NetworkManager.is_host_or_solo():
		if total_rate > 0.1:
			suspicion = minf(100.0, suspicion + total_rate * delta)
			if _alert_sfx_cd <= 0.0 and total_rate > 8.0:
				_alert_sfx_cd = 1.25
				SoundFX.play_suspicion_alert()
		else:
			suspicion = maxf(0.0, suspicion - 5.5 * delta)

		if suspicion >= 100.0:
			_finish_match(false)
			return

		if paid and rig.global_position.distance_to(mart.exit_pos) < 2.25:
			_finish_match(true)
			return

		if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null:
			_rpc_sync_mission.rpc(suspicion, item_on_belt, paid)

	rig.set_nervous_and_staff_watch(suspicion, _staff_watching)
	SoundFX.set_suspicion_tension(suspicion)

	# Keep Clerk's 3D bubble super minimal & iconic!
	if mart.clerk_npc != null:
		if paid:
			mart.clerk_npc.set_clerk_prompt_bubble("OK!")
		elif item_on_belt:
			mart.clerk_npc.set_clerk_prompt_bubble("결제!")
		else:
			mart.clerk_npc.set_clerk_prompt_bubble("")

	var state: Dictionary = _build_hud_state(nearest_item)
	hud.update_role_hud(state)


func _build_hud_state(nearest_item: Node3D) -> Dictionary:
	var role: int = NetworkManager.local_role
	var near_checkout: bool = rig.global_position.distance_to(mart.checkout_pos) < 3.5

	var tactile_scan: Dictionary = {"mode": "empty", "title": "선반 물건에 가까이 가기"}
	if held_item_node != null and is_instance_valid(held_item_node):
		tactile_scan = {
			"mode": "feel",
			"title": "손에 든 물건 촉감",
			"temp_key": str(held_item_node.temp_key),
			"texture_key": str(held_item_node.texture_key),
			"weight_key": str(held_item_node.weight_key),
		}
	elif item_on_belt and not paid and near_checkout:
		tactile_scan = {"mode": "pay", "title": "[좌클릭 / F] 결제하기!"}
	elif nearest_item != null:
		var tier: String = str(nearest_item.height_tier)
		if tier != rig.height_stance:
			var req_txt: String = "까치발[Space]" if tier == "high" else ("쪼그리기[C]" if tier == "low" else "보통 키")
			tactile_scan = {"mode": "height_mismatch", "title": "높이 안 맞음 -> %s 요청!" % req_txt}
		else:
			tactile_scan = {
				"mode": "feel",
				"title": "촉감 감지! [좌클릭] 집기",
				"temp_key": str(nearest_item.temp_key),
				"texture_key": str(nearest_item.texture_key),
				"weight_key": str(nearest_item.weight_key),
			}

	var arms_held_text: String = "빈 손 ([Shift] 손 숨기기)"
	if held_item_node != null and is_instance_valid(held_item_node):
		arms_held_text = "계산대 앞! [우클릭/G] 벨트에 올리기" if near_checkout else "물건 소지 중 ([우클릭/G] 내려놓기)"
	elif item_on_belt and not paid:
		arms_held_text = "벨트 안착 완료 -> [좌클릭/F] 결제!"
	elif paid:
		arms_held_text = "결제 완료! 정면 자동문 탈출!"

	var prompt: String = ""
	if role == NetworkManager.Role.HEAD:
		prompt = "[머리] 우클릭 드래그·J/L 시선  |  [Q] 콧수염  [E] 눈알  [F] 입꼬리 표정 고치기"
	elif role == NetworkManager.Role.ARMS:
		prompt = "[몸통] [좌클릭/F] 집기·결제  |  [우클릭/G] 벨트에 놓기  |  [Shift] 손 숨기기"
	else:
		prompt = "[다리] [WASD] 이동  |  [Shift] 빠른 걸음  |  [Space] 까치발  |  [C] 쪼그리기"

	return {
		"role": role,
		"prompt": prompt,
		"target_spec": target_spec,
		"item_on_belt": item_on_belt,
		"paid": paid,
		"suspicion": suspicion,
		"staff_watching": _staff_watching,
		"mustache_glitch": rig.mustache_glitch,
		"eye_glitch": rig.eye_glitch,
		"mouth_glitch": rig.mouth_glitch,
		"tactile_scan": tactile_scan,
		"arms_held_text": arms_held_text,
		"arms_tucked": rig.arms_tucked,
		"stance": rig.height_stance,
		"nearest_staff_dist": _nearest_staff_dist,
	}


func _on_grab_or_pay_requested(grab_pos: Vector3, stance: String) -> void:
	if match_ended:
		return

	if item_on_belt and not paid:
		if rig.global_position.distance_to(mart.checkout_pos) < 3.6:
			paid = true
			mart.set_exit_doors_open(true)
			rig.punch_fov(5.5)
			SoundFX.play_register_ding()
			VfxManager.spawn_checkout_celebration(self, mart.belt_drop_pos + Vector3(0.0, 0.2, 0.8))
			hud.show_overlord_banner(
				"결제 완료! 자동문 개방!",
				"훌륭하다! 정면 초록 자동문으로 무사히 빠져나와라!",
				4.2
			)
			_broadcast_speech("결제 완료! 정면 자동문으로 탈출하세요!")
			_sync_mission_to_peers()
		else:
			SoundFX.play_drop()
			_broadcast_speech("계산대(노란 구역) 앞에서 결제하세요!")
		return

	if held_item_node != null:
		SoundFX.play_drop()
		_broadcast_speech("이미 물건을 들고 있습니다! [우클릭/G]로 벨트에 올리거나 내려놓으세요.")
		return

	var pick_target: Node3D = null
	var best_d: float = 2.5
	for it in mart.shop_items:
		if not it.in_world or it.on_belt:
			continue
		var flat_d: float = Vector2(it.global_position.x - grab_pos.x, it.global_position.z - grab_pos.z).length()
		if flat_d < best_d:
			best_d = flat_d
			pick_target = it

	if pick_target == null:
		SoundFX.play_drop()
		return

	var tier: String = str(pick_target.height_tier)
	if tier != stance:
		SoundFX.play_drop()
		var stance_req: String = "까치발[Space]" if tier == "high" else ("쪼그리기[C]" if tier == "low" else "보통 키")
		_broadcast_speech("높이가 안 맞습니다! 다리에게 %s 요청하세요!" % stance_req)
		return

	var pick_pos: Vector3 = pick_target.global_position
	held_item_node = pick_target
	pick_target.pick_up()
	rig.set_held_item_visual(pick_target.get_spec_dict())
	rig.punch_fov(3.0)
	VfxManager.spawn_comic_burst(self, pick_pos + Vector3(0.0, 0.25, 0.0), Color(0.32, 0.96, 0.68), 20)
	SoundFX.play_grab()
	_broadcast_speech("물건 획득! 계산대 벨트에 [우클릭/G]로 올려놓으세요.")
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_sync_held_item.rpc(str(pick_target.item_id), false, Vector3.ZERO, false)


func _on_place_requested(place_pos: Vector3, stance: String) -> void:
	if match_ended or held_item_node == null or not is_instance_valid(held_item_node):
		return

	var near_checkout: bool = rig.global_position.distance_to(mart.checkout_pos) < 3.6
	if near_checkout and not item_on_belt:
		if bool(held_item_node.is_overlord_target):
			held_item_node.place_at(mart.belt_drop_pos, "mid", true)
			belt_item_node = held_item_node
			var placed_id: String = str(held_item_node.item_id)
			held_item_node = null
			rig.set_held_item_visual({})
			item_on_belt = true
			rig.punch_fov(4.2)
			VfxManager.spawn_comic_burst(self, mart.belt_drop_pos + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.86, 0.24), 28)
			SoundFX.play_place()
			SoundFX.play_overlord_decree()
			rig.mustache_glitch = maxf(rig.mustache_glitch, 0.65)
			rig.eye_glitch = maxf(rig.eye_glitch, 0.55)
			hud.show_overlord_banner(
				"진품 공물 벨트 안착!",
				"몸통은 [좌클릭/F] 결제! 머리는 [Q/E/F] 표정 사수!",
				4.2
			)
			_broadcast_speech("진품 공물 확인! 몸통은 [좌클릭/F]로 결제하세요!")
			_sync_mission_to_peers()
			if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
				_rpc_sync_held_item.rpc(placed_id, true, mart.belt_drop_pos, true)
		else:
			var trap_k: String = str(held_item_node.trap_kind)
			var reason: String = "마왕 지령과 다른 가짜입니다!"
			if trap_k == "trap_tactile":
				reason = "[촉감]이 틀렸습니다! (몸통 단서 재확인!)"
			elif trap_k == "trap_appearance":
				reason = "[외형]이 틀렸습니다! (머리 단서 재확인!)"
			elif trap_k == "trap_zone":
				reason = "[선반 높이/구역]이 틀렸습니다! (다리 단서 재확인!)"

			var ret_pos: Vector3 = held_item_node.home_pos
			var ret_tier: String = str(held_item_node.home_tier)
			var wrong_id: String = str(held_item_node.item_id)
			held_item_node.place_at(ret_pos, ret_tier, false)
			held_item_node = null
			rig.set_held_item_visual({})
			suspicion = minf(100.0, suspicion + 18.0)
			rig.trigger_shake(0.08)
			VfxManager.spawn_alert_sparks(self, mart.belt_drop_pos + Vector3(0.0, 0.3, 0.0))
			SoundFX.play_suspicion_alert()
			_broadcast_speech("오답! %s (의심 +18%%)" % reason)
			_sync_mission_to_peers()
			if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
				_rpc_sync_held_item.rpc(wrong_id, true, ret_pos, false)
	else:
		var drop_y: float = 1.85 if stance == "high" else (0.41 if stance == "low" else 1.13)
		var drop_pos := Vector3(place_pos.x, drop_y, place_pos.z)
		var drop_id: String = str(held_item_node.item_id)
		held_item_node.place_at(drop_pos, stance, false)
		held_item_node = null
		rig.set_held_item_visual({})
		VfxManager.spawn_comic_burst(self, drop_pos + Vector3(0.0, 0.2, 0.0), Color(0.95, 0.90, 0.72), 14)
		SoundFX.play_place()
		_broadcast_speech("물건을 내려놓았습니다.")
		if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
			_rpc_sync_held_item.rpc(drop_id, true, drop_pos, false)


func _on_face_glitch_fixed(glitch_kind: String) -> void:
	var label: String = "콧수염" if glitch_kind == "mustache" else ("눈알" if glitch_kind == "eyes" else "입꼬리")
	VfxManager.spawn_comic_burst(self, rig.global_position + Vector3(0.0, 2.2, 0.0) - rig.global_transform.basis.z * 0.75, Color(0.32, 0.98, 0.68), 16)
	_broadcast_speech("%s 표정 복구 완료!" % label)


func _broadcast_speech(msg: String) -> void:
	hud.show_speech(msg, 3.2)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_show_speech.rpc(msg)


func _sync_mission_to_peers() -> void:
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_sync_mission.rpc(suspicion, item_on_belt, paid)


@rpc("authority", "call_remote", "reliable")
func _rpc_show_speech(line: String) -> void:
	hud.show_speech(line, 3.2)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_held_item(item_id: String, is_placed: bool, pos: Vector3, on_belt_now: bool) -> void:
	for it in mart.shop_items:
		if str(it.item_id) == item_id:
			if is_placed:
				it.place_at(pos, str(it.home_tier), on_belt_now)
				if on_belt_now:
					belt_item_node = it
				held_item_node = null
				rig.set_held_item_visual({})
			else:
				it.pick_up()
				held_item_node = it
				rig.set_held_item_visual(it.get_spec_dict())
			break


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_mission(p_susp: float, p_on_belt: bool, p_paid: bool) -> void:
	suspicion = p_susp
	item_on_belt = p_on_belt
	if p_paid and not paid:
		paid = true
		mart.set_exit_doors_open(true)


func _finish_match(victory: bool) -> void:
	if match_ended:
		return
	match_ended = true
	SoundFX.set_suspicion_tension(0.0)
	if victory:
		SoundFX.play_victory()
		VfxManager.spawn_checkout_celebration(self, rig.global_position + Vector3(0.0, 1.5, 0.0))
	else:
		SoundFX.play_collapse()
		rig.trigger_shake(0.11)
	var tname: String = str(target_spec.get("name", "마왕 공물"))
	hud.show_end_screen(victory, elapsed_sec, tname)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_finish_match.rpc(victory, elapsed_sec, tname)


@rpc("authority", "call_remote", "reliable")
func _rpc_finish_match(victory: bool, p_elapsed: float, tname: String) -> void:
	match_ended = true
	SoundFX.set_suspicion_tension(0.0)
	hud.show_end_screen(victory, p_elapsed, tname)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
