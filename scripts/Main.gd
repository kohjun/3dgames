extends Node3D

## Root game controller for Totally Earthling! (트렌치코트 3인조: 동네 마트 잠입)

const MartBuilderScript = preload("res://scripts/MartBuilder.gd")
const TrenchcoatRigScript = preload("res://scripts/TrenchcoatRig.gd")
const HudUIScript = preload("res://scripts/HudUI.gd")
const LobbyUIScript = preload("res://scripts/LobbyUI.gd")

const SPAWN_POS := Vector3(-4.5, 0.1, 8.8)

var mart: MartBuilder
var rig: TrenchcoatRig
var hud: HudUI
var lobby: LobbyUI

var playing: bool = false
var match_ended: bool = false
var paid: bool = false
var suspicion: float = 0.0
var elapsed_sec: float = 0.0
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
	sky_mat.sky_top_color = Color(0.32, 0.62, 0.94)
	sky_mat.sky_horizon_color = Color(0.84, 0.92, 0.98)
	sky_mat.ground_bottom_color = Color(0.75, 0.72, 0.66)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.91, 0.96)
	env.fog_density = 0.006
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.97, 0.90)
	sun.shadow_enabled = true
	add_child(sun)


func _setup_world() -> void:
	mart = MartBuilderScript.new() as MartBuilder
	add_child(mart)
	mart.build_mart()

	rig = TrenchcoatRigScript.new() as TrenchcoatRig
	add_child(rig)
	rig.reset_rig(SPAWN_POS)
	rig.action_grab_requested.connect(_on_grab_requested)
	rig.bluff_triggered.connect(_on_bluff_triggered)
	rig.ping_dropped.connect(_on_ping_dropped)
	rig.collapsed_event.connect(_on_rig_collapsed)


func _setup_ui() -> void:
	hud = HudUIScript.new() as HudUI
	add_child(hud)
	hud.restart_requested.connect(_restart_match)
	hud.lobby_requested.connect(_return_to_lobby)

	lobby = LobbyUIScript.new() as LobbyUI
	add_child(lobby)
	lobby.show_lobby()


func _start_match() -> void:
	playing = true
	match_ended = false
	paid = false
	suspicion = 0.0
	elapsed_sec = 0.0
	_clear_pings()

	mart.build_mart()
	rig.reset_rig(SPAWN_POS)

	if NetworkManager.is_solo:
		NetworkManager.solo_all_in_one = true
		rig.set_view_mode(3)
	else:
		rig.set_view_mode(NetworkManager.local_role)

	hud.visible = true
	hud.hide_end_screen()
	hud.show_speech("목표: 장보기 3개 담기 → 계산대 결제 → 출구 탈출! 균형 조심!", 4.5)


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
	NetworkManager.leave_session()
	lobby.show_lobby()


func _unhandled_input(event: InputEvent) -> void:
	if not playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				rig.trigger_arms_grab()
			KEY_R:
				rig.trigger_head_bluff()
			KEY_F:
				rig.trigger_head_ping()
			KEY_M:
				var m := SoundFX.toggle_mute()
				hud.show_speech("효과음 꺼짐" if m else "효과음 켜짐", 1.8)
			KEY_ESCAPE:
				if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				else:
					_return_to_lobby()
			KEY_TAB:
				if NetworkManager.is_solo:
					NetworkManager.solo_all_in_one = not NetworkManager.solo_all_in_one
					rig.set_view_mode(3 if NetworkManager.solo_all_in_one else NetworkManager.local_role)
					hud.show_speech("전체 3인칭 솔로 모드" if NetworkManager.solo_all_in_one else "역할 전용 시점 모드 (1/2/3 전환)", 2.2)
			KEY_1:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.LEGS
					NetworkManager.solo_all_in_one = false
					rig.set_view_mode(2)
					hud.show_speech("다리 외계인 시점! 코트 단추 틈으로만 보입니다!", 2.5)
			KEY_2:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.ARMS
					NetworkManager.solo_all_in_one = false
					rig.set_view_mode(1)
					hud.show_speech("양팔 외계인 시점! 진열대 물건을 집으세요!", 2.5)
			KEY_3:
				if NetworkManager.is_solo:
					NetworkManager.local_role = NetworkManager.Role.HEAD
					NetworkManager.solo_all_in_one = false
					rig.set_view_mode(0)
					hud.show_speech("머리 외계인 시점! 경비원 감시 + [R] 지구인 인사!", 2.5)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not match_ended:
			rig.trigger_arms_grab()


func _process(delta: float) -> void:
	if not playing:
		return

	_update_pings(delta)
	if match_ended:
		return

	elapsed_sec += delta
	_alert_sfx_cd = maxf(0.0, _alert_sfx_cd - delta)

	# Highlight nearest target item in reach
	var grab_pos := rig.get_grab_world_position()
	var nearest_item: ShopItem = null
	var nearest_dist: float = 2.25
	for it in mart.shop_items:
		if it.collected:
			continue
		var d := it.global_position.distance_to(grab_pos)
		var is_near := d < nearest_dist
		it.set_highlighted(is_near)
		if is_near:
			nearest_dist = d
			nearest_item = it

	# Evaluate patrolling guards & checkout clerk on Host/Solo
	if NetworkManager.is_host_or_solo():
		var total_rate: float = 0.0
		for g in mart.guards:
			total_rate += g.evaluate_player(rig.global_position, rig.get_wobble_ratio(), rig.is_collapsed, rig.arms_flailing, delta)

		if total_rate > 0.1:
			suspicion = minf(100.0, suspicion + total_rate * delta)
			if _alert_sfx_cd <= 0.0 and total_rate > 8.0:
				_alert_sfx_cd = 1.2
				SoundFX.play_suspicion_alert()
		else:
			suspicion = maxf(0.0, suspicion - 5.5 * delta)

		if suspicion >= 100.0:
			_finish_match(false)
			return

		# Check exit door escape once paid
		if paid and rig.global_position.distance_to(mart.exit_pos) < 2.2:
			_finish_match(true)
			return

		if not NetworkManager.is_solo:
			_rpc_sync_mission.rpc(suspicion, paid, _get_collected_ids())

	# Build contextual prompt
	var prompt := "WASD로 마트를 걸어 다니며 노란 링 물건을 모으세요! (균형: Q/←→)"
	var all_collected := _all_targets_collected()
	if rig.is_collapsed:
		prompt = "💥 와르르!! 외계인 3마리가 코트 안으로 다시 기어 들어가는 중..."
	elif nearest_item != null:
		prompt = "👉 [E / 클릭] '%s' 집어서 장바구니에 담기!" % nearest_item.display_name
	elif all_collected and not paid and rig.global_position.distance_to(mart.checkout_pos) < 2.8:
		prompt = "💳 [E / 클릭] 계산대에서 평범한 어른인 척 결제하기!"
	elif all_collected and not paid:
		prompt = "🛒 다 담았다! 오른쪽 앞 계산대(노란 바닥)로 이동하세요!"
	elif paid:
		prompt = "🚪 결제 완료! 열려 있는 정면 자동문 출구로 걸어 나가세요!"

	hud.update_hud(mart.shop_items, paid, suspicion, rig.wobble, rig.view_mode, prompt)


func _all_targets_collected() -> bool:
	for it in mart.shop_items:
		if it.is_target and not it.collected:
			return false
	return true


func _get_collected_ids() -> PackedStringArray:
	var arr: PackedStringArray = []
	for it in mart.shop_items:
		if it.collected:
			arr.append(it.item_id)
	return arr


func _on_grab_requested(grab_pos: Vector3) -> void:
	if match_ended:
		return

	# 1. Try picking up nearest uncollected ShopItem
	for it in mart.shop_items:
		if not it.collected and it.global_position.distance_to(grab_pos) < 2.35:
			it.mark_collected()
			SoundFX.play_grab()
			rig.add_visual_basket_item(Color(0.95, 0.85, 0.35))
			hud.show_speech("'%s' 획득! 아무도 못 봤겠지...?" % it.display_name, 2.6)
			if not NetworkManager.is_solo and multiplayer.is_server():
				_rpc_sync_mission.rpc(suspicion, paid, _get_collected_ids())
			return

	# 2. Try paying at Checkout counter
	if _all_targets_collected() and not paid and rig.global_position.distance_to(mart.checkout_pos) < 3.0:
		paid = true
		mart.set_exit_doors_open(true)
		SoundFX.play_register_ding()
		hud.show_speech("띠링! 결제 완료! 이제 정면 자동문으로 자연스럽게 퇴장하세요!", 4.0)
		for g in mart.guards:
			if g.is_clerk:
				g.soothe(6.0)
		if not NetworkManager.is_solo and multiplayer.is_server():
			_rpc_sync_mission.rpc(suspicion, paid, _get_collected_ids())
		return

	# Missed grab — awkward arm swing!
	SoundFX.play_drop()


func _on_bluff_triggered(line: String) -> void:
	hud.show_speech(line, 3.6)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_show_speech.rpc(line)
	# Soothe nearby guards and reduce suspicion!
	var calmed_any := false
	for g in mart.guards:
		if g.global_position.distance_to(rig.global_position) < 9.0:
			g.soothe(3.8)
			calmed_any = true
	if calmed_any:
		suspicion = maxf(0.0, suspicion - 26.0)
	else:
		suspicion = maxf(0.0, suspicion - 10.0)


func _on_rig_collapsed() -> void:
	var msg := "으악!! 코트가 쓰러졌다!! 빨리 다시 올라타!!"
	hud.show_speech(msg, 2.5)
	if not NetworkManager.is_solo and multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_rpc_show_speech.rpc(msg)
	suspicion = minf(100.0, suspicion + 14.0)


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
	if victory:
		SoundFX.play_victory()
	else:
		SoundFX.play_collapse()
	hud.show_end_screen(victory, elapsed_sec)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if not NetworkManager.is_solo and multiplayer.is_server():
		_rpc_finish_match.rpc(victory, elapsed_sec)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_mission(p_susp: float, p_paid: bool, collected_ids: PackedStringArray) -> void:
	suspicion = p_susp
	if p_paid and not paid:
		paid = true
		mart.set_exit_doors_open(true)
	for it in mart.shop_items:
		if collected_ids.has(it.item_id) and not it.collected:
			it.mark_collected()
			rig.add_visual_basket_item(Color(0.95, 0.85, 0.35))


@rpc("authority", "call_remote", "reliable")
func _rpc_finish_match(victory: bool, p_elapsed: float) -> void:
	match_ended = true
	hud.show_end_screen(victory, p_elapsed)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
