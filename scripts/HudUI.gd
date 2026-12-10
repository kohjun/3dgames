extends CanvasLayer
class_name HudUI

## Clean cartoon-tactical HUD for Totally Earthling!
## Includes Shopping List, Suspicion Meter, Wobble Balance Gauge,
## comical "Button-Gap Slit" overlay for the Legs Alien, and Speech Toast.

signal restart_requested
signal lobby_requested

var _root: Control
var _list_label: Label
var _suspicion_bar: ProgressBar
var _suspicion_label: Label
var _wobble_pointer: ColorRect
var _role_label: Label
var _prompt_label: Label
var _speech_panel: PanelContainer
var _speech_label: Label
var _speech_timer: float = 0.0
var _slit_overlay: Control
var _end_panel: CenterContainer
var _end_title: Label
var _end_desc: Label


func _ready() -> void:
	_build_ui()
	visible = false


func _make_panel_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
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

	# --- Legs Alien "Coat Button Gap" Vision Mask ---
	_slit_overlay = Control.new()
	_slit_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slit_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slit_overlay.visible = false
	_root.add_child(_slit_overlay)

	var coat_dark := Color(0.11, 0.08, 0.05, 0.94)
	# Top, bottom, left, right dark trenchcoat fabric leaving a narrow center slit
	var shutters := [
		[0.0, 0.0, 1.0, 0.30],
		[0.0, 0.70, 1.0, 1.0],
		[0.0, 0.30, 0.34, 0.70],
		[0.66, 0.30, 1.0, 0.70],
	]
	for sh in shutters:
		var r := ColorRect.new()
		r.color = coat_dark
		r.anchor_left = sh[0]
		r.anchor_top = sh[1]
		r.anchor_right = sh[2]
		r.anchor_bottom = sh[3]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_slit_overlay.add_child(r)

	var slit_hint := Label.new()
	slit_hint.text = "🧥 [다리 외계인 시야] 코트 단추 틈새로 앞만 살짝 보입니다! 머리 외계인의 지시를 들으세요!"
	slit_hint.anchor_left = 0.1
	slit_hint.anchor_right = 0.9
	slit_hint.anchor_top = 0.16
	slit_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slit_hint.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	slit_hint.add_theme_font_size_override("font_size", 16)
	_slit_overlay.add_child(slit_hint)

	# --- Top-Left: Shopping Checklist ---
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(16, 16)
	left_panel.custom_minimum_size = Vector2(280, 0)
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.12, 0.18, 0.88), Color(0.28, 0.76, 0.56)))
	_root.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_panel.add_child(left_vbox)

	var title := Label.new()
	title.text = "🛒 지구인 장보기 리스트"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.74))
	left_vbox.add_child(title)

	_list_label = Label.new()
	_list_label.text = ""
	_list_label.add_theme_font_size_override("font_size", 14)
	_list_label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.98))
	left_vbox.add_child(_list_label)

	# --- Top-Right: Suspicion + Wobble + Role Indicator ---
	var right_panel := PanelContainer.new()
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -320
	right_panel.offset_top = 16
	right_panel.offset_right = -16
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.12, 0.18, 0.88), Color(0.85, 0.65, 0.25)))
	_root.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vbox)

	_role_label = Label.new()
	_role_label.text = "시점: 전체 3인칭 (솔로 테스트)"
	_role_label.add_theme_font_size_override("font_size", 13)
	_role_label.add_theme_color_override("font_color", Color(0.58, 0.88, 1.0))
	right_vbox.add_child(_role_label)

	_suspicion_label = Label.new()
	_suspicion_label.text = "👀 경비원 의심도: 0%"
	_suspicion_label.add_theme_font_size_override("font_size", 14)
	right_vbox.add_child(_suspicion_label)

	_suspicion_bar = ProgressBar.new()
	_suspicion_bar.min_value = 0
	_suspicion_bar.max_value = 100
	_suspicion_bar.value = 0
	_suspicion_bar.show_percentage = false
	_suspicion_bar.custom_minimum_size = Vector2(270, 16)
	right_vbox.add_child(_suspicion_bar)

	var wob_title := Label.new()
	wob_title.text = "⚖️ 트렌치코트 균형 (Q / E 또는 ← / →)"
	wob_title.add_theme_font_size_override("font_size", 12)
	wob_title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.62))
	right_vbox.add_child(wob_title)

	var wob_track := ColorRect.new()
	wob_track.custom_minimum_size = Vector2(270, 14)
	wob_track.color = Color(0.18, 0.22, 0.30)
	right_vbox.add_child(wob_track)

	var center_mark := ColorRect.new()
	center_mark.color = Color(0.35, 0.95, 0.62, 0.55)
	center_mark.position = Vector2(133, 0)
	center_mark.size = Vector2(4, 14)
	wob_track.add_child(center_mark)

	_wobble_pointer = ColorRect.new()
	_wobble_pointer.color = Color(1.0, 0.82, 0.25)
	_wobble_pointer.position = Vector2(129, 1)
	_wobble_pointer.size = Vector2(12, 12)
	wob_track.add_child(_wobble_pointer)

	# --- Bottom-Center: Alien Speech Toast + Context Prompt + Keys ---
	var bottom_vbox := VBoxContainer.new()
	bottom_vbox.anchor_left = 0.15
	bottom_vbox.anchor_right = 0.85
	bottom_vbox.anchor_top = 1.0
	bottom_vbox.anchor_bottom = 1.0
	bottom_vbox.offset_top = -126
	bottom_vbox.offset_bottom = -12
	bottom_vbox.alignment = BoxContainer.ALIGNMENT_END
	bottom_vbox.add_theme_constant_override("separation", 6)
	bottom_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom_vbox)

	_speech_panel = PanelContainer.new()
	_speech_panel.visible = false
	_speech_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speech_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.20, 0.14, 0.94), Color(0.38, 0.92, 0.52)))
	bottom_vbox.add_child(_speech_panel)

	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", 15)
	_speech_label.add_theme_color_override("font_color", Color(0.86, 1.0, 0.88))
	_speech_panel.add_child(_speech_label)

	var prompt_panel := PanelContainer.new()
	prompt_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	prompt_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.17, 0.86), Color(0.45, 0.55, 0.68)))
	bottom_vbox.add_child(prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.text = "WASD 이동 · 진열대 앞으로 가서 [E] 물건 집기"
	_prompt_label.add_theme_font_size_override("font_size", 14)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.58))
	prompt_panel.add_child(_prompt_label)

	var keys_lbl := Label.new()
	keys_lbl.text = "WASD 이동 · E 집기/결제 · R 지구인 인사 · F 핑 · Q/←→ 균형 · 1/2/3/Tab 시점 전환 · M 음소거 · Esc 로비"
	keys_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys_lbl.add_theme_font_size_override("font_size", 12)
	keys_lbl.add_theme_color_override("font_color", Color(0.82, 0.88, 0.95))
	bottom_vbox.add_child(keys_lbl)

	# --- Win / Lose End Modal ---
	_end_panel = CenterContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_panel.visible = false
	_root.add_child(_end_panel)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(460, 0)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.17, 0.96), Color(0.38, 0.92, 0.58), 12))
	_end_panel.add_child(modal)

	var mvbox := VBoxContainer.new()
	mvbox.add_theme_constant_override("separation", 12)
	modal.add_child(mvbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 24)
	mvbox.add_child(_end_title)

	_end_desc = Label.new()
	_end_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_desc.add_theme_font_size_override("font_size", 15)
	mvbox.add_child(_end_desc)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	mvbox.add_child(hbox)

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


func show_speech(text: String, duration: float = 3.8) -> void:
	_speech_label.text = "👽 \"%s\"" % text
	_speech_panel.visible = true
	_speech_timer = duration


func update_hud(items: Array, paid: bool, suspicion: float, wobble: float, view_mode: int, prompt: String) -> void:
	var lines: PackedStringArray = []
	var all_items := true
	for it in items:
		if not it.is_target:
			continue
		var mark := "✅" if it.collected else "⬜"
		if not it.collected:
			all_items = false
		lines.append("%s %s" % [mark, it.display_name])
	lines.append("%s 계산대 결제하기" % ("✅" if paid else ("👉" if all_items else "⬜")))
	lines.append("%s 자동문 출구로 탈출!" % ("👉" if paid else "⬜"))
	_list_label.text = "\n".join(lines)

	_suspicion_bar.value = clampf(suspicion, 0.0, 100.0)
	_suspicion_label.text = "👀 경비원 의심도: %d%%" % int(round(suspicion))
	if suspicion > 70.0:
		_suspicion_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	elif suspicion > 35.0:
		_suspicion_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.30))
	else:
		_suspicion_label.add_theme_color_override("font_color", Color(0.75, 0.96, 0.82))

	var px := clampf((wobble + 1.0) * 0.5, 0.0, 1.0) * (270.0 - 12.0)
	_wobble_pointer.position.x = px
	_wobble_pointer.color = Color(1.0, 0.30, 0.28) if absf(wobble) > 0.65 else Color(1.0, 0.86, 0.28)

	var mode_names := ["[3] 머리 외계인 (높은 시야)", "[2] 양팔 외계인 (소매 시야)", "[1] 다리 외계인 (단추 틈 시야)", "[Tab] 전체 3인칭 (솔로 테스트)"]
	_role_label.text = "시점: %s" % mode_names[clampi(view_mode, 0, 3)]
	_slit_overlay.visible = (view_mode == 2)
	_prompt_label.text = prompt


func show_end_screen(victory: bool, elapsed_sec: float) -> void:
	_end_panel.visible = true
	if victory:
		_end_title.text = "🎉 완벽한 지구인 위장 성공!"
		_end_title.add_theme_color_override("font_color", Color(0.42, 1.0, 0.65))
		_end_desc.text = "장보기를 마치고 무사히 동네 마트를 빠져나왔습니다!\n(소요 시간: %.1f초)" % elapsed_sec
	else:
		_end_title.text = "🚨 정체 발각! 외계인이다!!"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.40, 0.35))
		_end_desc.text = "경비원이 코트 속 외계인 3마리를 눈치챘습니다!\n균형을 잘 잡고 [R] 지구인 인사로 의심을 낮춰보세요."


func hide_end_screen() -> void:
	_end_panel.visible = false
