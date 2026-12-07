extends Control

const Icons := preload("res://scripts/ui/ui_icons.gd")

@export var game_manager: GameManager
@export var map_root: Node2D

@onready var gold_label: Label = %GoldLabel
@onready var lives_label: Label = %LivesLabel
@onready var wave_progress_bar: ProgressBar = %WaveProgressBar
@onready var wave_label: Label = %WaveLabel
@onready var banner_panel: PanelContainer = %BannerPanel
@onready var tutorial_label: Label = %TutorialLabel
@onready var next_wave_button: Button = %NextWaveButton
@onready var speed_button: Button = %SpeedButton
@onready var pause_button: Button = %PauseButton
@onready var menu_button: Button = %MenuButton
@onready var settings_overlay: ColorRect = %SettingsOverlay
@onready var settings_title_label: Label = %SettingsTitleLabel
@onready var bgm_mute_button: Button = %BgmMuteButton
@onready var bgm_slider: HSlider = %BgmSlider
@onready var bgm_value_label: Label = %BgmValueLabel
@onready var sfx_mute_button: Button = %SfxMuteButton
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_value_label: Label = %SfxValueLabel
@onready var auto_wave_button: Button = %AutoWaveButton
@onready var default_speed_button: Button = %DefaultSpeedButton
@onready var crit_text_button: Button = %CritTextButton
@onready var vfx_button: Button = %VfxButton
@onready var restart_button: Button = %RestartButton
@onready var quit_game_button: Button = %QuitGameButton
@onready var home_button: Button = %HomeButton
@onready var help_button: Button = %HelpButton
@onready var help_tip_label: Label = %HelpTipLabel
@onready var resume_button: Button = %ResumeButton
@onready var orbital_button: Button = %OrbitalButton
@onready var freeze_button: Button = %FreezeButton
@onready var overclock_button: Button = %OverclockButton
@onready var heal_button: Button = %HealButton
@onready var boost_button: Button = %BoostButton
@onready var quick_build_popup: PanelContainer = %QuickBuildPopup
@onready var quick_build_row: HBoxContainer = %QuickBuildRow
@onready var tower_panel: PanelContainer = %TowerPanel
@onready var tower_icon: TextureRect = %TowerIcon
@onready var tower_info_label: Label = %TowerInfoLabel
@onready var target_mode_button: Button = %TargetModeButton
@onready var upgrade_button: Button = %UpgradeButton
@onready var sell_button: Button = %SellButton
@onready var close_panel_button: Button = %ClosePanelButton
@onready var map_input_area: Control = %MapInputArea

var _last_phase: String = ""
var _wave_banner_timer: float = 0.0
var _notice_banner_timer: float = 0.0
var _notice_banner_text: String = ""
var _has_hover_pos: bool = false
var _last_hover_global_pos: Vector2 = Vector2.ZERO
var _quick_build_pos: Vector2 = Vector2.INF
var _syncing_settings: bool = false
var _last_sfx_preview_msec: int = 0

func _ready() -> void:
	_configure_action_icons()
	next_wave_button.pressed.connect(func(): game_manager.start_wave())
	speed_button.pressed.connect(func(): game_manager.toggle_speed())
	pause_button.pressed.connect(func(): game_manager.toggle_pause())
	menu_button.pressed.connect(_open_settings)
	resume_button.pressed.connect(_close_settings)
	bgm_mute_button.pressed.connect(_on_bgm_mute_toggled)
	bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	sfx_mute_button.pressed.connect(_on_sfx_mute_toggled)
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
	quit_game_button.pressed.connect(func(): get_tree().quit())

	orbital_button.pressed.connect(func(): game_manager.use_battle_item("bomb"))
	freeze_button.pressed.connect(func(): game_manager.use_battle_item("freeze"))
	overclock_button.pressed.connect(func(): game_manager.use_battle_item("shield"))
	heal_button.pressed.connect(func(): game_manager.use_battle_item("heal"))
	boost_button.pressed.connect(func(): game_manager.buy_tactical_boost())
	target_mode_button.pressed.connect(func(): game_manager.cycle_selected_tower_target_mode())
	upgrade_button.pressed.connect(func(): game_manager.upgrade_selected_tower())
	sell_button.pressed.connect(func(): game_manager.sell_selected_tower())
	close_panel_button.pressed.connect(func(): game_manager.select_tower(null))

	map_input_area.gui_input.connect(_on_map_gui_input)

	if game_manager != null:
		game_manager.state_changed.connect(_refresh_ui)
		game_manager.tower_selected.connect(_on_tower_selected)
		game_manager.quick_build_requested.connect(_on_quick_build_requested)
		game_manager.banner_requested.connect(_on_banner_requested)

	_refresh_ui()
	_on_tower_selected(null)

func _configure_action_icons() -> void:
	Icons.apply(bgm_mute_button, Icons.Kind.SOUND, "开关背景音乐", 18)
	Icons.apply(sfx_mute_button, Icons.Kind.SOUND, "开关游戏音效", 18)
	Icons.apply(next_wave_button, Icons.Kind.PLAY, "开始波次")
	Icons.apply(speed_button, Icons.Kind.SPEED, "切换倍速", 34)
	Icons.apply(pause_button, Icons.Kind.PAUSE, "暂停", 30)
	Icons.apply(menu_button, Icons.Kind.SETTINGS, "设置", 30)
	Icons.apply(target_mode_button, Icons.Kind.TARGET, "切换攻击目标", 18)
	Icons.apply(upgrade_button, Icons.Kind.UPGRADE, "升级炮台", 18)
	Icons.apply(sell_button, Icons.Kind.SELL, "出售炮台", 18)
	Icons.apply(close_panel_button, Icons.Kind.CLOSE, "关闭炮台详情", 16)
	Icons.apply(auto_wave_button, Icons.Kind.AUTO, "自动开波")
	Icons.apply(default_speed_button, Icons.Kind.SPEED, "默认倍速", 34)
	Icons.apply_texture(crit_text_button, preload("res://assets/textures/ui/icon_crit.png"), "暴击飘字", 26)
	Icons.apply(vfx_button, Icons.Kind.SPARK, "粒子特效")
	Icons.apply(home_button, Icons.Kind.HOME, "返回选关")
	Icons.apply(help_button, Icons.Kind.HELP, "操作帮助")
	Icons.apply(restart_button, Icons.Kind.RESTART, "重开本局")
	Icons.apply(quit_game_button, Icons.Kind.EXIT, "退出游戏")
	Icons.apply(resume_button, Icons.Kind.PLAY, "继续游戏", 24)

func _process(delta: float) -> void:
	if _notice_banner_timer > 0.0:
		_notice_banner_timer = maxf(0.0, _notice_banner_timer - delta)
		if _notice_banner_timer == 0.0:
			_notice_banner_text = ""
			_refresh_ui()
	if _wave_banner_timer > 0.0:
		_wave_banner_timer = maxf(0.0, _wave_banner_timer - delta)
		if _wave_banner_timer == 0.0:
			_refresh_ui()
	if game_manager != null and game_manager.has_active_item_cooldowns():
		_refresh_skill_buttons()
	_update_map_cursor()

var _badge_style: StyleBoxFlat = null

func _get_badge_style() -> StyleBoxFlat:
	if _badge_style == null:
		_badge_style = StyleBoxFlat.new()
		_badge_style.bg_color = Color(0.18, 0.13, 0.09, 0.88)
		_badge_style.border_width_left = 1
		_badge_style.border_width_top = 1
		_badge_style.border_width_right = 1
		_badge_style.border_width_bottom = 1
		_badge_style.border_color = Color(0.86, 0.70, 0.44, 0.55)
		_badge_style.corner_radius_top_left = 6
		_badge_style.corner_radius_top_right = 6
		_badge_style.corner_radius_bottom_left = 6
		_badge_style.corner_radius_bottom_right = 6
		_badge_style.content_margin_left = 4
		_badge_style.content_margin_right = 4
		_badge_style.content_margin_top = 0
		_badge_style.content_margin_bottom = 0
	return _badge_style

func _set_corner_badge(btn: Button, badge_text: String, text_color: Color = Color("#fff4d2")) -> void:
	var panel: PanelContainer = btn.get_meta("_corner_badge_panel") if btn.has_meta("_corner_badge_panel") else null
	var lbl: Label = btn.get_meta("_corner_badge_lbl") if btn.has_meta("_corner_badge_lbl") else null
	if panel == null:
		panel = PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		panel.offset_left = -2
		panel.offset_top = -2
		panel.offset_right = -2
		panel.offset_bottom = -2
		panel.add_theme_stylebox_override("panel", _get_badge_style())
		lbl = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(lbl)
		btn.add_child(panel)
		btn.set_meta("_corner_badge_panel", panel)
		btn.set_meta("_corner_badge_lbl", lbl)
	lbl.text = badge_text
	lbl.add_theme_color_override("font_color", text_color)
	panel.visible = not badge_text.is_empty()

func _create_build_button(type_id: String, cfg: Dictionary) -> Button:
	var button := Button.new()
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(56, 52)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 40)
	button.icon = load(Tower.get_tier_texture_path(type_id, 1))
	button.tooltip_text = "%s · %d 金币" % [str(cfg["name"]), int(cfg["cost"])]
	_set_corner_badge(button, str(cfg["cost"]), Color("#ffd96b"))
	return button

func _refresh_ui() -> void:
	if game_manager == null:
		return
	var level := ConfigService.get_level_config(game_manager.current_level_id)
	gold_label.text = str(game_manager.gold)
	lives_label.text = str(game_manager.lives)
	lives_label.tooltip_text = "生命 %d · 护盾 %d" % [game_manager.lives, game_manager.guardian_shield]
	var target_w := int(level["target_wave"])
	wave_progress_bar.max_value = float(target_w)
	wave_progress_bar.value = float(game_manager.wave)
	wave_label.text = "%02d / %02d" % [game_manager.wave, target_w]
	_refresh_skill_buttons()

	if game_manager.phase == "idle" and game_manager.auto_wave_delay_remaining > 0.0 and SaveService.data.get("auto_wave_enabled", true):
		next_wave_button.visible = true
		Icons.set_value(next_wave_button, "%ds" % ceili(game_manager.auto_wave_delay_remaining))
		Icons.describe(next_wave_button, "立即开始波次")
		next_wave_button.disabled = game_manager.is_paused
	elif game_manager.phase == "idle":
		next_wave_button.visible = true
		Icons.set_value(next_wave_button, "")
		Icons.describe(next_wave_button, "开始波次")
		next_wave_button.disabled = game_manager.is_paused
	else:
		next_wave_button.visible = false

	Icons.set_value(speed_button, _format_speed_text(game_manager.speed_multiplier))
	pause_button.icon = Icons.texture(Icons.Kind.PLAY if game_manager.is_paused else Icons.Kind.PAUSE)
	Icons.describe(pause_button, "继续" if game_manager.is_paused else "暂停")
	pause_button.theme_type_variation = &"SelectedButton" if game_manager.is_paused else &""

	if _last_phase != game_manager.phase:
		if game_manager.phase == "spawning":
			_wave_banner_timer = 1.6
		_last_phase = game_manager.phase

	if game_manager.is_paused:
		banner_panel.visible = true
		tutorial_label.text = "已暂停"
	elif _notice_banner_timer > 0.0 and not _notice_banner_text.is_empty():
		banner_panel.visible = true
		tutorial_label.text = _notice_banner_text
	elif _wave_banner_timer > 0.0 and game_manager.phase == "spawning" and (game_manager.wave % 5 == 0 or game_manager.wave == target_w):
		banner_panel.visible = true
		if game_manager.wave == target_w:
			const TRAIT_NAMES := {"split_swarm": "裂影分身", "barrier": "铁壁护盾", "frenzy": "狂战疾走", "summon": "统帅召唤"}
			var roster_lvl := clampi(int(level.get("bg_level_id", game_manager.current_level_id)), 1, 30) if game_manager.current_level_id == 101 else clampi(game_manager.current_level_id, 1, 30)
			var traits := ["split_swarm", "barrier", "frenzy", "summon"]
			var bt: String = traits[(roster_lvl - 1) % traits.size()]
			tutorial_label.text = "第 %02d 波 · BOSS来袭 (%s)" % [game_manager.wave, TRAIT_NAMES.get(bt, "首领")]
		else:
			tutorial_label.text = "第 %02d 波 · 精英来袭" % game_manager.wave
	else:
		banner_panel.visible = false
	if banner_panel.visible:
		banner_panel.reset_size()
		var vp_w := get_viewport_rect().size.x
		if vp_w <= 0.0:
			vp_w = 1280.0
		banner_panel.position = Vector2((vp_w - banner_panel.size.x) * 0.5, 66.0)

	if game_manager.selected_tower != null and is_instance_valid(game_manager.selected_tower):
		_on_tower_selected(game_manager.selected_tower)

func _on_tower_selected(tower: Tower) -> void:
	if tower == null or not is_instance_valid(tower):
		tower_panel.visible = false
		return
	tower_panel.visible = true
	var cfg := ConfigService.get_tower_config(tower.tower_type)
	var tex_path: String = Tower.get_tier_texture_path(tower.tower_type, tower.level)
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		tower_icon.texture = load(tex_path)
	var stars := "★".repeat(tower.level) + "☆".repeat(Tower.MAX_LEVEL - tower.level)
	var eff_crit := roundi(minf(0.85, tower.crit_chance + game_manager.get_effective_crit_bonus()) * 100.0)
	var trait_txt := tower.get_tier_trait_label()
	tower_info_label.text = "%s  %s\n%s\n攻击 %d · 间隔 %.2fs · 射程 %.0f\n暴击 %d%% (×%.2f)%s" % [
		str(cfg["name"]), stars, trait_txt, tower.damage, tower.fire_interval, tower.attack_range,
		eff_crit, tower.crit_multiplier,
		(" · 减速 %.0f%%" % ((1.0 - tower.slow_factor) * 100.0)) if tower.slow_factor < 0.99 else ""
	]
	Icons.set_value(target_mode_button, tower.get_target_mode_label())
	Icons.describe(target_mode_button, "切换攻击目标 · %s" % target_mode_button.text)
	if tower.can_upgrade():
		var up_cost := tower.get_upgrade_cost()
		Icons.set_value(upgrade_button, str(up_cost))
		Icons.describe(upgrade_button, "升级 · %d 金币" % up_cost)
		upgrade_button.disabled = game_manager.gold < up_cost
	else:
		Icons.set_value(upgrade_button, "")
		Icons.describe(upgrade_button, "已满级")
		upgrade_button.disabled = true
	Icons.set_value(sell_button, "+%d" % tower.get_sell_value())
	Icons.describe(sell_button, "出售 · +%d 金币" % tower.get_sell_value())
	_position_tower_panel(tower)

func _position_tower_panel(tower: Tower) -> void:
	tower_panel.reset_size()
	var panel_size := tower_panel.size
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var tower_pos: Vector2 = map_root.to_global(tower.position) if map_root != null else tower.global_position
	const GAP := 44.0
	const MARGIN := 16.0
	const TOP_SAFE := 68.0
	const BOTTOM_SAFE := 76.0
	var px := tower_pos.x + GAP
	if px + panel_size.x > vp_size.x - MARGIN:
		px = tower_pos.x - GAP - panel_size.x
	px = clampf(px, MARGIN, maxf(MARGIN, vp_size.x - panel_size.x - MARGIN))
	var py := clampf(tower_pos.y - panel_size.y * 0.5, TOP_SAFE, maxf(TOP_SAFE, vp_size.y - BOTTOM_SAFE - panel_size.y))
	tower_panel.position = Vector2(px, py)

func _refresh_skill_buttons() -> void:
	if game_manager == null:
		return
	_update_item_button(orbital_button, "bomb")
	_update_item_button(freeze_button, "freeze")
	_update_item_button(overclock_button, "shield", game_manager.overclock_remaining)
	_update_item_button(heal_button, "heal")
	var boost_cost := game_manager.get_tactical_boost_cost()
	boost_button.text = ""
	_set_corner_badge(boost_button, "%d" % boost_cost, Color("#ffd96b"))
	boost_button.tooltip_text = "战术增幅 · %d 金币" % boost_cost
	boost_button.disabled = game_manager.gold < boost_cost

func _update_item_button(btn: Button, item_id: String, active_rem: float = 0.0) -> void:
	var cd := game_manager.get_item_cooldown(item_id)
	var count := SaveService.get_item_count(item_id)
	var cfg := ConfigService.get_battle_item_config(item_id)
	var fb_gold := int(cfg.get("gold_fallback", 80))
	btn.tooltip_text = "%s [%s]\n%s" % [str(cfg["name"]), str(cfg["hotkey"]), str(cfg["desc"])]
	btn.text = ""
	var needs_enemy := (item_id == "bomb" or item_id == "freeze")
	if active_rem > 0.0:
		_set_corner_badge(btn, "%.0fs" % ceili(active_rem), Color("#8de6ff"))
		btn.disabled = true
	elif cd > 0.0:
		_set_corner_badge(btn, "%.0fs" % ceili(cd), Color("#ffc78a"))
		btn.disabled = true
	elif count > 0:
		_set_corner_badge(btn, "×%d" % count, Color("#fff4d2"))
		btn.disabled = game_manager.is_paused or (needs_enemy and game_manager.enemies.is_empty())
	else:
		_set_corner_badge(btn, "%dg" % fb_gold, Color("#ffd96b"))
		btn.disabled = game_manager.is_paused or game_manager.gold < fb_gold or (needs_enemy and game_manager.enemies.is_empty())

func _clear_quick_build() -> void:
	_quick_build_pos = Vector2.INF
	quick_build_popup.visible = false
	if game_manager != null and game_manager.build_spot_manager != null:
		game_manager.build_spot_manager.set_quick_build_marker(Vector2.INF)

func _on_quick_build_requested(local_pos: Vector2) -> void:
	if local_pos == Vector2.INF:
		_clear_quick_build()
		return
	if quick_build_popup.visible and _quick_build_pos.distance_squared_to(local_pos) <= 1.0:
		_clear_quick_build()
		return
	_quick_build_pos = local_pos
	if game_manager != null and game_manager.build_spot_manager != null:
		game_manager.build_spot_manager.set_quick_build_marker(local_pos)
	for child in quick_build_row.get_children():
		quick_build_row.remove_child(child)
		child.queue_free()
	var level := ConfigService.get_level_config(game_manager.current_level_id)
	var types: Array = level.get("available_tower_types", [])
	for tid_v in types:
		var tid := str(tid_v)
		var cfg := ConfigService.get_tower_config(tid)
		var cost := int(cfg["cost"])
		var qbtn := _create_build_button(tid, cfg)
		qbtn.disabled = game_manager.gold < cost
		qbtn.pressed.connect(func():
			_clear_quick_build()
			game_manager.create_tower(tid, local_pos)
		)
		quick_build_row.add_child(qbtn)
	var screen_pos := map_root.to_global(local_pos)
	var pop_w := maxf(260.0, types.size() * 64.0 + 26.0)
	quick_build_popup.size = Vector2(pop_w, 68.0)
	quick_build_popup.reset_size()
	var pop_h := maxf(68.0, quick_build_popup.size.y)
	var px := clampf(screen_pos.x - pop_w * 0.5, 16.0, 1280.0 - pop_w - 16.0)
	var py := screen_pos.y - pop_h - 40.0
	if py < 66.0:
		py = screen_pos.y + 40.0
	quick_build_popup.position = Vector2(px, py)
	quick_build_popup.visible = true

func _open_settings() -> void:
	_clear_quick_build()
	if game_manager != null and not game_manager.is_paused:
		game_manager.toggle_pause()
	var lvl := ConfigService.get_level_config(game_manager.current_level_id if game_manager != null else 1)
	settings_title_label.text = "%02d · %s" % [int(lvl["id"]), str(lvl["name"])]
	_sync_audio_controls()
	_refresh_settings_labels()
	help_tip_label.visible = false
	settings_overlay.visible = true

func _sync_audio_controls() -> void:
	_syncing_settings = true
	var bgm_on := bool(SaveService.data.get("bgm_enabled", true))
	var bgm_pct := clampf(float(SaveService.data.get("bgm_volume", 0.45)) * 100.0, 0.0, 100.0)
	bgm_slider.value = bgm_pct
	bgm_value_label.text = ("%d%%" % roundi(bgm_pct)) if bgm_on else "静音"
	bgm_mute_button.icon = Icons.texture(Icons.Kind.SOUND if (bgm_on and bgm_pct > 1.0) else Icons.Kind.MUTE)
	Icons.describe(bgm_mute_button, "关闭背景音乐" if bgm_on else "开启背景音乐")
	var sfx_on := bool(SaveService.data.get("audio_enabled", true))
	var sfx_pct := clampf(float(SaveService.data.get("sfx_volume", 0.8)) * 100.0, 0.0, 100.0)
	sfx_slider.value = sfx_pct
	sfx_value_label.text = ("%d%%" % roundi(sfx_pct)) if sfx_on else "静音"
	sfx_mute_button.icon = Icons.texture(Icons.Kind.SOUND if (sfx_on and sfx_pct > 1.0) else Icons.Kind.MUTE)
	Icons.describe(sfx_mute_button, "关闭游戏音效" if sfx_on else "开启游戏音效")
	_syncing_settings = false

func _format_speed_text(sp: float) -> String:
	return "1.5×" if absf(sp - 1.5) < 0.1 else ("2×" if sp >= 1.75 else "1×")

func _refresh_settings_labels() -> void:
	_refresh_setting_toggle(auto_wave_button, "自动开波", bool(SaveService.data.get("auto_wave_enabled", true)))
	Icons.set_value(default_speed_button, _format_speed_text(clampf(float(SaveService.data.get("default_speed", 1.0)), 1.0, 2.0)))
	_refresh_setting_toggle(crit_text_button, "暴击飘字", bool(SaveService.data.get("show_crit_text", true)))
	_refresh_setting_toggle(vfx_button, "粒子特效", bool(SaveService.data.get("vfx_enabled", true)))

func _refresh_setting_toggle(button: Button, setting_name: String, enabled: bool) -> void:
	button.theme_type_variation = &"SelectedButton" if enabled else &""
	Icons.describe(button, "%s · %s" % [setting_name, "开" if enabled else "关"])

func _close_settings() -> void:
	settings_overlay.visible = false
	if game_manager != null and game_manager.is_paused:
		game_manager.toggle_pause()

func _on_bgm_mute_toggled() -> void:
	SaveService.data["bgm_enabled"] = not bool(SaveService.data.get("bgm_enabled", true))
	SaveService.save_data()
	AudioManager.sync_audio_settings()
	_sync_audio_controls()

func _on_bgm_slider_changed(val: float) -> void:
	if _syncing_settings:
		return
	SaveService.data["bgm_volume"] = clampf(val / 100.0, 0.0, 1.0)
	SaveService.data["bgm_enabled"] = val > 1.0
	SaveService.save_data()
	AudioManager.sync_audio_settings()
	_sync_audio_controls()

func _on_sfx_mute_toggled() -> void:
	SaveService.data["audio_enabled"] = not bool(SaveService.data.get("audio_enabled", true))
	SaveService.save_data()
	_sync_audio_controls()
	if bool(SaveService.data.get("audio_enabled", true)):
		AudioManager.play_sfx("click")

func _on_sfx_slider_changed(val: float) -> void:
	if _syncing_settings:
		return
	SaveService.data["sfx_volume"] = clampf(val / 100.0, 0.0, 1.0)
	SaveService.data["audio_enabled"] = val > 1.0
	SaveService.save_data()
	_sync_audio_controls()
	var now_msec := Time.get_ticks_msec()
	if now_msec - _last_sfx_preview_msec >= 160 and val > 1.0:
		_last_sfx_preview_msec = now_msec
		AudioManager.play_sfx("click")

func _on_auto_wave_toggled() -> void:
	var cur := bool(SaveService.data.get("auto_wave_enabled", true))
	SaveService.data["auto_wave_enabled"] = not cur
	SaveService.save_data()
	_refresh_settings_labels()
	_refresh_ui()

func _on_default_speed_cycled() -> void:
	var sp := float(SaveService.data.get("default_speed", 1.0))
	sp = 1.5 if sp < 1.25 else (2.0 if sp < 1.75 else 1.0)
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

func _on_banner_requested(message: String, duration: float) -> void:
	_notice_banner_text = message
	_notice_banner_timer = maxf(0.5, duration)
	_refresh_ui()

func _apply_map_cursor(interactive: bool) -> void:
	var shape := Control.CURSOR_POINTING_HAND if interactive else Control.CURSOR_ARROW
	if map_input_area.mouse_default_cursor_shape != shape:
		map_input_area.mouse_default_cursor_shape = shape
		if DisplayServer.get_name() != "headless" and get_viewport().gui_get_hovered_control() == map_input_area:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND if interactive else DisplayServer.CURSOR_ARROW)

func _update_map_cursor() -> void:
	if game_manager == null or map_root == null:
		return
	var vp := get_viewport()
	if not _has_hover_pos:
		var vp_mouse := vp.get_mouse_position()
		if get_viewport_rect().has_point(vp_mouse):
			_last_hover_global_pos = vp_mouse
			_has_hover_pos = true
	if vp.gui_get_hovered_control() != map_input_area or not _has_hover_pos:
		_apply_map_cursor(false)
		return
	var local_pos := map_root.to_local(_last_hover_global_pos)
	_apply_map_cursor(game_manager.is_interactive_hover_at(local_pos))

func _on_map_gui_input(event: InputEvent) -> void:
	if game_manager == null or map_root == null:
		return
	if event is InputEventMouseMotion:
		_last_hover_global_pos = event.global_position
		_has_hover_pos = true
		var local_pos := map_root.to_local(event.global_position)
		game_manager.handle_map_hover(local_pos)
		_apply_map_cursor(game_manager.is_interactive_hover_at(local_pos))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_clear_quick_build()
			game_manager.select_build_tower_type("")
			game_manager.select_tower(null)
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			var local_pos := map_root.to_local(event.global_position)
			game_manager.handle_map_click(local_pos)

func _unhandled_input(event: InputEvent) -> void:
	if game_manager == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if settings_overlay.visible:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE:
			_close_settings()
		return
	match event.keycode:
		KEY_SPACE:
			game_manager.toggle_pause()
		KEY_F, KEY_ENTER:
			game_manager.start_wave()
		KEY_Q:
			game_manager.use_battle_item("bomb")
		KEY_W:
			game_manager.use_battle_item("freeze")
		KEY_E:
			game_manager.use_battle_item("shield")
		KEY_R:
			game_manager.use_battle_item("heal")
		KEY_ESCAPE:
			_clear_quick_build()
			game_manager.select_build_tower_type("")
			game_manager.select_tower(null)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			var idx := int(event.keycode - KEY_1)
			var level := ConfigService.get_level_config(game_manager.current_level_id)
			var types: Array = level.get("available_tower_types", [])
			if idx >= 0 and idx < types.size():
				_clear_quick_build()
				game_manager.select_build_tower_type(str(types[idx]))
