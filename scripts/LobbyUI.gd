extends CanvasLayer

## Sunlit PEAK & BOMBANANA!-Styled Title & 3-Player First-Person Role Lobby!
## Features Nano Banana 3 Lobby Key Art Banner + Custom Chunky-Ink SVG Role Cards + Zero Emojis.

const COL_PAPER := Color(0.985, 0.953, 0.886, 0.98)
const COL_PAPER_SOFT := Color(0.952, 0.910, 0.822, 0.98)
const COL_INK := Color(0.165, 0.129, 0.106, 1.0)
const COL_INK_SOFT := Color(0.35, 0.29, 0.24, 1.0)
const COL_MUSTARD := Color(0.96, 0.72, 0.16, 1.0)
const COL_MINT := Color(0.16, 0.71, 0.51, 1.0)
const COL_SKY := Color(0.20, 0.62, 0.94, 1.0)
const COL_OVERLORD := Color(0.49, 0.30, 0.92, 1.0)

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


func _card_style(bg: Color = COL_PAPER, border: Color = COL_INK, radius: int = 16, pad_h: int = 20, pad_v: int = 14, bw: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.165, 0.129, 0.106, 0.45)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(5, 5)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_button(btn: Button, bg: Color, text_col: Color = COL_INK) -> void:
	var n := _card_style(bg, COL_INK, 10, 12, 8, 2)
	n.shadow_offset = Vector2(3, 3)
	var h := _card_style(bg.lightened(0.08), COL_INK, 10, 12, 8, 2)
	h.shadow_offset = Vector2(3, 3)
	var p := _card_style(bg.darkened(0.08), COL_INK, 10, 12, 8, 2)
	p.shadow_offset = Vector2(1, 1)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


func _make_icon(path: String, sz: int) -> TextureRect:
	var tr := TextureRect.new()
	var tex: Texture2D = VisualAssets.get_texture(path)
	if tex != null:
		tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(sz, sz)
	return tr


func _make_role_card(icon_path: String, badge_col: Color, title_str: String, clue_str: String, ctrl_str: String) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", _card_style(COL_PAPER_SOFT, COL_INK, 12, 10, 9, 2))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vb.add_child(top)
	top.add_child(_make_icon(icon_path, 34))

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var psb := StyleBoxFlat.new()
	psb.bg_color = badge_col
	psb.border_color = COL_INK
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	psb.content_margin_left = 7
	psb.content_margin_right = 7
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", psb)
	top.add_child(pill)

	var tl := Label.new()
	tl.text = title_str
	tl.add_theme_font_size_override("font_size", 13)
	tl.add_theme_color_override("font_color", COL_INK)
	pill.add_child(tl)

	var cl := Label.new()
	cl.text = clue_str
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.add_theme_font_size_override("font_size", 11)
	cl.add_theme_color_override("font_color", COL_INK)
	vb.add_child(cl)

	var ct := Label.new()
	ct.text = ctrl_str
	ct.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ct.add_theme_font_size_override("font_size", 10)
	ct.add_theme_color_override("font_color", COL_INK_SOFT)
	vb.add_child(ct)

	return pc


func _build_ui() -> void:
	# Warm sunlit semi-transparent backdrop showing live 3D sunny mart behind!
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.18, 0.24, 0.30, 0.52)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 0)
	panel.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK, 20, 22, 16, 4))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Hero Banner Row: Nano Banana 3 Lobby Key Art + Overlord Mission Title
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 14)
	vbox.add_child(hero_row)

	var key_tex: Texture2D = VisualAssets.get_texture("res://assets/ui/lobby_key_art.png")
	if key_tex != null:
		var art_frame := PanelContainer.new()
		art_frame.add_theme_stylebox_override("panel", _card_style(COL_INK, COL_INK, 14, 3, 3, 2))
		hero_row.add_child(art_frame)

		var tr := TextureRect.new()
		tr.texture = key_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(310, 174)
		art_frame.add_child(tr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 6)
	hero_row.add_child(title_box)

	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 6)
	title_box.add_child(badge_row)
	badge_row.add_child(_make_icon("res://assets/icons/crown_overlord.svg", 26))
	var tag := Label.new()
	tag.text = "외계인 마왕 조르곤의 동네마트 잠입 지령"
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", COL_OVERLORD)
	badge_row.add_child(tag)

	var title := Label.new()
	title.text = "TOTALLY EARTHLING!"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_INK)
	title_box.add_child(title)

	var sub := Label.new()
	sub.text = "트렌치코트 3인조 · 1:1:1 감각 비대칭 협동 잠입\n마왕이 지령한 공물 1개를 찾아 계산대에서 결제하고 무사히 빠져나오세요!"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", COL_INK_SOFT)
	title_box.add_child(sub)

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 6)
	title_box.add_child(audio_row)
	audio_row.add_child(_make_icon("res://assets/icons/audio_speaker.svg", 20))
	_audio_badge = Label.new()
	_audio_badge.add_theme_font_size_override("font_size", 11)
	_audio_badge.add_theme_color_override("font_color", COL_MINT.darkened(0.2))
	audio_row.add_child(_audio_badge)

	# 3 Equal SVG Role Cards!
	var roles_row := HBoxContainer.new()
	roles_row.add_theme_constant_override("separation", 8)
	vbox.add_child(roles_row)

	roles_row.add_child(_make_role_card(
		"res://assets/icons/role_head.svg",
		COL_MUSTARD,
		"[1] 상단 · 머리",
		"단서: 마왕 외형 (색·모양·크기)",
		"마트 전체 시야 · 직원 앞에서 [Q/E/F] 표정 고치기"
	))
	roles_row.add_child(_make_role_card(
		"res://assets/icons/role_torso.svg",
		COL_MINT,
		"[2] 중앙 · 몸통",
		"단서: 마왕 촉감 (온도·질감·무게)",
		"단추 틈 시야 · [좌클릭/F] 집기·결제 · [우클릭/G] 벨트에 놓기"
	))
	roles_row.add_child(_make_role_card(
		"res://assets/icons/role_legs.svg",
		COL_SKY,
		"[3] 하단 · 다리",
		"단서: 선반 높이 & 바닥 진동 구역",
		"완전 암흑(진동 소나) · [WASD] 이동 · [Space] 까치발 · [C] 쪼그리기"
	))

	# Solo 1st-Person Launch Buttons
	var solo_row := HBoxContainer.new()
	solo_row.add_theme_constant_override("separation", 8)
	vbox.add_child(solo_row)

	var b_h := Button.new()
	b_h.text = "솔로 체험: 머리 1인칭"
	b_h.custom_minimum_size = Vector2(0, 42)
	b_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(b_h, COL_MUSTARD, COL_INK)
	b_h.pressed.connect(func(): NetworkManager.start_solo(NetworkManager.Role.HEAD))
	solo_row.add_child(b_h)

	var b_a := Button.new()
	b_a.text = "솔로 체험: 몸통 1인칭"
	b_a.custom_minimum_size = Vector2(0, 42)
	b_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(b_a, COL_MINT, Color.WHITE)
	b_a.pressed.connect(func(): NetworkManager.start_solo(NetworkManager.Role.ARMS))
	solo_row.add_child(b_a)

	var b_l := Button.new()
	b_l.text = "솔로 체험: 다리 1인칭"
	b_l.custom_minimum_size = Vector2(0, 42)
	b_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(b_l, COL_SKY, Color.WHITE)
	b_l.pressed.connect(func(): NetworkManager.start_solo(NetworkManager.Role.LEGS))
	solo_row.add_child(b_l)

	vbox.add_child(HSeparator.new())

	# 3-Player LAN / Online ENet Multiplayer Row
	var mp_row := HBoxContainer.new()
	mp_row.add_theme_constant_override("separation", 8)
	vbox.add_child(mp_row)

	var btn_host := Button.new()
	btn_host.text = "3인 방 만들기 (Host)"
	btn_host.custom_minimum_size = Vector2(165, 36)
	_style_button(btn_host, COL_OVERLORD, Color.WHITE)
	btn_host.pressed.connect(func(): NetworkManager.host_game(NetworkManager.DEFAULT_PORT, "호스트 외계인"))
	mp_row.add_child(btn_host)

	_ip_input = LineEdit.new()
	_ip_input.text = "127.0.0.1"
	_ip_input.placeholder_text = "호스트 IP (예: 127.0.0.1)"
	_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ip_input.add_theme_color_override("font_color", COL_INK)
	var in_sb := StyleBoxFlat.new()
	in_sb.bg_color = Color.WHITE
	in_sb.border_color = COL_INK
	in_sb.set_border_width_all(2)
	in_sb.set_corner_radius_all(8)
	in_sb.content_margin_left = 10
	in_sb.content_margin_right = 10
	_ip_input.add_theme_stylebox_override("normal", in_sb)
	mp_row.add_child(_ip_input)

	var btn_join := Button.new()
	btn_join.text = "방 참가 (Join)"
	btn_join.custom_minimum_size = Vector2(130, 36)
	_style_button(btn_join, COL_PAPER_SOFT, COL_INK)
	btn_join.pressed.connect(func(): NetworkManager.join_game(_ip_input.text, NetworkManager.DEFAULT_PORT, "외계인"))
	mp_row.add_child(btn_join)

	_role_box = HBoxContainer.new()
	_role_box.add_theme_constant_override("separation", 6)
	_role_box.visible = false
	vbox.add_child(_role_box)

	for r in [NetworkManager.Role.HEAD, NetworkManager.Role.ARMS, NetworkManager.Role.LEGS]:
		var rb := Button.new()
		rb.text = "%s 선택" % str(NetworkManager.ROLE_SHORT[r])
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(rb, COL_PAPER_SOFT, COL_INK)
		var role_copy: int = r
		rb.pressed.connect(func(): NetworkManager.request_role(role_copy))
		_role_box.add_child(rb)

	_roster_label = Label.new()
	_roster_label.add_theme_font_size_override("font_size", 12)
	_roster_label.add_theme_color_override("font_color", COL_INK)
	vbox.add_child(_roster_label)

	_start_mp_btn = Button.new()
	_start_mp_btn.text = "3인 마트 잠입 작전 시작!"
	_start_mp_btn.custom_minimum_size = Vector2(0, 40)
	_start_mp_btn.visible = false
	_style_button(_start_mp_btn, COL_MINT, Color.WHITE)
	_start_mp_btn.pressed.connect(func(): NetworkManager.start_multiplayer_match())
	vbox.add_child(_start_mp_btn)

	_status_label = Label.new()
	_status_label.text = "솔로 체험에서 [1] 머리 / [2] 몸통 / [3] 다리 1인칭 시야와 지령서 차이를 바로 확인해 보세요!"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.add_theme_color_override("font_color", COL_INK_SOFT)
	vbox.add_child(_status_label)

	_update_audio_badge()


func _update_audio_badge() -> void:
	if _audio_badge == null:
		return
	if SoundFX.has_elevenlabs_audio():
		_audio_badge.text = "ElevenLabs AI BGM & 효과음 %d클립 적용 완료 (M: 음소거)" % SoundFX.get_loaded_clip_count()
		_audio_badge.add_theme_color_override("font_color", COL_MINT.darkened(0.2))
	else:
		_audio_badge.text = "스파이 재즈 신스 BGM & 효과음 작동 중 (M: 음소거)"
		_audio_badge.add_theme_color_override("font_color", COL_INK_SOFT)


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
	var has_peer: bool = multiplayer.multiplayer_peer != null
	var in_mp: bool = not NetworkManager.is_solo and has_peer and NetworkManager.peer_roles.size() > 0
	_role_box.visible = in_mp
	_start_mp_btn.visible = in_mp and multiplayer.is_server()
	if not in_mp:
		_roster_label.text = ""
		return
	var lines: PackedStringArray = ["참가 외계인 (%d/%d):" % [NetworkManager.peer_roles.size(), NetworkManager.MAX_PLAYERS]]
	for pid in NetworkManager.peer_roles.keys():
		var r: int = int(NetworkManager.peer_roles[pid])
		var pname: String = str(NetworkManager.peer_names.get(pid, "외계인"))
		lines.append(" - %s -> %s" % [pname, str(NetworkManager.ROLE_NAMES[r])])
	_roster_label.text = "\n".join(lines)
