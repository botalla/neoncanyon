extends CanvasLayer

signal start_level_requested(level_idx: int)
signal restart_requested
signal next_level_requested
signal main_menu_requested
signal pause_toggled

var _top_bar: PanelContainer
var _lbl_score: Label
var _lbl_speed_val: Label
var _lbl_time: Label
var _hearts_box: HBoxContainer
var _lbl_level: Label
var _lbl_combo: Label

var _touch_root: Control
var _btn_left: TouchScreenButton
var _btn_right: TouchScreenButton
var _btn_jump: TouchScreenButton
var _btn_dash: TouchScreenButton
var _btn_pause: TouchScreenButton

var _overlay_root: Control
var _title_panel: Control
var _pause_panel: Control
var _result_panel: Control
var _result_title: Label
var _result_body: Label
var _btn_next: Button
var _music_btn: Button

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_top_bar()
	_build_touch_controls()
	_build_overlays()

	GameState.score_changed.connect(_on_score_changed)
	GameState.health_changed.connect(_on_health_changed)
	GameState.speed_tier_changed.connect(_on_speed_tier_changed)
	GameState.level_changed.connect(_on_level_changed)
	get_viewport().size_changed.connect(_layout_touch_controls)
	_layout_touch_controls()

	show_title()

func _process(_delta: float) -> void:
	if GameState.is_running_level:
		_lbl_time.text = "TIME: " + GameState.format_time(GameState.level_time)

func _styled_label(txt: String, col: Color, size: int = 12) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("090617"))
	l.add_theme_constant_override("outline_size", 3)
	return l

func _make_neon_button(txt: String, accent: Color, min_w: float = 136.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(min_w, 34)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", accent)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.07, 0.20, 0.92)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	var hover := normal.duplicate()
	hover.bg_color = Color(accent.r * 0.25, accent.g * 0.25, accent.b * 0.25, 0.96)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	return b

func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.offset_top = 0
	_top_bar.offset_bottom = 28
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.07, 0.04, 0.16, 0.78)
	bar_style.border_color = Color(0.0, 0.96, 1.0, 0.55)
	bar_style.border_width_bottom = 2
	bar_style.content_margin_left = 10
	bar_style.content_margin_right = 44
	bar_style.content_margin_top = 3
	bar_style.content_margin_bottom = 3
	_top_bar.add_theme_stylebox_override("panel", bar_style)
	add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	_top_bar.add_child(hbox)

	# SCORE
	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 4)
	score_row.add_child(_styled_label("SCORE:", Color("00f5ff"), 11))
	_lbl_score = _styled_label("000,000", Color.WHITE, 11)
	score_row.add_child(_lbl_score)
	hbox.add_child(score_row)

	# SPEED TIER (matches "SPEED: TURBO" from reference!)
	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 4)
	spd_row.add_child(_styled_label("SPEED:", Color("00f5ff"), 11))
	_lbl_speed_val = _styled_label("CRUISE", Color("00f5ff"), 11)
	spd_row.add_child(_lbl_speed_val)
	hbox.add_child(spd_row)

	# TIME
	_lbl_time = _styled_label("TIME: 00:00.00", Color("a8ffff"), 11)
	hbox.add_child(_lbl_time)

	# HEARTS (4 pixel hearts!)
	_hearts_box = HBoxContainer.new()
	_hearts_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hearts_box.add_theme_constant_override("separation", 3)
	hbox.add_child(_hearts_box)

	# LEVEL NAME
	_lbl_level = _styled_label("LEVEL 1: SUNSET OVERPASS", Color("a8ffff"), 11)
	hbox.add_child(_lbl_level)

	# Floating Combo Badge
	_lbl_combo = _styled_label("", Color("ffd166"), 14)
	_lbl_combo.position = Vector2(14, 34)
	add_child(_lbl_combo)

func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)

	_btn_left = _make_touch_btn("btn_left", "move_left")
	_btn_right = _make_touch_btn("btn_right", "move_right")
	_btn_jump = _make_touch_btn("btn_jump", "jump")
	_btn_dash = _make_touch_btn("btn_dash", "dash")
	_btn_pause = _make_touch_btn("btn_pause", "pause")
	_btn_pause.pressed.connect(func(): pause_toggled.emit())

func _make_touch_btn(tex_key: String, action_name: String) -> TouchScreenButton:
	var tb := TouchScreenButton.new()
	tb.texture_normal = ArtFactory.get_tex(tex_key)
	tb.action = action_name
	tb.passby_press = (action_name == "move_left" or action_name == "move_right")
	_touch_root.add_child(tb)
	return tb

func _layout_touch_controls() -> void:
	if _touch_root == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x
	var h := vp.y
	# Bottom-left movement pads
	_btn_left.position = Vector2(18, h - 76)
	_btn_right.position = Vector2(88, h - 76)
	# Bottom-right Jump & Turbo Dash
	_btn_dash.position = Vector2(w - 146, h - 76)
	_btn_jump.position = Vector2(w - 76, h - 86)
	# Top-right pause button
	_btn_pause.position = Vector2(w - 34, 1)

func _build_overlays() -> void:
	_overlay_root = Control.new()
	_overlay_root.anchor_right = 1.0
	_overlay_root.anchor_bottom = 1.0
	add_child(_overlay_root)

	# --- TITLE SCREEN ---
	_title_panel = CenterContainer.new()
	_title_panel.anchor_right = 1.0
	_title_panel.anchor_bottom = 1.0
	_overlay_root.add_child(_title_panel)

	var tbox := VBoxContainer.new()
	tbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tbox.add_theme_constant_override("separation", 10)
	_title_panel.add_child(tbox)

	var logo := _styled_label("NEON CANYON", Color("00f5ff"), 32)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tbox.add_child(logo)

	var sub := _styled_label("SYNTHWAVE TURBO PLATFORMER", Color("ff2a85"), 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tbox.add_child(sub)

	var play_btn := _make_neon_button("PLAY TURBO RUN", Color("00f5ff"), 190.0)
	play_btn.pressed.connect(func(): start_level_requested.emit(0))
	var play_wrap := CenterContainer.new()
	play_wrap.add_child(play_btn)
	tbox.add_child(play_wrap)

	# 4 Level Select Pills
	var lv_row := HBoxContainer.new()
	lv_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_row.add_theme_constant_override("separation", 8)
	tbox.add_child(lv_row)
	var short_names := ["L1: OVERPASS", "L2: ZURBO", "L3: SKYWAY", "L4: CANYON"]
	for i in range(4):
		var col := Color("ff2a85") if i == 3 else Color("00f5ff")
		var lb := _make_neon_button(short_names[i], col, 108.0)
		lb.custom_minimum_size.y = 28
		var idx := i
		lb.pressed.connect(func(): start_level_requested.emit(idx))
		lv_row.add_child(lb)

	_music_btn = _make_neon_button("MUSIC: ON", Color("ffd166"), 120.0)
	_music_btn.custom_minimum_size.y = 26
	_music_btn.pressed.connect(_on_toggle_music)
	var m_wrap := CenterContainer.new()
	m_wrap.add_child(_music_btn)
	tbox.add_child(m_wrap)

	var hint := _styled_label("TOUCH: ◀ ▶ MOVE  |  ▲ JUMP / DOUBLE-JUMP  |  » TURBO DASH", Color("a8ffff"), 10)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tbox.add_child(hint)

	# --- PAUSE PANEL ---
	_pause_panel = CenterContainer.new()
	_pause_panel.anchor_right = 1.0
	_pause_panel.anchor_bottom = 1.0
	_pause_panel.visible = false
	_overlay_root.add_child(_pause_panel)

	var p_card := _make_card(240)
	_pause_panel.add_child(p_card)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	p_card.add_child(pv)
	var pl := _styled_label("PAUSED", Color("00f5ff"), 20)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(pl)
	var b_res := _make_neon_button("RESUME", Color("39ff14"), 180)
	b_res.pressed.connect(func(): pause_toggled.emit())
	pv.add_child(b_res)
	var b_rst := _make_neon_button("RESTART LEVEL", Color("00f5ff"), 180)
	b_rst.pressed.connect(func(): restart_requested.emit())
	pv.add_child(b_rst)
	var b_mnu := _make_neon_button("MAIN MENU", Color("ff2a85"), 180)
	b_mnu.pressed.connect(func(): main_menu_requested.emit())
	pv.add_child(b_mnu)

	# --- RESULT / GAME OVER PANEL ---
	_result_panel = CenterContainer.new()
	_result_panel.anchor_right = 1.0
	_result_panel.anchor_bottom = 1.0
	_result_panel.visible = false
	_overlay_root.add_child(_result_panel)

	var r_card := _make_card(290)
	_result_panel.add_child(r_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	r_card.add_child(rv)
	_result_title = _styled_label("STAGE CLEAR!", Color("39ff14"), 20)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_result_title)
	_result_body = _styled_label("", Color.WHITE, 12)
	_result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_result_body)

	var r_btns := HBoxContainer.new()
	r_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	r_btns.add_theme_constant_override("separation", 8)
	rv.add_child(r_btns)
	var b_retry := _make_neon_button("RETRY", Color("00f5ff"), 115)
	b_retry.pressed.connect(func(): restart_requested.emit())
	r_btns.add_child(b_retry)
	_btn_next = _make_neon_button("NEXT STAGE", Color("39ff14"), 125)
	_btn_next.pressed.connect(func(): next_level_requested.emit())
	r_btns.add_child(_btn_next)

	var b_back := _make_neon_button("LEVEL SELECT", Color("ff2a85"), 150)
	b_back.custom_minimum_size.y = 28
	b_back.pressed.connect(func(): main_menu_requested.emit())
	var bw := CenterContainer.new()
	bw.add_child(b_back)
	rv.add_child(bw)

func _make_card(min_w: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(min_w, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.04, 0.16, 0.92)
	st.border_color = Color("00f5ff")
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(14)
	pc.add_theme_stylebox_override("panel", st)
	return pc

func _on_toggle_music() -> void:
	var on := Sfx.toggle_music()
	_music_btn.text = "MUSIC: ON" if on else "MUSIC: OFF"

func show_title() -> void:
	_top_bar.visible = false
	_touch_root.visible = false
	_lbl_combo.text = ""
	_title_panel.visible = true
	_pause_panel.visible = false
	_result_panel.visible = false
	_music_btn.text = "MUSIC: ON" if GameState.music_enabled else "MUSIC: OFF"

func show_gameplay() -> void:
	_top_bar.visible = true
	_touch_root.visible = true
	_title_panel.visible = false
	_pause_panel.visible = false
	_result_panel.visible = false
	_layout_touch_controls()

func show_pause(paused: bool) -> void:
	_pause_panel.visible = paused
	_touch_root.visible = not paused

func show_level_clear(summary: Dictionary) -> void:
	_touch_root.visible = false
	_result_panel.visible = true
	_result_title.text = "STAGE CLEAR!  RANK " + str(summary["rank"])
	_result_title.add_theme_color_override("font_color", Color("ffd166") if summary["rank"] == "S" else Color("39ff14"))
	var best_tag := "  ★ NEW BEST!" if summary["is_new_best"] else ""
	_result_body.text = "SCORE: %s%s\nTIME: %s (+%d)\nORBS: %d / %d" % [
		GameState.format_score(int(summary["score"])),
		best_tag,
		GameState.format_time(float(summary["time"])),
		int(summary["time_bonus"]),
		int(summary["orbs"]),
		int(summary["orbs_total"]),
	]
	_btn_next.visible = (GameState.current_level_index < GameState.LEVEL_NAMES.size() - 1)

func show_game_over() -> void:
	_touch_root.visible = false
	_result_panel.visible = true
	_result_title.text = "SYSTEM CRASHED!"
	_result_title.add_theme_color_override("font_color", Color("ff2a85"))
	_result_body.text = "SCORE: %s\nTIME: %s\nGET BACK ON THE NEON TRACK!" % [
		GameState.format_score(GameState.score),
		GameState.format_time(GameState.level_time),
	]
	_btn_next.visible = false

func _on_score_changed(new_score: int, combo: int) -> void:
	_lbl_score.text = GameState.format_score(new_score)
	if combo >= 2:
		_lbl_combo.text = "COMBO x%d!" % combo
	else:
		_lbl_combo.text = ""

func _on_health_changed(current: int, max_hp: int) -> void:
	for child in _hearts_box.get_children():
		child.queue_free()
	for i in range(max_hp):
		var tr := TextureRect.new()
		tr.texture = ArtFactory.get_tex("heart_full" if i < current else "heart_empty")
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		_hearts_box.add_child(tr)

func _on_speed_tier_changed(tier_name: String, tier_color: Color, _ratio: float) -> void:
	_lbl_speed_val.text = tier_name
	_lbl_speed_val.add_theme_color_override("font_color", tier_color)

func _on_level_changed(_idx: int, level_name: String) -> void:
	_lbl_level.text = level_name
