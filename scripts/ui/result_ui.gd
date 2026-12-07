extends Control

const Icons := preload("res://scripts/ui/ui_icons.gd")
const WAVE_ICON := preload("res://assets/textures/ui/icon_wave.png")
const KILLS_ICON := preload("res://assets/textures/ui/icon_kills.png")
const GOLD_ICON := preload("res://assets/textures/ui/icon_gold.png")

@onready var background: TextureRect = %Background
@onready var title_label: Label = %TitleLabel
@onready var stage_label: Label = %StageLabel
@onready var stars_label: Label = %StarsLabel
@onready var stats_panel: PanelContainer = %StatsPanel
@onready var battle_stats: HFlowContainer = %BattleStats
@onready var rewards: HFlowContainer = %Rewards
@onready var detail_label: Label = %DetailLabel
@onready var notice_label: Label = %NoticeLabel
@onready var next_level_button: Button = %NextLevelButton
@onready var retry_button: Button = %RetryButton
@onready var home_button: Button = %HomeButton

var _next_level_id: int = 0

func _ready() -> void:
	Icons.apply(home_button, Icons.Kind.HOME, "返回选关", 24)
	Icons.apply(retry_button, Icons.Kind.RESTART, "再战一次", 24)
	Icons.apply(next_level_button, Icons.Kind.NEXT, "下一关", 24)
	home_button.pressed.connect(_on_home_pressed)
	retry_button.pressed.connect(_start_battle)
	next_level_button.pressed.connect(func(): _start_battle(_next_level_id))
	_render()

func _render() -> void:
	var result := GameSession.get_result()
	if result.is_empty():
		title_label.text = "战斗结算"
		stage_label.hide()
		stars_label.hide()
		stats_panel.hide()
		detail_label.text = "暂无本局数据。"
		next_level_button.hide()
		return

	var victory: bool = result.get("result", "failure") == "victory"
	var level_id := int(result.get("level_id", 1))
	var level := ConfigService.get_level_config(level_id)
	var level_name := str(result.get("level_name", level["name"]))
	var background_id := clampi(int(result.get("bg_level_id", level.get("bg_level_id", level_id))), 1, 30)
	background.texture = load("res://assets/textures/backgrounds/level_%02d.png" % background_id)

	title_label.text = "胜利" if victory else "失败"
	title_label.theme_type_variation = &"SuccessLabel" if victory else &"WarningLabel"
	stage_label.hide()
	var stars := int(result.get("stars", 1)) if victory else 0
	stars_label.text = "  ".join(["★" if stars > 0 else "☆", "★" if stars > 1 else "☆", "★" if stars > 2 else "☆"])
	stars_label.tooltip_text = "过关 +1★  ·  清除所有障碍 +1★  ·  生命零损失 +1★"
	stars_label.accessibility_name = "获得 %d 星，满分 3 星" % stars

	var reached_wave := int(result.get("reached_wave", 1))
	var best_wave := int(result.get("best_wave", 1))
	var kills := int(result.get("kills", 0))
	battle_stats.visible = not victory
	rewards.visible = victory
	if victory:
		var coins := int(result.get("awarded_coins", 0))
		if coins > 0:
			_add_stat(rewards, GOLD_ICON, "+%d" % coins, "金币 +%d" % coins)
		var item_id := str(result.get("awarded_item_id", ""))
		if not item_id.is_empty():
			var item := ConfigService.get_battle_item_config(item_id)
			_add_stat(rewards, load(str(item["tex"])), "×1", "%s ×1" % str(item["name"]))
	else:
		_add_stat(battle_stats, WAVE_ICON, "%d / %d" % [reached_wave, best_wave], "本局波次 %d · 最高波次 %d" % [reached_wave, best_wave])
		_add_stat(battle_stats, KILLS_ICON, str(kills), "击退 %d" % kills)

	detail_label.text = ""
	detail_label.hide()

	_next_level_id = int(result.get("next_level_id", 0))
	next_level_button.visible = victory and _next_level_id > 0
	if next_level_button.visible:
		Icons.set_value(next_level_button, "下一关")
		Icons.describe(next_level_button, "挑战第 %d 关" % _next_level_id)
	else:
		retry_button.theme_type_variation = &"ActionButton"

func _add_stat(row: HFlowContainer, texture: Texture2D, value: String, hint: String) -> void:
	var entry := HBoxContainer.new()
	entry.mouse_filter = Control.MOUSE_FILTER_PASS
	entry.tooltip_text = hint
	entry.accessibility_name = hint
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(20, 20)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	entry.add_child(icon)
	var label := Label.new()
	label.text = value
	entry.add_child(label)
	row.add_child(entry)

func _start_battle(level_id: int = 0) -> void:
	if not SaveService.consume_stamina(SaveService.STAGE_ENTRY_COST):
		notice_label.text = "体力不足（需要 %d 点，每 5 分钟恢复 1 点）" % SaveService.STAGE_ENTRY_COST
		notice_label.show()
		return
	if level_id > 0:
		SaveService.data["selected_level"] = level_id
		SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

func _on_home_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/HomeScene.tscn")
