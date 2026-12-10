extends Node3D

## Root game controller for Totally Earthling! — Stylized Toon 3D + True 1st-Person Sensory Asymmetry.
## Zero uncached global class_name dependencies so fresh git clones run immediately.

const MartBuilderScript = preload("res://scripts/MartBuilder.gd")
const TrenchcoatRigScript = preload("res://scripts/TrenchcoatRig.gd")
const HudUIScript = preload("res://scripts/HudUI.gd")
const LobbyUIScript = preload("res://scripts/LobbyUI.gd")

const SPAWN_POS := Vector3(-4.5, 0.1, 8.8)

const CATEGORIES := [
	{"id": "milk", "label": "🥛 진짜 지구 우유 (유제품 · 높은 선반 ⬆)"},
	{"id": "pizza", "label": "🍕 진짜 냉동 피자 (중앙 · 중간 선반)"},
	{"id": "energy", "label": "⚡ 진짜 에너지 드링크 (음료 · 낮은 선반 ⬇)"},
]

var mart: MartBuilderScript
var rig: TrenchcoatRigScript
var hud: HudUIScript
var lobby: LobbyUIScript

var playing: bool = false
var match_ended: bool = false
var paid: bool = false
var suspicion: float = 0.0
var elapsed_sec: float = 0.0
var collected_categories: Dictionary = {}
var required_card: String = "id"

var _alert_sfx_cd: float = 0.0
var _pings: Array[Dictionary] = []


func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_ui()
	NetworkManager.game_started.connect(_start_match)


func _setup_environment() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.64, 0.96)
	sky_mat.sky_horizon_color = Color(0.88, 0.94, 0.99)
	sky_mat.ground_bottom_color = Color(0.76, 0.74, 0.68)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.82
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.36
	env.fog_enabled = true
	env.fog_light_color = Color(0.88, 0.93, 0.97)
	env.fog_density = 0.0045
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.0, 32.0, 0.0)
	sun.light_energy = 1.18
	sun.light_color = Color(1.0, 0.97, 0.91)
	sun.shadow_enabled = true
	add_child(sun)


func _setup_world() -> void:
	mart = MartBuilderScript.new()
	add_child(mart)
	mart.build_mart()

	rig = TrenchcoatRigScript.new()
	add_child(rig)
	rig.reset_rig(SPAWN_POS)
	rig.action_grab_requested.connect(_on_grab_requested)
	rig.card_presented.connect(_on_card_presented)
	rig.bluff_triggered.connect(_on_bluff_triggered)
	rig.mustache_fixed.connect(_on_mustache_fixed)
	rig.ping_dropped.connect(_on_ping_dropped)
	rig.collapsed_event.connect(_on_rig_collapsed)


func _setup_ui() -> void:
	hud = HudUIScript.new()
	add_child(hud)
	hud.restart_requested.connect(_restart_match)
	hud.lobby_requested.connect(_return_to_lobby)
	hud.card_clicked.connect(_on_hud_card_clicked)

	lobby = LobbyUIScript.new()
	add_child(lobby)
	lobby.show_lobby()


func _start_match() -> void:
	playing = true
	match_ended = false
	paid = false
	suspicion = 0.0
	elapsed_sec = 0.0
	collected_categories.clear()
	required_card = "id" if randf() > 0.5 else "cash"
	_clear_pings()

	mart.build_mart()
	rig.reset_rig(SPAWN_POS)
	rig.set_role_camera(NetworkManager.local_role)
	SoundFX.set_suspicion_tension(0.0)

	hud.visible = true
	hud.hide_end_screen()
	hud.show_speech("1인칭 잠입 시작! 세 부위는 서로의 감각을 모릅니다 — 호흡을 맞추세요!", 4.2)


func _restart_match() -> void:
	if NetworkManager.is_solo:
		_start_match()
	elif multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_restart.rpc()


@rpc("authority", "call_local", "reliable")
func _rpc_restart() -> void:
	_start_match()


func _return_to_lobby() -> void:
	playing = false
	hud.visible = false
	SoundFX.set_suspicion_tension(0.0)
	NetworkManager.leave_session()
	lobby.show_lobby()


func _on_hud_card_clicked(card_id: String) -> void:
	if playing and not match_ended:
		rig.trigger_arms_card(card_id)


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
					hud.show_speech("🎩 머리 1인칭 (눈·귀·입 · 균형/촉감 안 보임)", 2.2)
			KEY_2:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.ARMS
					rig.set_role_camera(1)
					hud.show_speech("💪 양팔 1인칭 (촉감·주머니 카드 · 경비원/점원 대사 안 보임)", 2.2)
			KEY_3:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.LEGS
					rig.set_role_camera(2)
					hud.show_speech("🦵 다리 1인칭 (발밑·균형 게이지 · 위쪽 세상 안 보임)", 2.2)
			KEY_TAB:
				if NetworkManager.is_solo:
					NetworkManager.solo_strict_controls = not NetworkManager.solo_strict_controls
					hud.show_speech("엄격 1인칭 모드 (해당 부위만 조작)" if NetworkManager.solo_strict_controls else "솔로 편의 모드 (모든 시점에서 WASD 이동 가능)", 2.4)
			KEY_E:
				if role == NetworkManager.Role.HEAD:
					rig.trigger_head_fix_mustache()
			KEY_R:
				if role == NetworkManager.Role.HEAD:
					rig.trigger_head_bluff()
			KEY_F:
				if role == NetworkManager.Role.HEAD:
					rig.trigger_head_ping()
				elif role == NetworkManager.Role.ARMS:
					rig.trigger_arms_grab()
			KEY_Z:
				if role == NetworkManager.Role.ARMS:
					rig.trigger_arms_card("cash")
			KEY_X:
				if role == NetworkManager.Role.ARMS:
					rig.trigger_arms_card("id")
			KEY_C:
				if role == NetworkManager.Role.ARMS:
					rig.trigger_arms_card("ufo")
			KEY_M:
				var m: bool = SoundFX.toggle_mute()
				hud.show_speech("사운드 OFF" if m else "사운드 ON", 1.8)
			KEY_ESCAPE:
				if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				else:
					_return_to_lobby()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not match_ended and NetworkManager.local_role == NetworkManager.Role.ARMS:
			rig.trigger_arms_grab()


func _process(delta: float) -> void:
	if not playing:
		return

	_update_pings(delta)
	if match_ended:
		return

	elapsed_sec += delta
	_alert_sfx_cd = maxf(0.0, _alert_sfx_cd - delta)

	# Nearest shelf item in horizontal range (for ARMS tactile sensing & hand reaction!)
	var grab_pos: Vector3 = rig.get_grab_world_position()
	var nearest_item: Node3D = null
	var nearest_dist: float = 2.45
	for it in mart.shop_items:
		if it.collected:
			continue
		var flat_d: float = Vector2(it.global_position.x - grab_pos.x, it.global_position.z - grab_pos.z).length()
		var is_near: bool = flat_d < nearest_dist
		it.set_highlighted(is_near and NetworkManager.local_role == NetworkManager.Role.ARMS)
		if is_near:
			nearest_dist = flat_d
			nearest_item = it

	if nearest_item != null and nearest_item.height_tier == rig.height_stance:
		if not nearest_item.is_real:
			rig.set_tactile_feedback("fake_bad")
		elif nearest_item.category_id == "milk":
			rig.set_tactile_feedback("real_cold")
		else:
			rig.set_tactile_feedback("real_good")
	else:
		rig.set_tactile_feedback("none")

	# Floor hazard proximity check
	var nearest_hazard_text := "👟 발밑 안전 — 머리 외계인의 방향 지시에 따라 걸으세요!"
	for h in mart.floor_hazards:
		var hpos: Vector3 = h["pos"]
		var hrad: float = h["radius"]
		var hkind: String = h["kind"]
		var d_h: float = Vector2(rig.global_position.x - hpos.x, rig.global_position.z - hpos.z).length()
		if d_h < hrad * 0.85 and NetworkManager.is_host_or_solo():
			rig.apply_floor_slip(hkind)
		if d_h < 3.4:
			var kname := "바나나 껍질 🍌" if hkind == "banana" else "미끄러운 물웅덩이 💧"
			nearest_hazard_text = "⚠️ 발밑 주의! %.1fm 앞에 %s! 피하거나 균형 잡으세요!" % [maxf(0.1, d_h), kname]

	# Host/Solo guard evaluation & victory check
	if NetworkManager.is_host_or_solo():
		var total_rate: float = 0.0
		var suspicious_body: bool = rig.is_suspicious_hands() or rig.mustache_slip > 0.55
		for g in mart.guards:
			total_rate += g.evaluate_player(rig.global_position, rig.get_wobble_ratio(), rig.is_collapsed, suspicious_body, delta)

		if total_rate > 0.1:
			suspicion = minf(100.0, suspicion + total_rate * delta)
			if _alert_sfx_cd <= 0.0 and total_rate > 8.0:
				_alert_sfx_cd = 1.2
				SoundFX.play_suspicion_alert()
		else:
			suspicion = maxf(0.0, suspicion - 5.2 * delta)

		if suspicion >= 100.0:
			_finish_match(false)
			return

		if paid and rig.global_position.distance_to(mart.exit_pos) < 2.2:
			_finish_match(true)
			return

		if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null:
			_rpc_sync_mission.rpc(suspicion, paid, required_card, _get_collected_item_ids())

	rig.set_nervous_level(suspicion)
	SoundFX.set_suspicion_tension(suspicion)

	# 3D Clerk World Speech Bubble: ONLY HEAD can understand what the human clerk says!
	if mart.clerk_npc != null:
		if paid:
			mart.clerk_npc.set_clerk_prompt_bubble("😊 결제 완료! 안녕히 가세요!")
		elif _all_categories_collected():
			if NetworkManager.local_role == NetworkManager.Role.HEAD:
				var req_str := "🪪 파란 신분증 보여주세요!" if required_card == "id" else "💵 초록 현금 주세요!"
				mart.clerk_npc.set_clerk_prompt_bubble(req_str)
			else:
				mart.clerk_npc.set_clerk_prompt_bubble("💬 (지구어 웅얼웅얼... 머리만 알아들음!)")
		else:
			mart.clerk_npc.set_clerk_prompt_bubble("🛒 물건 3개 담아서 오세요~")

	var state := _build_hud_state(nearest_item, nearest_hazard_text)
	hud.update_role_hud(state)


func _build_hud_state(nearest_item: Node3D, legs_hazard_text: String) -> Dictionary:
	var role: int = NetworkManager.local_role
	var all_done := _all_categories_collected()

	var slines: PackedStringArray = []
	for c in CATEGORIES:
		var cid: String = c["id"]
		var mark := "✅" if collected_categories.has(cid) else "⬜"
		slines.append("%s %s" % [mark, c["label"]])
	slines.append("%s 계산대 통과" % ("✅" if paid else ("👉" if all_done else "⬜")))
	slines.append("%s 정면 자동문 탈출!" % ("👉" if paid else "⬜"))

	var clerk_text := "💬 점원: (장보기 3개를 다 담고 오른쪽 앞 계산대로 오세요)"
	if paid:
		clerk_text = "💬 점원: \"감사합니다 평범한 성인 고객님! 앞 자동문으로 나가세요!\""
	elif all_done:
		var card_name: String = "파란 가짜 신분증 [X]" if required_card == "id" else "초록 지구 현금 [Z]"
		clerk_text = "📢 점원 요구 (머리만 들림!): \"손님! %s 좀 꺼내서 보여주세요!\" → 양팔에게 말해주세요!" % card_name

	var arms_feel := "✋ 손끝 감각: 진열대 물건에 가까이 가면 손 색깔·진동과 함께 진짜/가짜 촉감이 느껴집니다!"
	if nearest_item != null:
		var tier: String = nearest_item.height_tier
		var height_ok: bool = (tier == rig.height_stance)
		if not height_ok:
			if tier == "high":
				arms_feel = "⬆ '%s'이(가) 너무 높습니다! 다리에게 [Space 까치발]을 부탁하세요!" % nearest_item.display_name
			elif tier == "low":
				arms_feel = "⬇ '%s'이(가) 너무 낮습니다! 다리에게 [C 쪼그리기]를 부탁하세요!" % nearest_item.display_name
			else:
				arms_feel = "📏 '%s' 높이가 안 맞습니다! 다리에게 보통 키로 돌아오라고 하세요!" % nearest_item.display_name
		else:
			arms_feel = "✋ 촉감 판별 (%s): %s  → [좌클릭 / F] 집기!" % [nearest_item.display_name, nearest_item.feel_hint]
	elif rig.global_position.distance_to(mart.checkout_pos) < 3.1 and all_done and not paid:
		arms_feel = "💳 계산대 도착! 머리에게 점원이 원하는 카드를 물어보고 아래 카드를 클릭하거나 [Z / X / C]를 누르세요!"

	var prompt := ""
	if rig.is_collapsed:
		prompt = "💥 와르르!! 코트가 무너졌다! 잠시 후 다시 일어납니다..."
	elif role == NetworkManager.Role.HEAD:
		prompt = "[머리] J/L 시선 · [E] 콧수염 고치기 · [R] 지구인 인사 · [F] 3D 핑 · 다리/양팔에게 지시!"
	elif role == NetworkManager.Role.ARMS:
		prompt = "[양팔] [좌클릭/F] 물건 집기 · [Q/E] 균형 보조 · [Shift] 팔 숨기기 · [Z/X/C] 주머니 카드"
	else:
		prompt = "[다리] WASD 이동 · [Q/E·←→] 균형 잡기 · [Space] 까치발 · [C/Ctrl] 쪼그리기"

	return {
		"role": role,
		"prompt": prompt,
		"shopping_text": "\n".join(slines),
		"clerk_text": clerk_text,
		"suspicion": suspicion,
		"mustache_slip": rig.mustache_slip,
		"arms_feel_text": arms_feel,
		"arms_tucked": rig.arms_tucked,
		"wobble": rig.wobble,
		"stance": rig.height_stance,
		"legs_hazard_text": legs_hazard_text,
	}


func _all_categories_collected() -> bool:
	for c in CATEGORIES:
		if not collected_categories.has(c["id"]):
			return false
	return true


func _get_collected_item_ids() -> PackedStringArray:
	var arr: PackedStringArray = []
	for it in mart.shop_items:
		if it.collected:
			arr.append(it.item_id)
	return arr


func _on_grab_requested(grab_pos: Vector3, stance: String) -> void:
	if match_ended:
		return

	var target: Node3D = null
	var best_d: float = 2.5
	for it in mart.shop_items:
		if it.collected:
			continue
		var flat_d: float = Vector2(it.global_position.x - grab_pos.x, it.global_position.z - grab_pos.z).length()
		if flat_d < best_d:
			best_d = flat_d
			target = it

	if target == null:
		SoundFX.play_drop()
		return

	var tier: String = target.height_tier
	if tier != stance:
		SoundFX.play_drop()
		var stance_req: String = "까치발[Space]" if tier == "high" else ("쪼그리기[C]" if tier == "low" else "보통 키")
		var msg: String = "손이 안 닿아! 다리에게 %s 요청하세요!" % stance_req
		_broadcast_speech(msg)
		return

	if not target.is_real:
		target.mark_collected()
		SoundFX.play_suspicion_alert()
		suspicion = minf(100.0, suspicion + 24.0)
		rig.wobble_vel += (0.65 if randf() > 0.5 else -0.65)
		_broadcast_speech("으악! 가짜 함정 물건(%s)을 잡았다!! 의심도 +24%%!" % target.display_name)
		_sync_mission_to_peers()
		return

	target.mark_collected()
	collected_categories[target.category_id] = true
	SoundFX.play_grab()
	_broadcast_speech("✅ 진짜 '%s' 획득! (%d/3)" % [target.display_name, collected_categories.size()])
	_sync_mission_to_peers()


func _on_card_presented(card_id: String) -> void:
	if match_ended:
		return
	if rig.global_position.distance_to(mart.checkout_pos) > 3.6:
		SoundFX.play_drop()
		_broadcast_speech("계산대(오른쪽 앞) 앞에서 카드를 내미세요!")
		return
	if not _all_categories_collected():
		SoundFX.play_drop()
		_broadcast_speech("아직 장보기 3개를 다 못 모았습니다!")
		return
	if paid:
		return

	if card_id == "ufo":
		SoundFX.play_suspicion_alert()
		suspicion = minf(100.0, suspicion + 42.0)
		_broadcast_speech("🚨 으악! 점원 얼굴에 '외계인 우주선 면허증'을 내밀었다!! 의심도 +42%!!")
	elif card_id == required_card:
		paid = true
		mart.set_exit_doors_open(true)
		SoundFX.play_register_ding()
		for g in mart.guards:
			if g.is_clerk:
				g.soothe(8.0)
		_broadcast_speech("띠링! 결제 성공!! 자동문이 열렸습니다 — 정면 출구로 탈출하세요!")
	else:
		SoundFX.play_drop()
		suspicion = minf(100.0, suspicion + 18.0)
		_broadcast_speech("❌ 틀린 카드! 점원이 다른 걸 달라고 했습니다 — 머리에게 다시 물어보세요!")

	_sync_mission_to_peers()


func _on_bluff_triggered(line: String) -> void:
	_broadcast_speech("\"%s\"" % line)
	var calmed_any := false
	for g in mart.guards:
		if g.global_position.distance_to(rig.global_position) < 9.5:
			g.soothe(3.8)
			calmed_any = true
	suspicion = maxf(0.0, suspicion - (26.0 if calmed_any else 10.0))


func _on_mustache_fixed() -> void:
	_broadcast_speech("🥸 착! 가짜 콧수염을 반듯하게 고쳐 붙였습니다!")


func _on_rig_collapsed() -> void:
	_broadcast_speech("💥 으악!! 코트가 쓰러졌다!! 외계인 3마리 긴급 재탑승 중!")
	suspicion = minf(100.0, suspicion + 15.0)


func _on_ping_dropped(world_pos: Vector3) -> void:
	_spawn_ping_beam(world_pos)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_spawn_ping.rpc(world_pos)


func _spawn_ping_beam(world_pos: Vector3) -> void:
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.22
	cyl.height = 4.2
	beam.mesh = cyl
	beam.position = Vector3(world_pos.x, 2.1, world_pos.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.92, 1.0, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.32, 0.92, 1.0)
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.material_override = mat
	add_child(beam)
	_pings.append({"node": beam, "ttl": 3.5})


func _broadcast_speech(msg: String) -> void:
	hud.show_speech(msg, 3.6)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_show_speech.rpc(msg)


func _sync_mission_to_peers() -> void:
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_sync_mission.rpc(suspicion, paid, required_card, _get_collected_item_ids())


@rpc("authority", "call_remote", "reliable")
func _rpc_show_speech(line: String) -> void:
	hud.show_speech(line, 3.6)


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_ping(world_pos: Vector3) -> void:
	SoundFX.play_ping()
	_spawn_ping_beam(world_pos)


func _update_pings(delta: float) -> void:
	var i := _pings.size() - 1
	while i >= 0:
		_pings[i]["ttl"] -= delta
		if _pings[i]["ttl"] <= 0.0:
			var n: Node = _pings[i]["node"]
			if is_instance_valid(n):
				n.queue_free()
			_pings.remove_at(i)
		i -= 1


func _clear_pings() -> void:
	for p in _pings:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	_pings.clear()


func _finish_match(victory: bool) -> void:
	if match_ended:
		return
	match_ended = true
	SoundFX.set_suspicion_tension(0.0)
	if victory:
		SoundFX.play_victory()
	else:
		SoundFX.play_collapse()
	hud.show_end_screen(victory, elapsed_sec)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_finish_match.rpc(victory, elapsed_sec)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_mission(p_susp: float, p_paid: bool, p_req_card: String, collected_ids: PackedStringArray) -> void:
	suspicion = p_susp
	required_card = p_req_card
	if p_paid and not paid:
		paid = true
		mart.set_exit_doors_open(true)
	for it in mart.shop_items:
		if collected_ids.has(it.item_id) and not it.collected:
			it.mark_collected()
			if it.is_real:
				collected_categories[it.category_id] = true


@rpc("authority", "call_remote", "reliable")
func _rpc_finish_match(victory: bool, p_elapsed: float) -> void:
	match_ended = true
	SoundFX.set_suspicion_tension(0.0)
	hud.show_end_screen(victory, p_elapsed)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
