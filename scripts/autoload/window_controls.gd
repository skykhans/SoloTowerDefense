extends CanvasLayer

var _dragging: bool = false
var _drag_offset: Vector2i = Vector2i.ZERO
var _min_btn: Button
var _max_btn: Button
var _close_btn: Button

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Top-edge invisible drag strip (y = 0..8) for moving borderless window
	var drag_strip := Control.new()
	drag_strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	drag_strip.custom_minimum_size = Vector2(0, 8)
	drag_strip.offset_bottom = 8.0
	drag_strip.gui_input.connect(_on_drag_gui_input)
	add_child(drag_strip)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -124.0
	panel.offset_top = 8.0
	panel.offset_right = -10.0
	panel.offset_bottom = 44.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.38, 0.22, 0.13, 0.92)
	style.border_color = Color(0.86, 0.68, 0.44, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", style)
	panel.gui_input.connect(_on_drag_gui_input)
	add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(hbox)

	_min_btn = _make_win_btn("─", Color(0.98, 0.94, 0.85), Color(1.0, 0.98, 0.92), Color(0.32, 0.18, 0.10))
	_min_btn.pressed.connect(_on_minimize_pressed)
	hbox.add_child(_min_btn)

	_max_btn = _make_win_btn("□", Color(0.98, 0.94, 0.85), Color(1.0, 0.98, 0.92), Color(0.32, 0.18, 0.10))
	_max_btn.pressed.connect(_on_maximize_pressed)
	hbox.add_child(_max_btn)

	_close_btn = _make_win_btn("✕", Color(0.98, 0.42, 0.44), Color(1.0, 0.54, 0.54), Color.WHITE)
	_close_btn.pressed.connect(func(): get_tree().quit())
	hbox.add_child(_close_btn)

	_refresh_max_icon()

func _make_win_btn(label_txt: String, bg_col: Color, hover_col: Color, font_col: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(30, 26)
	btn.text = label_txt
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.focus_mode = Control.FOCUS_NONE

	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = Color(0.55, 0.34, 0.18, 1.0)
	st.set_border_width_all(1)
	st.border_width_bottom = 2
	st.set_corner_radius_all(8)
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	btn.add_theme_stylebox_override("normal", st)

	var st_h := st.duplicate()
	st_h.bg_color = hover_col
	btn.add_theme_stylebox_override("hover", st_h)

	var st_p := st.duplicate()
	st_p.bg_color = bg_col.darkened(0.12)
	btn.add_theme_stylebox_override("pressed", st_p)
	return btn

func _on_minimize_pressed() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)

func _on_maximize_pressed() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_MAXIMIZED or mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	_refresh_max_icon()

func _refresh_max_icon() -> void:
	if _max_btn == null or DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var is_max := (mode == DisplayServer.WINDOW_MODE_MAXIMIZED or mode == DisplayServer.WINDOW_MODE_FULLSCREEN)
	_max_btn.text = "❐" if is_max else "□"

func _on_drag_gui_input(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_offset = DisplayServer.mouse_get_position() - DisplayServer.window_get_position()
		else:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		DisplayServer.window_set_position(DisplayServer.mouse_get_position() - _drag_offset)
