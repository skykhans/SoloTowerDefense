extends CanvasLayer

class WinGlyph extends Control:
	var kind: String = "minimize"
	const GLYPH_COLOR := Color(0.3137, 0.2235, 0.1412, 1.0)

	func _init(glyph_kind: String) -> void:
		kind = glyph_kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func set_kind(glyph_kind: String) -> void:
		if kind != glyph_kind:
			kind = glyph_kind
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		match kind:
			"minimize":
				draw_line(c + Vector2(-5.0, 0.5), c + Vector2(5.0, 0.5), GLYPH_COLOR, 1.5, true)
			"maximize":
				draw_rect(Rect2(c - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), GLYPH_COLOR, false, 1.5)
			"restore":
				draw_rect(Rect2(c + Vector2(-4.5, -2.5), Vector2(7.0, 7.0)), GLYPH_COLOR, false, 1.4)
				draw_polyline(PackedVector2Array([
					c + Vector2(-2.5, -2.5),
					c + Vector2(-2.5, -4.5),
					c + Vector2(4.5, -4.5),
					c + Vector2(4.5, 2.5),
					c + Vector2(2.5, 2.5),
				]), GLYPH_COLOR, 1.4, true)
			"close":
				draw_line(c + Vector2(-4.5, -4.5), c + Vector2(4.5, 4.5), GLYPH_COLOR, 1.5, true)
				draw_line(c + Vector2(4.5, -4.5), c + Vector2(-4.5, 4.5), GLYPH_COLOR, 1.5, true)

var _dragging: bool = false
var _drag_offset: Vector2i = Vector2i.ZERO
var _min_btn: Button
var _max_btn: Button
var _max_glyph: WinGlyph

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
	panel.offset_bottom = 52.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	panel.theme = preload("res://assets/themes/tactical_theme.tres")
	panel.theme_type_variation = &"InsetPanel"
	panel.gui_input.connect(_on_drag_gui_input)
	add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(hbox)

	_min_btn = _make_win_btn("minimize", "最小化")
	_min_btn.pressed.connect(_on_minimize_pressed)
	hbox.add_child(_min_btn)

	_max_btn = _make_win_btn("maximize", "最大化")
	_max_glyph = _max_btn.get_child(0) as WinGlyph
	_max_btn.pressed.connect(_on_maximize_pressed)
	hbox.add_child(_max_btn)

	var close_btn := _make_win_btn("close", "关闭")
	close_btn.pressed.connect(func(): get_tree().quit())
	hbox.add_child(close_btn)

	_refresh_max_icon()

func _make_win_btn(glyph_kind: String, hint: String) -> Button:
	var btn := Button.new()
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(26, 22)
	btn.theme_type_variation = &"WindowButton"
	btn.tooltip_text = hint
	btn.accessibility_name = hint
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_child(WinGlyph.new(glyph_kind))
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
	if _max_btn == null or _max_glyph == null or DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var is_max := (mode == DisplayServer.WINDOW_MODE_MAXIMIZED or mode == DisplayServer.WINDOW_MODE_FULLSCREEN)
	_max_glyph.set_kind("restore" if is_max else "maximize")
	_max_btn.tooltip_text = "还原" if is_max else "最大化"
	_max_btn.accessibility_name = _max_btn.tooltip_text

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
