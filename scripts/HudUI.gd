extends CanvasLayer

## PEAK & BOMBANANA!-Inspired Tactile Scout-Clipboard & Sticker HUD (ZERO Emojis, 100% SVG Icons!).
## - Top-Center Animated Alien Overlord Decree Broadcast Banner (with Nano Banana 3 Overlord Portrait!)
## - [1] HEAD: Overlord Appearance Clue Sheet (Color/Shape/Size SVGs) + Staff Suspicion + 3 Facial Glitch Fix Buttons (Q/E/F)
## - [2] TORSO: Button-Gap Coat Framing + Overlord Tactile Clue Sheet (Temp/Texture/Weight SVGs) + Live Tactile Scanner & Held Item Card
## - [3] LEGS: Dark Hem Vignette + Overlord Height/Vibration Zone Sheet + Color-Coded Floor Sonar Legend & Stance Badge

signal restart_requested
signal lobby_requested
signal face_fix_clicked(glitch_kind: String)

const COL_PAPER := Color(0.985, 0.953, 0.886, 0.97)
const COL_PAPER_SOFT := Color(0.955, 0.918, 0.835, 0.96)
const COL_INK := Color(0.165, 0.129, 0.106, 1.0)
const COL_INK_SOFT := Color(0.36, 0.30, 0.25, 1.0)
const COL_MUSTARD := Color(0.96, 0.72, 0.16, 1.0)
const COL_CORAL := Color(0.91, 0.33, 0.26, 1.0)
const COL_MINT := Color(0.16, 0.71, 0.51, 1.0)
const COL_SKY := Color(0.20, 0.62, 0.94, 1.0)
const COL_OVERLORD := Color(0.49, 0.30, 0.92, 1.0)

var _root: Control
var _head_layer: Control
var _arms_layer: Control
var _legs_layer: Control

var _solo_bar: PanelContainer
var _solo_strip: Label
var _overlord_banner: PanelContainer
var _overlord_banner_title: Label
var _overlord_banner_body: Label
var _overlord_banner_timer: float = 0.0

var _speech_panel: PanelContainer
var _speech_label: Label
var _speech_timer: float = 0.0
var _prompt_label: Label

# HEAD widgets
var _head_color_icon: TextureRect
var _head_color_lbl: Label
var _head_shape_icon: TextureRect
var _head_shape_lbl: Label
var _head_size_icon: TextureRect
var _head_size_lbl: Label
var _head_step_checks: Array = []
var _head_susp_lbl: Label
var _head_susp_bar: ProgressBar
var _head_watch_lbl: Label
var _head_btn_mustache: Button
var _head_btn_eyes: Button
var _head_btn_mouth: Button

# TORSO widgets
var _arms_temp_icon: TextureRect
var _arms_temp_lbl: Label
var _arms_tex_icon: TextureRect
var _arms_tex_lbl: Label
var _arms_weight_icon: TextureRect
var _arms_weight_lbl: Label
var _arms_step_checks: Array = []
var _arms_scan_title: Label
var _arms_scan_pills: HBoxContainer
var _arms_scan_temp_icon: TextureRect
var _arms_scan_temp_lbl: Label
var _arms_scan_tex_icon: TextureRect
var _arms_scan_tex_lbl: Label
var _arms_scan_weight_icon: TextureRect
var _arms_scan_weight_lbl: Label
var _arms_held_lbl: Label
var _arms_tuck_lbl: Label

# LEGS widgets
var _legs_height_icon: TextureRect
var _legs_height_lbl: Label
var _legs_zone_icon: TextureRect
var _legs_zone_lbl: Label
var _legs_step_checks: Array = []
var _legs_stance_icon: TextureRect
var _legs_stance_lbl: Label
var _legs_sonar_alert_lbl: Label

# End modal
var _end_panel: CenterContainer
var _end_title: Label
var _end_desc: Label


func _ready() -> void:
	_build_ui()
	visible = false


func _card_style(bg: Color = COL_PAPER, border: Color = COL_INK, radius: int = 14, pad_h: int = 14, pad_v: int = 10, border_w: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.165, 0.129, 0.106, 0.42)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(4, 4)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _pill_style(bg: Color, border: Color = COL_INK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


func _style_button(btn: Button, bg: Color, text_col: Color = COL_INK) -> void:
	var n := _card_style(bg, COL_INK, 10, 10, 7, 2)
	var h := _card_style(bg.lightened(0.08), COL_INK, 10, 10, 7, 2)
	var p := _card_style(bg.darkened(0.08), COL_INK, 10, 10, 7, 2)
	p.shadow_offset = Vector2(1, 1)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


func _make_icon(icon_path: String, sz: int = 28) -> TextureRect:
	var tr := TextureRect.new()
	var tex: Texture2D = VisualAssets.get_texture(icon_path)
	if tex != null:
		tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _set_icon(tr: TextureRect, icon_path: String) -> void:
	if tr == null:
		return
	var tex: Texture2D = VisualAssets.get_texture(icon_path)
	if tex != null:
		tr.texture = tex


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
	cr.color = Color(0.11, 0.08, 0.05, 0.92)
	cr.anchor_left = al
	cr.anchor_top = at
	cr.anchor_right = ar
	cr.anchor_bottom = ab
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr


func _build_clipboard_header(parent: VBoxContainer, role_icon: String, badge_col: Color, title_text: String) -> void:
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _pill_style(badge_col, COL_INK))
	parent.add_child(hdr)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	hdr.add_child(hrow)

	hrow.add_child(_make_icon(role_icon, 30))

	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_INK if badge_col != COL_OVERLORD else Color.WHITE)
	hrow.add_child(lbl)

	var ov_thumb := _make_icon("res://assets/ui/overlord_portrait.png", 32)
	hrow.add_child(ov_thumb)


func _build_step_checklist(parent: VBoxContainer) -> Array:
	var checks: Array = []
	var sep := HSeparator.new()
	parent.add_child(sep)

	var steps := [
		{"icon": "res://assets/icons/mission_item.svg", "text": "1. 지령 공물 찾아 벨트에 올리기"},
		{"icon": "res://assets/icons/mission_checkout.svg", "text": "2. 계산대에서 결제 완료하기"},
		{"icon": "res://assets/icons/mission_exit.svg", "text": "3. 정면 자동문으로 무사 탈출"},
	]
	for st in steps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		parent.add_child(row)

		var chk: TextureRect = _make_icon("res://assets/icons/check_todo.svg", 20)
		row.add_child(chk)
		row.add_child(_make_icon(str(st["icon"]), 20))

		var lbl := Label.new()
		lbl.text = str(st["text"])
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", COL_INK)
		row.add_child(lbl)

		checks.append({"chk": chk, "lbl": lbl})
	return checks


func _make_clue_pill(icon_path: String, text_str: String, bg: Color) -> Dictionary:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _pill_style(bg, COL_INK))

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 3)
	box.add_child(v)

	var ic_center := CenterContainer.new()
	v.add_child(ic_center)
	var icon := _make_icon(icon_path, 34)
	ic_center.add_child(icon)

	var lbl := Label.new()
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", COL_INK)
	v.add_child(lbl)

	return {"panel": box, "icon": icon, "lbl": lbl}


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

	# Top-Left: Overlord APPEARANCE Clue Sheet (Color / Shape / Size SVGs)
	var lp := PanelContainer.new()
	lp.position = Vector2(18, 32)
	lp.custom_minimum_size = Vector2(360, 0)
	lp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_head_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	lp.add_child(lv)

	_build_clipboard_header(lv, "res://assets/icons/role_head.svg", COL_MUSTARD, "머리 · 마왕 외형 지령서 (눈)")

	var clue_row := HBoxContainer.new()
	clue_row.add_theme_constant_override("separation", 6)
	lv.add_child(clue_row)

	var c_pill: Dictionary = _make_clue_pill("res://assets/icons/color_badge.svg", "색깔", COL_PAPER_SOFT)
	_head_color_icon = c_pill["icon"]
	_head_color_lbl = c_pill["lbl"]
	clue_row.add_child(c_pill["panel"])

	var s_pill: Dictionary = _make_clue_pill("res://assets/icons/shape_carton.svg", "모양", COL_PAPER_SOFT)
	_head_shape_icon = s_pill["icon"]
	_head_shape_lbl = s_pill["lbl"]
	clue_row.add_child(s_pill["panel"])

	var sz_pill: Dictionary = _make_clue_pill("res://assets/icons/size_large.svg", "크기", COL_PAPER_SOFT)
	_head_size_icon = sz_pill["icon"]
	_head_size_lbl = sz_pill["lbl"]
	clue_row.add_child(sz_pill["panel"])

	var hint := Label.new()
	hint.text = "촉감과 정확한 높이는 모릅니다! 동료와 외형 단서를 맞추세요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", COL_INK_SOFT)
	lv.add_child(hint)

	_head_step_checks = _build_step_checklist(lv)

	# Top-Right: Staff Suspicion + 3 Alien Facial Expression Fix Buttons (Q / E / F)
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -362
	rp.offset_top = 32
	rp.offset_right = -18
	rp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_head_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rp.add_child(rv)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	rv.add_child(srow)
	srow.add_child(_make_icon("res://assets/icons/alert_eye.svg", 24))
	_head_susp_lbl = Label.new()
	_head_susp_lbl.text = "직원 의심도: 0%"
	_head_susp_lbl.add_theme_font_size_override("font_size", 14)
	_head_susp_lbl.add_theme_color_override("font_color", COL_INK)
	srow.add_child(_head_susp_lbl)

	_head_susp_bar = ProgressBar.new()
	_head_susp_bar.min_value = 0
	_head_susp_bar.max_value = 100
	_head_susp_bar.show_percentage = false
	_head_susp_bar.custom_minimum_size = Vector2(310, 18)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.86, 0.81, 0.72)
	bg_sb.border_color = COL_INK
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(8)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = COL_CORAL
	fill_sb.set_corner_radius_all(6)
	_head_susp_bar.add_theme_stylebox_override("background", bg_sb)
	_head_susp_bar.add_theme_stylebox_override("fill", fill_sb)
	rv.add_child(_head_susp_bar)

	_head_watch_lbl = Label.new()
	_head_watch_lbl.text = "표정 관리: 마트 직원과 눈 마주치기 전에 표정을 고치세요!"
	_head_watch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head_watch_lbl.add_theme_font_size_override("font_size", 11)
	_head_watch_lbl.add_theme_color_override("font_color", COL_INK_SOFT)
	rv.add_child(_head_watch_lbl)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	rv.add_child(frow)

	_head_btn_mustache = _make_face_button("res://assets/icons/face_mustache.svg", "[Q] 콧수염", "mustache")
	_head_btn_eyes = _make_face_button("res://assets/icons/face_eyes.svg", "[E] 눈알", "eyes")
	_head_btn_mouth = _make_face_button("res://assets/icons/face_mouth.svg", "[F] 입꼬리", "mouth")
	frow.add_child(_head_btn_mustache)
	frow.add_child(_head_btn_eyes)
	frow.add_child(_head_btn_mouth)


func _make_face_button(icon_path: String, label_text: String, glitch_kind: String) -> Button:
	var b := Button.new()
	b.text = label_text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 44)
	b.expand_icon = true
	var tex: Texture2D = VisualAssets.get_texture(icon_path)
	if tex != null:
		b.icon = tex
	b.add_theme_font_size_override("font_size", 12)
	_style_button(b, COL_PAPER_SOFT, COL_INK)
	var kind_copy: String = glitch_kind
	b.pressed.connect(func(): face_fix_clicked.emit(kind_copy))
	return b


func _build_arms_layer() -> void:
	_arms_layer = Control.new()
	_arms_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arms_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_arms_layer)

	# Cozy Trenchcoat Button-Gap Lapel Framing (leaves clear central gap to inspect shelves & grab items!)
	var lapel_tint := Color(0.70, 0.63, 0.55, 0.94)
	_arms_layer.add_child(_make_lining_rect(0.0, 0.0, 1.0, 0.11, lapel_tint))
	_arms_layer.add_child(_make_lining_rect(0.0, 0.11, 0.08, 1.0, lapel_tint))
	_arms_layer.add_child(_make_lining_rect(0.92, 0.11, 1.0, 1.0, lapel_tint))

	# Top-Left: Overlord TACTILE Clue Sheet (Temperature / Texture / Weight SVGs)
	var lp := PanelContainer.new()
	lp.position = Vector2(18, 32)
	lp.custom_minimum_size = Vector2(360, 0)
	lp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_arms_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	lp.add_child(lv)

	_build_clipboard_header(lv, "res://assets/icons/role_torso.svg", COL_MINT, "몸통 · 마왕 촉감 지령서 (양팔)")

	var clue_row := HBoxContainer.new()
	clue_row.add_theme_constant_override("separation", 6)
	lv.add_child(clue_row)

	var t_pill: Dictionary = _make_clue_pill("res://assets/icons/feel_cold.svg", "온도", COL_PAPER_SOFT)
	_arms_temp_icon = t_pill["icon"]
	_arms_temp_lbl = t_pill["lbl"]
	clue_row.add_child(t_pill["panel"])

	var tx_pill: Dictionary = _make_clue_pill("res://assets/icons/feel_stiff.svg", "질감", COL_PAPER_SOFT)
	_arms_tex_icon = tx_pill["icon"]
	_arms_tex_lbl = tx_pill["lbl"]
	clue_row.add_child(tx_pill["panel"])

	var w_pill: Dictionary = _make_clue_pill("res://assets/icons/feel_heavy.svg", "무게", COL_PAPER_SOFT)
	_arms_weight_icon = w_pill["icon"]
	_arms_weight_lbl = w_pill["lbl"]
	clue_row.add_child(w_pill["panel"])

	var hint := Label.new()
	hint.text = "원하는 색·모양·위치는 모릅니다! 만져본 촉감을 동료와 대조하세요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", COL_INK_SOFT)
	lv.add_child(hint)

	_arms_step_checks = _build_step_checklist(lv)

	# Top-Right: Live Tactile Sensor + Held Item + Tuck Status Card
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -376
	rp.offset_top = 32
	rp.offset_right = -18
	rp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_arms_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 7)
	rp.add_child(rv)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	rv.add_child(hrow)
	hrow.add_child(_make_icon("res://assets/icons/hand_grab.svg", 26))
	_arms_scan_title = Label.new()
	_arms_scan_title.text = "양팔 촉감 스캔: 선반 물건에 가까이 가세요"
	_arms_scan_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_scan_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arms_scan_title.add_theme_font_size_override("font_size", 13)
	_arms_scan_title.add_theme_color_override("font_color", COL_INK)
	hrow.add_child(_arms_scan_title)

	_arms_scan_pills = HBoxContainer.new()
	_arms_scan_pills.add_theme_constant_override("separation", 6)
	_arms_scan_pills.visible = false
	rv.add_child(_arms_scan_pills)

	var sp1: Dictionary = _make_clue_pill("res://assets/icons/feel_cold.svg", "온도", Color(0.92, 0.98, 1.0))
	_arms_scan_temp_icon = sp1["icon"]
	_arms_scan_temp_lbl = sp1["lbl"]
	_arms_scan_pills.add_child(sp1["panel"])

	var sp2: Dictionary = _make_clue_pill("res://assets/icons/feel_stiff.svg", "질감", Color(0.92, 0.98, 1.0))
	_arms_scan_tex_icon = sp2["icon"]
	_arms_scan_tex_lbl = sp2["lbl"]
	_arms_scan_pills.add_child(sp2["panel"])

	var sp3: Dictionary = _make_clue_pill("res://assets/icons/feel_heavy.svg", "무게", Color(0.92, 0.98, 1.0))
	_arms_scan_weight_icon = sp3["icon"]
	_arms_scan_weight_lbl = sp3["lbl"]
	_arms_scan_pills.add_child(sp3["panel"])

	_arms_held_lbl = Label.new()
	_arms_held_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_held_lbl.add_theme_font_size_override("font_size", 12)
	_arms_held_lbl.add_theme_color_override("font_color", COL_OVERLORD)
	rv.add_child(_arms_held_lbl)

	_arms_tuck_lbl = Label.new()
	_arms_tuck_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_tuck_lbl.add_theme_font_size_override("font_size", 11)
	_arms_tuck_lbl.add_theme_color_override("font_color", COL_INK_SOFT)
	rv.add_child(_arms_tuck_lbl)


func _build_legs_layer() -> void:
	_legs_layer = Control.new()
	_legs_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_legs_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_legs_layer)

	# Subtle dark stitched coat hem vignette around outer edge (full screen stays open for Layer-2 Sonar!)
	var hem_tint := Color(0.24, 0.20, 0.28, 0.94)
	_legs_layer.add_child(_make_lining_rect(0.0, 0.0, 1.0, 0.06, hem_tint))
	_legs_layer.add_child(_make_lining_rect(0.0, 0.06, 0.04, 1.0, hem_tint))
	_legs_layer.add_child(_make_lining_rect(0.96, 0.06, 1.0, 1.0, hem_tint))

	# Top-Left: Overlord HEIGHT & VIBRATION ZONE Clue Sheet
	var lp := PanelContainer.new()
	lp.position = Vector2(18, 32)
	lp.custom_minimum_size = Vector2(360, 0)
	lp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_legs_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	lp.add_child(lv)

	_build_clipboard_header(lv, "res://assets/icons/role_legs.svg", COL_SKY, "다리 · 마왕 구역/높이 지령서 (암흑)")

	var clue_row := HBoxContainer.new()
	clue_row.add_theme_constant_override("separation", 6)
	lv.add_child(clue_row)

	var h_pill: Dictionary = _make_clue_pill("res://assets/icons/height_high.svg", "목표 높이", COL_PAPER_SOFT)
	_legs_height_icon = h_pill["icon"]
	_legs_height_lbl = h_pill["lbl"]
	clue_row.add_child(h_pill["panel"])

	var z_pill: Dictionary = _make_clue_pill("res://assets/icons/sonar_wave.svg", "진동 구역", COL_PAPER_SOFT)
	_legs_zone_icon = z_pill["icon"]
	_legs_zone_lbl = z_pill["lbl"]
	clue_row.add_child(z_pill["panel"])

	var blind_row := HBoxContainer.new()
	blind_row.add_theme_constant_override("separation", 7)
	lv.add_child(blind_row)
	blind_row.add_child(_make_icon("res://assets/icons/sense_blind.svg", 24))
	var bnote := Label.new()
	bnote.text = "시야 완전 차단! 바닥 진동 파동과 동료 목소리로만 이동하세요."
	bnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bnote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bnote.add_theme_font_size_override("font_size", 11)
	bnote.add_theme_color_override("font_color", COL_INK_SOFT)
	blind_row.add_child(bnote)

	_legs_step_checks = _build_step_checklist(lv)

	# Top-Right: Floor Vibration Sonar Legend + Current Stance + Staff Footstep Vibration Alert
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -356
	rp.offset_top = 32
	rp.offset_right = -18
	rp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_legs_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rp.add_child(rv)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	rv.add_child(srow)
	_legs_stance_icon = _make_icon("res://assets/icons/height_mid.svg", 28)
	srow.add_child(_legs_stance_icon)
	_legs_stance_lbl = Label.new()
	_legs_stance_lbl.text = "현재 키: 보통 자세"
	_legs_stance_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_legs_stance_lbl.add_theme_font_size_override("font_size", 14)
	_legs_stance_lbl.add_theme_color_override("font_color", COL_INK)
	srow.add_child(_legs_stance_lbl)

	_legs_sonar_alert_lbl = Label.new()
	_legs_sonar_alert_lbl.text = "바닥 진동: 주변 안전"
	_legs_sonar_alert_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legs_sonar_alert_lbl.add_theme_font_size_override("font_size", 12)
	_legs_sonar_alert_lbl.add_theme_color_override("font_color", COL_MINT)
	rv.add_child(_legs_sonar_alert_lbl)

	rv.add_child(HSeparator.new())

	var leg_title := Label.new()
	leg_title.text = "바닥 진동 소나 색상 안내"
	leg_title.add_theme_font_size_override("font_size", 12)
	leg_title.add_theme_color_override("font_color", COL_INK)
	rv.add_child(leg_title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(grid)

	var legend_items := [
		{"col": Color(0.24, 0.74, 1.0), "txt": "파랑: 냉장고(높은 칸)"},
		{"col": Color(0.20, 0.92, 0.74), "txt": "청록: 중앙 선반(중간)"},
		{"col": Color(0.74, 0.44, 1.0), "txt": "보라: 음료 선반(낮은)"},
		{"col": Color(1.0, 0.84, 0.24), "txt": "노랑: 계산대 벨트"},
		{"col": Color(0.26, 0.96, 0.56), "txt": "초록: 자동문 출구"},
		{"col": Color(1.0, 0.30, 0.26), "txt": "빨강: 마트 직원 발소리"},
	]
	for li in legend_items:
		var item_row := HBoxContainer.new()
		item_row.add_theme_constant_override("separation", 6)
		var dot := ColorRect.new()
		dot.color = li["col"]
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item_row.add_child(dot)
		var ll := Label.new()
		ll.text = str(li["txt"])
		ll.add_theme_font_size_override("font_size", 11)
		ll.add_theme_color_override("font_color", COL_INK)
		item_row.add_child(ll)
		grid.add_child(item_row)


func _build_shared_overlays() -> void:
	# Top solo switch bar
	_solo_bar = PanelContainer.new()
	_solo_bar.anchor_left = 0.22
	_solo_bar.anchor_right = 0.78
	_solo_bar.offset_top = 4
	_solo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_solo_bar.add_theme_stylebox_override("panel", _pill_style(Color(0.165, 0.129, 0.106, 0.86), COL_MUSTARD))
	_root.add_child(_solo_bar)

	_solo_strip = Label.new()
	_solo_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_solo_strip.add_theme_font_size_override("font_size", 11)
	_solo_strip.add_theme_color_override("font_color", COL_PAPER)
	_solo_bar.add_child(_solo_strip)

	# Top-Center Alien Overlord Decree Broadcast Banner!
	var banner_wrap := CenterContainer.new()
	banner_wrap.anchor_left = 0.20
	banner_wrap.anchor_right = 0.80
	banner_wrap.offset_top = 40
	banner_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(banner_wrap)

	_overlord_banner = PanelContainer.new()
	_overlord_banner.visible = false
	_overlord_banner.custom_minimum_size = Vector2(540, 0)
	_overlord_banner.add_theme_stylebox_override("panel", _card_style(Color(0.24, 0.14, 0.42, 0.97), COL_MUSTARD, 16, 14, 10, 3))
	banner_wrap.add_child(_overlord_banner)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	_overlord_banner.add_child(bh)

	bh.add_child(_make_icon("res://assets/ui/overlord_portrait.png", 64))

	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 3)
	bh.add_child(bv)

	var btitle_row := HBoxContainer.new()
	btitle_row.add_theme_constant_override("separation", 6)
	bv.add_child(btitle_row)
	btitle_row.add_child(_make_icon("res://assets/icons/crown_overlord.svg", 22))
	_overlord_banner_title = Label.new()
	_overlord_banner_title.text = "외계인 마왕 조르곤의 특급 지령!"
	_overlord_banner_title.add_theme_font_size_override("font_size", 15)
	_overlord_banner_title.add_theme_color_override("font_color", COL_MUSTARD)
	btitle_row.add_child(_overlord_banner_title)

	_overlord_banner_body = Label.new()
	_overlord_banner_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlord_banner_body.add_theme_font_size_override("font_size", 13)
	_overlord_banner_body.add_theme_color_override("font_color", COL_PAPER)
	bv.add_child(_overlord_banner_body)

	# Bottom Speech Toast + Controls Strip
	var bvbox := VBoxContainer.new()
	bvbox.anchor_left = 0.12
	bvbox.anchor_right = 0.88
	bvbox.anchor_top = 1.0
	bvbox.anchor_bottom = 1.0
	bvbox.offset_top = -94
	bvbox.offset_bottom = -10
	bvbox.alignment = BoxContainer.ALIGNMENT_END
	bvbox.add_theme_constant_override("separation", 6)
	bvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bvbox)

	_speech_panel = PanelContainer.new()
	_speech_panel.visible = false
	_speech_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speech_panel.add_theme_stylebox_override("panel", _card_style(COL_MUSTARD, COL_INK, 12, 14, 7, 3))
	bvbox.add_child(_speech_panel)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	_speech_panel.add_child(srow)
	srow.add_child(_make_icon("res://assets/icons/crown_overlord.svg", 20))
	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", 13)
	_speech_label.add_theme_color_override("font_color", COL_INK)
	srow.add_child(_speech_label)

	var pp := PanelContainer.new()
	pp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK, 10, 14, 6, 2))
	bvbox.add_child(pp)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 12)
	_prompt_label.add_theme_color_override("font_color", COL_INK)
	pp.add_child(_prompt_label)


func _build_end_modal() -> void:
	_end_panel = CenterContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(500, 0)
	modal.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK, 18, 24, 20, 4))
	_end_panel.add_child(modal)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	modal.add_child(mv)

	var top_ic := CenterContainer.new()
	mv.add_child(top_ic)
	top_ic.add_child(_make_icon("res://assets/ui/overlord_portrait.png", 92))

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 24)
	_end_title.add_theme_color_override("font_color", COL_INK)
	mv.add_child(_end_title)

	_end_desc = Label.new()
	_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_desc.add_theme_font_size_override("font_size", 14)
	_end_desc.add_theme_color_override("font_color", COL_INK_SOFT)
	mv.add_child(_end_desc)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	mv.add_child(hbox)

	var btn_retry := Button.new()
	btn_retry.text = "새 지령으로 다시 잠입!"
	btn_retry.custom_minimum_size = Vector2(185, 44)
	_style_button(btn_retry, COL_MINT, Color.WHITE)
	btn_retry.pressed.connect(func(): restart_requested.emit())
	hbox.add_child(btn_retry)

	var btn_lobby := Button.new()
	btn_lobby.text = "로비로 돌아가기"
	btn_lobby.custom_minimum_size = Vector2(150, 44)
	_style_button(btn_lobby, COL_MUSTARD, COL_INK)
	btn_lobby.pressed.connect(func(): lobby_requested.emit())
	hbox.add_child(btn_lobby)


func _process(delta: float) -> void:
	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_panel.visible = false
	if _overlord_banner_timer > 0.0:
		_overlord_banner_timer -= delta
		if _overlord_banner_timer <= 0.0:
			_overlord_banner.visible = false


func show_speech(text: String, duration: float = 3.6) -> void:
	_speech_label.text = text
	_speech_panel.visible = true
	_speech_timer = duration


func show_overlord_banner(title_text: String, body_text: String, duration: float = 5.0) -> void:
	_overlord_banner_title.text = title_text
	_overlord_banner_body.text = body_text
	_overlord_banner.visible = true
	_overlord_banner_timer = duration


func _update_checklist_rows(rows: Array, on_belt: bool, paid: bool) -> void:
	var done_flags: Array = [on_belt or paid, paid, false]
	for i in range(mini(rows.size(), done_flags.size())):
		var r: Dictionary = rows[i]
		var is_done: bool = bool(done_flags[i])
		var chk: TextureRect = r["chk"]
		var lbl: Label = r["lbl"]
		_set_icon(chk, "res://assets/icons/check_done.svg" if is_done else "res://assets/icons/check_todo.svg")
		lbl.add_theme_color_override("font_color", COL_MINT.darkened(0.25) if is_done else COL_INK)


func _shape_icon_path(shape_key: String) -> String:
	if shape_key == "flatbox":
		return "res://assets/icons/shape_flatbox.svg"
	if shape_key == "can":
		return "res://assets/icons/shape_can.svg"
	return "res://assets/icons/shape_carton.svg"


func _size_icon_path(size_key: String) -> String:
	if size_key == "small":
		return "res://assets/icons/size_small.svg"
	if size_key == "medium":
		return "res://assets/icons/size_medium.svg"
	return "res://assets/icons/size_large.svg"


func _height_icon_path(tier: String) -> String:
	if tier == "high":
		return "res://assets/icons/height_high.svg"
	if tier == "low":
		return "res://assets/icons/height_low.svg"
	return "res://assets/icons/height_mid.svg"


func _height_korean(tier: String) -> String:
	if tier == "high":
		return "높은 선반 (까치발)"
	if tier == "low":
		return "낮은 선반 (쪼그리기)"
	return "중간 선반 (보통 키)"


func update_role_hud(state: Dictionary) -> void:
	var role: int = int(state["role"])
	var target: Dictionary = state["target_spec"]
	var item_on_belt: bool = bool(state["item_on_belt"])
	var paid: bool = bool(state["paid"])

	_head_layer.visible = (role == NetworkManager.Role.HEAD)
	_arms_layer.visible = (role == NetworkManager.Role.ARMS)
	_legs_layer.visible = (role == NetworkManager.Role.LEGS)

	if NetworkManager.is_solo:
		var strict_str: String = "엄격 1인칭(해당 부위만 조작)" if NetworkManager.solo_strict_controls else "편의 테스트(WASD 공용 이동)"
		_solo_strip.text = "[1] 머리  [2] 몸통  [3] 다리 전환  |  [Tab] %s  |  [M] 음소거  |  [Esc] 로비" % strict_str
		_solo_bar.visible = true
	else:
		_solo_bar.visible = false

	_prompt_label.text = str(state["prompt"])

	if role == NetworkManager.Role.HEAD:
		var col_tint: Color = target.get("color_tint", COL_SKY)
		_head_color_icon.modulate = col_tint
		_head_color_lbl.text = "색깔: %s" % str(target.get("color_label", "파란색"))
		_set_icon(_head_shape_icon, _shape_icon_path(str(target.get("shape_key", "carton"))))
		_head_shape_lbl.text = "모양: %s" % str(target.get("shape_label", "직육면체 팩"))
		_set_icon(_head_size_icon, _size_icon_path(str(target.get("size_key", "large"))))
		_head_size_lbl.text = "크기: %s" % str(target.get("size_label", "큰 크기"))
		_update_checklist_rows(_head_step_checks, item_on_belt, paid)

		var susp: float = float(state["suspicion"])
		_head_susp_bar.value = clampf(susp, 0.0, 100.0)
		_head_susp_lbl.text = "직원 의심도: %d%%" % int(round(susp))
		_head_susp_lbl.add_theme_color_override("font_color", COL_CORAL if susp > 60.0 else COL_INK)

		var watched: bool = bool(state["staff_watching"])
		var m_g: float = float(state["mustache_glitch"])
		var e_g: float = float(state["eye_glitch"])
		var mo_g: float = float(state["mouth_glitch"])
		var any_glitch: bool = (m_g > 0.30 or e_g > 0.30 or mo_g > 0.30)

		if watched and any_glitch:
			_head_watch_lbl.text = "경고! 마트 직원이 쳐다보고 있습니다!! 빨간 표정을 즉시 고치세요!"
			_head_watch_lbl.add_theme_color_override("font_color", COL_CORAL)
		elif watched:
			_head_watch_lbl.text = "마트 직원이 지켜보는 중 — 표정 완벽 유지 중!"
			_head_watch_lbl.add_theme_color_override("font_color", COL_MINT.darkened(0.2))
		else:
			_head_watch_lbl.text = "표정 점검: 이상이 생기면 [Q / E / F] 또는 버튼을 눌러 바로잡으세요."
			_head_watch_lbl.add_theme_color_override("font_color", COL_INK_SOFT)

		_style_button(_head_btn_mustache, COL_CORAL if m_g > 0.30 else COL_MINT.lightened(0.45), Color.WHITE if m_g > 0.30 else COL_INK)
		_style_button(_head_btn_eyes, COL_CORAL if e_g > 0.30 else COL_MINT.lightened(0.45), Color.WHITE if e_g > 0.30 else COL_INK)
		_style_button(_head_btn_mouth, COL_CORAL if mo_g > 0.30 else COL_MINT.lightened(0.45), Color.WHITE if mo_g > 0.30 else COL_INK)

	elif role == NetworkManager.Role.ARMS:
		var t_key: String = str(target.get("temp_key", "cold"))
		var tx_key: String = str(target.get("texture_key", "stiff"))
		var w_key: String = str(target.get("weight_key", "heavy"))
		_set_icon(_arms_temp_icon, "res://assets/icons/feel_cold.svg" if t_key == "cold" else "res://assets/icons/feel_warm.svg")
		_arms_temp_lbl.text = "온도: %s" % ("차가움" if t_key == "cold" else "따뜻함")
		_set_icon(_arms_tex_icon, "res://assets/icons/feel_stiff.svg" if tx_key == "stiff" else "res://assets/icons/feel_smooth.svg")
		_arms_tex_lbl.text = "질감: %s" % ("빳빳함" if tx_key == "stiff" else "매끄러움")
		_set_icon(_arms_weight_icon, "res://assets/icons/feel_heavy.svg" if w_key == "heavy" else "res://assets/icons/feel_light.svg")
		_arms_weight_lbl.text = "무게: %s" % ("묵직함" if w_key == "heavy" else "가벼움")
		_update_checklist_rows(_arms_step_checks, item_on_belt, paid)

		var scan: Dictionary = state["tactile_scan"]
		var scan_mode: String = str(scan.get("mode", "empty"))
		_arms_scan_title.text = str(scan.get("title", "양팔 촉감 스캔"))
		if scan_mode == "feel":
			_arms_scan_pills.visible = true
			var st: String = str(scan.get("temp_key", "cold"))
			var stx: String = str(scan.get("texture_key", "stiff"))
			var sw: String = str(scan.get("weight_key", "heavy"))
			_set_icon(_arms_scan_temp_icon, "res://assets/icons/feel_cold.svg" if st == "cold" else "res://assets/icons/feel_warm.svg")
			_arms_scan_temp_lbl.text = "차가움" if st == "cold" else "따뜻함"
			_set_icon(_arms_scan_tex_icon, "res://assets/icons/feel_stiff.svg" if stx == "stiff" else "res://assets/icons/feel_smooth.svg")
			_arms_scan_tex_lbl.text = "빳빳함" if stx == "stiff" else "매끄러움"
			_set_icon(_arms_scan_weight_icon, "res://assets/icons/feel_heavy.svg" if sw == "heavy" else "res://assets/icons/feel_light.svg")
			_arms_scan_weight_lbl.text = "묵직함" if sw == "heavy" else "가벼움"
		else:
			_arms_scan_pills.visible = false

		_arms_held_lbl.text = str(state["arms_held_text"])
		var tucked: bool = bool(state["arms_tucked"])
		if tucked:
			_arms_tuck_lbl.text = "초록 손 숨김 상태 ([Shift] 유지 중 — 직원 시선 안전)"
			_arms_tuck_lbl.add_theme_color_override("font_color", COL_MINT.darkened(0.2))
		else:
			_arms_tuck_lbl.text = "초록 손 바깥 노출 중 (직원이 가까이 오면 [Shift]로 숨기세요)"
			_arms_tuck_lbl.add_theme_color_override("font_color", COL_INK_SOFT)

	elif role == NetworkManager.Role.LEGS:
		var tier: String = str(target.get("height_tier", "mid"))
		var zkey: String = str(target.get("zone_key", "center"))
		_set_icon(_legs_height_icon, _height_icon_path(tier))
		_legs_height_lbl.text = _height_korean(tier)

		var z_col: Color = Color(0.24, 0.74, 1.0)
		if zkey == "center":
			z_col = Color(0.20, 0.92, 0.74)
		elif zkey == "drinks":
			z_col = Color(0.74, 0.44, 1.0)
		_legs_zone_icon.modulate = z_col
		_legs_zone_lbl.text = str(target.get("zone_label", "중앙 진동 구역"))
		_update_checklist_rows(_legs_step_checks, item_on_belt, paid)

		var cur_st: String = str(state["stance"])
		_set_icon(_legs_stance_icon, _height_icon_path(cur_st))
		_legs_stance_lbl.text = "현재 자세: %s" % _height_korean(cur_st)

		var staff_dist: float = float(state["nearest_staff_dist"])
		if staff_dist < 4.5:
			_legs_sonar_alert_lbl.text = "주의! %.1fm 근처에서 빨간 마트 직원 발소리 진동 감지!" % staff_dist
			_legs_sonar_alert_lbl.add_theme_color_override("font_color", COL_CORAL)
		else:
			_legs_sonar_alert_lbl.text = "바닥 진동: 주변 직원 발소리 멀리 있음 (안전)"
			_legs_sonar_alert_lbl.add_theme_color_override("font_color", COL_MINT.darkened(0.2))


func show_end_screen(victory: bool, elapsed_sec: float, target_name: String) -> void:
	_end_panel.visible = true
	if victory:
		_end_title.text = "외계인 마왕 지령 완수!"
		_end_title.add_theme_color_override("font_color", COL_MINT.darkened(0.15))
		_end_desc.text = "지령 공물 [%s] 결제 및 무사 탈출 성공!\n머리(외형·표정) · 몸통(촉감·집기) · 다리(진동·이동)의 완벽한 팀워크였습니다!\n(소요 시간: %.1f초)" % [target_name, elapsed_sec]
	else:
		_end_title.text = "정체 발각! 마트 직원에게 들켰다!"
		_end_title.add_theme_color_override("font_color", COL_CORAL)
		_end_desc.text = "마트 직원이 이상한 표정과 초록 손을 눈치채고 말았습니다!\n머리는 직원 앞에서 [Q/E/F]로 표정을 고치고, 몸통은 [Shift]로 손을 숨겨보세요."


func hide_end_screen() -> void:
	_end_panel.visible = false
