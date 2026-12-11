extends CanvasLayer

## Ultra-Clean, Breathable PEAK & BOMBANANA! Tactile Sticker HUD!
## - 80%+ Open 3D Viewport (compact SVG badge strips — ZERO walls of prose!)
## - Organic curved fabric Coat Button-Gap Peephole Shader (`shaders/coat_peephole.gdshader`) for TORSO [2]
## - Animated Comic Alien Face-Fix Bar with spring pulse & warm red screen-edge suspicion pulse for HEAD [1]
## - Ultra-clean minimal sonar color-dot strip for LEGS [3] so the full-floor GPU Acoustic Sonar shines!
## - Smooth Tween pop-ins for Overlord Broadcast & Toast notifications

signal restart_requested
signal lobby_requested
signal face_fix_clicked(glitch_kind: String)

const COL_PAPER := Color(0.985, 0.955, 0.892, 0.95)
const COL_PAPER_SOFT := Color(0.952, 0.912, 0.830, 0.96)
const COL_INK := Color(0.165, 0.129, 0.106, 1.0)
const COL_INK_SOFT := Color(0.36, 0.30, 0.25, 1.0)
const COL_MUSTARD := Color(0.96, 0.74, 0.18, 1.0)
const COL_CORAL := Color(0.92, 0.32, 0.26, 1.0)
const COL_MINT := Color(0.16, 0.72, 0.52, 1.0)
const COL_SKY := Color(0.20, 0.64, 0.96, 1.0)
const COL_OVERLORD := Color(0.48, 0.28, 0.90, 1.0)

var _root: Control
var _head_layer: Control
var _arms_layer: Control
var _legs_layer: Control
var _danger_flash: ColorRect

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

# HEAD compact widgets
var _head_color_icon: TextureRect
var _head_color_lbl: Label
var _head_shape_icon: TextureRect
var _head_shape_lbl: Label
var _head_size_icon: TextureRect
var _head_size_lbl: Label
var _head_step_dots: Array = []
var _head_susp_lbl: Label
var _head_susp_bar: ProgressBar
var _head_btn_mustache: Button
var _head_btn_eyes: Button
var _head_btn_mouth: Button

# TORSO compact widgets
var _arms_temp_icon: TextureRect
var _arms_temp_lbl: Label
var _arms_tex_icon: TextureRect
var _arms_tex_lbl: Label
var _arms_weight_icon: TextureRect
var _arms_weight_lbl: Label
var _arms_step_dots: Array = []
var _arms_scan_title: Label
var _arms_scan_pills: HBoxContainer
var _arms_scan_temp_icon: TextureRect
var _arms_scan_temp_lbl: Label
var _arms_scan_tex_icon: TextureRect
var _arms_scan_tex_lbl: Label
var _arms_scan_weight_icon: TextureRect
var _arms_scan_weight_lbl: Label
var _arms_held_lbl: Label

# LEGS compact widgets
var _legs_height_icon: TextureRect
var _legs_height_lbl: Label
var _legs_zone_icon: TextureRect
var _legs_zone_lbl: Label
var _legs_step_dots: Array = []
var _legs_stance_icon: TextureRect
var _legs_stance_lbl: Label
var _legs_sonar_alert_lbl: Label

# End modal
var _end_panel: CenterContainer
var _end_title: Label
var _end_desc: Label

var _ui_time: float = 0.0


func _ready() -> void:
	_build_ui()
	visible = false


func _card_style(bg: Color = COL_PAPER, border: Color = COL_INK, radius: int = 12, pad_h: int = 10, pad_v: int = 8, bw: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.165, 0.129, 0.106, 0.36)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(3, 3)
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
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _style_button(btn: Button, bg: Color, text_col: Color = COL_INK) -> void:
	var n := _card_style(bg, COL_INK, 10, 8, 5, 2)
	var h := _card_style(bg.lightened(0.08), COL_INK, 10, 8, 5, 2)
	var p := _card_style(bg.darkened(0.08), COL_INK, 10, 8, 5, 2)
	p.shadow_offset = Vector2(1, 1)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)


func _make_icon(icon_path: String, sz: int = 24) -> TextureRect:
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


func _build_compact_header(parent: VBoxContainer, role_icon: String, badge_col: Color, title_text: String) -> void:
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _pill_style(badge_col, COL_INK))
	parent.add_child(hdr)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 6)
	hdr.add_child(hrow)
	hrow.add_child(_make_icon(role_icon, 24))

	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", COL_INK if badge_col != COL_OVERLORD else Color.WHITE)
	hrow.add_child(lbl)

	hrow.add_child(_make_icon("res://assets/ui/overlord_portrait.png", 26))


func _build_mini_step_bar(parent: VBoxContainer) -> Array:
	# Ultra-compact 1-row icon progress strip (Item -> Checkout -> Exit) replacing verbose lists!
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var icons := [
		"res://assets/icons/mission_item.svg",
		"res://assets/icons/mission_checkout.svg",
		"res://assets/icons/mission_exit.svg",
	]
	var checks: Array = []
	for i in range(3):
		var slot := HBoxContainer.new()
		slot.add_theme_constant_override("separation", 3)
		var chk: TextureRect = _make_icon("res://assets/icons/check_todo.svg", 16)
		slot.add_child(chk)
		slot.add_child(_make_icon(icons[i], 18))
		row.add_child(slot)
		checks.append(chk)
		if i < 2:
			var arrow := Label.new()
			arrow.text = ">"
			arrow.add_theme_font_size_override("font_size", 11)
			arrow.add_theme_color_override("font_color", COL_INK_SOFT)
			row.add_child(arrow)
	return checks


func _make_mini_pill(icon_path: String, text_str: String, bg: Color) -> Dictionary:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _pill_style(bg, COL_INK))

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	box.add_child(v)

	var cc := CenterContainer.new()
	v.add_child(cc)
	var icon := _make_icon(icon_path, 26)
	cc.add_child(icon)

	var lbl := Label.new()
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", COL_INK)
	v.add_child(lbl)

	return {"panel": box, "icon": icon, "lbl": lbl}


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Subtle warm red screen-edge suspicion pulse
	_danger_flash = ColorRect.new()
	_danger_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger_flash.color = Color(0.95, 0.20, 0.16, 0.0)
	_danger_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_danger_flash)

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

	# Compact Top-Left Appearance Clue Card (250px wide -> 80%+ open viewport!)
	var lp := PanelContainer.new()
	lp.position = Vector2(14, 34)
	lp.custom_minimum_size = Vector2(252, 0)
	lp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_head_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)

	_build_compact_header(lv, "res://assets/icons/role_head.svg", COL_MUSTARD, "머리 · 외형 지령")

	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 4)
	lv.add_child(crow)

	var p1: Dictionary = _make_mini_pill("res://assets/icons/color_badge.svg", "파란색", COL_PAPER_SOFT)
	_head_color_icon = p1["icon"]
	_head_color_lbl = p1["lbl"]
	crow.add_child(p1["panel"])

	var p2: Dictionary = _make_mini_pill("res://assets/icons/shape_carton.svg", "팩", COL_PAPER_SOFT)
	_head_shape_icon = p2["icon"]
	_head_shape_lbl = p2["lbl"]
	crow.add_child(p2["panel"])

	var p3: Dictionary = _make_mini_pill("res://assets/icons/size_large.svg", "큼", COL_PAPER_SOFT)
	_head_size_icon = p3["icon"]
	_head_size_lbl = p3["lbl"]
	crow.add_child(p3["panel"])

	_head_step_dots = _build_mini_step_bar(lv)

	# Compact Top-Right Suspicion + 3 Animated Facial-Fix Buttons (Q / E / F)
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -268
	rp.offset_top = 34
	rp.offset_right = -14
	rp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_head_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rp.add_child(rv)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	rv.add_child(srow)
	srow.add_child(_make_icon("res://assets/icons/alert_eye.svg", 20))
	_head_susp_lbl = Label.new()
	_head_susp_lbl.text = "의심 0%"
	_head_susp_lbl.add_theme_font_size_override("font_size", 13)
	_head_susp_lbl.add_theme_color_override("font_color", COL_INK)
	srow.add_child(_head_susp_lbl)

	_head_susp_bar = ProgressBar.new()
	_head_susp_bar.min_value = 0
	_head_susp_bar.max_value = 100
	_head_susp_bar.show_percentage = false
	_head_susp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head_susp_bar.custom_minimum_size = Vector2(110, 14)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.86, 0.81, 0.72)
	bg_sb.border_color = COL_INK
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(7)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = COL_CORAL
	fill_sb.set_corner_radius_all(5)
	_head_susp_bar.add_theme_stylebox_override("background", bg_sb)
	_head_susp_bar.add_theme_stylebox_override("fill", fill_sb)
	srow.add_child(_head_susp_bar)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 5)
	rv.add_child(frow)
	_head_btn_mustache = _make_face_button("res://assets/icons/face_mustache.svg", "Q", "mustache")
	_head_btn_eyes = _make_face_button("res://assets/icons/face_eyes.svg", "E", "eyes")
	_head_btn_mouth = _make_face_button("res://assets/icons/face_mouth.svg", "F", "mouth")
	frow.add_child(_head_btn_mustache)
	frow.add_child(_head_btn_eyes)
	frow.add_child(_head_btn_mouth)


func _make_face_button(icon_path: String, key_str: String, glitch_kind: String) -> Button:
	var b := Button.new()
	b.text = key_str
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 42)
	b.expand_icon = true
	var tex: Texture2D = VisualAssets.get_texture(icon_path)
	if tex != null:
		b.icon = tex
	b.add_theme_font_size_override("font_size", 13)
	_style_button(b, COL_PAPER_SOFT, COL_INK)
	var kind_copy: String = glitch_kind
	b.pressed.connect(func(): face_fix_clicked.emit(kind_copy))
	return b


func _build_arms_layer() -> void:
	_arms_layer = Control.new()
	_arms_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arms_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_arms_layer)

	# Organic Curved Trenchcoat Button-Gap Peephole Shader (replaces ugly rigid UI boxes!)
	var peep := ColorRect.new()
	peep.set_anchors_preset(Control.PRESET_FULL_RECT)
	peep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psh: Shader = VisualAssets.get_shader("res://shaders/coat_peephole.gdshader")
	if psh != null:
		var sm := ShaderMaterial.new()
		sm.shader = psh
		var fab: Texture2D = VisualAssets.get_texture("res://assets/textures/trenchcoat_lining.png")
		if fab != null:
			sm.set_shader_parameter("fabric_tex", fab)
		peep.material = sm
	else:
		peep.color = Color(0, 0, 0, 0)
	_arms_layer.add_child(peep)

	# Compact Top-Left Tactile Clue Card
	var lp := PanelContainer.new()
	lp.position = Vector2(14, 34)
	lp.custom_minimum_size = Vector2(252, 0)
	lp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_arms_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)

	_build_compact_header(lv, "res://assets/icons/role_torso.svg", COL_MINT, "몸통 · 촉감 지령")

	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 4)
	lv.add_child(crow)

	var p1: Dictionary = _make_mini_pill("res://assets/icons/feel_cold.svg", "차가움", COL_PAPER_SOFT)
	_arms_temp_icon = p1["icon"]
	_arms_temp_lbl = p1["lbl"]
	crow.add_child(p1["panel"])

	var p2: Dictionary = _make_mini_pill("res://assets/icons/feel_stiff.svg", "빳빳함", COL_PAPER_SOFT)
	_arms_tex_icon = p2["icon"]
	_arms_tex_lbl = p2["lbl"]
	crow.add_child(p2["panel"])

	var p3: Dictionary = _make_mini_pill("res://assets/icons/feel_heavy.svg", "묵직함", COL_PAPER_SOFT)
	_arms_weight_icon = p3["icon"]
	_arms_weight_lbl = p3["lbl"]
	crow.add_child(p3["panel"])

	_arms_step_dots = _build_mini_step_bar(lv)

	# Compact Top-Right Live Tactile Scanner
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -268
	rp.offset_top = 34
	rp.offset_right = -14
	rp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_arms_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	rp.add_child(rv)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 6)
	rv.add_child(hrow)
	hrow.add_child(_make_icon("res://assets/icons/hand_grab.svg", 22))
	_arms_scan_title = Label.new()
	_arms_scan_title.text = "물건에 손 대기"
	_arms_scan_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_scan_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arms_scan_title.add_theme_font_size_override("font_size", 12)
	_arms_scan_title.add_theme_color_override("font_color", COL_INK)
	hrow.add_child(_arms_scan_title)

	_arms_scan_pills = HBoxContainer.new()
	_arms_scan_pills.add_theme_constant_override("separation", 4)
	_arms_scan_pills.visible = false
	rv.add_child(_arms_scan_pills)

	var s1: Dictionary = _make_mini_pill("res://assets/icons/feel_cold.svg", "온도", Color(0.92, 0.98, 1.0))
	_arms_scan_temp_icon = s1["icon"]
	_arms_scan_temp_lbl = s1["lbl"]
	_arms_scan_pills.add_child(s1["panel"])

	var s2: Dictionary = _make_mini_pill("res://assets/icons/feel_stiff.svg", "질감", Color(0.92, 0.98, 1.0))
	_arms_scan_tex_icon = s2["icon"]
	_arms_scan_tex_lbl = s2["lbl"]
	_arms_scan_pills.add_child(s2["panel"])

	var s3: Dictionary = _make_mini_pill("res://assets/icons/feel_heavy.svg", "무게", Color(0.92, 0.98, 1.0))
	_arms_scan_weight_icon = s3["icon"]
	_arms_scan_weight_lbl = s3["lbl"]
	_arms_scan_pills.add_child(s3["panel"])

	_arms_held_lbl = Label.new()
	_arms_held_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arms_held_lbl.add_theme_font_size_override("font_size", 11)
	_arms_held_lbl.add_theme_color_override("font_color", COL_OVERLORD)
	rv.add_child(_arms_held_lbl)


func _build_legs_layer() -> void:
	_legs_layer = Control.new()
	_legs_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_legs_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_legs_layer)

	# Compact Top-Left Height & Vibration Zone Clue Card (90% of screen open for GPU Acoustic Sonar!)
	var lp := PanelContainer.new()
	lp.position = Vector2(14, 34)
	lp.custom_minimum_size = Vector2(248, 0)
	lp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_legs_layer.add_child(lp)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)

	_build_compact_header(lv, "res://assets/icons/role_legs.svg", COL_SKY, "다리 · 구역/높이")

	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 5)
	lv.add_child(crow)

	var h_pill: Dictionary = _make_mini_pill("res://assets/icons/height_high.svg", "높은 칸", COL_PAPER_SOFT)
	_legs_height_icon = h_pill["icon"]
	_legs_height_lbl = h_pill["lbl"]
	crow.add_child(h_pill["panel"])

	var z_pill: Dictionary = _make_mini_pill("res://assets/icons/sonar_wave.svg", "파랑 구역", COL_PAPER_SOFT)
	_legs_zone_icon = z_pill["icon"]
	_legs_zone_lbl = z_pill["lbl"]
	crow.add_child(z_pill["panel"])

	_legs_step_dots = _build_mini_step_bar(lv)

	# Compact Top-Right Stance & Color-Key Mini Card
	var rp := PanelContainer.new()
	rp.anchor_left = 1.0
	rp.anchor_right = 1.0
	rp.offset_left = -256
	rp.offset_top = 34
	rp.offset_right = -14
	rp.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK))
	_legs_layer.add_child(rp)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	rp.add_child(rv)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	rv.add_child(srow)
	_legs_stance_icon = _make_icon("res://assets/icons/height_mid.svg", 22)
	srow.add_child(_legs_stance_icon)
	_legs_stance_lbl = Label.new()
	_legs_stance_lbl.text = "보통 키"
	_legs_stance_lbl.add_theme_font_size_override("font_size", 12)
	_legs_stance_lbl.add_theme_color_override("font_color", COL_INK)
	srow.add_child(_legs_stance_lbl)

	_legs_sonar_alert_lbl = Label.new()
	_legs_sonar_alert_lbl.text = "진동: 안전"
	_legs_sonar_alert_lbl.add_theme_font_size_override("font_size", 11)
	_legs_sonar_alert_lbl.add_theme_color_override("font_color", COL_MINT.darkened(0.2))
	rv.add_child(_legs_sonar_alert_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 3)
	rv.add_child(grid)
	for li in [
		{"col": Color(0.20, 0.76, 1.0), "txt": "냉장고"},
		{"col": Color(0.18, 0.94, 0.76), "txt": "중앙"},
		{"col": Color(0.76, 0.42, 1.0), "txt": "음료"},
		{"col": Color(1.0, 0.84, 0.22), "txt": "계산대"},
		{"col": Color(0.24, 1.0, 0.56), "txt": "출구"},
		{"col": Color(1.0, 0.28, 0.24), "txt": "직원"},
	]:
		var ir := HBoxContainer.new()
		ir.add_theme_constant_override("separation", 4)
		var dot := ColorRect.new()
		dot.color = li["col"]
		dot.custom_minimum_size = Vector2(9, 9)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ir.add_child(dot)
		var ll := Label.new()
		ll.text = str(li["txt"])
		ll.add_theme_font_size_override("font_size", 10)
		ll.add_theme_color_override("font_color", COL_INK)
		ir.add_child(ll)
		grid.add_child(ir)


func _build_shared_overlays() -> void:
	_solo_bar = PanelContainer.new()
	_solo_bar.anchor_left = 0.26
	_solo_bar.anchor_right = 0.74
	_solo_bar.offset_top = 4
	_solo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_solo_bar.add_theme_stylebox_override("panel", _pill_style(Color(0.165, 0.129, 0.106, 0.84), COL_MUSTARD))
	_root.add_child(_solo_bar)

	_solo_strip = Label.new()
	_solo_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_solo_strip.add_theme_font_size_override("font_size", 11)
	_solo_strip.add_theme_color_override("font_color", COL_PAPER)
	_solo_bar.add_child(_solo_strip)

	# Compact Animated Overlord Decree Banner (pops in with spring bounce, auto-hides cleanly!)
	var banner_wrap := CenterContainer.new()
	banner_wrap.anchor_left = 0.24
	banner_wrap.anchor_right = 0.76
	banner_wrap.offset_top = 36
	banner_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(banner_wrap)

	_overlord_banner = PanelContainer.new()
	_overlord_banner.visible = false
	_overlord_banner.custom_minimum_size = Vector2(440, 0)
	_overlord_banner.add_theme_stylebox_override("panel", _card_style(Color(0.24, 0.14, 0.42, 0.96), COL_MUSTARD, 14, 12, 8, 3))
	banner_wrap.add_child(_overlord_banner)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	_overlord_banner.add_child(bh)
	bh.add_child(_make_icon("res://assets/ui/overlord_portrait.png", 52))

	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 2)
	bh.add_child(bv)

	var btrow := HBoxContainer.new()
	btrow.add_theme_constant_override("separation", 5)
	bv.add_child(btrow)
	btrow.add_child(_make_icon("res://assets/icons/crown_overlord.svg", 18))
	_overlord_banner_title = Label.new()
	_overlord_banner_title.add_theme_font_size_override("font_size", 14)
	_overlord_banner_title.add_theme_color_override("font_color", COL_MUSTARD)
	btrow.add_child(_overlord_banner_title)

	_overlord_banner_body = Label.new()
	_overlord_banner_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlord_banner_body.add_theme_font_size_override("font_size", 12)
	_overlord_banner_body.add_theme_color_override("font_color", COL_PAPER)
	bv.add_child(_overlord_banner_body)

	# Sleek Bottom Toast + 1-Line Key Strip
	var bvbox := VBoxContainer.new()
	bvbox.anchor_left = 0.16
	bvbox.anchor_right = 0.84
	bvbox.anchor_top = 1.0
	bvbox.anchor_bottom = 1.0
	bvbox.offset_top = -76
	bvbox.offset_bottom = -8
	bvbox.alignment = BoxContainer.ALIGNMENT_END
	bvbox.add_theme_constant_override("separation", 5)
	bvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bvbox)

	_speech_panel = PanelContainer.new()
	_speech_panel.visible = false
	_speech_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speech_panel.add_theme_stylebox_override("panel", _card_style(COL_MUSTARD, COL_INK, 10, 12, 5, 2))
	bvbox.add_child(_speech_panel)

	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", 12)
	_speech_label.add_theme_color_override("font_color", COL_INK)
	_speech_panel.add_child(_speech_label)

	var pp := PanelContainer.new()
	pp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pp.add_theme_stylebox_override("panel", _pill_style(Color(0.985, 0.955, 0.892, 0.88), COL_INK))
	bvbox.add_child(pp)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 11)
	_prompt_label.add_theme_color_override("font_color", COL_INK)
	pp.add_child(_prompt_label)


func _build_end_modal() -> void:
	_end_panel = CenterContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(460, 0)
	modal.add_theme_stylebox_override("panel", _card_style(COL_PAPER, COL_INK, 18, 22, 18, 4))
	_end_panel.add_child(modal)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	modal.add_child(mv)

	var top_ic := CenterContainer.new()
	mv.add_child(top_ic)
	top_ic.add_child(_make_icon("res://assets/ui/overlord_portrait.png", 86))

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 22)
	_end_title.add_theme_color_override("font_color", COL_INK)
	mv.add_child(_end_title)

	_end_desc = Label.new()
	_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_desc.add_theme_font_size_override("font_size", 13)
	_end_desc.add_theme_color_override("font_color", COL_INK_SOFT)
	mv.add_child(_end_desc)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	mv.add_child(hbox)

	var btn_retry := Button.new()
	btn_retry.text = "새 지령으로 다시 잠입!"
	btn_retry.custom_minimum_size = Vector2(175, 42)
	_style_button(btn_retry, COL_MINT, Color.WHITE)
	btn_retry.pressed.connect(func(): restart_requested.emit())
	hbox.add_child(btn_retry)

	var btn_lobby := Button.new()
	btn_lobby.text = "로비로"
	btn_lobby.custom_minimum_size = Vector2(120, 42)
	_style_button(btn_lobby, COL_MUSTARD, COL_INK)
	btn_lobby.pressed.connect(func(): lobby_requested.emit())
	hbox.add_child(btn_lobby)


func _pop_control(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(0.84, 0.84)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.26)


func _process(delta: float) -> void:
	_ui_time += delta
	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_panel.visible = false
	if _overlord_banner_timer > 0.0:
		_overlord_banner_timer -= delta
		if _overlord_banner_timer <= 0.0:
			_overlord_banner.visible = false


func show_speech(text: String, duration: float = 3.2) -> void:
	_speech_label.text = text
	_speech_panel.visible = true
	_speech_timer = duration
	_pop_control(_speech_panel)


func show_overlord_banner(title_text: String, body_text: String, duration: float = 4.6) -> void:
	_overlord_banner_title.text = title_text
	_overlord_banner_body.text = body_text
	_overlord_banner.visible = true
	_overlord_banner_timer = duration
	_pop_control(_overlord_banner)


func _update_step_dots(dots: Array, on_belt: bool, paid: bool) -> void:
	var flags: Array = [on_belt or paid, paid, false]
	for i in range(mini(dots.size(), flags.size())):
		var chk: TextureRect = dots[i]
		_set_icon(chk, "res://assets/icons/check_done.svg" if bool(flags[i]) else "res://assets/icons/check_todo.svg")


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


func _short_height(tier: String) -> String:
	if tier == "high":
		return "높은 칸(Space)"
	if tier == "low":
		return "낮은 칸(C)"
	return "중간 칸"


func _short_zone(zkey: String) -> String:
	if zkey == "fridge":
		return "파랑(냉장고)"
	if zkey == "drinks":
		return "보라(음료)"
	return "청록(중앙)"


func update_role_hud(state: Dictionary) -> void:
	var role: int = int(state["role"])
	var target: Dictionary = state["target_spec"]
	var item_on_belt: bool = bool(state["item_on_belt"])
	var paid: bool = bool(state["paid"])
	var susp: float = float(state["suspicion"])

	_head_layer.visible = (role == NetworkManager.Role.HEAD)
	_arms_layer.visible = (role == NetworkManager.Role.ARMS)
	_legs_layer.visible = (role == NetworkManager.Role.LEGS)

	# Subtle warm red heartbeat vignette when suspicion climbs past 50%!
	if susp > 50.0:
		var pulse: float = (sin(_ui_time * 9.0) * 0.5 + 0.5) * ((susp - 50.0) / 50.0) * 0.16
		_danger_flash.color = Color(0.96, 0.18, 0.14, pulse)
	else:
		_danger_flash.color = Color(0.96, 0.18, 0.14, 0.0)

	if NetworkManager.is_solo:
		var strict_str: String = "엄격" if NetworkManager.solo_strict_controls else "편의"
		_solo_strip.text = "[1]머리  [2]몸통  [3]다리  |  [Tab]%s  [M]음소거  [Esc]로비" % strict_str
		_solo_bar.visible = true
	else:
		_solo_bar.visible = false

	_prompt_label.text = str(state["prompt"])

	if role == NetworkManager.Role.HEAD:
		var col_tint: Color = target.get("color_tint", COL_SKY)
		_head_color_icon.modulate = col_tint
		_head_color_lbl.text = str(target.get("color_label", "파란색"))
		_set_icon(_head_shape_icon, _shape_icon_path(str(target.get("shape_key", "carton"))))
		var sh_k: String = str(target.get("shape_key", "carton"))
		_head_shape_lbl.text = "상자" if sh_k == "flatbox" else ("캔" if sh_k == "can" else "팩")
		_set_icon(_head_size_icon, _size_icon_path(str(target.get("size_key", "large"))))
		var sz_k: String = str(target.get("size_key", "large"))
		_head_size_lbl.text = "큼" if sz_k == "large" else ("작음" if sz_k == "small" else "중간")
		_update_step_dots(_head_step_dots, item_on_belt, paid)

		_head_susp_bar.value = clampf(susp, 0.0, 100.0)
		_head_susp_lbl.text = "의심 %d%%" % int(round(susp))
		_head_susp_lbl.add_theme_color_override("font_color", COL_CORAL if susp > 55.0 else COL_INK)

		var m_bad: bool = float(state["mustache_glitch"]) > 0.30
		var e_bad: bool = float(state["eye_glitch"]) > 0.30
		var mo_bad: bool = float(state["mouth_glitch"]) > 0.30

		_style_button(_head_btn_mustache, COL_CORAL if m_bad else COL_MINT.lightened(0.45), Color.WHITE if m_bad else COL_INK)
		_style_button(_head_btn_eyes, COL_CORAL if e_bad else COL_MINT.lightened(0.45), Color.WHITE if e_bad else COL_INK)
		_style_button(_head_btn_mouth, COL_CORAL if mo_bad else COL_MINT.lightened(0.45), Color.WHITE if mo_bad else COL_INK)

		# Playful comic bounce on whichever facial button needs fixing!
		var wig: float = 1.0 + sin(_ui_time * 18.0) * 0.07
		_head_btn_mustache.scale = Vector2(wig, wig) if m_bad else Vector2.ONE
		_head_btn_eyes.scale = Vector2(wig, wig) if e_bad else Vector2.ONE
		_head_btn_mouth.scale = Vector2(wig, wig) if mo_bad else Vector2.ONE

	elif role == NetworkManager.Role.ARMS:
		var t_key: String = str(target.get("temp_key", "cold"))
		var tx_key: String = str(target.get("texture_key", "stiff"))
		var w_key: String = str(target.get("weight_key", "heavy"))
		_set_icon(_arms_temp_icon, "res://assets/icons/feel_cold.svg" if t_key == "cold" else "res://assets/icons/feel_warm.svg")
		_arms_temp_lbl.text = "차가움" if t_key == "cold" else "따뜻함"
		_set_icon(_arms_tex_icon, "res://assets/icons/feel_stiff.svg" if tx_key == "stiff" else "res://assets/icons/feel_smooth.svg")
		_arms_tex_lbl.text = "빳빳함" if tx_key == "stiff" else "매끄러움"
		_set_icon(_arms_weight_icon, "res://assets/icons/feel_heavy.svg" if w_key == "heavy" else "res://assets/icons/feel_light.svg")
		_arms_weight_lbl.text = "묵직함" if w_key == "heavy" else "가벼움"
		_update_step_dots(_arms_step_dots, item_on_belt, paid)

		var scan: Dictionary = state["tactile_scan"]
		var scan_mode: String = str(scan.get("mode", "empty"))
		_arms_scan_title.text = str(scan.get("title", "물건에 손 대기"))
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

	elif role == NetworkManager.Role.LEGS:
		var tier: String = str(target.get("height_tier", "mid"))
		var zkey: String = str(target.get("zone_key", "center"))
		_set_icon(_legs_height_icon, _height_icon_path(tier))
		_legs_height_lbl.text = _short_height(tier)

		var z_col: Color = Color(0.20, 0.76, 1.0)
		if zkey == "center":
			z_col = Color(0.18, 0.94, 0.76)
		elif zkey == "drinks":
			z_col = Color(0.76, 0.42, 1.0)
		_legs_zone_icon.modulate = z_col
		_legs_zone_lbl.text = _short_zone(zkey)
		_update_step_dots(_legs_step_dots, item_on_belt, paid)

		var cur_st: String = str(state["stance"])
		_set_icon(_legs_stance_icon, _height_icon_path(cur_st))
		_legs_stance_lbl.text = "자세: %s" % _short_height(cur_st)

		var staff_dist: float = float(state["nearest_staff_dist"])
		if staff_dist < 4.5:
			_legs_sonar_alert_lbl.text = "주의! %.1fm 직원 발소리!" % staff_dist
			_legs_sonar_alert_lbl.add_theme_color_override("font_color", COL_CORAL)
		else:
			_legs_sonar_alert_lbl.text = "발소리 진동: 안전"
			_legs_sonar_alert_lbl.add_theme_color_override("font_color", COL_MINT.darkened(0.2))


func show_end_screen(victory: bool, elapsed_sec: float, target_name: String) -> void:
	_end_panel.visible = true
	if victory:
		_end_title.text = "마왕 지령 완수!"
		_end_title.add_theme_color_override("font_color", COL_MINT.darkened(0.15))
		_end_desc.text = "공물 [%s] 결제 및 탈출 성공! (%.1f초)" % [target_name, elapsed_sec]
	else:
		_end_title.text = "마트 직원에게 발각!"
		_end_title.add_theme_color_override("font_color", COL_CORAL)
		_end_desc.text = "직원 앞에서 [Q/E/F] 표정 고치기와 [Shift] 손 숨기기를 맞춰보세요!"
	_pop_control(_end_panel)


func hide_end_screen() -> void:
	_end_panel.visible = false
