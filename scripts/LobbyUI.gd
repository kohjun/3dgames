extends CanvasLayer

## Stylized Title & 3-Player First-Person Role Lobby with Illustrated Artwork & Audio Status Badge!

var _status_label: Label
var _audio_badge: Label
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
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 10
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.08, 0.13, 0.78)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.18, 0.96), Color(0.36, 0.88, 0.56)))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Header Row with Illustrated Fake Human ID + Title + No Aliens Sign!
	var hero_row := HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 14)
	vbox.add_child(hero_row)

	var id_tex: Texture2D = VisualAssets.get_texture("res://assets/ui/card_id.png")
	if id_tex != null:
		var tr_left := TextureRect.new()
		tr_left.texture = id_tex
		tr_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_left.custom_minimum_size = Vector2(72, 96)
		hero_row.add_child(tr_left)

	var title_vbox := VBoxContainer.new()
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.add_theme_constant_override("separation", 4)
	hero_row.add_child(title_vbox)

	var title := Label.new()
	title.text = "👽 TOTALLY EARTHLING!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72))
	title_vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "트렌치코트 3인조 · 완전 1인칭 감각 비대칭 협동 잠입\n상단(머리)·중앙(양팔)·하단(다리)은 서로의 감각을 모릅니다!"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.86, 0.91, 0.97))
	title_vbox.add_child(subtitle)

	_audio_badge = Label.new()
	_audio_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_audio_badge.add_theme_font_size_override("font_size", 11)
	_audio_badge.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	title_vbox.add_child(_audio_badge)

	var poster_tex: Texture2D = VisualAssets.get_texture("res://assets/textures/poster_no_aliens.png")
	if poster_tex != null:
		var tr_right := TextureRect.new()
		tr_right.texture = poster_tex
		tr_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_right.custom_minimum_size = Vector2(84, 84)
		hero_row.add_child(tr_right)

	var roles_box := PanelContainer.new()
	roles_box.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.09, 0.14, 0.92), Color(0.24, 0.34, 0.46), 8))
	vbox.add_child(roles_box)

	var roles_lbl := Label.new()
	roles_lbl.text = "🎩 [1] 상단 · 머리: 전체 시야 · 점원 요구 청취 · [E] 흘러내린 콧수염 고치기 · [R] 지구인 인사 · [F] 핑\n💪 [2] 중앙 · 양팔: 양손 1인칭 · 진짜/가짜 촉감 판별 · [Q/E] 균형 보조 · [Shift] 팔 숨기기 · [Z/X/C] 카드 제시\n🦵 [3] 하단 · 다리: 코트 안감 발밑 시야 · 유일한 균형 게이지 · [WASD] 이동 · [Space] 까치발 · [C] 쪼그리기"
	roles_lbl.add_theme_font_size_override("font_size", 12)
	roles_lbl.add_theme_color_override("font_color", Color(0.96, 0.93, 0.74))
	roles_box.add_child(roles_lbl)

	var solo_row := HBoxContainer.new()
	solo_row.add_theme_constant_override("separation", 6)
	vbox.add_child(solo_row)

	var b_h := Button.new()
	b_h.text = "▶ 솔로 체험: 🎩 머리 1인칭"
	b_h.custom_minimum_size = Vector2(0, 42)
	b_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_h.pressed.connect(func(): NetworkManager.start_solo(NetworkManager.Role.HEAD))
	solo_row.add_child(b_h)

	var b_a := Button.new()
	b_a.text = "▶ 솔로 체험: 💪 양팔 1인칭"
	b_a.custom_minimum_size = Vector2(0, 42)
	b_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_a.pressed.connect(func(): NetworkManager.start_solo(NetworkManager.Role.ARMS))
	solo_row.add_child(b_a)

	var b_l := Button.new()
	b_l.text = "▶ 솔로 체험: 🦵 다리 1인칭"
	b_l.custom_minimum_size = Vector2(0, 42)
	b_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_l.pressed.connect(func(): NetworkManager.start_solo(NetworkManager.Role.LEGS))
	solo_row.add_child(b_l)

	vbox.add_child(HSeparator.new())

	var mp_title := Label.new()
	mp_title.text = "🌐 3인 실시간 멀티플레이 (Godot 다중 인스턴스 3창 동시 테스트 권장!)"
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

	_role_box = HBoxContainer.new()
	_role_box.add_theme_constant_override("separation", 6)
	_role_box.visible = false
	vbox.add_child(_role_box)

	for r in [NetworkManager.Role.HEAD, NetworkManager.Role.ARMS, NetworkManager.Role.LEGS]:
		var rb := Button.new()
		rb.text = "%s 선택" % NetworkManager.ROLE_SHORT[r]
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var role_copy: int = r
		rb.pressed.connect(func(): NetworkManager.request_role(role_copy))
		_role_box.add_child(rb)

	_roster_label = Label.new()
	_roster_label.add_theme_font_size_override("font_size", 12)
	_roster_label.add_theme_color_override("font_color", Color(0.80, 0.94, 0.85))
	vbox.add_child(_roster_label)

	_start_mp_btn = Button.new()
	_start_mp_btn.text = "🚀 3인 1인칭 마트 잠입 시작!"
	_start_mp_btn.custom_minimum_size = Vector2(0, 38)
	_start_mp_btn.visible = false
	_start_mp_btn.pressed.connect(func(): NetworkManager.start_multiplayer_match())
	vbox.add_child(_start_mp_btn)

	_status_label = Label.new()
	_status_label.text = "솔로 체험으로 1·2·3 1인칭 차이를 먼저 확인하거나, 3인 멀티로 접속해 보세요!"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
	vbox.add_child(_status_label)

	_update_audio_badge()


func _update_audio_badge() -> void:
	if _audio_badge == null:
		return
	if SoundFX.has_elevenlabs_audio():
		_audio_badge.text = "🎵 ElevenLabs AI BGM & 효과음 (%d클립 로드 완료)" % SoundFX.get_loaded_clip_count()
		_audio_badge.add_theme_color_override("font_color", Color(0.48, 1.0, 0.72))
	else:
		_audio_badge.text = "🎵 스파이 재즈 신스 BGM & 효과음 작동 중 (M: 음소거)"
		_audio_badge.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))


func show_lobby() -> void:
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_update_audio_badge()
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
