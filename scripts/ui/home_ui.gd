extends Control

@onready var summary_label: Label = %SummaryLabel
@onready var level_grid: GridContainer = %LevelGrid
@onready var selected_info_label: Label = %SelectedInfoLabel
@onready var start_selected_button: Button = %StartSelectedButton
@onready var quick_start_button: Button = %QuickStartButton
@onready var audio_button: Button = %AudioButton
@onready var reset_button: Button = %ResetButton

var _selected_level_id: int = 1

func _ready() -> void:
	_selected_level_id = int(SaveService.data.get("selected_level", 1))
	start_selected_button.pressed.connect(_on_start_selected_pressed)
	quick_start_button.pressed.connect(_on_quick_start_pressed)
	audio_button.pressed.connect(_on_audio_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	_refresh()

func _refresh() -> void:
	var levels := ConfigService.get_all_levels()
	var total_stars := SaveService.get_total_stars()
	var cleared := SaveService.get_cleared_level_count()
	var coins := int(SaveService.data.get("coins", 0))
	var best_wave := int(SaveService.data.get("best_wave", 1))
	summary_label.text = "已通关: %d/%d   |   总星数: %d/%d ★   |   金币: %d   |   最高波次: %d" % [
		cleared, levels.size(), total_stars, levels.size() * 3, coins, best_wave
	]
	audio_button.text = "音效: %s" % ("开" if SaveService.data.get("audio_enabled", true) else "关")

	for child in level_grid.get_children():
		child.queue_free()

	for level in levels:
		var lvl_id := int(level["id"])
		var unlocked := SaveService.is_level_unlocked(lvl_id)
		var progress := SaveService.get_level_progress(lvl_id)
		var stars := int(progress.get("best_stars", 0))
		var is_cleared: bool = progress.get("cleared", false)
		var is_selected := (lvl_id == _selected_level_id)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(310, 128)
		var style := StyleBoxFlat.new()
		style.corner_radius_top_left = 12
		style.corner_radius_top_right = 12
		style.corner_radius_bottom_left = 12
		style.corner_radius_bottom_right = 12
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		if not unlocked:
			style.bg_color = Color(0.08, 0.1, 0.14, 0.68)
			style.border_color = Color(0.22, 0.25, 0.32, 0.5)
		elif is_selected:
			style.bg_color = Color(0.14, 0.24, 0.36, 0.96)
			style.border_color = Color(0.42, 0.82, 1.0, 1.0)
			style.set_border_width_all(2)
		else:
			style.bg_color = Color(0.10, 0.15, 0.22, 0.92)
			style.border_color = Color(0.26, 0.40, 0.56, 0.85)
			style.set_border_width_all(1)
		card.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)
		card.add_child(vbox)

		var top_row := HBoxContainer.new()
		vbox.add_child(top_row)
		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 17)
		title_lbl.text = "第 %d 关 · %s" % [lvl_id, str(level["name"])]
		top_row.add_child(title_lbl)

		var star_lbl := Label.new()
		star_lbl.add_theme_font_size_override("font_size", 16)
		if not unlocked:
			star_lbl.text = "🔒 未解锁"
			star_lbl.modulate = Color(0.6, 0.65, 0.72)
		elif is_cleared:
			star_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
			star_lbl.modulate = Color(1.0, 0.86, 0.28)
		else:
			star_lbl.text = "可挑战"
			star_lbl.modulate = Color(0.45, 0.9, 0.65)
		top_row.add_child(star_lbl)

		var sub_lbl := Label.new()
		sub_lbl.add_theme_font_size_override("font_size", 13)
		sub_lbl.modulate = Color(0.76, 0.82, 0.9)
		sub_lbl.text = "第 %d-%d 波  |  首通奖励 +%d 金币" % [
			int(level["wave_start"]),
			int(level["target_wave"]),
			int(level["first_clear_coin_reward"]),
		]
		vbox.add_child(sub_lbl)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(0, 34)
		pick_btn.disabled = not unlocked
		if not unlocked:
			pick_btn.text = "需先通关前置关卡"
		elif is_selected:
			pick_btn.text = "✓ 已选中 (点击进入)"
			pick_btn.pressed.connect(_on_start_selected_pressed)
		else:
			pick_btn.text = "选择此关卡"
			pick_btn.pressed.connect(_on_level_picked.bind(lvl_id))
		if not is_selected or not unlocked:
			pass
		vbox.add_child(pick_btn)

		level_grid.add_child(card)

	_update_selected_info()

func _update_selected_info() -> void:
	var level := ConfigService.get_level_config(_selected_level_id)
	var unlocked := SaveService.is_level_unlocked(_selected_level_id)
	var tower_names: Array[String] = []
	for t_id in level.get("available_tower_types", []):
		tower_names.append(str(ConfigService.get_tower_config(str(t_id))["name"]))
	selected_info_label.text = "当前选择: 第 %d 关「%s」 | 初始生命: %d | 初始金币: %d | 可用炮塔: %s" % [
		_selected_level_id,
		str(level["name"]),
		int(level["starting_lives"]),
		int(level["starting_gold"]),
		"、".join(tower_names),
	]
	start_selected_button.disabled = not unlocked
	start_selected_button.text = "▶ 开始第 %d 关" % _selected_level_id

func _on_level_picked(level_id: int) -> void:
	_selected_level_id = level_id
	SaveService.data["selected_level"] = level_id
	SaveService.save_data()
	_refresh()

func _on_start_selected_pressed() -> void:
	if not SaveService.is_level_unlocked(_selected_level_id):
		return
	SaveService.data["selected_level"] = _selected_level_id
	SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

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
	_selected_level_id = 1
	_refresh()
