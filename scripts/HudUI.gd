extends CanvasLayer

## Stylized Role-Asymmetric 1st-Person HUD with Generated Coat-Lining & Illustrated Pocket Cards!
## - HEAD [1]: Shopping Checklist, Clerk Request, Suspicion Bar, Mustache Stability.
## - ARMS [2]: Textured coat-lapel framing, Tactile Sensor Pill, Illustrated 3-Card Pocket Deck (Cash / Human ID / UFO Permit!).
## - LEGS [3]: Textured plaid inner trenchcoat lining covering upper 50% + Exclusive Giant Balance Gauge, Stance, Floor Hazard Radar.

signal restart_requested
signal lobby_requested
signal card_clicked(card_id: String)

var _root: Control
var _head_layer: Control
var _arms_layer: Control
var _legs_layer: Control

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


func _box_style(bg: Color, border: Color, radius: int = 10, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_lining_rect(al: float, at: float, ar: float, ab: float, tint: Color) -> Control:
	var tex: Texture2D = VisualAssets.get_texture("res://assets/textures/trenchcoat_lining.png")
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.stretch_mode = TextureRect.STRETCH_TILE
		tr.modulate = tint
		tr.anchor_left = al
		tr.anchor_top = at
		tr.anchor_right = ar
		tr.anchor_bottom = ab
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var cr := ColorRect.new()
	cr.color = Color(0.11, 0.08, 0.05, 0.94)
	cr.anchor_left = al
	cr.anchor_top = at
	cr.anchor_right = ar
	cr.anchor_bottom = ab
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr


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

	var lp := PanelContainer.new()
	lp.position = Vector2(16, 26)
	lp.custom_minimum_size = Vector2(330, 0)
	lp.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.12, 0.19, 0.90), Color(0.32, 0.86, 0.58)))
	_head_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)

	var ht := Label.new()
	ht.text = "🎩 [상단 · 머리 1인칭] 시야 · 청각 · 입"
	ht.add_theme_font_size_override("font_size", 15)
	ht.add_theme_color_override("font_color", Color(0.55, 1.0, 0.74))
	lv.add_child(ht)

	_head_list_lbl = Label.new()
	_head_list_lbl.add_theme_font_size_override("font_size", 13)
	_head_list_lbl.add_theme_color_override("font_color", Color(0.93, 0.96, 0.99))
	lv.add_child(_head_list_lbl)

	_head_clerk_lbl = Label.new()
	_head_clerk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head_clerk_lbl.add_theme_font_size_override("font_size", 13)
	_head_clerk_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44))
	lv.add_child(_head_clerk_lbl)

	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -325
	rp.offset_top = 26
	rp.offset_right = -16
	rp.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.12, 0.19, 0.90), Color(0.92, 0.65, 0.24)))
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
	_head_susp_bar.custom_minimum_size = Vector2(280, 16)
	rv.add_child(_head_susp_bar)

	_head_mustache_lbl = Label.new()
	_head_mustache_lbl.text = "🥸 가짜 콧수염: 정상 부착"
	_head_mustache_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(_head_mustache_lbl)

	var blind_note := Label.new()
	blind_note.text = "맹점: 균형·발밑 함정·물건 진짜 여부·주머니 카드는 안 보입니다!"
	blind_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blind_note.add_theme_font_size_override("font_size", 11)
	blind_note.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
	rv.add_child(blind_note)


func _build_arms_layer() -> void:
	_arms_layer = Control.new()
	_arms_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arms_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_arms_layer)

	# Textured trenchcoat lapel vignette around chest/sleeve opening!
	var lapel_tint := Color(0.68, 0.62, 0.56, 0.94)
	_arms_layer.add_child(_make_lining_rect(0.0, 0.0, 1.0, 0.13, lapel_tint))
	_arms_layer.add_child(_make_lining_rect(0.0, 0.13, 0.09, 1.0, lapel_tint))
	_arms_layer.add_child(_make_lining_rect(0.91, 0.13, 1.0, 1.0, lapel_tint))

	# Top-left: Tactile Feel Sensor (ARMS ONLY!)
	var lp := PanelContainer.new()
	lp.position = Vector2(18, 24)
	lp.custom_minimum_size = Vector2(380, 0)
	lp.add_theme_stylebox_override("panel", _box_style(Color(0.07, 0.13, 0.11, 0.94), Color(0.42, 0.94, 0.48)))
	_arms_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 5)
	lp.add_child(lv)

	var at := Label.new()
	at.text = "💪 [중앙 · 양팔 1인칭] 손끝 촉감 판별 · 주머니 · 균형 보조"
	at.add_theme_font_size_override("font_size", 14)
	at.add_theme_color_override("font_color", Color(0.60, 1.0, 0.54))
	lv.add_child(at)

	_arms_feel_lbl = Label.new()
	_arms_feel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_feel_lbl.add_theme_font_size_override("font_size", 14)
	_arms_feel_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.58))
	lv.add_child(_arms_feel_lbl)

	# Top-right: Hand Exposure & Balance Assist
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -335
	rp.offset_top = 24
	rp.offset_right = -18
	rp.add_theme_stylebox_override("panel", _box_style(Color(0.07, 0.13, 0.14, 0.94), Color(0.36, 0.78, 0.94)))
	_arms_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rp.add_child(rv)

	_arms_status_lbl = Label.new()
	_arms_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_status_lbl.add_theme_font_size_override("font_size", 13)
	rv.add_child(_arms_status_lbl)

	var anote := Label.new()
	anote.text = "맹점: 경비원·점원 대사·균형 게이지 안 보임 | [Q/E] 팔 벌려 균형 보조"
	anote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	anote.add_theme_font_size_override("font_size", 11)
	anote.add_theme_color_override("font_color", Color(0.70, 0.80, 0.88))
	rv.add_child(anote)

	# Bottom-Left: Illustrated Coat Inner Pocket Card Deck!
	var pocket := PanelContainer.new()
	pocket.anchor_top = 1.0
	pocket.anchor_bottom = 1.0
	pocket.offset_left = 18
	pocket.offset_top = -255
	pocket.offset_right = 415
	pocket.offset_bottom = -86
	pocket.add_theme_stylebox_override("panel", _box_style(Color(0.11, 0.09, 0.07, 0.94), Color(0.88, 0.70, 0.34), 10, 10, 8))
	_arms_layer.add_child(pocket)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	pocket.add_child(pv)

	var pt := Label.new()
	pt.text = "🧥 코트 안 주머니 카드 (계산대에서 머리가 부른 카드를 클릭 / Z·X·C!)"
	pt.add_theme_font_size_override("font_size", 12)
	pt.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	pv.add_child(pt)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	pv.add_child(card_row)

	var cards := [
		{"id": "cash", "key": "[Z] 현금", "tex": "res://assets/ui/card_cash.png"},
		{"id": "id", "key": "[X] 신분증", "tex": "res://assets/ui/card_id.png"},
		{"id": "ufo", "key": "[C] UFO면허", "tex": "res://assets/ui/card_ufo.png"},
	]
	for cd in cards:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_constant_override("separation", 3)
		card_row.add_child(slot)

		var tex: Texture2D = VisualAssets.get_texture(cd["tex"])
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(96, 108)
			tr.mouse_filter = Control.MOUSE_FILTER_PASS
			var cid_img: String = cd["id"]
			tr.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					card_clicked.emit(cid_img)
			)
			slot.add_child(tr)

		var btn := Button.new()
		btn.text = cd["key"]
		btn.custom_minimum_size = Vector2(0, 26)
		var cid: String = cd["id"]
		btn.pressed.connect(func(): card_clicked.emit(cid))
		slot.add_child(btn)


func _build_legs_layer() -> void:
	_legs_layer = Control.new()
	_legs_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_legs_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_legs_layer)

	# Textured plaid trenchcoat lining covering upper 50% — LEGS only sees floor under hem!
	var lining_tint := Color(0.62, 0.56, 0.50, 0.98)
	_legs_layer.add_child(_make_lining_rect(0.0, 0.0, 1.0, 0.50, lining_tint))
	_legs_layer.add_child(_make_lining_rect(0.0, 0.50, 0.13, 1.0, lining_tint))
	_legs_layer.add_child(_make_lining_rect(0.87, 0.50, 1.0, 1.0, lining_tint))

	var center := CenterContainer.new()
	center.anchor_left = 0.15
	center.anchor_right = 0.85
	center.anchor_top = 0.05
	center.anchor_bottom = 0.47
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legs_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480, 0)
	panel.add_theme_stylebox_override("panel", _box_style(Color(0.07, 0.09, 0.14, 0.94), Color(0.96, 0.74, 0.24), 12))
	center.add_child(panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	panel.add_child(lv)

	var lt := Label.new()
	lt.text = "🦵 [하단 · 다리 1인칭] 코트 안감 속 — 발밑 시야 & 균형 전담"
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lt.add_theme_font_size_override("font_size", 16)
	lt.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))
	lv.add_child(lt)

	var bal_lbl := Label.new()
	bal_lbl.text = "⚖️ 트렌치코트 균형 게이지 (오직 다리에게만 보임! Q/E 또는 ←/→)"
	bal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bal_lbl.add_theme_font_size_override("font_size", 13)
	lv.add_child(bal_lbl)

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(440, 24)
	track.color = Color(0.16, 0.20, 0.28)
	lv.add_child(track)

	var mid_mark := ColorRect.new()
	mid_mark.color = Color(0.32, 0.96, 0.62, 0.70)
	mid_mark.position = Vector2(217, 0)
	mid_mark.size = Vector2(6, 24)
	track.add_child(mid_mark)

	_legs_wobble_ptr = ColorRect.new()
	_legs_wobble_ptr.color = Color(1.0, 0.85, 0.25)
	_legs_wobble_ptr.position = Vector2(212, 2)
	_legs_wobble_ptr.size = Vector2(16, 20)
	track.add_child(_legs_wobble_ptr)

	_legs_stance_lbl = Label.new()
	_legs_stance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legs_stance_lbl.add_theme_font_size_override("font_size", 12)
	_legs_stance_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0))
	lv.add_child(_legs_stance_lbl)

	_legs_hazard_lbl = Label.new()
	_legs_hazard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legs_hazard_lbl.add_theme_font_size_override("font_size", 13)
	_legs_hazard_lbl.add_theme_color_override("font_color", Color(0.65, 0.96, 0.72))
	lv.add_child(_legs_hazard_lbl)


func _build_shared_overlays() -> void:
	_solo_strip = Label.new()
	_solo_strip.anchor_left = 0.20
	_solo_strip.anchor_right = 0.80
	_solo_strip.offset_top = 4
	_solo_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_solo_strip.add_theme_font_size_override("font_size", 12)
	_solo_strip.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	_root.add_child(_solo_strip)

	var bvbox := VBoxContainer.new()
	bvbox.anchor_left = 0.14
	bvbox.anchor_right = 0.86
	bvbox.anchor_top = 1.0
	bvbox.anchor_bottom = 1.0
	bvbox.offset_top = -84
	bvbox.offset_bottom = -8
	bvbox.alignment = BoxContainer.ALIGNMENT_END
	bvbox.add_theme_constant_override("separation", 5)
	bvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bvbox)

	_speech_panel = PanelContainer.new()
	_speech_panel.visible = false
	_speech_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speech_panel.add_theme_stylebox_override("panel", _box_style(Color(0.08, 0.20, 0.14, 0.95), Color(0.38, 0.94, 0.54), 8, 12, 6))
	bvbox.add_child(_speech_panel)

	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", 14)
	_speech_label.add_theme_color_override("font_color", Color(0.88, 1.0, 0.88))
	_speech_panel.add_child(_speech_label)

	var pp := PanelContainer.new()
	pp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pp.add_theme_stylebox_override("panel", _box_style(Color(0.07, 0.10, 0.16, 0.90), Color(0.42, 0.54, 0.68), 8, 12, 6))
	bvbox.add_child(pp)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	pp.add_child(_prompt_label)


func _build_end_modal() -> void:
	_end_panel = CenterContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(470, 0)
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
		_solo_strip.text = "[1] 머리 · [2] 양팔 · [3] 다리 1인칭 전환  |  [Tab] %s  |  [M] 음소거  |  [Esc] 로비" % strict_str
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
			_arms_status_lbl.text = "🧥 차렷 자세! 초록 손 숨김 완료 (경비원 안전)"
			_arms_status_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
		else:
			_arms_status_lbl.text = "👐 초록 손 노출 중! (경비원 앞에서는 [Shift] 꾹 눌러 숨기세요!)"
			_arms_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))

	elif role == NetworkManager.Role.LEGS:
		var wob: float = state["wobble"]
		var px: float = clampf((wob + 1.0) * 0.5, 0.0, 1.0) * (440.0 - 16.0)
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
