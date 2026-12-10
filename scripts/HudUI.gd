extends CanvasLayer

## Strict Per-Role Sensory HUD (BOMBANANA!-style Asymmetry):
## - HEAD [1]: Sees Shopping List, Suspicion, Clerk Request, Mustache warning. BLIND to Balance, Floor, Tactile Feel, Pocket Cards.
## - ARMS [2]: Sees Tactile Feel (Real vs Decoy), Height Reach, Tuck status, 3 Pocket Cards. BLIND to Suspicion, Clerk Request, Balance.
## - LEGS [3]: Coat-hem top shutter (sees only floor!), EXCLUSIVE giant Balance Gauge, Stance height, Floor Hazard warning. BLIND to upper world!

signal restart_requested
signal lobby_requested
signal card_clicked(card_id: String)

var _root: Control

# Role-specific containers
var _head_layer: Control
var _arms_layer: Control
var _legs_layer: Control

# Shared top role switcher hint (for Solo testing) & speech toast
var _solo_strip: Label
var _speech_panel: PanelContainer
var _speech_label: Label
var _speech_timer: float = 0.0
var _prompt_label: Label

# HEAD widgets
var _head_list_lbl: Label
var _head_clerk_lbl: Label
var _head_susp_lbl: Label
var _head_susp_bar: ProgressBar
var _head_mustache_lbl: Label

# ARMS widgets
var _arms_feel_lbl: Label
var _arms_status_lbl: Label

# LEGS widgets
var _legs_wobble_ptr: ColorRect
var _legs_stance_lbl: Label
var _legs_hazard_lbl: Label

# End modal
var _end_panel: CenterContainer
var _end_title: Label
var _end_desc: Label


func _ready() -> void:
	_build_ui()
	visible = false


func _box_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_head_layer()
	_build_arms_layer()
	_build_legs_layer()
	_build_shared_overlays()
	_build_end_modal()


func _build_head_layer() -> void:
	_head_layer = Control.new()
	_head_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_head_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_head_layer)

	# Top-left: Shopping List + Clerk Voice (HEAD ONLY!)
	var lp := PanelContainer.new()
	lp.position = Vector2(16, 16)
	lp.custom_minimum_size = Vector2(310, 0)
	lp.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.12, 0.18, 0.88), Color(0.32, 0.82, 0.56)))
	_head_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)

	var ht := Label.new()
	ht.text = "🎩 [상단 · 머리 1인칭] 눈·귀·입 담당"
	ht.add_theme_font_size_override("font_size", 15)
	ht.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72))
	lv.add_child(ht)

	_head_list_lbl = Label.new()
	_head_list_lbl.add_theme_font_size_override("font_size", 13)
	_head_list_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98))
	lv.add_child(_head_list_lbl)

	_head_clerk_lbl = Label.new()
	_head_clerk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head_clerk_lbl.add_theme_font_size_override("font_size", 13)
	_head_clerk_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	lv.add_child(_head_clerk_lbl)

	# Top-right: Suspicion Meter + Slipping Mustache alert (HEAD ONLY!)
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -310
	rp.offset_top = 16
	rp.offset_right = -16
	rp.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.12, 0.18, 0.88), Color(0.88, 0.62, 0.24)))
	_head_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rp.add_child(rv)

	_head_susp_lbl = Label.new()
	_head_susp_lbl.text = "👀 경비원 의심도: 0%"
	_head_susp_lbl.add_theme_font_size_override("font_size", 14)
	rv.add_child(_head_susp_lbl)

	_head_susp_bar = ProgressBar.new()
	_head_susp_bar.min_value = 0
	_head_susp_bar.max_value = 100
	_head_susp_bar.show_percentage = false
	_head_susp_bar.custom_minimum_size = Vector2(265, 16)
	rv.add_child(_head_susp_bar)

	_head_mustache_lbl = Label.new()
	_head_mustache_lbl.text = "🥸 가짜 콧수염: 정상 부착"
	_head_mustache_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(_head_mustache_lbl)

	var blind_note := Label.new()
	blind_note.text = "※ 균형 게이지·발밑·물건 촉감은 안 보임 (동료에게 물어보세요!)"
	blind_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blind_note.add_theme_font_size_override("font_size", 11)
	blind_note.add_theme_color_override("font_color", Color(0.65, 0.74, 0.84))
	rv.add_child(blind_note)


func _build_arms_layer() -> void:
	_arms_layer = Control.new()
	_arms_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arms_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_arms_layer)

	# Coat-collar upper & side framing (Arms peeks out from chest/sleeves, near-sighted!)
	var collar_col := Color(0.14, 0.10, 0.06, 0.86)
	var bars := [
		[0.0, 0.0, 1.0, 0.16],
		[0.0, 0.16, 0.12, 1.0],
		[0.88, 0.16, 1.0, 1.0],
	]
	for b in bars:
		var cr := ColorRect.new()
		cr.color = collar_col
		cr.anchor_left = b[0]
		cr.anchor_top = b[1]
		cr.anchor_right = b[2]
		cr.anchor_bottom = b[3]
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arms_layer.add_child(cr)

	# Top-left: Tactile Feel Reader (ARMS ONLY!)
	var lp := PanelContainer.new()
	lp.position = Vector2(16, 16)
	lp.custom_minimum_size = Vector2(360, 0)
	lp.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.14, 0.12, 0.92), Color(0.42, 0.92, 0.45)))
	_arms_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 5)
	lp.add_child(lv)

	var at := Label.new()
	at.text = "💪 [중앙 · 양팔 1인칭] 손끝 촉감 · 주머니 · 균형 보조"
	at.add_theme_font_size_override("font_size", 14)
	at.add_theme_color_override("font_color", Color(0.60, 1.0, 0.52))
	lv.add_child(at)

	_arms_feel_lbl = Label.new()
	_arms_feel_lbl.text = "✋ 손끝 감각: 진열대 물건에 가까이 다가가세요 (진짜/가짜 판별!)"
	_arms_feel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_feel_lbl.add_theme_font_size_override("font_size", 14)
	_arms_feel_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56))
	lv.add_child(_arms_feel_lbl)

	# Top-right: Arm Tuck & Balance Assist Status
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -320
	rp.offset_top = 16
	rp.offset_right = -16
	rp.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.14, 0.12, 0.92), Color(0.35, 0.72, 0.88)))
	_arms_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rp.add_child(rv)

	_arms_status_lbl = Label.new()
	_arms_status_lbl.text = "👐 팔 상태: 밖으로 나와 있음 (경비원 앞 [Shift] 숨기기!)"
	_arms_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_status_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(_arms_status_lbl)

	var anote := Label.new()
	anote.text = "※ 경비원 시선·점원 요구·균형 게이지는 안 보임! [Q/E] 팔 벌려 균형 보조"
	anote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	anote.add_theme_font_size_override("font_size", 11)
	anote.add_theme_color_override("font_color", Color(0.68, 0.78, 0.84))
	rv.add_child(anote)

	# Bottom-left: Coat Inner Pocket Cards (ARMS ONLY!)
	var pocket := PanelContainer.new()
	pocket.anchor_top = 1.0
	pocket.anchor_bottom = 1.0
	pocket.offset_left = 16
	pocket.offset_top = -175
	pocket.offset_right = 460
	pocket.offset_bottom = -92
	pocket.add_theme_stylebox_override("panel", _box_style(Color(0.11, 0.09, 0.07, 0.92), Color(0.86, 0.68, 0.34)))
	_arms_layer.add_child(pocket)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	pocket.add_child(pv)

	var pt := Label.new()
	pt.text = "🧥 코트 안 주머니 (계산대에서 머리가 부른 카드를 꺼내세요!)"
	pt.add_theme_font_size_override("font_size", 12)
	pt.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	pv.add_child(pt)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 6)
	pv.add_child(card_row)

	var cards := [
		{"id": "cash", "label": "[Z] 💵 초록 지구 현금"},
		{"id": "id", "label": "[X] 🪪 파란 가짜 신분증"},
		{"id": "ufo", "label": "[C] 🛸 우주선 면허증"},
	]
	for cd in cards:
		var btn := Button.new()
		btn.text = cd["label"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cid: String = cd["id"]
		btn.pressed.connect(func(): card_clicked.emit(cid))
		card_row.add_child(btn)


func _build_legs_layer() -> void:
	_legs_layer = Control.new()
	_legs_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_legs_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_legs_layer)

	# Dark trenchcoat lining shutter covering the UPPER 52% — LEGS ONLY sees the floor ahead!
	var top_shutter := ColorRect.new()
	top_shutter.color = Color(0.10, 0.07, 0.04, 0.96)
	top_shutter.anchor_left = 0.0
	top_shutter.anchor_top = 0.0
	top_shutter.anchor_right = 1.0
	top_shutter.anchor_bottom = 0.52
	top_shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legs_layer.add_child(top_shutter)

	for sx in [[0.0, 0.14], [0.86, 1.0]]:
		var side_s := ColorRect.new()
		side_s.color = Color(0.10, 0.07, 0.04, 0.92)
		side_s.anchor_left = sx[0]
		side_s.anchor_right = sx[1]
		side_s.anchor_top = 0.52
		side_s.anchor_bottom = 1.0
		side_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_legs_layer.add_child(side_s)

	# Inside the dark coat lining: EXCLUSIVE GIANT BALANCE GAUGE + STANCE + FLOOR HAZARD!
	var center := CenterContainer.new()
	center.anchor_left = 0.15
	center.anchor_right = 0.85
	center.anchor_top = 0.04
	center.anchor_bottom = 0.48
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legs_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	panel.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.10, 0.15, 0.94), Color(0.95, 0.72, 0.25), 10))
	center.add_child(panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	panel.add_child(lv)

	var lt := Label.new()
	lt.text = "🦵 [하단 · 다리 1인칭] 코트 속 — 발밑 & 균형 전담"
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lt.add_theme_font_size_override("font_size", 16)
	lt.add_theme_color_override("font_color", Color(1.0, 0.85, 0.38))
	lv.add_child(lt)

	var bal_lbl := Label.new()
	bal_lbl.text = "⚖️ 트렌치코트 균형 게이지 (오직 다리만 보임! Q/E 또는 ←/→)"
	bal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bal_lbl.add_theme_font_size_override("font_size", 13)
	lv.add_child(bal_lbl)

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(420, 24)
	track.color = Color(0.18, 0.22, 0.30)
	lv.add_child(track)

	var mid_mark := ColorRect.new()
	mid_mark.color = Color(0.32, 0.95, 0.60, 0.65)
	mid_mark.position = Vector2(207, 0)
	mid_mark.size = Vector2(6, 24)
	track.add_child(mid_mark)

	_legs_wobble_ptr = ColorRect.new()
	_legs_wobble_ptr.color = Color(1.0, 0.85, 0.25)
	_legs_wobble_ptr.position = Vector2(202, 2)
	_legs_wobble_ptr.size = Vector2(16, 20)
	track.add_child(_legs_wobble_ptr)

	_legs_stance_lbl = Label.new()
	_legs_stance_lbl.text = "📏 현재 키: 보통  |  [Space 꾹] 까치발(높은 선반)  |  [C/Ctrl 꾹] 쪼그리기(낮은 선반)"
	_legs_stance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legs_stance_lbl.add_theme_font_size_override("font_size", 12)
	_legs_stance_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0))
	lv.add_child(_legs_stance_lbl)

	_legs_hazard_lbl = Label.new()
	_legs_hazard_lbl.text = "👟 발밑 안전 — 머리 외계인의 방향 지시를 들으세요!"
	_legs_hazard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legs_hazard_lbl.add_theme_font_size_override("font_size", 13)
	_legs_hazard_lbl.add_theme_color_override("font_color", Color(0.65, 0.96, 0.72))
	lv.add_child(_legs_hazard_lbl)


func _build_shared_overlays() -> void:
	# Top-center solo role-switch banner (only shown in Solo mode)
	_solo_strip = Label.new()
	_solo_strip.anchor_left = 0.25
	_solo_strip.anchor_right = 0.75
	_solo_strip.offset_top = 4
	_solo_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_solo_strip.add_theme_font_size_override("font_size", 12)
	_solo_strip.add_theme_color_override("font_color", Color(0.82, 0.92, 1.0))
	_root.add_child(_solo_strip)

	# Bottom-center toast + prompt
	var bvbox := VBoxContainer.new()
	bvbox.anchor_left = 0.12
	bvbox.anchor_right = 0.88
	bvbox.anchor_top = 1.0
	bvbox.anchor_bottom = 1.0
	bvbox.offset_top = -100
	bvbox.offset_bottom = -10
	bvbox.alignment = BoxContainer.ALIGNMENT_END
	bvbox.add_theme_constant_override("separation", 5)
	bvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bvbox)

	_speech_panel = PanelContainer.new()
	_speech_panel.visible = false
	_speech_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speech_panel.add_theme_stylebox_override("panel", _box_style(Color(0.09, 0.20, 0.14, 0.94), Color(0.38, 0.92, 0.52)))
	bvbox.add_child(_speech_panel)

	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", 14)
	_speech_label.add_theme_color_override("font_color", Color(0.88, 1.0, 0.88))
	_speech_panel.add_child(_speech_label)

	var pp := PanelContainer.new()
	pp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pp.add_theme_stylebox_override("panel", _box_style(Color(0.07, 0.10, 0.16, 0.88), Color(0.42, 0.52, 0.66)))
	bvbox.add_child(pp)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	pp.add_child(_prompt_label)


func _build_end_modal() -> void:
	_end_panel = CenterContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(460, 0)
	modal.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.11, 0.17, 0.96), Color(0.38, 0.92, 0.58), 12))
	_end_panel.add_child(modal)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	modal.add_child(mv)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 24)
	mv.add_child(_end_title)

	_end_desc = Label.new()
	_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_desc.add_theme_font_size_override("font_size", 14)
	mv.add_child(_end_desc)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	mv.add_child(hbox)

	var btn_retry := Button.new()
	btn_retry.text = "다시 잠입하기"
	btn_retry.custom_minimum_size = Vector2(150, 40)
	btn_retry.pressed.connect(func(): restart_requested.emit())
	hbox.add_child(btn_retry)

	var btn_lobby := Button.new()
	btn_lobby.text = "로비로 돌아가기"
	btn_lobby.custom_minimum_size = Vector2(150, 40)
	btn_lobby.pressed.connect(func(): lobby_requested.emit())
	hbox.add_child(btn_lobby)


func _process(delta: float) -> void:
	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_panel.visible = false


func show_speech(text: String, duration: float = 3.6) -> void:
	_speech_label.text = "👽 %s" % text
	_speech_panel.visible = true
	_speech_timer = duration


func update_role_hud(state: Dictionary) -> void:
	var role: int = state["role"]
	_head_layer.visible = (role == NetworkManager.Role.HEAD)
	_arms_layer.visible = (role == NetworkManager.Role.ARMS)
	_legs_layer.visible = (role == NetworkManager.Role.LEGS)

	if NetworkManager.is_solo:
		var strict_str := "엄격 체험(해당 부위만 조작)" if NetworkManager.solo_strict_controls else "편의 테스트(WASD 공용 이동)"
		_solo_strip.text = "[1] 머리 · [2] 양팔 · [3] 다리 1인칭 전환  |  [Tab] %s  |  [Esc] 로비" % strict_str
		_solo_strip.visible = true
	else:
		_solo_strip.visible = false

	_prompt_label.text = state["prompt"]

	if role == NetworkManager.Role.HEAD:
		_head_list_lbl.text = state["shopping_text"]
		_head_clerk_lbl.text = state["clerk_text"]
		var susp: float = state["suspicion"]
		_head_susp_bar.value = clampf(susp, 0.0, 100.0)
		_head_susp_lbl.text = "👀 경비원 의심도: %d%%" % int(round(susp))
		_head_susp_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35) if susp > 65.0 else Color(0.80, 0.96, 0.84))

		var slip: float = state["mustache_slip"]
		if slip > 0.45:
			_head_mustache_lbl.text = "🚨 가짜 콧수염이 흘러내립니다!! [E]로 고쳐 붙이세요!"
			_head_mustache_lbl.add_theme_color_override("font_color", Color(1.0, 0.40, 0.32))
		else:
			_head_mustache_lbl.text = "🥸 가짜 콧수염: 정상 부착 (%d%% 안정)" % int(round((1.0 - slip) * 100.0))
			_head_mustache_lbl.add_theme_color_override("font_color", Color(0.75, 0.95, 0.80))

	elif role == NetworkManager.Role.ARMS:
		_arms_feel_lbl.text = state["arms_feel_text"]
		var tucked: bool = state["arms_tucked"]
		if tucked:
			_arms_status_lbl.text = "🧥 차렷 자세! 초록 손 숨김 완료 (안전)"
			_arms_status_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
		else:
			_arms_status_lbl.text = "👐 초록 손 노출 중! (경비원 앞에서는 [Shift] 꾹 눌러 숨기세요!)"
			_arms_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))

	elif role == NetworkManager.Role.LEGS:
		var wob: float = state["wobble"]
		var px: float = clampf((wob + 1.0) * 0.5, 0.0, 1.0) * (420.0 - 16.0)
		_legs_wobble_ptr.position.x = px
		_legs_wobble_ptr.color = Color(1.0, 0.28, 0.25) if absf(wob) > 0.62 else Color(1.0, 0.86, 0.28)
		var st_name: String = "⬆ 까치발 (높은 선반 닿음 · 균형 불안정!)" if state["stance"] == "high" else ("⬇ 쪼그리기 (낮은 선반 닿음)" if state["stance"] == "low" else "보통 키 ([Space] 까치발 / [C·Ctrl] 쪼그리기)")
		_legs_stance_lbl.text = "📏 현재 키: %s" % st_name
		_legs_hazard_lbl.text = state["legs_hazard_text"]


func show_end_screen(victory: bool, elapsed_sec: float) -> void:
	_end_panel.visible = true
	if victory:
		_end_title.text = "🎉 완벽한 지구인 위장 성공!"
		_end_title.add_theme_color_override("font_color", Color(0.42, 1.0, 0.65))
		_end_desc.text = "3명의 감각을 완벽히 합쳐 동네 마트 잠입에 성공했습니다!\n(소요 시간: %.1f초)" % elapsed_sec
	else:
		_end_title.text = "🚨 정체 발각! 외계인이다!!"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.40, 0.35))
		_end_desc.text = "경비원이 코트 속 외계인 3마리를 눈치챘습니다!\n머리(콧수염·인사) · 양팔(차렷·진짜 판별) · 다리(균형·함정)의 호흡을 맞춰보세요."


func hide_end_screen() -> void:
	_end_panel.visible = false
