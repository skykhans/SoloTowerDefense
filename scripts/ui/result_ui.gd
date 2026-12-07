extends Control

@onready var title_label: Label = %TitleLabel
@onready var stars_label: Label = %StarsLabel
@onready var detail_label: Label = %DetailLabel
@onready var next_level_button: Button = %NextLevelButton
@onready var retry_button: Button = %RetryButton
@onready var home_button: Button = %HomeButton

var _next_level_id: int = 0

func _ready() -> void:
	next_level_button.pressed.connect(_on_next_level_pressed)
	retry_button.pressed.connect(_on_retry_pressed)
	home_button.pressed.connect(_on_home_pressed)
	_render()

func _render() -> void:
	var result := GameSession.get_result()
	if result.is_empty():
		title_label.text = "战斗结算"
		stars_label.text = ""
		detail_label.text = "暂无本局数据。"
		next_level_button.visible = false
		return

	var victory: bool = result.get("result", "failure") == "victory"
	var level_id := int(result.get("level_id", 1))
	var lvl_name := str(result.get("level_name", ConfigService.get_level_config(level_id)["name"]))
	var is_hidden: bool = bool(result.get("is_hidden", false))
	var title_prefix := "✨ 秘境奇遇「%s」" % lvl_name if is_hidden else "第 %d 关「%s」" % [level_id, lvl_name]
	title_label.text = "%s · %s" % [title_prefix, "战斗胜利！" if victory else "防线失守"]
	title_label.modulate = Color(0.45, 0.96, 0.65) if victory else Color(1.0, 0.45, 0.45)

	if victory:
		var stars := int(result.get("stars", 1))
		stars_label.text = "地球防线安全！指挥官评价: %s%s" % ["★".repeat(stars), "☆".repeat(3 - stars)]
	else:
		stars_label.text = "地球防区失守……重整防卫炮塔再次迎敌！"

	var lines: Array[String] = [
		"出战守护角色: %s" % str(result.get("guardian_name", "地球宝宝")),
		"到达波次: %d  |  击杀敌人: %d" % [int(result.get("reached_wave", 1)), int(result.get("kills", 0))],
		"历史最高波次: %d" % int(result.get("best_wave", 1)),
		"获得经验: +%d XP" % int(result.get("gained_xp", 0)),
	]
	var old_lvl := int(result.get("commander_old_level", 1))
	var new_lvl := int(result.get("commander_new_level", 1))
	if new_lvl > old_lvl:
		lines.append("🎖 指挥官升级: Lv.%d → Lv.%d！（全塔属性提升）" % [old_lvl, new_lvl])
	if victory:
		lines.append("获得金币: +%d" % int(result.get("awarded_coins", 0)))
		var first_clear := int(result.get("first_clear_reward", 0))
		if first_clear > 0:
			lines.append("含首通奖励: +%d 金币" % first_clear)
		var stam := int(result.get("awarded_stamina", 0))
		if stam > 0:
			lines.append("⚡ 体力奖励: +%d 体力（当前 %d/100）" % [stam, SaveService.get_stamina()])
		var item_id := str(result.get("awarded_item_id", ""))
		if not item_id.is_empty():
			var icfg := ConfigService.get_battle_item_config(item_id)
			lines.append("🎁 获得战利品: %s ×1" % str(icfg["name"]))
		var unlocked_id := int(result.get("unlocked_level_id", 0))
		if unlocked_id > 0:
			lines.append("解锁新关卡: 第 %d 关" % unlocked_id)
		if result.get("all_obstacles_cleared", false):
			lines.append("🏆 额外成就: 障碍道具全清！")
	var claimable := int(result.get("claimable_quests", 0))
	if claimable > 0:
		lines.append("📋 主界面有 %d 项特殊任务奖励可领取！" % claimable)

	detail_label.text = "\n".join(lines)
	_next_level_id = int(result.get("next_level_id", 0))
	next_level_button.visible = victory and _next_level_id > 0
	if next_level_button.visible:
		next_level_button.text = "挑战第 %d 关" % _next_level_id

func _on_next_level_pressed() -> void:
	if _next_level_id <= 0:
		return
	if not SaveService.consume_stamina(SaveService.STAGE_ENTRY_COST):
		stars_label.text = "体力不足（需要 %d ⚡，每 5 分钟恢复 1 点）！" % SaveService.STAGE_ENTRY_COST
		return
	SaveService.data["selected_level"] = _next_level_id
	SaveService.save_data()
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

func _on_retry_pressed() -> void:
	if not SaveService.consume_stamina(SaveService.STAGE_ENTRY_COST):
		stars_label.text = "体力不足（需要 %d ⚡，每 5 分钟恢复 1 点）！" % SaveService.STAGE_ENTRY_COST
		return
	get_tree().change_scene_to_file("res://scenes/MainScene.tscn")

func _on_home_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/HomeScene.tscn")
