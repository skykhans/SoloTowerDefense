extends Control

const Icons := preload("res://scripts/ui/ui_icons.gd")
const CHAPTER_PREVIEWS := [1, 8, 12, 18, 24, 30]
const STAGE_POSITIONS := [Vector2(50, 61), Vector2(222, 37), Vector2(400, 55), Vector2(578, 30), Vector2(750, 54)]
const STAGE_BUTTON_SIZE := Vector2(62, 62)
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
@onready var audio_button: Button = %AudioButton
@onready var reset_button: Button = %ResetButton
@onready var quick_start_button: Button = %QuickStartButton
@onready var prev_chapter_button: Button = %PrevChapterButton
@onready var chapter_title_label: Label = %ChapterTitleLabel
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

var _chapter_idx: int = 0
var _preview_level: int = 1
var _chapter_stages: Dictionary = {}
var _codex_tab: String = "towers"
var _codex_index: int = 0
var _codex_tower_tier: int = 1
var _toast_timer: float = 0.0

func _ready() -> void:
	_preview_level = int(SaveService.data.get("selected_level", 1))
	if _preview_level == 101:
		_preview_level = int(ConfigService.get_hidden_level()["bg_level_id"])
	_chapter_idx = int(ConfigService.get_level_config(_preview_level)["chapter_id"]) - 1

	%LoadoutButton.pressed.connect(func(): loadout_overlay.visible = true)
	%CloseLoadoutButton.pressed.connect(func(): loadout_overlay.visible = false)
	_build_stage_tracks()
	_apply_stage_circle_styles()
	_configure_action_icons()
	Icons.set_value(start_button, "")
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

func _build_stage_tracks() -> void:
	# Render connecting segments with a GPU-filtered cross-section texture so angled lines have zero jaggies
	var route := get_node_or_null("StageRoute") as Control
	if route == null or STAGE_POSITIONS.size() < 2:
		return
	var edge_base: Line2D = %TrackEdge
	var fill_base: Line2D = %Track
	edge_base.visible = false
	fill_base.visible = false
	var tex := _build_track_cross_section_texture(fill_base.default_color, edge_base.default_color)
	var insert_idx := stage_row.get_index()
	for i in range(STAGE_POSITIONS.size() - 1):
		var a: Vector2 = STAGE_POSITIONS[i]
		var b: Vector2 = STAGE_POSITIONS[i + 1]
		var dir := (b - a).normalized()
		var seg := Line2D.new()
		seg.width = 14.0
		seg.default_color = Color.WHITE
		seg.texture = tex
		seg.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		seg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		seg.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		seg.begin_cap_mode = Line2D.LINE_CAP_NONE
		seg.end_cap_mode = Line2D.LINE_CAP_NONE
		seg.points = PackedVector2Array([a + dir * 30.6, b - dir * 30.6])
		route.add_child(seg)
		route.move_child(seg, insert_idx)
		insert_idx += 1

func _build_track_cross_section_texture(fill: Color, border: Color) -> ImageTexture:
	const H := 64
	const HALF_SPAN := 7.0
	var img := Image.create(2, H, false, Image.FORMAT_RGBA8)
	var fill_p := Vector3(fill.r, fill.g, fill.b) * fill.a
	var border_p := Vector3(border.r, border.g, border.b) * border.a
	for y in range(H):
		var dist := absf((float(y) + 0.5) / float(H) * (HALF_SPAN * 2.0) - HALF_SPAN)
		var core_cov := clampf(1.0 - smoothstep(2.0, 2.9, dist), 0.0, 1.0)
		var outer_cov := clampf(1.0 - smoothstep(4.3, 5.7, dist), 0.0, 1.0)
		var out_a := lerpf(border.a, fill.a, core_cov) * outer_cov
		var col := Color(fill.r, fill.g, fill.b, 0.0)
		if out_a > 0.0001:
			var out_p := border_p.lerp(fill_p, core_cov) * outer_cov
			col = Color(out_p.x / out_a, out_p.y / out_a, out_p.z / out_a, out_a)
		img.set_pixel(0, y, col)
		img.set_pixel(1, y, col)
	return ImageTexture.create_from_image(img)

func _apply_stage_circle_styles() -> void:
	var route := get_node_or_null("StageRoute") as Control
	if route == null or route.theme == null:
		return
	var stage_theme := route.theme.duplicate(true) as Theme
	var normal_sb := _make_stage_circle_style(
		Color(0.99, 0.94, 0.81, 0.84), Color(0.65, 0.49, 0.32, 0.42), Color(0.22, 0.16, 0.11, 0.18)
	)
	var hover_sb := _make_stage_circle_style(
		Color(1.0, 0.975, 0.88, 0.93), Color(0.65, 0.49, 0.32, 0.52), Color(0.22, 0.16, 0.11, 0.22)
	)
	var selected_sb := _make_stage_circle_style(
		Color(0.99, 0.80, 0.42, 0.92), Color(0.62, 0.42, 0.21, 0.72), Color(0.22, 0.16, 0.11, 0.26)
	)
	stage_theme.set_stylebox("normal", "Button", normal_sb)
	stage_theme.set_stylebox("hover", "Button", hover_sb)
	stage_theme.set_stylebox("pressed", "Button", selected_sb)
	stage_theme.set_stylebox("hover_pressed", "Button", selected_sb)
	route.theme = stage_theme

func _make_stage_circle_style(fill: Color, border: Color, shadow: Color) -> StyleBoxTexture:
	# Render an analytical-SDF supersampled circle so StyleBoxFlat corner joins never create a seam
	const MARGIN := 6.0
	const SUPERSAMPLE := 2
	const OUT_CENTER := Vector2(31.0, 31.0)
	const IN_CENTER := Vector2(31.0, 30.6)
	const SH_CENTER := Vector2(31.0, 33.0)
	var logical_w := STAGE_BUTTON_SIZE.x + MARGIN * 2.0
	var dim := int(logical_w) * SUPERSAMPLE
	var img := Image.create(dim, dim, false, Image.FORMAT_RGBA8)
	var inv_s := 1.0 / float(SUPERSAMPLE)
	var fill_p := Vector3(fill.r, fill.g, fill.b) * fill.a
	var border_p := Vector3(border.r, border.g, border.b) * border.a
	var sh_vec := Vector3(shadow.r, shadow.g, shadow.b)
	for y in range(dim):
		var py := (float(y) + 0.5) * inv_s - MARGIN
		for x in range(dim):
			var px := (float(x) + 0.5) * inv_s - MARGIN
			var p := Vector2(px, py)
			var outer_d := p.distance_to(OUT_CENTER) - 30.8
			var inner_d := p.distance_to(IN_CENTER) - 29.4
			var outer_cov := clampf(0.5 - outer_d, 0.0, 1.0)
			var inner_cov := clampf(0.5 - inner_d, 0.0, 1.0)
			var fg_a := lerpf(border.a, fill.a, inner_cov) * outer_cov
			var fg_p := border_p.lerp(fill_p, inner_cov) * outer_cov
			var sh_d := p.distance_to(SH_CENTER) - 30.8
			var sh_falloff := 1.0 - smoothstep(-1.0, 5.5, sh_d)
			var sh_outside := clampf((outer_d + 1.5) / 2.5, 0.0, 1.0)
			var sh_a := shadow.a * sh_falloff * sh_outside
			var out_a := fg_a + sh_a * (1.0 - fg_a)
			if out_a <= 0.0001:
				img.set_pixel(x, y, Color(fill.r, fill.g, fill.b, 0.0))
			else:
				var out_p := fg_p + sh_vec * (sh_a * (1.0 - fg_a))
				img.set_pixel(x, y, Color(out_p.x / out_a, out_p.y / out_a, out_p.z / out_a, out_a))
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.expand_margin_left = MARGIN
	sb.expand_margin_top = MARGIN
	sb.expand_margin_right = MARGIN
	sb.expand_margin_bottom = MARGIN
	return sb

func _configure_action_icons() -> void:
	Icons.apply(start_button, Icons.Kind.PLAY, "开始挑战 · %d 体力" % SaveService.STAGE_ENTRY_COST, 28)
	Icons.apply(codex_button, Icons.Kind.BOOK, "图鉴", 22)
	Icons.apply(quests_button, Icons.Kind.QUESTS, "任务", 22)
	Icons.apply(%LoadoutButton, Icons.Kind.LOADOUT, "出战配置", 22)
	Icons.apply(prev_chapter_button, Icons.Kind.PREV, "上一章", 20)
	Icons.apply(next_chapter_button, Icons.Kind.NEXT, "下一章", 20)
	Icons.apply(quick_start_button, Icons.Kind.PIN, "挑战推荐关卡", 22)
	Icons.apply(hidden_stage_button, Icons.Kind.PORTAL, "挑战秘境", 22)
	Icons.apply(reroll_hidden_button, Icons.Kind.RESTART, "刷新秘境", 22)
	Icons.apply(audio_button, Icons.Kind.SOUND, "切换音效")
	Icons.apply(reset_button, Icons.Kind.RESTART, "重置存档")
	Icons.apply(%CloseLoadoutButton, Icons.Kind.CLOSE, "关闭出战配置")
	Icons.apply(close_codex_button, Icons.Kind.CLOSE, "关闭图鉴")
	Icons.apply(close_quests_button, Icons.Kind.CLOSE, "关闭任务")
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

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_label.visible = true
	_toast_timer = 2.6

func _switch_chapter(delta: int) -> void:
	_chapter_idx = posmod(_chapter_idx + delta, ConfigService.get_chapters().size())
	_preview_level = CHAPTER_PREVIEWS[_chapter_idx]
	_refresh_chapter()

func _refresh() -> void:
	var levels := ConfigService.get_all_levels()
	var total_stars := SaveService.get_total_stars()
	var coins := int(SaveService.data.get("coins", 0))
	var cmd_lvl := maxi(1, int(SaveService.data.get("commander_level", 1)))
	summary_label.text = "★ %d/%d · Lv.%d" % [total_stars, levels.size() * 3, cmd_lvl]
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
	var chapter: Dictionary = ConfigService.get_chapters()[_chapter_idx]
	chapter_title_label.text = str(chapter["name"])
	chapter_title_label.tooltip_text = str(chapter["description"])
	_clear_children(stage_row)
	_chapter_stages.clear()
	var level_ids: Array = chapter["level_ids"]
	for index in range(level_ids.size()):
		var level_id: int = level_ids[index]
		var level := ConfigService.get_level_config(level_id)
		var progress := SaveService.get_level_progress(level_id)
		var stars := int(progress.get("best_stars", 0))
		var button := Button.new()
		button.custom_minimum_size = STAGE_BUTTON_SIZE
		button.position = STAGE_POSITIONS[index] - STAGE_BUTTON_SIZE * 0.5
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.toggle_mode = true
		button.text = "%02d" % level_id
		Icons.describe(button, str(level["name"]))
		button.pressed.connect(_select_stage.bind(level_id))
		stage_row.add_child(button)
		_chapter_stages[level_id] = button

		var rating := Label.new()
		rating.position = Vector2(0, STAGE_BUTTON_SIZE.y + 2)
		rating.size.x = STAGE_BUTTON_SIZE.x
		rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rating.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rating.add_theme_color_override("font_color", Color("#ffe6a3"))
		rating.add_theme_color_override("font_outline_color", Color("#604426"))
		rating.add_theme_constant_override("outline_size", 3)
		rating.text = "★".repeat(stars)
		button.add_child(rating)
	_select_stage(_preview_level)

func _select_stage(level_id: int) -> void:
	_preview_level = level_id
	var level := ConfigService.get_level_config(level_id)
	background.texture = load("res://assets/textures/backgrounds/level_%02d.png" % level_id)
	preview_title.text = str(level["name"])
	stage_details.text = "第 %02d 关  ·  %d 波" % [level_id, int(level["target_wave"])]
	for id: int in _chapter_stages:
		_chapter_stages[id].set_pressed_no_signal(id == level_id)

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
				items.append({
					"id": tid,
					"name": "%s · %d级形态" % [str(cfg["name"]), _codex_tower_tier],
					"desc": "第 %d 关起可建造 · 造价 %d 金币\n%s" % [ConfigService.TOWER_UNLOCK_LEVELS[tid], int(cfg["cost"]), tier_desc],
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
				var b: Dictionary = ConfigService.BASES[i]
				var unlock_lvl := 1 + (i - 1) * 3
				items.append({
					"name": str(b["name"]),
					"desc": "第 %d 关起解锁 | 伤害 %.0f%% | 射程 %.0f%%" % [unlock_lvl, float(b["dmg_mult"]) * 100.0, float(b["range_mult"]) * 100.0],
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
		Icons.apply(codex_action_button, Icons.Kind.UPGRADE, "查看 %d 级外观" % (_codex_tower_tier % Tower.MAX_LEVEL + 1))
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
		if int(q.get("reward_stamina", 0)) > 0:
			reward_parts.append("体力 +%d" % int(q["reward_stamina"]))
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
	SaveService.data["audio_enabled"] = not SaveService.data.get("audio_enabled", true)
	SaveService.save_data()
	_refresh()

func _on_reset_pressed() -> void:
	SaveService.reset_save()
	_chapter_idx = 0
	_preview_level = 1
	_refresh()
	_refresh_chapter()
