extends Control

const Icons := preload("res://scripts/ui/ui_icons.gd")
const CHAPTER_PREVIEWS := [1, 8, 12, 18, 24, 30]
const STAGE_CARD_SIZE := Vector2(192, 244)
const MODULE_ICONS := {
	"crit_lens": "res://assets/textures/ui/icon_crit.png",
	"lucky_radar": "res://assets/textures/ui/icon_drop.png",
	"overdrive_core": "res://assets/textures/ui/icon_overclock.png",
}

@onready var background: TextureRect = %Background
@onready var stage_row: Control = %StageRow
@onready var preview_title: Label = %PreviewTitle
@onready var stage_details: Label = %StageDetails
@onready var start_button: Button = %StartButton
@onready var loadout_overlay: ColorRect = %LoadoutOverlay
@onready var coins_label: Label = %CoinsLabel
@onready var codex_button: Button = %CodexButton
@onready var quests_button: Button = %QuestsButton
@onready var settings_button: Button = %SettingsButton
@onready var audio_button: Button = %AudioButton
@onready var reset_button: Button = %ResetButton
@onready var quick_start_button: Button = %QuickStartButton
@onready var prev_chapter_button: Button = %PrevChapterButton
@onready var next_chapter_button: Button = %NextChapterButton
@onready var stamina_label: Label = %StaminaLabel
@onready var summary_label: Label = %SummaryLabel
@onready var hidden_stage_button: Button = %HiddenStageButton
@onready var reroll_hidden_button: Button = %RerollHiddenButton
@onready var guardian_bar: HBoxContainer = %GuardianBar
@onready var module_bar: HBoxContainer = %ModuleBar
@onready var toast_label: Label = %ToastLabel

@onready var codex_overlay: ColorRect = %CodexOverlay
@onready var tab_towers: Button = %TabTowers
@onready var tab_enemies: Button = %TabEnemies
@onready var tab_guardians: Button = %TabGuardians
@onready var tab_items: Button = %TabItems
@onready var tab_modules: Button = %TabModules
@onready var tab_bases: Button = %TabBases
@onready var close_codex_button: Button = %CloseCodexButton
@onready var showcase_icon: TextureRect = %ShowcaseIcon
@onready var codex_title_label: Label = %CodexTitleLabel
@onready var codex_action_button: Button = %CodexActionButton
@onready var codex_desc_label: Label = %CodexDescLabel
@onready var item_icon_row: HBoxContainer = %ItemIconRow

@onready var quests_overlay: ColorRect = %QuestsOverlay
@onready var close_quests_button: Button = %CloseQuestsButton
@onready var quests_list: VBoxContainer = %QuestsList

@onready var settings_overlay: ColorRect = %SettingsOverlay
@onready var close_settings_button: Button = %CloseSettingsButton
@onready var done_settings_button: Button = %DoneSettingsButton
@onready var home_bgm_mute_button: Button = %HomeBgmMuteButton
@onready var home_bgm_slider: HSlider = %HomeBgmSlider
@onready var home_bgm_value_label: Label = %HomeBgmValueLabel
@onready var home_sfx_mute_button: Button = %HomeSfxMuteButton
@onready var home_sfx_slider: HSlider = %HomeSfxSlider
@onready var home_sfx_value_label: Label = %HomeSfxValueLabel
@onready var home_auto_wave_button: Button = %HomeAutoWaveButton
@onready var home_default_speed_button: Button = %HomeDefaultSpeedButton
@onready var home_crit_text_button: Button = %HomeCritTextButton
@onready var home_vfx_button: Button = %HomeVfxButton

var _chapter_idx: int = 0
var _preview_level: int = 1
var _chapter_stages: Dictionary = {}
var _stage_card_badges: Dictionary = {}
var _codex_tab: String = "towers"
var _codex_index: int = 0
var _codex_tower_tier: int = 1
var _toast_timer: float = 0.0
var _reset_confirm_timer: float = 0.0
var _syncing_settings: bool = false
var _last_sfx_preview_msec: int = 0

func _ready() -> void:
	_preview_level = int(SaveService.data.get("selected_level", 1))
	if _preview_level == 101:
		_preview_level = int(ConfigService.get_hidden_level()["bg_level_id"])
	_chapter_idx = int((clampi(_preview_level, 1, 30) - 1) / 5)

	%LoadoutButton.pressed.connect(func(): loadout_overlay.visible = true)
	%CloseLoadoutButton.pressed.connect(func(): loadout_overlay.visible = false)
	settings_button.pressed.connect(_open_settings)
	close_settings_button.pressed.connect(func(): settings_overlay.visible = false)
	done_settings_button.pressed.connect(func(): settings_overlay.visible = false)
	home_bgm_mute_button.pressed.connect(_on_bgm_mute_toggled)
	home_bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	home_sfx_mute_button.pressed.connect(_on_sfx_mute_toggled)
	home_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	home_auto_wave_button.pressed.connect(_on_home_auto_wave_toggled)
	home_default_speed_button.pressed.connect(_on_home_default_speed_cycled)
	home_crit_text_button.pressed.connect(_on_home_crit_text_toggled)
	home_vfx_button.pressed.connect(_on_home_vfx_toggled)
	_configure_action_icons()
	Icons.set_value(start_button, "开始挑战")
	start_button.pressed.connect(func(): _launch_stage(_preview_level))
	prev_chapter_button.pressed.connect(func(): _switch_chapter(-1))
	next_chapter_button.pressed.connect(func(): _switch_chapter(1))
	codex_button.pressed.connect(_open_codex)
	close_codex_button.pressed.connect(func(): codex_overlay.visible = false)
	quests_button.pressed.connect(_open_quests)
	close_quests_button.pressed.connect(func(): quests_overlay.visible = false)
	audio_button.pressed.connect(_on_audio_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	quick_start_button.pressed.connect(_on_quick_start_pressed)
	hidden_stage_button.pressed.connect(func(): _launch_stage(101))
	reroll_hidden_button.pressed.connect(_on_reroll_hidden_pressed)

	tab_towers.pressed.connect(func(): _set_codex_tab("towers"))
	tab_enemies.pressed.connect(func(): _set_codex_tab("enemies"))
	tab_guardians.pressed.connect(func(): _set_codex_tab("guardians"))
	tab_items.pressed.connect(func(): _set_codex_tab("items"))
	tab_modules.pressed.connect(func(): _set_codex_tab("modules"))
	tab_bases.pressed.connect(func(): _set_codex_tab("bases"))

	SaveService.stamina_changed.connect(_on_stamina_changed)
	_refresh()
	_refresh_chapter()

func _configure_action_icons() -> void:
	Icons.apply(start_button, Icons.Kind.PLAY, "开始挑战 · %d 体力" % SaveService.STAGE_ENTRY_COST, 22)
	Icons.apply(codex_button, Icons.Kind.BOOK, "图鉴", 28)
	Icons.apply(quests_button, Icons.Kind.QUESTS, "任务", 28)
	Icons.apply(%LoadoutButton, Icons.Kind.LOADOUT, "出战配置", 28)
	Icons.apply(settings_button, Icons.Kind.SETTINGS, "声音与设置", 28)
	Icons.apply(prev_chapter_button, Icons.Kind.PREV, "前 5 关", 26)
	Icons.apply(next_chapter_button, Icons.Kind.NEXT, "后 5 关", 26)
	Icons.apply(quick_start_button, Icons.Kind.PIN, "挑战推荐关卡", 22)
	Icons.apply(hidden_stage_button, Icons.Kind.PORTAL, "挑战秘境", 22)
	Icons.apply(reroll_hidden_button, Icons.Kind.RESTART, "刷新秘境", 22)
	Icons.apply(audio_button, Icons.Kind.SOUND, "切换音效")
	Icons.apply(reset_button, Icons.Kind.RESTART, "重置存档")
	Icons.apply(%CloseLoadoutButton, Icons.Kind.CLOSE, "关闭出战配置")
	Icons.apply(close_codex_button, Icons.Kind.CLOSE, "关闭图鉴")
	Icons.apply(close_quests_button, Icons.Kind.CLOSE, "关闭任务")
	Icons.apply(close_settings_button, Icons.Kind.CLOSE, "关闭设置")
	Icons.apply(home_bgm_mute_button, Icons.Kind.SOUND, "开关背景音乐", 18)
	Icons.apply(home_sfx_mute_button, Icons.Kind.SOUND, "开关游戏音效", 18)
	Icons.apply(home_auto_wave_button, Icons.Kind.AUTO, "自动开波")
	Icons.apply(home_default_speed_button, Icons.Kind.SPEED, "默认倍速", 34)
	Icons.apply_texture(home_crit_text_button, preload("res://assets/textures/ui/icon_crit.png"), "暴击飘字", 26)
	Icons.apply(home_vfx_button, Icons.Kind.SPARK, "粒子特效")
	Icons.apply(done_settings_button, Icons.Kind.CHECK, "完成设置", 20)
	Icons.set_value(done_settings_button, "完成")
	Icons.apply_texture(tab_towers, preload("res://assets/textures/towers/tiers/tower_cannon_lv1.png"), "炮台", 34)
	Icons.apply_texture(tab_enemies, preload("res://assets/textures/enemies/enemy-normal-placeholder.png"), "敌人", 34)
	Icons.apply_texture(tab_guardians, preload("res://assets/textures/guardians/guardian_earth.png"), "角色", 34)
	Icons.apply_texture(tab_items, preload("res://assets/textures/ui/icon_orbital.png"), "道具", 28)
	Icons.apply_texture(tab_modules, preload("res://assets/textures/ui/icon_crit.png"), "装备", 28)
	Icons.apply_texture(tab_bases, preload("res://assets/textures/map/core_base.png"), "底座", 34)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer == 0.0:
			toast_label.visible = false
	if _reset_confirm_timer > 0.0:
		_reset_confirm_timer = maxf(0.0, _reset_confirm_timer - delta)
		if _reset_confirm_timer == 0.0:
			Icons.describe(reset_button, "重置存档")
			reset_button.theme_type_variation = &"SmallButton"

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if settings_overlay.visible:
			settings_overlay.visible = false
		elif codex_overlay.visible:
			codex_overlay.visible = false
		elif quests_overlay.visible:
			quests_overlay.visible = false
		elif loadout_overlay.visible:
			loadout_overlay.visible = false
	elif not (settings_overlay.visible or codex_overlay.visible or quests_overlay.visible or loadout_overlay.visible):
		if event.keycode == KEY_LEFT:
			_switch_chapter(-1)
		elif event.keycode == KEY_RIGHT:
			_switch_chapter(1)

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_label.visible = true
	_toast_timer = 2.6

func _switch_chapter(delta: int) -> void:
	var total_pages := maxi(1, ceili(float(ConfigService.get_all_levels().size()) / 5.0))
	_chapter_idx = posmod(_chapter_idx + delta, total_pages)
	_preview_level = _chapter_idx * 5 + 1
	_refresh_chapter()

func _refresh() -> void:
	var levels := ConfigService.get_all_levels()
	var total_stars := SaveService.get_total_stars()
	var coins := int(SaveService.data.get("coins", 0))
	summary_label.text = "★ %d/%d" % [total_stars, levels.size() * 3]
	coins_label.text = str(coins)
	_on_stamina_changed(SaveService.get_stamina(), SaveService.MAX_STAMINA, SaveService.get_stamina_countdown_secs())
	var claim_cnt := SaveService.get_claimable_quest_count()
	Icons.set_value(quests_button, str(claim_cnt) if claim_cnt > 0 else "")
	Icons.describe(quests_button, "任务 · %d 项奖励可领取" % claim_cnt if claim_cnt > 0 else "任务")
	quests_button.theme_type_variation = &"SelectedButton" if claim_cnt > 0 else &""
	var audio_enabled := bool(SaveService.data.get("audio_enabled", true))
	audio_button.icon = Icons.texture(Icons.Kind.SOUND if audio_enabled else Icons.Kind.MUTE)
	Icons.describe(audio_button, "关闭音效" if audio_enabled else "开启音效")
	var hidden := ConfigService.get_hidden_level()
	Icons.set_value(hidden_stage_button, str(SaveService.STAGE_ENTRY_COST))
	Icons.describe(hidden_stage_button, "秘境 · %s · %d 体力\n%s" % [
		str(hidden["name"]), SaveService.STAGE_ENTRY_COST, str(hidden["modifier"]["desc"])
	])
	_rebuild_guardian_bar()
	_rebuild_module_bar()

func _on_stamina_changed(cur: int, max_val: int, secs: int) -> void:
	if secs > 0 and cur < max_val:
		var mm := int(secs / 60)
		var ss := secs % 60
		stamina_label.text = "%d/%d (%02d:%02d)" % [cur, max_val, mm, ss]
	else:
		stamina_label.text = "%d/%d" % [cur, max_val]

func _refresh_chapter() -> void:
	var total_levels := ConfigService.get_all_levels().size()
	var start_id := _chapter_idx * 5 + 1
	var end_id := mini(total_levels, start_id + 4)
	var level_ids: Array[int] = []
	for lid in range(start_id, end_id + 1):
		level_ids.append(lid)
	_clear_children(stage_row)
	_chapter_stages.clear()
	_stage_card_badges.clear()

	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(1, 1, 1, 1)
	frame_style.corner_radius_top_left = 11
	frame_style.corner_radius_top_right = 11
	frame_style.corner_radius_bottom_left = 11
	frame_style.corner_radius_bottom_right = 11

	var frame_border_style := StyleBoxFlat.new()
	frame_border_style.bg_color = Color(0, 0, 0, 0)
	frame_border_style.corner_radius_top_left = 11
	frame_border_style.corner_radius_top_right = 11
	frame_border_style.corner_radius_bottom_left = 11
	frame_border_style.corner_radius_bottom_right = 11
	frame_border_style.border_width_left = 1
	frame_border_style.border_width_top = 1
	frame_border_style.border_width_right = 1
	frame_border_style.border_width_bottom = 1
	frame_border_style.border_color = Color(0.45, 0.33, 0.20, 0.55)

	var pill_dark := StyleBoxFlat.new()
	pill_dark.bg_color = Color(0.14, 0.11, 0.08, 0.78)
	pill_dark.corner_radius_top_left = 7
	pill_dark.corner_radius_top_right = 7
	pill_dark.corner_radius_bottom_left = 7
	pill_dark.corner_radius_bottom_right = 7
	pill_dark.content_margin_left = 6
	pill_dark.content_margin_right = 6
	pill_dark.content_margin_top = 2
	pill_dark.content_margin_bottom = 2

	for index in range(level_ids.size()):
		var level_id: int = int(level_ids[index])
		var level := ConfigService.get_level_config(level_id)
		var progress := SaveService.get_level_progress(level_id)
		var stars := int(progress.get("best_stars", 0))

		var card := Button.new()
		card.custom_minimum_size = STAGE_CARD_SIZE
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.toggle_mode = true
		card.clip_contents = true
		Icons.describe(card, "第 %02d 关 · %s (%d 波)" % [level_id, str(level["name"]), int(level["target_wave"])])
		card.pressed.connect(_select_stage.bind(level_id))
		stage_row.add_child(card)
		_chapter_stages[level_id] = card

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 9)
		margin.add_theme_constant_override("margin_right", 9)
		margin.add_theme_constant_override("margin_top", 9)
		margin.add_theme_constant_override("margin_bottom", 9)
		card.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 6)
		margin.add_child(vbox)

		var thumb_slot := Control.new()
		thumb_slot.custom_minimum_size = Vector2(0, 128)
		thumb_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(thumb_slot)

		var thumb_frame := Panel.new()
		thumb_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		thumb_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_frame.add_theme_stylebox_override("panel", frame_style)
		thumb_slot.add_child(thumb_frame)

		var thumb := TextureRect.new()
		thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_SCALE
		var tex_path := "res://assets/textures/backgrounds/level_%02d.png" % level_id
		if ResourceLoader.exists(tex_path):
			thumb.texture = load(tex_path)
		thumb_frame.add_child(thumb)

		var thumb_border := Panel.new()
		thumb_border.set_anchors_preset(Control.PRESET_FULL_RECT)
		thumb_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_border.add_theme_stylebox_override("panel", frame_border_style)
		thumb_slot.add_child(thumb_border)

		var num_badge := PanelContainer.new()
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_badge.position = Vector2(6, 6)
		num_badge.add_theme_stylebox_override("panel", pill_dark)
		thumb_slot.add_child(num_badge)

		var num_lbl := Label.new()
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_lbl.text = "%02d" % level_id
		num_lbl.add_theme_font_size_override("font_size", 12)
		num_lbl.add_theme_color_override("font_color", Color("#fff4d2"))
		num_badge.add_child(num_lbl)

		var star_badge := PanelContainer.new()
		star_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star_badge.visible = stars > 0
		star_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		star_badge.offset_left = -56
		star_badge.offset_top = 6
		star_badge.offset_right = -6
		star_badge.offset_bottom = 26
		star_badge.add_theme_stylebox_override("panel", pill_dark)
		thumb_slot.add_child(star_badge)

		var star_lbl := Label.new()
		star_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star_lbl.text = "★".repeat(stars)
		star_lbl.add_theme_font_size_override("font_size", 12)
		star_lbl.add_theme_color_override("font_color", Color("#ffd96b"))
		star_badge.add_child(star_lbl)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.theme_type_variation = &"PaperLabel"
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.text = str(level["name"])
		vbox.add_child(title_lbl)

		var meta_lbl := Label.new()
		meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta_lbl.theme_type_variation = &"MutedLabel"
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_lbl.text = "%d 波 · BOSS战" % int(level["target_wave"])
		vbox.add_child(meta_lbl)

		var sel_lbl := Label.new()
		sel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel_lbl.add_theme_font_size_override("font_size", 11)
		sel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(sel_lbl)
		_stage_card_badges[level_id] = sel_lbl
	_select_stage(_preview_level)

func _select_stage(level_id: int) -> void:
	_preview_level = level_id
	var level := ConfigService.get_level_config(level_id)
	background.texture = load("res://assets/textures/backgrounds/level_%02d.png" % level_id)
	preview_title.text = str(level["name"])
	stage_details.text = "第 %02d 关  ·  %d 波" % [level_id, int(level["target_wave"])]
	for id: int in _chapter_stages:
		var is_cur := (id == level_id)
		_chapter_stages[id].set_pressed_no_signal(is_cur)
		if _stage_card_badges.has(id):
			var lbl: Label = _stage_card_badges[id]
			lbl.text = "● 已选中" if is_cur else "点击选择"
			lbl.add_theme_color_override("font_color", Color("#b85d08") if is_cur else Color(0.45, 0.36, 0.25, 0.68))

func _clear_children(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _launch_stage(lvl_id: int) -> void:
	if not SaveService.consume_stamina(SaveService.STAGE_ENTRY_COST):
		_show_toast("体力不足（需要 %d 点，每 5 分钟恢复 1 点）" % SaveService.STAGE_ENTRY_COST)
		return
	SaveService.data["selected_level"] = lvl_id
	SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

func _on_reroll_hidden_pressed() -> void:
	ConfigService.roll_hidden_level()
	_show_toast("已刷新秘境 · %s" % str(ConfigService.get_hidden_level()["name"]))
	_refresh()

func _rebuild_guardian_bar() -> void:
	_clear_children(guardian_bar)
	var sel_id := SaveService.get_selected_guardian()
	for g in ConfigService.get_all_guardians():
		var gid := str(g["id"])
		var is_sel := (gid == sel_id)
		var gbtn := Button.new()
		gbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		gbtn.custom_minimum_size = Vector2(127, 52)
		gbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gbtn.expand_icon = true
		gbtn.tooltip_text = str(g["role"])
		gbtn.add_theme_constant_override("icon_max_width", 28)
		var tpath := str(g.get("tex", ""))
		if not tpath.is_empty() and ResourceLoader.exists(tpath):
			gbtn.icon = load(tpath)
		gbtn.text = str(g["name"])
		gbtn.theme_type_variation = &"SelectedButton" if is_sel else &""
		gbtn.pressed.connect(func():
			SaveService.set_selected_guardian(gid)
			_show_toast("已选择保卫角色：%s（%s）" % [str(g["name"]), str(g["role"])])
			_refresh()
		)
		guardian_bar.add_child(gbtn)

func _rebuild_module_bar() -> void:
	_clear_children(module_bar)
	var unlocked_mods: Array = SaveService.data.get("unlocked_modules", ["crit_lens"])
	var equipped_id := str(SaveService.data.get("equipped_module", "crit_lens"))
	var coins := int(SaveService.data.get("coins", 0))
	for mod in ConfigService.get_all_modules():
		var mod_id := str(mod["id"])
		var is_unlocked := mod_id in unlocked_mods
		var is_equipped := (mod_id == equipped_id)
		var cost := int(mod["cost"])
		var btn := Button.new()
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(152, 52)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 28)
		btn.tooltip_text = str(mod["desc"])
		var icon_path: String = MODULE_ICONS[mod_id]
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path)
		if is_equipped:
			btn.text = str(mod["name"])
			btn.theme_type_variation = &"SelectedButton"
		elif is_unlocked:
			btn.text = str(mod["name"])
		else:
			btn.text = "%s · %d 金币" % [str(mod["name"]), cost]
			btn.disabled = coins < cost
		btn.pressed.connect(_on_module_pressed.bind(mod_id))
		module_bar.add_child(btn)

func _on_module_pressed(mod_id: String) -> void:
	var unlocked_mods: Array = SaveService.data.get("unlocked_modules", ["crit_lens"])
	if not (mod_id in unlocked_mods):
		var mod := ConfigService.get_module_config(mod_id)
		var cost := int(mod["cost"])
		var coins := int(SaveService.data.get("coins", 0))
		if coins < cost:
			return
		SaveService.data["coins"] = coins - cost
		unlocked_mods.append(mod_id)
		SaveService.data["unlocked_modules"] = unlocked_mods
	SaveService.data["equipped_module"] = mod_id
	SaveService.save_data()
	_refresh()

func _open_codex() -> void:
	codex_overlay.visible = true
	_set_codex_tab(_codex_tab)

func _set_codex_tab(tab_name: String) -> void:
	_codex_tab = tab_name
	_codex_index = 0
	tab_towers.theme_type_variation = &"SelectedButton" if tab_name == "towers" else &""
	tab_enemies.theme_type_variation = &"SelectedButton" if tab_name == "enemies" else &""
	tab_guardians.theme_type_variation = &"SelectedButton" if tab_name == "guardians" else &""
	tab_items.theme_type_variation = &"SelectedButton" if tab_name == "items" else &""
	tab_modules.theme_type_variation = &"SelectedButton" if tab_name == "modules" else &""
	tab_bases.theme_type_variation = &"SelectedButton" if tab_name == "bases" else &""
	_render_codex()

func _render_codex() -> void:
	_clear_children(item_icon_row)
	codex_action_button.visible = false

	var items: Array[Dictionary] = []
	match _codex_tab:
		"towers":
			for tid in ConfigService.TOWER_UNLOCK_LEVELS:
				var cfg := ConfigService.get_tower_config(tid)
				var tier_desc := ConfigService.get_tower_tier_summary(tid, _codex_tower_tier)
				var slow_txt := (" · 减速%.0f%%" % ((1.0 - float(cfg["slow_factor"])) * 100.0)) if float(cfg.get("slow_factor", 1.0)) < 0.99 else ""
				items.append({
					"id": tid,
					"name": "%s · %d级形态" % [str(cfg["name"]), _codex_tower_tier],
					"desc": "第 %d 关起可建造 · 造价 %d 金币\n攻击 %d · 间隔 %.2fs · 暴击 %d%%(×%.2f)%s\n%s" % [
						ConfigService.TOWER_UNLOCK_LEVELS[tid], int(cfg["cost"]),
						int(cfg["damage"]), float(cfg["fire_interval"]),
						roundi(float(cfg["crit_chance"]) * 100.0), float(cfg["crit_multiplier"]),
						slow_txt, tier_desc
					],
					"tex": Tower.get_tier_texture_path(tid, _codex_tower_tier),
					"tint": Color.WHITE,
				})
		"enemies":
			for eid in ConfigService.ENEMY_UNLOCK_LEVELS:
				var cfg := ConfigService.get_enemy_config(eid)
				items.append({
					"name": str(cfg["name"]),
					"desc": "第 %d 关起出场 · 突破扣 %d 点生命\n血量系数 ×%.2f · 移速系数 ×%.2f" % [ConfigService.ENEMY_UNLOCK_LEVELS[eid], int(cfg["life_damage"]), float(cfg["hp_factor"]), float(cfg["speed_factor"])],
					"tex": Enemy.TEXTURE_MAP.get(eid, ""),
					"tint": Color.WHITE,
				})
		"guardians":
			var sel_gid := SaveService.get_selected_guardian()
			for g in ConfigService.get_all_guardians():
				var gid := str(g["id"])
				items.append({
					"id": gid,
					"name": "%s · %s" % [str(g["name"]), str(g["role"])],
					"desc": str(g["desc"]),
					"tex": str(g["tex"]),
					"tint": Color.WHITE,
					"is_selected": (gid == sel_gid),
				})
		"items":
			for it in ConfigService.get_all_battle_items():
				var iid := str(it["id"])
				var cnt := SaveService.get_item_count(iid)
				items.append({
					"name": "%s [%s] (持有 ×%d)" % [str(it["name"]), str(it["hotkey"]), cnt],
					"desc": str(it["desc"]),
					"tex": str(it["tex"]),
					"tint": Color.WHITE,
				})
			items.append({
				"name": "可清除障碍",
				"desc": "点击石头、花丛或树木等障碍来标记集火。清除后可在空地建塔，并有机会获得补给。",
				"tex": "res://assets/textures/map/obstacle_crate.png",
				"tint": Color.WHITE,
			})
		"modules":
			for mod in ConfigService.get_all_modules():
				items.append({
					"name": str(mod["name"]),
					"desc": str(mod["desc"]),
					"tex": MODULE_ICONS[str(mod["id"])],
					"tint": Color.WHITE,
				})
		"bases":
			for i in range(1, 10):
				var unlock_lvl := 1 + (i - 1) * 3
				var b: Dictionary = ConfigService.get_base_for_level(unlock_lvl)
				var rate_pct := (1.0 / maxf(0.5, float(b.get("fire_mult", 1.0))) - 1.0) * 100.0
				var crit_pct := float(b.get("crit_bonus", 0.0)) * 100.0
				items.append({
					"name": str(b["name"]),
					"desc": "第 %d 关起解锁\n伤害 %.0f%% · 射程 %.0f%% · 攻速 +%d%% · 暴击 +%d%%" % [unlock_lvl, float(b["dmg_mult"]) * 100.0, float(b["range_mult"]) * 100.0, roundi(rate_pct), roundi(crit_pct)],
					"tex": "res://assets/textures/towers/tower-base-placeholder.png",
					"tint": b.get("color", Color.WHITE),
				})

	if items.is_empty():
		return
	_codex_index = clampi(_codex_index, 0, items.size() - 1)
	var cur := items[_codex_index]
	codex_title_label.text = str(cur["name"])
	codex_desc_label.text = str(cur["desc"])
	var tex_path := str(cur["tex"])
	showcase_icon.texture = load(tex_path)
	showcase_icon.modulate = cur["tint"]
	if _codex_tab == "towers":
		codex_action_button.visible = true
		codex_action_button.disabled = false
		var next_tier := (_codex_tower_tier % Tower.MAX_LEVEL) + 1
		Icons.apply(codex_action_button, Icons.Kind.UPGRADE, "点击切换至 %d 级外观" % next_tier, 22)
		Icons.set_value(codex_action_button, "Lv.%d" % _codex_tower_tier)
		for conn in codex_action_button.pressed.get_connections():
			codex_action_button.pressed.disconnect(conn["callable"])
		codex_action_button.pressed.connect(func():
			_codex_tower_tier = (_codex_tower_tier % Tower.MAX_LEVEL) + 1
			_render_codex()
		)
	elif _codex_tab == "guardians":
		var g_id := str(cur.get("id", "earth"))
		var is_cur: bool = bool(cur.get("is_selected", false))
		codex_action_button.visible = true
		Icons.apply(codex_action_button, Icons.Kind.CHECK, "当前出战" if is_cur else "选择出战")
		codex_action_button.disabled = is_cur
		for conn in codex_action_button.pressed.get_connections():
			codex_action_button.pressed.disconnect(conn["callable"])
		codex_action_button.pressed.connect(func():
			SaveService.set_selected_guardian(g_id)
			_refresh()
			_render_codex()
		)

	for idx in range(items.size()):
		var item := items[idx]
		var ibtn := Button.new()
		ibtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ibtn.custom_minimum_size = Vector2(54, 54)
		ibtn.expand_icon = true
		var ipath := str(item["tex"])
		if not ipath.is_empty() and ResourceLoader.exists(ipath):
			ibtn.icon = load(ipath)
		ibtn.theme_type_variation = &"SelectedButton" if idx == _codex_index else &""
		ibtn.add_theme_color_override("icon_normal_color", item["tint"])
		ibtn.tooltip_text = str(item["name"])
		ibtn.pressed.connect(func():
			_codex_index = idx
			_render_codex()
		)
		item_icon_row.add_child(ibtn)

func _open_quests() -> void:
	quests_overlay.visible = true
	_render_quests()

func _render_quests() -> void:
	_clear_children(quests_list)
	for q in ConfigService.get_quests():
		var qid := str(q["id"])
		var st := SaveService.get_quest_status(q)
		var row := PanelContainer.new()
		row.theme_type_variation = &"InsetPanel"

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info)

		var t_lbl := Label.new()
		t_lbl.theme_type_variation = &"PaperLabel"
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.text = "%s (%d/%d)" % [str(q["name"]), int(st["current"]), int(st["target"])]
		info.add_child(t_lbl)

		var reward_parts: Array[String] = []
		if int(q.get("reward_coins", 0)) > 0:
			reward_parts.append("金币 +%d" % int(q["reward_coins"]))
		var ritems: Dictionary = q.get("reward_items", {})
		for ik in ritems.keys():
			reward_parts.append("%s×%d" % [str(ConfigService.get_battle_item_config(str(ik))["name"]), int(ritems[ik])])
		var d_lbl := Label.new()
		d_lbl.theme_type_variation = &"MutedLabel"
		d_lbl.add_theme_font_size_override("font_size", 11)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.text = "%s  |  奖励: %s" % [str(q["desc"]), " ".join(reward_parts)]
		info.add_child(d_lbl)

		var btn := Button.new()
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(52, 38)
		if bool(st["claimed"]):
			Icons.apply(btn, Icons.Kind.CHECK, "已领取", 22)
			btn.disabled = true
		elif bool(st["ready"]):
			Icons.apply(btn, Icons.Kind.GIFT, "领取奖励", 22)
			btn.theme_type_variation = &"ActionButton"
			btn.pressed.connect(func():
				var claimed_q := SaveService.claim_quest_reward(qid)
				if not claimed_q.is_empty():
					_show_toast("已领取 %s" % " ".join(reward_parts))
				_render_quests()
				_refresh()
			)
		else:
			Icons.apply(btn, Icons.Kind.TARGET, "进行中", 22)
			btn.disabled = true
		hbox.add_child(btn)
		quests_list.add_child(row)

func _on_quick_start_pressed() -> void:
	var rec_id := SaveService.get_recommended_level_id(ConfigService.get_all_levels())
	_preview_level = rec_id
	_chapter_idx = int(ConfigService.get_level_config(rec_id)["chapter_id"]) - 1
	_refresh_chapter()

func _on_audio_pressed() -> void:
	SaveService.data["audio_enabled"] = not bool(SaveService.data.get("audio_enabled", true))
	SaveService.save_data()
	AudioManager.sync_audio_settings()
	_refresh()
	if settings_overlay.visible:
		_sync_home_settings_controls()

func _open_settings() -> void:
	_sync_home_settings_controls()
	settings_overlay.visible = true

func _sync_home_settings_controls() -> void:
	_syncing_settings = true
	var bgm_on := bool(SaveService.data.get("bgm_enabled", true))
	var bgm_pct := clampf(float(SaveService.data.get("bgm_volume", 0.45)) * 100.0, 0.0, 100.0)
	home_bgm_slider.value = bgm_pct
	home_bgm_value_label.text = ("%d%%" % roundi(bgm_pct)) if bgm_on else "静音"
	home_bgm_mute_button.icon = Icons.texture(Icons.Kind.SOUND if (bgm_on and bgm_pct > 1.0) else Icons.Kind.MUTE)
	Icons.describe(home_bgm_mute_button, "关闭背景音乐" if bgm_on else "开启背景音乐")
	var sfx_on := bool(SaveService.data.get("audio_enabled", true))
	var sfx_pct := clampf(float(SaveService.data.get("sfx_volume", 0.8)) * 100.0, 0.0, 100.0)
	home_sfx_slider.value = sfx_pct
	home_sfx_value_label.text = ("%d%%" % roundi(sfx_pct)) if sfx_on else "静音"
	home_sfx_mute_button.icon = Icons.texture(Icons.Kind.SOUND if (sfx_on and sfx_pct > 1.0) else Icons.Kind.MUTE)
	Icons.describe(home_sfx_mute_button, "关闭游戏音效" if sfx_on else "开启游戏音效")
	_syncing_settings = false

	var auto_wave := bool(SaveService.data.get("auto_wave_enabled", true))
	home_auto_wave_button.theme_type_variation = &"SelectedButton" if auto_wave else &""
	Icons.describe(home_auto_wave_button, "自动开波 · %s" % ("开" if auto_wave else "关"))
	var sp := clampf(float(SaveService.data.get("default_speed", 1.0)), 1.0, 2.0)
	var sp_txt := "1.5×" if absf(sp - 1.5) < 0.1 else ("2×" if sp >= 1.75 else "1×")
	Icons.set_value(home_default_speed_button, sp_txt)
	Icons.describe(home_default_speed_button, "默认倍速 · %s" % sp_txt)
	var crit_on := bool(SaveService.data.get("show_crit_text", true))
	home_crit_text_button.theme_type_variation = &"SelectedButton" if crit_on else &""
	Icons.describe(home_crit_text_button, "暴击飘字 · %s" % ("开" if crit_on else "关"))
	var vfx_on := bool(SaveService.data.get("vfx_enabled", true))
	home_vfx_button.theme_type_variation = &"SelectedButton" if vfx_on else &""
	Icons.describe(home_vfx_button, "粒子特效 · %s" % ("开" if vfx_on else "关"))

func _on_bgm_mute_toggled() -> void:
	SaveService.data["bgm_enabled"] = not bool(SaveService.data.get("bgm_enabled", true))
	SaveService.save_data()
	AudioManager.sync_audio_settings()
	_sync_home_settings_controls()

func _on_bgm_slider_changed(val: float) -> void:
	if _syncing_settings:
		return
	SaveService.data["bgm_volume"] = clampf(val / 100.0, 0.0, 1.0)
	SaveService.data["bgm_enabled"] = val > 1.0
	SaveService.save_data()
	AudioManager.sync_audio_settings()
	_sync_home_settings_controls()

func _on_sfx_mute_toggled() -> void:
	SaveService.data["audio_enabled"] = not bool(SaveService.data.get("audio_enabled", true))
	SaveService.save_data()
	_refresh()
	_sync_home_settings_controls()
	if bool(SaveService.data.get("audio_enabled", true)):
		AudioManager.play_sfx("click")

func _on_sfx_slider_changed(val: float) -> void:
	if _syncing_settings:
		return
	SaveService.data["sfx_volume"] = clampf(val / 100.0, 0.0, 1.0)
	SaveService.data["audio_enabled"] = val > 1.0
	SaveService.save_data()
	_refresh()
	_sync_home_settings_controls()
	var now_msec := Time.get_ticks_msec()
	if now_msec - _last_sfx_preview_msec >= 160 and val > 1.0:
		_last_sfx_preview_msec = now_msec
		AudioManager.play_sfx("click")

func _on_home_auto_wave_toggled() -> void:
	SaveService.data["auto_wave_enabled"] = not bool(SaveService.data.get("auto_wave_enabled", true))
	SaveService.save_data()
	_sync_home_settings_controls()

func _on_home_default_speed_cycled() -> void:
	var sp := float(SaveService.data.get("default_speed", 1.0))
	sp = 1.5 if sp < 1.25 else (2.0 if sp < 1.75 else 1.0)
	SaveService.data["default_speed"] = sp
	SaveService.save_data()
	_sync_home_settings_controls()

func _on_home_crit_text_toggled() -> void:
	SaveService.data["show_crit_text"] = not bool(SaveService.data.get("show_crit_text", true))
	SaveService.save_data()
	_sync_home_settings_controls()

func _on_home_vfx_toggled() -> void:
	SaveService.data["vfx_enabled"] = not bool(SaveService.data.get("vfx_enabled", true))
	SaveService.save_data()
	_sync_home_settings_controls()

func _on_reset_pressed() -> void:
	if _reset_confirm_timer <= 0.0:
		_reset_confirm_timer = 3.5
		reset_button.theme_type_variation = &"SelectedButton"
		Icons.describe(reset_button, "再次点击确认清空存档")
		_show_toast("请再点一次重置按钮确认清空全部进度")
		return
	_reset_confirm_timer = 0.0
	reset_button.theme_type_variation = &"SmallButton"
	Icons.describe(reset_button, "重置存档")
	SaveService.reset_save()
	_chapter_idx = 0
	_preview_level = 1
	_show_toast("存档已重置")
	_refresh()
	_refresh_chapter()
