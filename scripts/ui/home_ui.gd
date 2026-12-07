extends Control

const CHAPTER_SHORT := ["山川险隘", "大河流域", "浩瀚大洋", "中国名城", "世界都市", "全球决战"]
const CHAPTER_BG := [1, 8, 12, 18, 24, 30]
# Winding coordinates across 1280x720 map canvas for the 5 nodes in a chapter
const MAP_NODE_POSITIONS: Array[Vector2] = [
	Vector2(190, 260),
	Vector2(415, 450),
	Vector2(650, 235),
	Vector2(885, 460),
	Vector2(1090, 270),
]

@onready var background: TextureRect = %Background
@onready var home_map_canvas: HomeMapCanvas = %HomeMapCanvas
@onready var map_nodes_layer: Control = %MapNodesLayer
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
@onready var codex_card: PanelContainer = %CodexCard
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
@onready var bar1_label: Label = %Bar1Label
@onready var stat_bar1: ProgressBar = %StatBar1
@onready var bar2_label: Label = %Bar2Label
@onready var stat_bar2: ProgressBar = %StatBar2
@onready var item_icon_row: HBoxContainer = %ItemIconRow

@onready var quests_overlay: ColorRect = %QuestsOverlay
@onready var quests_card: PanelContainer = %QuestsCard
@onready var quests_title_label: Label = %QuestsTitleLabel
@onready var close_quests_button: Button = %CloseQuestsButton
@onready var quests_list: VBoxContainer = %QuestsList

var _chapter_idx: int = 0 # 0..5 -> Chapters 1..6
var _codex_tab: String = "towers"
var _codex_index: int = 0
var _codex_tower_tier: int = 1
var _toast_timer: float = 0.0

func _ready() -> void:
	var sel_lvl := clampi(int(SaveService.data.get("selected_level", 1)), 1, 30)
	_chapter_idx = int((sel_lvl - 1) / 5)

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

	var c_style := StyleBoxFlat.new()
	c_style.bg_color = Color(0.99, 0.96, 0.88, 1.0)
	c_style.border_color = Color(0.96, 0.78, 0.28, 1.0)
	c_style.set_border_width_all(6)
	c_style.set_corner_radius_all(22)
	c_style.content_margin_left = 20
	c_style.content_margin_right = 20
	c_style.content_margin_top = 16
	c_style.content_margin_bottom = 16
	codex_card.add_theme_stylebox_override("panel", c_style)
	quests_card.add_theme_stylebox_override("panel", c_style.duplicate())
	quests_title_label.add_theme_color_override("font_color", Color(0.36, 0.20, 0.10))
	codex_title_label.add_theme_color_override("font_color", Color(0.36, 0.20, 0.10))
	codex_desc_label.add_theme_color_override("font_color", Color(0.45, 0.30, 0.18))
	bar1_label.add_theme_color_override("font_color", Color(0.42, 0.24, 0.14))
	bar2_label.add_theme_color_override("font_color", Color(0.42, 0.24, 0.14))

	SaveService.stamina_changed.connect(_on_stamina_changed)
	_refresh()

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
	_chapter_idx = posmod(_chapter_idx + delta, 6)
	_refresh()

func _refresh() -> void:
	var levels := ConfigService.get_all_levels()
	var total_stars := SaveService.get_total_stars()
	var coins := int(SaveService.data.get("coins", 0))
	var cmd_lvl := maxi(1, int(SaveService.data.get("commander_level", 1)))
	summary_label.text = "★ %d/%d | Lv.%d | 💰 %d" % [total_stars, levels.size() * 3, cmd_lvl, coins]
	_on_stamina_changed(SaveService.get_stamina(), SaveService.MAX_STAMINA, SaveService.get_stamina_countdown_secs())
	var claim_cnt := SaveService.get_claimable_quest_count()
	quests_button.text = "📋×%d" % claim_cnt if claim_cnt > 0 else "📋"
	quests_button.modulate = Color(1.0, 0.86, 0.38) if claim_cnt > 0 else Color.WHITE
	audio_button.text = "🔊" if SaveService.data.get("audio_enabled", true) else "🔇"
	chapter_title_label.text = "%d · %s" % [_chapter_idx + 1, CHAPTER_SHORT[_chapter_idx]]

	var hid := ConfigService.get_hidden_level()
	hidden_stage_button.text = "✨ %s (-%d⚡)" % [str(hid["name"]), SaveService.STAGE_ENTRY_COST]

	var bg_lvl: int = CHAPTER_BG[_chapter_idx]
	var bg_path := "res://assets/textures/backgrounds/level_%02d.png" % bg_lvl
	if ResourceLoader.exists(bg_path):
		background.texture = load(bg_path)

	home_map_canvas.set_nodes(MAP_NODE_POSITIONS)
	_rebuild_map_nodes()
	_rebuild_guardian_bar()
	_rebuild_module_bar()

func _on_stamina_changed(cur: int, max_val: int, secs: int) -> void:
	if secs > 0 and cur < max_val:
		var mm := int(secs / 60)
		var ss := secs % 60
		stamina_label.text = "%d/%d (%02d:%02d)" % [cur, max_val, mm, ss]
	else:
		stamina_label.text = "%d/%d" % [cur, max_val]

func _rebuild_map_nodes() -> void:
	for child in map_nodes_layer.get_children():
		child.queue_free()

	var start_lvl := _chapter_idx * 5 + 1
	var sel_lvl := int(SaveService.data.get("selected_level", 1))

	for i in range(5):
		var lvl_id := start_lvl + i
		var level := ConfigService.get_level_config(lvl_id)
		var progress := SaveService.get_level_progress(lvl_id)
		var stars := int(progress.get("best_stars", 0))
		var is_cleared: bool = progress.get("cleared", false)
		var pos := MAP_NODE_POSITIONS[i]

		var holder := Control.new()
		holder.position = pos - Vector2(60, 60)
		holder.custom_minimum_size = Vector2(120, 125)
		map_nodes_layer.add_child(holder)

		# Floating unlocked alien icon above node
		var unlock_enemy := ConfigService.get_unlock_enemy_for_level(lvl_id)
		var e_tex_path: String = Enemy.TEXTURE_MAP.get(str(unlock_enemy["id"]), "")
		if not e_tex_path.is_empty() and ResourceLoader.exists(e_tex_path):
			var e_icon := TextureRect.new()
			e_icon.position = Vector2(42, -14)
			e_icon.custom_minimum_size = Vector2(36, 36)
			e_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			e_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			e_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			e_icon.texture = load(e_tex_path)
			holder.add_child(e_icon)

		# Iconic Red/Cream Circular Level Target Node (like Carrot Fantasy!)
		var node_btn := Button.new()
		node_btn.position = Vector2(26, 26)
		node_btn.custom_minimum_size = Vector2(68, 68)
		var st := StyleBoxFlat.new()
		st.set_corner_radius_all(34)
		st.bg_color = Color(0.95, 0.28, 0.20) if lvl_id != sel_lvl else Color(1.0, 0.42, 0.18)
		st.border_color = Color(1.0, 0.96, 0.88) if lvl_id != sel_lvl else Color(1.0, 0.92, 0.35)
		st.set_border_width_all(5)
		st.shadow_color = Color(0.18, 0.08, 0.04, 0.45)
		st.shadow_size = 5
		st.shadow_offset = Vector2(0, 3)
		node_btn.add_theme_stylebox_override("normal", st)
		var st_hover := st.duplicate()
		st_hover.bg_color = Color(1.0, 0.44, 0.28)
		node_btn.add_theme_stylebox_override("hover", st_hover)
		node_btn.add_theme_stylebox_override("pressed", st_hover)
		node_btn.add_theme_color_override("font_color", Color.WHITE)
		node_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		node_btn.add_theme_font_size_override("font_size", 22)
		node_btn.text = "%d" % lvl_id
		node_btn.pressed.connect(_on_node_clicked.bind(lvl_id))
		holder.add_child(node_btn)

		# Compact name pill + stars below node
		var name_lbl := Label.new()
		name_lbl.position = Vector2(-10, 96)
		name_lbl.custom_minimum_size = Vector2(140, 20)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color(1, 0.98, 0.90))
		name_lbl.add_theme_color_override("font_outline_color", Color(0.24, 0.12, 0.06))
		name_lbl.add_theme_constant_override("outline_size", 4)
		name_lbl.text = str(level["name"])
		holder.add_child(name_lbl)

		if is_cleared:
			var star_lbl := Label.new()
			star_lbl.position = Vector2(10, 114)
			star_lbl.custom_minimum_size = Vector2(100, 18)
			star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			star_lbl.add_theme_font_size_override("font_size", 14)
			star_lbl.modulate = Color(1.0, 0.88, 0.28)
			star_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
			holder.add_child(star_lbl)

func _on_node_clicked(lvl_id: int) -> void:
	_launch_stage(lvl_id)

func _launch_stage(lvl_id: int) -> void:
	if not SaveService.consume_stamina(SaveService.STAGE_ENTRY_COST):
		_show_toast("体力不足（需要 %d⚡，每5分钟恢复+1，完成任务也可得体力）" % SaveService.STAGE_ENTRY_COST)
		return
	SaveService.data["selected_level"] = lvl_id
	SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

func _on_reroll_hidden_pressed() -> void:
	ConfigService.roll_hidden_level()
	_show_toast("🎲 已刷新隐藏奇遇：%s" % str(ConfigService.get_hidden_level()["name"]))
	_refresh()

func _rebuild_guardian_bar() -> void:
	for child in guardian_bar.get_children():
		child.queue_free()
	var sel_id := SaveService.get_selected_guardian()
	for g in ConfigService.get_all_guardians():
		var gid := str(g["id"])
		var is_sel := (gid == sel_id)
		var gbtn := Button.new()
		gbtn.custom_minimum_size = Vector2(122, 44)
		gbtn.expand_icon = true
		var tpath := str(g.get("tex", ""))
		if not tpath.is_empty() and ResourceLoader.exists(tpath):
			gbtn.icon = load(tpath)
		gbtn.text = "%s%s" % [("✓ " if is_sel else ""), str(g["name"])]
		gbtn.modulate = Color(0.75, 1.0, 0.85) if is_sel else Color.WHITE
		gbtn.pressed.connect(func():
			SaveService.set_selected_guardian(gid)
			_show_toast("已选择保卫角色：%s（%s）" % [str(g["name"]), str(g["role"])])
			_refresh()
		)
		guardian_bar.add_child(gbtn)

func _rebuild_module_bar() -> void:
	for child in module_bar.get_children():
		child.queue_free()
	var unlocked_mods: Array = SaveService.data.get("unlocked_modules", ["crit_lens"])
	var equipped_id := str(SaveService.data.get("equipped_module", "crit_lens"))
	var coins := int(SaveService.data.get("coins", 0))
	var mod_icons := {
		"crit_lens": "res://assets/textures/ui/icon_crit.png",
		"lucky_radar": "res://assets/textures/ui/icon_drop.png",
		"overdrive_core": "res://assets/textures/ui/icon_overclock.png",
	}
	for mod in ConfigService.get_all_modules():
		var mod_id := str(mod["id"])
		var is_unlocked := mod_id in unlocked_mods
		var is_equipped := (mod_id == equipped_id)
		var cost := int(mod["cost"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(152, 44)
		btn.expand_icon = true
		var icon_path: String = mod_icons.get(mod_id, "")
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path)
		if is_equipped:
			btn.text = "✓ %s" % str(mod["name"])
			btn.modulate = Color(0.75, 1.0, 0.78)
		elif is_unlocked:
			btn.text = str(mod["name"])
		else:
			btn.text = "🔒 %d" % cost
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
	tab_towers.modulate = Color(1.0, 0.88, 0.45) if tab_name == "towers" else Color.WHITE
	tab_enemies.modulate = Color(1.0, 0.88, 0.45) if tab_name == "enemies" else Color.WHITE
	tab_guardians.modulate = Color(1.0, 0.88, 0.45) if tab_name == "guardians" else Color.WHITE
	tab_items.modulate = Color(1.0, 0.88, 0.45) if tab_name == "items" else Color.WHITE
	tab_modules.modulate = Color(1.0, 0.88, 0.45) if tab_name == "modules" else Color.WHITE
	tab_bases.modulate = Color(1.0, 0.88, 0.45) if tab_name == "bases" else Color.WHITE
	_render_codex()

func _render_codex() -> void:
	for child in item_icon_row.get_children():
		child.queue_free()
	codex_action_button.visible = false

	var items: Array[Dictionary] = []
	match _codex_tab:
		"towers":
			for tid in ["rapid", "burst", "frost", "cannon", "sniper", "mortar"]:
				var cfg := ConfigService.get_tower_config(tid)
				var tier_desc := ConfigService.get_tower_tier_summary(tid, _codex_tower_tier)
				items.append({
					"id": tid,
					"name": "%s · %d级形态" % [str(cfg["name"]), _codex_tower_tier],
					"desc": "造价 %dg | 暴击 %d%% | 射程 %.0f\n%s" % [int(cfg["cost"]), roundi(float(cfg.get("crit_chance", 0.1)) * 100.0), float(cfg["range"]), tier_desc],
					"tex": Tower.get_tier_texture_path(tid, _codex_tower_tier),
					"b1_lbl": "伤害", "b1": clampf((float(cfg["damage"]) * (1.0 + (_codex_tower_tier - 1) * 0.4)) / 145.0 * 100.0, 12.0, 100.0),
					"b2_lbl": "射速", "b2": clampf((1.6 - float(cfg["fire_interval"])) / 1.4 * 100.0 + (_codex_tower_tier - 1) * 10.0, 15.0, 100.0),
					"tint": Color.WHITE,
				})
		"enemies":
			for eid in ["normal", "fast", "shield", "heavy", "split", "healer", "berserker", "stealth", "boss"]:
				var cfg := ConfigService.get_enemy_config(eid)
				items.append({
					"name": str(cfg["name"]),
					"desc": "突破扣体 %d♥ | 赏金 +%d | 击败概率掉落金币/道具/体力" % [int(cfg["life_damage"]), int(cfg["reward_bonus"])],
					"tex": Enemy.TEXTURE_MAP.get(eid, ""),
					"b1_lbl": "血量", "b1": clampf(float(cfg["hp_factor"]) / 4.8 * 100.0, 15.0, 100.0),
					"b2_lbl": "移速", "b2": clampf(float(cfg["speed_factor"]) / 1.6 * 100.0, 20.0, 100.0),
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
					"b1_lbl": "防线体力", "b1": clampf((15.0 + float(g["lives_bonus"])) / 28.0 * 100.0, 25.0, 100.0),
					"b2_lbl": "护盾/火力", "b2": clampf((float(g["base_shield"]) * 6.0 + (float(g["damage_mult"]) - 1.0) * 350.0), 20.0, 100.0),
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
					"b1_lbl": "库存", "b1": clampf(float(cnt) / 10.0 * 100.0, 10.0, 100.0),
					"b2_lbl": "战术价值", "b2": 88.0,
					"tint": Color.WHITE,
				})
			items.append({
				"name": "地图障碍道具（大树 / 岩石 / 晶矿 / 灌木 / 油桶 / 物资箱）",
				"desc": "点击地图障碍可标记集火：摧毁掉落金币、体力与道具，清空后可解锁大量宝贵建塔空位！",
				"tex": "res://assets/textures/map/obstacle_crate.png",
				"b1_lbl": "金币爆率", "b1": 92.0,
				"b2_lbl": "额外惊喜", "b2": 95.0,
				"tint": Color.WHITE,
			})
		"modules":
			var m_icons := {"crit_lens": "res://assets/textures/ui/icon_crit.png", "lucky_radar": "res://assets/textures/ui/icon_drop.png", "overdrive_core": "res://assets/textures/ui/icon_overclock.png"}
			for mod in ConfigService.get_all_modules():
				items.append({
					"name": str(mod["name"]),
					"desc": str(mod["desc"]),
					"tex": m_icons.get(str(mod["id"]), ""),
					"b1_lbl": "暴击加成", "b1": clampf(float(mod["crit_bonus"]) / 0.15 * 100.0, 20.0, 100.0),
					"b2_lbl": "爆率加成", "b2": clampf(float(mod["drop_bonus"]) / 0.20 * 100.0, 10.0, 100.0),
					"tint": Color.WHITE,
				})
		"bases":
			for i in range(1, 10):
				var b := ConfigService.get_base_for_level(i)
				items.append({
					"name": str(b["name"]),
					"desc": "第 %d 关起解锁 | 伤害 %.0f%% | 射程 %.0f%%" % [i, float(b["dmg_mult"]) * 100.0, float(b["range_mult"]) * 100.0],
					"tex": "res://assets/textures/towers/tower-base-placeholder.png",
					"b1_lbl": "威力", "b1": clampf((float(b["dmg_mult"]) - 0.9) / 0.35 * 100.0, 20.0, 100.0),
					"b2_lbl": "暴击", "b2": clampf((float(b["crit_bonus"]) + 0.02) / 0.15 * 100.0, 15.0, 100.0),
					"tint": b.get("color", Color.WHITE),
				})

	if items.is_empty():
		return
	_codex_index = clampi(_codex_index, 0, items.size() - 1)
	var cur := items[_codex_index]
	codex_title_label.text = str(cur["name"])
	codex_desc_label.text = str(cur["desc"])
	bar1_label.text = str(cur["b1_lbl"])
	stat_bar1.value = float(cur["b1"])
	bar2_label.text = str(cur["b2_lbl"])
	stat_bar2.value = float(cur["b2"])
	var tex_path := str(cur["tex"])
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		showcase_icon.texture = load(tex_path)
		showcase_icon.modulate = cur["tint"]
	if _codex_tab == "towers":
		codex_action_button.visible = true
		codex_action_button.disabled = false
		codex_action_button.text = "进化外观: Lv.%d → 下一级" % _codex_tower_tier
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
		codex_action_button.text = "✓ 当前出战" if is_cur else "选择出战"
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
		ibtn.modulate = Color(1.0, 0.92, 0.45) if idx == _codex_index else item["tint"]
		ibtn.pressed.connect(func():
			_codex_index = idx
			_render_codex()
		)
		item_icon_row.add_child(ibtn)

func _open_quests() -> void:
	quests_overlay.visible = true
	_render_quests()

func _render_quests() -> void:
	for child in quests_list.get_children():
		child.queue_free()
	for q in ConfigService.get_quests():
		var qid := str(q["id"])
		var st := SaveService.get_quest_status(q)
		var row := PanelContainer.new()
		var rstyle := StyleBoxFlat.new()
		rstyle.bg_color = Color(0.96, 0.90, 0.76, 1.0)
		rstyle.border_color = Color(0.72, 0.50, 0.24, 1.0)
		rstyle.set_border_width_all(2)
		rstyle.set_corner_radius_all(12)
		rstyle.content_margin_left = 12
		rstyle.content_margin_right = 12
		rstyle.content_margin_top = 8
		rstyle.content_margin_bottom = 8
		row.add_theme_stylebox_override("panel", rstyle)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info)

		var t_lbl := Label.new()
		t_lbl.add_theme_color_override("font_color", Color(0.32, 0.18, 0.10))
		t_lbl.add_theme_font_size_override("font_size", 16)
		t_lbl.text = "%s (%d/%d)" % [str(q["name"]), int(st["current"]), int(st["target"])]
		info.add_child(t_lbl)

		var reward_parts: Array[String] = []
		if int(q.get("reward_stamina", 0)) > 0:
			reward_parts.append("⚡+%d体力" % int(q["reward_stamina"]))
		if int(q.get("reward_coins", 0)) > 0:
			reward_parts.append("💰+%d" % int(q["reward_coins"]))
		var ritems: Dictionary = q.get("reward_items", {})
		for ik in ritems.keys():
			reward_parts.append("%s×%d" % [str(ConfigService.get_battle_item_config(str(ik))["name"]), int(ritems[ik])])
		var d_lbl := Label.new()
		d_lbl.add_theme_color_override("font_color", Color(0.45, 0.28, 0.16))
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.text = "%s  |  奖励: %s" % [str(q["desc"]), " ".join(reward_parts)]
		info.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(110, 38)
		if bool(st["claimed"]):
			btn.text = "✓ 已完成"
			btn.disabled = true
		elif bool(st["ready"]):
			btn.text = "领取奖励"
			btn.modulate = Color(1.0, 0.88, 0.35)
			btn.pressed.connect(func():
				var claimed_q := SaveService.claim_quest_reward(qid)
				if not claimed_q.is_empty():
					_show_toast("🎁 任务完成！获得 %s" % " ".join(reward_parts))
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
	_launch_stage(rec_id)

func _on_audio_pressed() -> void:
	SaveService.data["audio_enabled"] = not SaveService.data.get("audio_enabled", true)
	SaveService.save_data()
	_refresh()

func _on_reset_pressed() -> void:
	SaveService.reset_save()
	_chapter_idx = 0
	_refresh()
