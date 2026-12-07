extends Control

@export var game_manager: GameManager
@export var map_root: Node2D

@onready var status_label: Label = %StatusLabel
@onready var tutorial_label: Label = %TutorialLabel
@onready var next_wave_button: Button = %NextWaveButton
@onready var speed_button: Button = %SpeedButton
@onready var pause_button: Button = %PauseButton
@onready var restart_button: Button = %RestartButton
@onready var home_button: Button = %HomeButton
@onready var build_bar: HBoxContainer = %BuildBar
@onready var tower_panel: PanelContainer = %TowerPanel
@onready var tower_icon: TextureRect = %TowerIcon
@onready var tower_info_label: Label = %TowerInfoLabel
@onready var target_mode_button: Button = %TargetModeButton
@onready var upgrade_button: Button = %UpgradeButton
@onready var sell_button: Button = %SellButton
@onready var close_panel_button: Button = %ClosePanelButton
@onready var map_input_area: Control = %MapInputArea

var _build_buttons: Dictionary = {}

func _ready() -> void:
	next_wave_button.pressed.connect(func(): game_manager.start_wave())
	speed_button.pressed.connect(func(): game_manager.toggle_speed())
	pause_button.pressed.connect(func(): game_manager.toggle_pause())
	restart_button.pressed.connect(func(): game_manager.restart_battle() if game_manager.has_method("restart_battle") else game_manager.reset_battle())
	home_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/HomeScene.tscn"))
	target_mode_button.pressed.connect(func(): game_manager.cycle_selected_tower_target_mode())
	upgrade_button.pressed.connect(func(): game_manager.upgrade_selected_tower())
	sell_button.pressed.connect(func(): game_manager.sell_selected_tower())
	close_panel_button.pressed.connect(func(): game_manager.select_tower(null))

	map_input_area.gui_input.connect(_on_map_gui_input)

	if game_manager != null:
		game_manager.state_changed.connect(_refresh_ui)
		game_manager.tower_selected.connect(_on_tower_selected)

	_rebuild_tower_buttons()
	_refresh_ui()
	_on_tower_selected(null)

func _rebuild_tower_buttons() -> void:
	for child in build_bar.get_children():
		child.queue_free()
	_build_buttons.clear()

	if game_manager == null:
		return
	var level := ConfigService.get_level_config(game_manager.current_level_id)
	var types: Array = level.get("available_tower_types", [])
	for idx in range(types.size()):
		var type_id := str(types[idx])
		var cfg := ConfigService.get_tower_config(type_id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(152, 54)
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tex_path: String = Tower.TEXTURE_MAP.get(type_id, "")
		if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
			icon.texture = load(tex_path)
		row.add_child(icon)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.text = "[%d] %s\n%d 金币" % [idx + 1, str(cfg["name"]), int(cfg["cost"])]
		row.add_child(lbl)

		btn.add_child(row)
		btn.pressed.connect(func(): game_manager.select_build_tower_type(type_id))
		build_bar.add_child(btn)
		_build_buttons[type_id] = btn

func _refresh_ui() -> void:
	if game_manager == null:
		return
	var level := ConfigService.get_level_config(game_manager.current_level_id)
	status_label.text = "第 %d 关「%s」  |  生命: %d  |  金币: %d  |  波次: %d/%d  |  击杀: %d" % [
		game_manager.current_level_id,
		str(level["name"]),
		game_manager.lives,
		game_manager.gold,
		game_manager.wave,
		int(level["target_wave"]),
		game_manager.kills,
	]

	if game_manager.phase == "idle" and game_manager.auto_wave_delay_remaining > 0.0:
		next_wave_button.text = "立即开波 (%.1fs)" % game_manager.auto_wave_delay_remaining
		next_wave_button.disabled = game_manager.is_paused
	elif game_manager.phase == "idle":
		next_wave_button.text = "开始第 %d 波" % game_manager.wave
		next_wave_button.disabled = game_manager.is_paused
	else:
		next_wave_button.text = "波次进行中..."
		next_wave_button.disabled = true

	speed_button.text = "%.0fx" % game_manager.speed_multiplier
	pause_button.text = "继续" if game_manager.is_paused else "暂停"

	match game_manager.tutorial_step:
		"build":
			tutorial_label.visible = true
			tutorial_label.text = "提示: 选下方炮塔点击空地建造；空闲时点击障碍物可集火拆除赚金币！"
		"start_wave":
			tutorial_label.visible = true
			tutorial_label.text = "新手引导: 炮塔已就位，等待倒计时或点击「立即开波」开始防御！"
		"upgrade":
			tutorial_label.visible = true
			tutorial_label.text = "新手引导: 点击已建造的炮塔可查看属性、升级或出售。"
		_:
			tutorial_label.visible = false

	for type_id_key in _build_buttons.keys():
		var type_id := str(type_id_key)
		var btn: Button = _build_buttons[type_id_key]
		var cfg := ConfigService.get_tower_config(type_id)
		var cost := int(cfg["cost"])
		var is_selected: bool = (game_manager.selected_build_tower_type == type_id)
		btn.disabled = game_manager.gold < cost
		btn.modulate = Color(0.75, 1.0, 0.78) if is_selected else Color.WHITE

	if game_manager.selected_tower != null and is_instance_valid(game_manager.selected_tower):
		_on_tower_selected(game_manager.selected_tower)

func _on_tower_selected(tower: Tower) -> void:
	if tower == null or not is_instance_valid(tower):
		tower_panel.visible = false
		return
	tower_panel.visible = true
	var cfg := ConfigService.get_tower_config(tower.tower_type)
	var tex_path: String = Tower.TEXTURE_MAP.get(tower.tower_type, "")
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		tower_icon.texture = load(tex_path)
	var stars := "★".repeat(tower.level) + "☆".repeat(Tower.MAX_LEVEL - tower.level)
	tower_info_label.text = "%s %s\n伤害: %d  射程: %.0f\n攻速: %.2fs" % [
		str(cfg["name"]),
		stars,
		tower.damage,
		tower.attack_range,
		tower.fire_interval,
	]
	target_mode_button.text = "优先: %s" % tower.get_target_mode_label()
	if tower.can_upgrade():
		var up_cost := tower.get_upgrade_cost()
		upgrade_button.text = "升级 (%d 金币)" % up_cost
		upgrade_button.disabled = game_manager.gold < up_cost
	else:
		upgrade_button.text = "已满级"
		upgrade_button.disabled = true
	sell_button.text = "出售 (+%d 金币)" % tower.get_sell_value()

func _on_map_gui_input(event: InputEvent) -> void:
	if game_manager == null or map_root == null:
		return
	if event is InputEventMouseMotion:
		var local_pos := map_root.to_local(event.global_position)
		game_manager.handle_map_hover(local_pos)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			game_manager.select_build_tower_type("")
			game_manager.select_tower(null)
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			var local_pos := map_root.to_local(event.global_position)
			game_manager.handle_map_click(local_pos)

func _unhandled_input(event: InputEvent) -> void:
	if game_manager == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE:
			game_manager.toggle_pause()
		KEY_F, KEY_ENTER:
			game_manager.start_wave()
		KEY_ESCAPE:
			game_manager.select_build_tower_type("")
			game_manager.select_tower(null)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var idx := int(event.keycode - KEY_1)
			var level := ConfigService.get_level_config(game_manager.current_level_id)
			var types: Array = level.get("available_tower_types", [])
			if idx >= 0 and idx < types.size():
				game_manager.select_build_tower_type(str(types[idx]))
