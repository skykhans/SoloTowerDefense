extends Control

@export var game_manager: GameManager
@export var map_root: Node2D

@onready var gold_label: Label = %GoldLabel
@onready var wave_progress_bar: ProgressBar = %WaveProgressBar
@onready var wave_label: Label = %WaveLabel
@onready var banner_panel: PanelContainer = %BannerPanel
@onready var tutorial_label: Label = %TutorialLabel
@onready var next_wave_button: Button = %NextWaveButton
@onready var speed_button: Button = %SpeedButton
@onready var pause_button: Button = %PauseButton
@onready var menu_button: Button = %MenuButton
@onready var settings_overlay: ColorRect = %SettingsOverlay
@onready var settings_card: PanelContainer = %SettingsCard
@onready var settings_title_label: Label = %SettingsTitleLabel
@onready var sfx_slider: HSlider = %SfxSlider
@onready var auto_wave_button: Button = %AutoWaveButton
@onready var default_speed_button: Button = %DefaultSpeedButton
@onready var crit_text_button: Button = %CritTextButton
@onready var vfx_button: Button = %VfxButton
@onready var restart_button: Button = %RestartButton
@onready var home_button: Button = %HomeButton
@onready var help_button: Button = %HelpButton
@onready var help_tip_label: Label = %HelpTipLabel
@onready var resume_button: Button = %ResumeButton
@onready var build_bar: HBoxContainer = %BuildBar
@onready var orbital_button: Button = %OrbitalButton
@onready var overclock_button: Button = %OverclockButton
@onready var boost_button: Button = %BoostButton
@onready var tower_panel: PanelContainer = %TowerPanel
@onready var tower_icon: TextureRect = %TowerIcon
@onready var tower_info_label: Label = %TowerInfoLabel
@onready var target_mode_button: Button = %TargetModeButton
@onready var upgrade_button: Button = %UpgradeButton
@onready var sell_button: Button = %SellButton
@onready var close_panel_button: Button = %ClosePanelButton
@onready var map_input_area: Control = %MapInputArea

var _build_buttons: Dictionary = {}
var _last_phase: String = ""
var _wave_banner_timer: float = 0.0

func _ready() -> void:
	next_wave_button.pressed.connect(func(): game_manager.start_wave())
	speed_button.pressed.connect(func(): game_manager.toggle_speed())
	pause_button.pressed.connect(func(): game_manager.toggle_pause())
	menu_button.pressed.connect(_open_settings)
	resume_button.pressed.connect(_close_settings)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	auto_wave_button.pressed.connect(_on_auto_wave_toggled)
	default_speed_button.pressed.connect(_on_default_speed_cycled)
	crit_text_button.pressed.connect(_on_crit_text_toggled)
	vfx_button.pressed.connect(_on_vfx_toggled)
	help_button.pressed.connect(func(): help_tip_label.visible = not help_tip_label.visible)
	restart_button.pressed.connect(func():
		_close_settings()
		game_manager.reset_battle()
	)
	home_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/HomeScene.tscn"))

	var s_style := StyleBoxFlat.new()
	s_style.bg_color = Color(0.99, 0.88, 0.64, 1.0)
	s_style.border_color = Color(0.42, 0.24, 0.14, 1.0)
	s_style.set_border_width_all(5)
	s_style.set_corner_radius_all(22)
	s_style.content_margin_left = 22
	s_style.content_margin_right = 22
	s_style.content_margin_top = 18
	s_style.content_margin_bottom = 18
	settings_card.add_theme_stylebox_override("panel", s_style)
	settings_title_label.add_theme_color_override("font_color", Color(0.32, 0.18, 0.10))
	help_tip_label.add_theme_color_override("font_color", Color(0.42, 0.24, 0.12))
	orbital_button.pressed.connect(func(): game_manager.cast_orbital_strike())
	overclock_button.pressed.connect(func(): game_manager.cast_overclock_surge())
	boost_button.pressed.connect(func(): game_manager.buy_tactical_boost())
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

func _process(delta: float) -> void:
	if _wave_banner_timer > 0.0:
		_wave_banner_timer = maxf(0.0, _wave_banner_timer - delta)
		if _wave_banner_timer == 0.0:
			_refresh_ui()
	if game_manager != null and (game_manager.orbital_cd > 0.0 or game_manager.overclock_cd > 0.0 or game_manager.overclock_remaining > 0.0):
		_refresh_skill_buttons()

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
		btn.custom_minimum_size = Vector2(58, 52)
		var vbox := VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 0)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(32, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tex_path: String = Tower.TEXTURE_MAP.get(type_id, "")
		if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
			icon.texture = load(tex_path)
		vbox.add_child(icon)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.32, 0.18, 0.10))
		lbl.text = "%d" % int(cfg["cost"])
		vbox.add_child(lbl)

		btn.add_child(vbox)
		btn.pressed.connect(func(): game_manager.select_build_tower_type(type_id))
		build_bar.add_child(btn)
		_build_buttons[type_id] = btn

func _refresh_ui() -> void:
	if game_manager == null:
		return
	var level := ConfigService.get_level_config(game_manager.current_level_id)
	gold_label.text = "%d" % game_manager.gold
	var target_w := int(level["target_wave"])
	wave_progress_bar.max_value = float(target_w)
	wave_progress_bar.value = float(game_manager.wave)
	wave_label.text = "%02d / %02d" % [game_manager.wave, target_w]
	_refresh_skill_buttons()

	if game_manager.phase == "idle" and game_manager.auto_wave_delay_remaining > 0.0:
		next_wave_button.text = "%.0fs" % ceili(game_manager.auto_wave_delay_remaining)
		next_wave_button.disabled = game_manager.is_paused
	elif game_manager.phase == "idle":
		next_wave_button.text = "▶"
		next_wave_button.disabled = game_manager.is_paused
	else:
		next_wave_button.text = "⚔"
		next_wave_button.disabled = true

	speed_button.text = "%.0fX" % game_manager.speed_multiplier
	pause_button.text = "▶" if game_manager.is_paused else "⏸"

	if _last_phase != game_manager.phase:
		if game_manager.phase == "spawning":
			_wave_banner_timer = 1.6
		_last_phase = game_manager.phase

	if game_manager.is_paused:
		banner_panel.visible = true
		tutorial_label.modulate = Color(1.0, 0.94, 0.72)
		tutorial_label.text = "⏸"
	elif _wave_banner_timer > 0.0 and game_manager.phase == "spawning" and (game_manager.wave % 5 == 0):
		banner_panel.visible = true
		tutorial_label.modulate = Color(1.0, 0.48, 0.45)
		tutorial_label.text = "⚠ BOSS · %02d" % game_manager.wave
	else:
		banner_panel.visible = false

	for type_id_key in _build_buttons.keys():
		var type_id := str(type_id_key)
		var btn: Button = _build_buttons[type_id_key]
		var cfg := ConfigService.get_tower_config(type_id)
		var cost := int(cfg["cost"])
		var is_selected: bool = (game_manager.selected_build_tower_type == type_id)
		btn.disabled = game_manager.gold < cost
		btn.modulate = Color(0.68, 1.0, 0.72) if is_selected else Color.WHITE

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
	var stars := "★".repeat(tower.level)
	var eff_crit := roundi(minf(0.85, tower.crit_chance + game_manager.get_effective_crit_bonus()) * 100.0)
	tower_info_label.text = "%s\n⚔%d ⚡%d%% ◎%.0f" % [stars, tower.damage, eff_crit, tower.attack_range]
	target_mode_button.text = "◎ %s" % tower.get_target_mode_label()
	if tower.can_upgrade():
		var up_cost := tower.get_upgrade_cost()
		upgrade_button.text = "⬆ %d" % up_cost
		upgrade_button.disabled = game_manager.gold < up_cost
	else:
		upgrade_button.text = "MAX"
		upgrade_button.disabled = true
	sell_button.text = "💰 +%d" % tower.get_sell_value()

func _refresh_skill_buttons() -> void:
	if game_manager == null:
		return
	if game_manager.orbital_cd > 0.0:
		orbital_button.text = "%.0fs" % ceili(game_manager.orbital_cd)
		orbital_button.disabled = true
	else:
		orbital_button.text = "Q"
		orbital_button.disabled = game_manager.enemies.is_empty() or game_manager.is_paused
	if game_manager.overclock_remaining > 0.0:
		overclock_button.text = "%.0fs" % ceili(game_manager.overclock_remaining)
		overclock_button.disabled = true
		overclock_button.modulate = Color(0.65, 0.96, 1.0)
	elif game_manager.overclock_cd > 0.0:
		overclock_button.text = "%.0fs" % ceili(game_manager.overclock_cd)
		overclock_button.disabled = true
		overclock_button.modulate = Color.WHITE
	else:
		overclock_button.text = "E"
		overclock_button.disabled = game_manager.is_paused
		overclock_button.modulate = Color.WHITE
	var boost_cost := game_manager.get_tactical_boost_cost()
	boost_button.text = "%d" % boost_cost
	boost_button.disabled = game_manager.gold < boost_cost

func _open_settings() -> void:
	if game_manager != null and not game_manager.is_paused:
		game_manager.toggle_pause()
	var lvl := ConfigService.get_level_config(game_manager.current_level_id if game_manager != null else 1)
	settings_title_label.text = "%02d · %s" % [int(lvl["id"]), str(lvl["name"])]
	sfx_slider.value = clampf(float(SaveService.data.get("sfx_volume", 0.8)) * 100.0, 0.0, 100.0)
	_refresh_settings_labels()
	help_tip_label.visible = false
	settings_overlay.visible = true

func _refresh_settings_labels() -> void:
	auto_wave_button.text = "⏱ 自动开波: %s" % ("开" if bool(SaveService.data.get("auto_wave_enabled", true)) else "关")
	default_speed_button.text = "⏩ 默认倍速: %.0fX" % clampf(float(SaveService.data.get("default_speed", 1.0)), 1.0, 3.0)
	crit_text_button.text = "⚡ 暴击飘字: %s" % ("开" if bool(SaveService.data.get("show_crit_text", true)) else "关")
	vfx_button.text = "✨ 粒子特效: %s" % ("开" if bool(SaveService.data.get("vfx_enabled", true)) else "关")

func _close_settings() -> void:
	settings_overlay.visible = false
	if game_manager != null and game_manager.is_paused:
		game_manager.toggle_pause()

func _on_sfx_slider_changed(val: float) -> void:
	SaveService.data["sfx_volume"] = clampf(val / 100.0, 0.0, 1.0)
	SaveService.data["audio_enabled"] = val > 1.0
	SaveService.save_data()

func _on_auto_wave_toggled() -> void:
	var cur := bool(SaveService.data.get("auto_wave_enabled", true))
	SaveService.data["auto_wave_enabled"] = not cur
	SaveService.save_data()
	_refresh_settings_labels()

func _on_default_speed_cycled() -> void:
	var sp := float(SaveService.data.get("default_speed", 1.0))
	sp = 2.0 if sp < 1.5 else (3.0 if sp < 2.5 else 1.0)
	SaveService.data["default_speed"] = sp
	SaveService.save_data()
	if game_manager != null:
		game_manager.speed_multiplier = sp
		game_manager.state_changed.emit()
	_refresh_settings_labels()

func _on_crit_text_toggled() -> void:
	SaveService.data["show_crit_text"] = not bool(SaveService.data.get("show_crit_text", true))
	SaveService.save_data()
	_refresh_settings_labels()

func _on_vfx_toggled() -> void:
	SaveService.data["vfx_enabled"] = not bool(SaveService.data.get("vfx_enabled", true))
	SaveService.save_data()
	_refresh_settings_labels()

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
		KEY_Q:
			game_manager.cast_orbital_strike()
		KEY_E:
			game_manager.cast_overclock_surge()
		KEY_ESCAPE:
			game_manager.select_build_tower_type("")
			game_manager.select_tower(null)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var idx := int(event.keycode - KEY_1)
			var level := ConfigService.get_level_config(game_manager.current_level_id)
			var types: Array = level.get("available_tower_types", [])
			if idx >= 0 and idx < types.size():
				game_manager.select_build_tower_type(str(types[idx]))
