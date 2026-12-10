extends CanvasLayer
class_name LobbyUI

## Title & Co-op Lobby overlay:
## - 1-click Solo Test Mode (All-in-one + 1/2/3 role camera switching)
## - 2-3 Player ENet Host / Join Lobby with Head / Arms / Legs role selection

var _root: CenterContainer
var _status_label: Label
var _roster_label: Label
var _ip_input: LineEdit
var _start_mp_btn: Button
var _role_box: HBoxContainer


func _ready() -> void:
	_build_ui()
	NetworkManager.peers_changed.connect(_refresh_roster)
	NetworkManager.status_changed.connect(_on_status_changed)
	NetworkManager.game_started.connect(_on_game_started)
	_refresh_roster()


func _make_style(bg: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.08, 0.13, 0.72)
	add_child(backdrop)

	_root = CenterContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.12, 0.18, 0.96), Color(0.36, 0.88, 0.56)))
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "👽 TOTALLY EARTHLING! (트렌치코트 3인조)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72))
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "어설픈 외계인 3마리가 트렌치코트 한 벌에 들어가 평범한 어른 지구인인 척\n동네 마트에서 장을 보고 무사히 탈출하는 3D 협동 게임!"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
	vbox.add_child(subtitle)

	var roles_box := PanelContainer.new()
	roles_box.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.09, 0.14, 0.92), Color(0.24, 0.34, 0.46), 8))
	vbox.add_child(roles_box)

	var roles_lbl := Label.new()
	roles_lbl.text = "🎩 [머리] 유일한 넓은 시야 · 경비원 감시 · [R] 어설픈 지구인 인사 · [F] 핑\n💪 [양팔] 소매 밖으로 팔 뻗어 [E] 진열대 물건 집기 & 계산대 결제\n🦵 [다리] 코트 단추 틈 시야 · [WASD] 걷기 & [Q/E] 코트 균형 잡기"
	roles_lbl.add_theme_font_size_override("font_size", 13)
	roles_lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.76))
	roles_box.add_child(roles_lbl)

	# --- 1-click Solo Test Button ---
	var btn_solo := Button.new()
	btn_solo.text = "▶ 솔로 테스트 바로 시작 (1인 올인원 + 1/2/3 역할 시야 체험)"
	btn_solo.custom_minimum_size = Vector2(0, 44)
	btn_solo.pressed.connect(func(): NetworkManager.start_solo())
	vbox.add_child(btn_solo)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var mp_title := Label.new()
	mp_title.text = "🌐 2~3인 실시간 협동 멀티플레이 (로컬 창 2~3개 동시 테스트 지원)"
	mp_title.add_theme_font_size_override("font_size", 13)
	mp_title.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
	vbox.add_child(mp_title)

	var mp_row := HBoxContainer.new()
	mp_row.add_theme_constant_override("separation", 8)
	vbox.add_child(mp_row)

	var btn_host := Button.new()
	btn_host.text = "방 만들기 (Host)"
	btn_host.custom_minimum_size = Vector2(145, 36)
	btn_host.pressed.connect(func(): NetworkManager.host_game(NetworkManager.DEFAULT_PORT, "호스트 외계인"))
	mp_row.add_child(btn_host)

	_ip_input = LineEdit.new()
	_ip_input.text = "127.0.0.1"
	_ip_input.placeholder_text = "호스트 IP (예: 127.0.0.1)"
	_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_row.add_child(_ip_input)

	var btn_join := Button.new()
	btn_join.text = "방 참가 (Join)"
	btn_join.custom_minimum_size = Vector2(130, 36)
	btn_join.pressed.connect(func(): NetworkManager.join_game(_ip_input.text, NetworkManager.DEFAULT_PORT, "외계인"))
	mp_row.add_child(btn_join)

	# Role selection row (shown once hosting/joining)
	_role_box = HBoxContainer.new()
	_role_box.add_theme_constant_override("separation", 6)
	_role_box.visible = false
	vbox.add_child(_role_box)

	for r in [NetworkManager.Role.HEAD, NetworkManager.Role.ARMS, NetworkManager.Role.LEGS]:
		var rb := Button.new()
		rb.text = "%s 역할 선택" % NetworkManager.ROLE_SHORT[r]
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var role_copy: int = r
		rb.pressed.connect(func(): NetworkManager.request_role(role_copy))
		_role_box.add_child(rb)

	_roster_label = Label.new()
	_roster_label.text = ""
	_roster_label.add_theme_font_size_override("font_size", 12)
	_roster_label.add_theme_color_override("font_color", Color(0.80, 0.94, 0.85))
	vbox.add_child(_roster_label)

	_start_mp_btn = Button.new()
	_start_mp_btn.text = "🚀 멀티플레이 마트 잠입 시작!"
	_start_mp_btn.custom_minimum_size = Vector2(0, 38)
	_start_mp_btn.visible = false
	_start_mp_btn.pressed.connect(func(): NetworkManager.start_multiplayer_match())
	vbox.add_child(_start_mp_btn)

	_status_label = Label.new()
	_status_label.text = "준비 완료 — 솔로 테스트를 누르거나 방을 만들어 보세요!"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
	vbox.add_child(_status_label)


func show_lobby() -> void:
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_refresh_roster()


func _on_status_changed(msg: String) -> void:
	_status_label.text = msg


func _on_game_started() -> void:
	visible = false


func _refresh_roster() -> void:
	var has_peer := multiplayer.multiplayer_peer != null
	var in_mp := not NetworkManager.is_solo and has_peer and NetworkManager.peer_roles.size() > 0
	_role_box.visible = in_mp
	_start_mp_btn.visible = in_mp and multiplayer.is_server()
	if not in_mp:
		_roster_label.text = ""
		return
	var lines: PackedStringArray = ["참가 외계인 (%d/%d):" % [NetworkManager.peer_roles.size(), NetworkManager.MAX_PLAYERS]]
	for pid in NetworkManager.peer_roles.keys():
		var r: int = NetworkManager.peer_roles[pid]
		var pname: String = NetworkManager.peer_names.get(pid, "외계인")
		lines.append(" • %s → %s" % [pname, NetworkManager.ROLE_NAMES[r]])
	_roster_label.text = "\n".join(lines)
