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
@onready var audio_button: Button = %AudioButton
@onready var reset_button: Button = %ResetButton
@onready var quick_start_button: Button = %QuickStartButton
@onready var prev_chapter_button: Button = %PrevChapterButton
@onready var chapter_title_label: Label = %ChapterTitleLabel
@onready var next_chapter_button: Button = %NextChapterButton
@onready var summary_label: Label = %SummaryLabel
@onready var module_bar: HBoxContainer = %ModuleBar

@onready var codex_overlay: ColorRect = %CodexOverlay
@onready var codex_card: PanelContainer = %CodexCard
@onready var tab_towers: Button = %TabTowers
@onready var tab_enemies: Button = %TabEnemies
@onready var tab_modules: Button = %TabModules
@onready var tab_bases: Button = %TabBases
@onready var close_codex_button: Button = %CloseCodexButton
@onready var showcase_icon: TextureRect = %ShowcaseIcon
@onready var codex_title_label: Label = %CodexTitleLabel
@onready var codex_desc_label: Label = %CodexDescLabel
@onready var bar1_label: Label = %Bar1Label
@onready var stat_bar1: ProgressBar = %StatBar1
@onready var bar2_label: Label = %Bar2Label
@onready var stat_bar2: ProgressBar = %StatBar2
@onready var item_icon_row: HBoxContainer = %ItemIconRow

var _chapter_idx: int = 0 # 0..5 -> Chapters 1..6
var _codex_tab: String = "towers"
var _codex_index: int = 0

func _ready() -> void:
	var sel_lvl := clampi(int(SaveService.data.get("selected_level", 1)), 1, 30)
	_chapter_idx = int((sel_lvl - 1) / 5)

	prev_chapter_button.pressed.connect(func(): _switch_chapter(-1))
	next_chapter_button.pressed.connect(func(): _switch_chapter(1))
	codex_button.pressed.connect(_open_codex)
	close_codex_button.pressed.connect(func(): codex_overlay.visible = false)
	audio_button.pressed.connect(_on_audio_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	quick_start_button.pressed.connect(_on_quick_start_pressed)

	tab_towers.pressed.connect(func(): _set_codex_tab("towers"))
	tab_enemies.pressed.connect(func(): _set_codex_tab("enemies"))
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
	codex_title_label.add_theme_color_override("font_color", Color(0.36, 0.20, 0.10))
	codex_desc_label.add_theme_color_override("font_color", Color(0.45, 0.30, 0.18))
	bar1_label.add_theme_color_override("font_color", Color(0.42, 0.24, 0.14))
	bar2_label.add_theme_color_override("font_color", Color(0.42, 0.24, 0.14))

	_refresh()

func _switch_chapter(delta: int) -> void:
	_chapter_idx = posmod(_chapter_idx + delta, 6)
	_refresh()

func _refresh() -> void:
	var levels := ConfigService.get_all_levels()
	var total_stars := SaveService.get_total_stars()
	var coins := int(SaveService.data.get("coins", 0))
	var cmd_lvl := maxi(1, int(SaveService.data.get("commander_level", 1)))
	summary_label.text = "★ %d/%d  |  Lv.%d  |  💰 %d" % [total_stars, levels.size() * 3, cmd_lvl, coins]
	audio_button.text = "🔊" if SaveService.data.get("audio_enabled", true) else "🔇"
	chapter_title_label.text = "%d · %s" % [_chapter_idx + 1, CHAPTER_SHORT[_chapter_idx]]

	var bg_lvl: int = CHAPTER_BG[_chapter_idx]
	var bg_path := "res://assets/textures/backgrounds/level_%02d.png" % bg_lvl
	if ResourceLoader.exists(bg_path):
		background.texture = load(bg_path)

	home_map_canvas.set_nodes(MAP_NODE_POSITIONS)
	_rebuild_map_nodes()
	_rebuild_module_bar()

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
	SaveService.data["selected_level"] = lvl_id
	SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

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
		btn.custom_minimum_size = Vector2(170, 44)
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
	tab_modules.modulate = Color(1.0, 0.88, 0.45) if tab_name == "modules" else Color.WHITE
	tab_bases.modulate = Color(1.0, 0.88, 0.45) if tab_name == "bases" else Color.WHITE
	_render_codex()

func _render_codex() -> void:
	for child in item_icon_row.get_children():
		child.queue_free()

	var items: Array[Dictionary] = []
	match _codex_tab:
		"towers":
			for tid in ["rapid", "burst", "frost", "cannon", "sniper", "mortar"]:
				var cfg := ConfigService.get_tower_config(tid)
				items.append({
					"name": str(cfg["name"]),
					"desc": "造价 %dg | 暴击 %d%% | 射程 %.0f" % [int(cfg["cost"]), roundi(float(cfg.get("crit_chance", 0.1)) * 100.0), float(cfg["range"])],
					"tex": Tower.TEXTURE_MAP.get(tid, ""),
					"b1_lbl": "伤害", "b1": clampf(float(cfg["damage"]) / 85.0 * 100.0, 10.0, 100.0),
					"b2_lbl": "射速", "b2": clampf((1.6 - float(cfg["fire_interval"])) / 1.4 * 100.0, 15.0, 100.0),
					"tint": Color.WHITE,
				})
		"enemies":
			for eid in ["normal", "fast", "shield", "heavy", "split", "healer", "berserker", "stealth", "boss"]:
				var cfg := ConfigService.get_enemy_config(eid)
				items.append({
					"name": str(cfg["name"]),
					"desc": "扣命 ♥%d | 赏金 +%d" % [int(cfg["life_damage"]), int(cfg["reward_bonus"])],
					"tex": Enemy.TEXTURE_MAP.get(eid, ""),
					"b1_lbl": "血量", "b1": clampf(float(cfg["hp_factor"]) / 4.8 * 100.0, 15.0, 100.0),
					"b2_lbl": "移速", "b2": clampf(float(cfg["speed_factor"]) / 1.6 * 100.0, 20.0, 100.0),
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

func _on_quick_start_pressed() -> void:
	var rec_id := SaveService.get_recommended_level_id(ConfigService.get_all_levels())
	SaveService.data["selected_level"] = rec_id
	SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

func _on_audio_pressed() -> void:
	SaveService.data["audio_enabled"] = not SaveService.data.get("audio_enabled", true)
	SaveService.save_data()
	_refresh()

func _on_reset_pressed() -> void:
	SaveService.reset_save()
	_chapter_idx = 0
	_refresh()
