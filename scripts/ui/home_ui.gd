extends Control

const CHAPTER_PREVIEWS := [1, 8, 12, 18, 24, 30]
const MODULE_ICONS := {
	"crit_lens": "res://assets/textures/ui/icon_crit.png",
	"lucky_radar": "res://assets/textures/ui/icon_drop.png",
	"overdrive_core": "res://assets/textures/ui/icon_overclock.png",
}

@onready var background: TextureRect = %Background
@onready var stage_row: HBoxContainer = %StageRow
@onready var preview_title: Label = %PreviewTitle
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
	quests_button.text = "任务 %d" % claim_cnt if claim_cnt > 0 else "任务"
	quests_button.theme_type_variation = &"SelectedButton" if claim_cnt > 0 else &""
	audio_button.text = "音效 · 开" if SaveService.data.get("audio_enabled", true) else "音效 · 关"
	var hidden := ConfigService.get_hidden_level()
	hidden_stage_button.text = "秘境 · %s · %d 体力" % [str(hidden["name"]), SaveService.STAGE_ENTRY_COST]
	hidden_stage_button.tooltip_text = str(hidden["modifier"]["desc"])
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
	for level_id: int in chapter["level_ids"]:
		var level := ConfigService.get_level_config(level_id)
		var progress := SaveService.get_level_progress(level_id)
		var stars := int(progress.get("best_stars", 0))
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 66)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text = "%02d  %s\n%s%s" % [level_id, str(level["name"]), "★".repeat(stars), "☆".repeat(3 - stars)]
		button.pressed.connect(_select_stage.bind(level_id))
		stage_row.add_child(button)
		_chapter_stages[level_id] = button
	_select_stage(_preview_level)

func _select_stage(level_id: int) -> void:
	_preview_level = level_id
	var level := ConfigService.get_level_config(level_id)
	var art := AtlasTexture.new()
	art.atlas = load("res://assets/textures/backgrounds/level_%02d.png" % level_id)
	# Battlefields leave the bottom half open for placement. Feature the skyline here.
	art.region = Rect2(0, 0, art.atlas.get_width(), art.atlas.get_height() * 0.54)
	art.filter_clip = true
	background.texture = art
	preview_title.text = "%02d  %s" % [level_id, str(level["name"])]
	start_button.text = "开始挑战 · %d 体力" % SaveService.STAGE_ENTRY_COST
	for id: int in _chapter_stages:
		_chapter_stages[id].theme_type_variation = &"SelectedButton" if id == level_id else &""

func _clear_children(container: Container) -> void:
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
				var b := ConfigService.get_base_for_level(i)
				items.append({
					"name": str(b["name"]),
					"desc": "第 %d 关起解锁 | 伤害 %.0f%% | 射程 %.0f%%" % [i, float(b["dmg_mult"]) * 100.0, float(b["range_mult"]) * 100.0],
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
		codex_action_button.text = "查看 %d 级外观" % (_codex_tower_tier % Tower.MAX_LEVEL + 1)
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
		codex_action_button.text = "当前出战" if is_cur else "选择出战"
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
		t_lbl.add_theme_font_size_override("font_size", 16)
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
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.text = "%s  |  奖励: %s" % [str(q["desc"]), " ".join(reward_parts)]
		info.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(110, 38)
		if bool(st["claimed"]):
			btn.text = "已领取"
			btn.disabled = true
		elif bool(st["ready"]):
			btn.text = "领取奖励"
			btn.theme_type_variation = &"ActionButton"
			btn.pressed.connect(func():
				var claimed_q := SaveService.claim_quest_reward(qid)
				if not claimed_q.is_empty():
					_show_toast("已领取 %s" % " ".join(reward_parts))
				_render_quests()
				_refresh()
			)
		else:
			btn.text = "进行中"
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
