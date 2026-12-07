extends CanvasLayer

var _dragging: bool = false
var _drag_offset: Vector2i = Vector2i.ZERO
var _min_btn: Button
var _max_btn: Button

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
	panel.offset_left = -120.0
	panel.offset_top = 14.0
	panel.offset_right = -18.0
	panel.offset_bottom = 54.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	panel.theme = preload("res://assets/themes/tactical_theme.tres")
	panel.theme_type_variation = &"InsetPanel"
	panel.gui_input.connect(_on_drag_gui_input)
	add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(hbox)

	_min_btn = _make_win_btn("─")
	_min_btn.pressed.connect(_on_minimize_pressed)
	hbox.add_child(_min_btn)

	_max_btn = _make_win_btn("□")
	_max_btn.pressed.connect(_on_maximize_pressed)
	hbox.add_child(_max_btn)

	var close_btn := _make_win_btn("✕")
	close_btn.pressed.connect(func(): get_tree().quit())
	hbox.add_child(close_btn)

	_refresh_max_icon()

func _make_win_btn(label_txt: String) -> Button:
	var btn := Button.new()
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(26, 24)
	btn.theme_type_variation = &"WindowButton"
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_NONE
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
