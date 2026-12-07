extends Node

const TOWERS: Dictionary = {
	"rapid": {
		"id": "rapid",
		"name": "战术手枪",
		"cost": 70,
		"range": 118.0,
		"fire_interval": 0.34,
		"damage": 13,
		"projectile_speed": 410.0,
		"splash_radius": 0.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"crit_chance": 0.10,
		"crit_multiplier": 1.75,
		"color": Color(0.28, 0.78, 0.96),
	},
	"cannon": {
		"id": "cannon",
		"name": "主战坦克",
		"cost": 115,
		"range": 150.0,
		"fire_interval": 1.0,
		"damage": 40,
		"projectile_speed": 300.0,
		"splash_radius": 42.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"crit_chance": 0.08,
		"crit_multiplier": 1.85,
		"color": Color(0.95, 0.48, 0.24),
	},
	"frost": {
		"id": "frost",
		"name": "战斗机",
		"cost": 95,
		"range": 130.0,
		"fire_interval": 0.9,
		"damage": 9,
		"projectile_speed": 360.0,
		"splash_radius": 0.0,
		"slow_factor": 0.58,
		"slow_duration": 1.8,
		"crit_chance": 0.08,
		"crit_multiplier": 1.6,
		"color": Color(0.45, 0.92, 1.0),
	},
	"burst": {
		"id": "burst",
		"name": "重型机关枪",
		"cost": 85,
		"range": 96.0,
		"fire_interval": 0.22,
		"damage": 9,
		"projectile_speed": 440.0,
		"splash_radius": 0.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"crit_chance": 0.14,
		"crit_multiplier": 1.75,
		"color": Color(0.98, 0.82, 0.28),
	},
	"sniper": {
		"id": "sniper",
		"name": "航天飞机",
		"cost": 140,
		"range": 210.0,
		"fire_interval": 1.45,
		"damage": 78,
		"projectile_speed": 480.0,
		"splash_radius": 0.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"crit_chance": 0.28,
		"crit_multiplier": 2.2,
		"color": Color(0.76, 0.46, 0.96),
	},
	"mortar": {
		"id": "mortar",
		"name": "航空母舰",
		"cost": 155,
		"range": 170.0,
		"fire_interval": 1.35,
		"damage": 52,
		"projectile_speed": 260.0,
		"splash_radius": 68.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"crit_chance": 0.12,
		"crit_multiplier": 1.9,
		"color": Color(0.92, 0.28, 0.36),
	},
}

const ENEMIES: Dictionary = {
	"normal": {
		"id": "normal",
		"name": "异星侦察虫",
		"hp_factor": 1.0,
		"speed_factor": 1.0,
		"reward_bonus": 0,
		"life_damage": 1,
		"radius": 14.0,
		"color": Color(0.86, 0.34, 0.34),
	},
	"fast": {
		"id": "fast",
		"name": "迅捷星翼兽",
		"hp_factor": 0.85,
		"speed_factor": 1.52,
		"reward_bonus": 6,
		"life_damage": 1,
		"radius": 12.0,
		"color": Color(0.98, 0.72, 0.24),
	},
	"heavy": {
		"id": "heavy",
		"name": "泰坦巨兽",
		"hp_factor": 2.25,
		"speed_factor": 0.78,
		"reward_bonus": 12,
		"life_damage": 2,
		"radius": 17.0,
		"color": Color(0.55, 0.42, 0.68),
	},
	"shield": {
		"id": "shield",
		"name": "晶甲护盾虫",
		"hp_factor": 1.35,
		"speed_factor": 0.92,
		"reward_bonus": 16,
		"life_damage": 2,
		"radius": 16.0,
		"shield_factor": 0.75,
		"color": Color(0.32, 0.72, 0.95),
	},
	"split": {
		"id": "split",
		"name": "裂变共生体",
		"hp_factor": 1.15,
		"speed_factor": 1.08,
		"reward_bonus": 14,
		"life_damage": 1,
		"radius": 15.0,
		"split_into": "fast",
		"split_count": 2,
		"color": Color(0.55, 0.9, 0.38),
	},
	"healer": {
		"id": "healer",
		"name": "母巢治愈虫",
		"hp_factor": 1.05,
		"speed_factor": 0.96,
		"reward_bonus": 18,
		"life_damage": 1,
		"radius": 15.0,
		"heal_factor": 0.18,
		"heal_radius": 120.0,
		"heal_interval": 2.4,
		"color": Color(0.34, 0.92, 0.68),
	},
	"berserker": {
		"id": "berserker",
		"name": "狂暴掠食者",
		"hp_factor": 1.65,
		"speed_factor": 1.05,
		"reward_bonus": 22,
		"life_damage": 2,
		"radius": 16.0,
		"color": Color(1.0, 0.38, 0.18),
	},
	"stealth": {
		"id": "stealth",
		"name": "幽影潜行兽",
		"hp_factor": 1.25,
		"speed_factor": 1.38,
		"reward_bonus": 26,
		"life_damage": 2,
		"radius": 14.0,
		"shield_factor": 0.55,
		"color": Color(0.62, 0.52, 0.96),
	},
	"boss": {
		"id": "boss",
		"name": "虚空利维坦 Boss",
		"hp_factor": 4.8,
		"speed_factor": 0.74,
		"reward_bonus": 32,
		"life_damage": 4,
		"radius": 21.0,
		"is_boss": true,
		"color": Color(0.95, 0.18, 0.42),
	},
}

const GUARDIANS: Dictionary = {
	"earth": {
		"id": "earth",
		"name": "地球宝宝",
		"role": "均衡守护",
		"tex": "res://assets/textures/guardians/guardian_earth.png",
		"cost": 0,
		"lives_bonus": 0,
		"base_shield": 4,
		"leak_reduction": 0,
		"shield_regen_interval": 0.0,
		"gold_bonus": 40,
		"gold_gain_mult": 1.10,
		"guardian_damage": 18,
		"guardian_interval": 0.65,
		"guardian_range": 240.0,
		"damage_mult": 1.0,
		"range_mult": 1.0,
		"crit_bonus": 0.0,
		"drop_bonus": 0.0,
		"cd_mult": 1.0,
		"desc": "均衡守护核心：4层护盾与开局+40金币，自卫光弹协助守门且金币收益+10%！",
	},
	"titan": {
		"id": "titan",
		"name": "铁甲泰坦",
		"role": "高体力抗破",
		"tex": "res://assets/textures/guardians/guardian_titan.png",
		"cost": 0,
		"lives_bonus": 10,
		"base_shield": 8,
		"leak_reduction": 1,
		"shield_regen_interval": 0.0,
		"gold_bonus": 0,
		"gold_gain_mult": 1.0,
		"guardian_damage": 16,
		"guardian_interval": 0.72,
		"guardian_range": 230.0,
		"damage_mult": 1.05,
		"range_mult": 1.05,
		"crit_bonus": 0.0,
		"drop_bonus": 0.0,
		"cd_mult": 1.0,
		"desc": "超高体力与厚重装甲：生命+10、护盾8层、突破伤害-1（最低1），极难被攻破！",
	},
	"paladin": {
		"id": "paladin",
		"name": "圣盾守护星",
		"role": "护盾再生",
		"tex": "res://assets/textures/guardians/guardian_paladin.png",
		"cost": 0,
		"lives_bonus": 5,
		"base_shield": 10,
		"leak_reduction": 0,
		"shield_regen_interval": 16.0,
		"gold_bonus": 20,
		"gold_gain_mult": 1.0,
		"guardian_damage": 18,
		"guardian_interval": 0.68,
		"guardian_range": 240.0,
		"damage_mult": 1.0,
		"range_mult": 1.0,
		"crit_bonus": 0.0,
		"drop_bonus": 0.0,
		"cd_mult": 0.88,
		"desc": "能量护盾核心：生命+5、护盾10层，每16秒自动再生1层护盾，道具冷却-12%。",
	},
	"ace": {
		"id": "ace",
		"name": "星穹王牌",
		"role": "强攻幸运",
		"tex": "res://assets/textures/guardians/guardian_ace.png",
		"cost": 0,
		"lives_bonus": 2,
		"base_shield": 2,
		"leak_reduction": 0,
		"shield_regen_interval": 0.0,
		"gold_bonus": 25,
		"gold_gain_mult": 1.15,
		"guardian_damage": 22,
		"guardian_interval": 0.60,
		"guardian_range": 250.0,
		"damage_mult": 1.15,
		"range_mult": 1.04,
		"crit_bonus": 0.08,
		"drop_bonus": 0.10,
		"cd_mult": 0.92,
		"desc": "王牌进攻光环：全炮台伤害+15%、暴击+8%、掉金与掉落率大幅提升！",
	},
}

const BATTLE_ITEMS: Dictionary = {
	"bomb": {
		"id": "bomb",
		"name": "轨道炸弹",
		"tex": "res://assets/textures/ui/icon_orbital.png",
		"gold_fallback": 90,
		"hotkey": "Q",
		"desc": "对最前线大范围敌军轰炸，并震伤附近障碍道具！",
	},
	"freeze": {
		"id": "freeze",
		"name": "极寒冰冻",
		"tex": "res://assets/textures/ui/icon_freeze.png",
		"gold_fallback": 75,
		"hotkey": "W",
		"desc": "冻结全场外星敌军4.5秒（移速降至18%），化解突破危机！",
	},
	"shield": {
		"id": "shield",
		"name": "穹顶护盾",
		"tex": "res://assets/textures/ui/icon_shield.png",
		"gold_fallback": 80,
		"hotkey": "E",
		"desc": "为保卫角色补充+3层防线护盾，并使全塔超频5秒！",
	},
	"heal": {
		"id": "heal",
		"name": "急救体力",
		"tex": "res://assets/textures/ui/icon_heal.png",
		"gold_fallback": 95,
		"hotkey": "R",
		"desc": "立即恢复+3点防线生命体力（不超过角色上限），防止失守！",
	},
}

const STORY_INTRO := "2147 年，深空外星虫群与机械舰队突袭太阳系！作为「保卫地球」防卫军总指挥官，部署地球防卫炮塔、清理陨石残骸、死守蓝色地球核心！"

const QUESTS: Array[Dictionary] = [
	{
		"id": "q_kill_30",
		"name": "外星清道夫",
		"desc": "累计消灭 30 名外星敌人",
		"stat": "kills",
		"target": 30,
		"reward_stamina": 15,
		"reward_coins": 100,
		"reward_xp": 60,
		"reward_items": {},
		"repeatable": false,
	},
	{
		"id": "q_obs_10",
		"name": "障碍清理队",
		"desc": "累计摧毁 10 个地图障碍道具",
		"stat": "obstacles",
		"target": 10,
		"reward_stamina": 12,
		"reward_coins": 60,
		"reward_xp": 50,
		"reward_items": {"bomb": 2, "freeze": 2},
		"repeatable": false,
	},
	{
		"id": "q_win_2",
		"name": "防线守望者",
		"desc": "累计赢得 2 场关卡胜利",
		"stat": "wins",
		"target": 2,
		"reward_stamina": 20,
		"reward_coins": 120,
		"reward_xp": 90,
		"reward_items": {"shield": 2, "heal": 2},
		"repeatable": false,
	},
	{
		"id": "q_all_clear",
		"name": "完美全清徽章",
		"desc": "单局清除地图上全部障碍道具",
		"stat": "all_clears",
		"target": 1,
		"reward_stamina": 18,
		"reward_coins": 140,
		"reward_xp": 80,
		"reward_items": {"bomb": 1, "freeze": 1, "shield": 1, "heal": 1},
		"repeatable": false,
	},
	{
		"id": "q_use_item",
		"name": "战术道具师",
		"desc": "战斗中累计使用 4 次主动道具",
		"stat": "items_used",
		"target": 4,
		"reward_stamina": 15,
		"reward_coins": 80,
		"reward_xp": 60,
		"reward_items": {"shield": 2, "freeze": 2},
		"repeatable": false,
	},
	{
		"id": "q_hidden_win",
		"name": "秘境探索者",
		"desc": "成功通关 1 次隐藏随机关卡",
		"stat": "hidden_wins",
		"target": 1,
		"reward_stamina": 25,
		"reward_coins": 200,
		"reward_xp": 120,
		"reward_items": {"bomb": 2, "heal": 2},
		"repeatable": false,
	},
	{
		"id": "q_daily_bounty",
		"name": "巡逻补给赏金（可循环）",
		"desc": "击败 25 名敌军可反复领取体力与炸弹补给",
		"stat": "bounty_kills",
		"target": 25,
		"reward_stamina": 10,
		"reward_coins": 90,
		"reward_xp": 40,
		"reward_items": {"bomb": 1},
		"repeatable": true,
	},
]

const HIDDEN_NAMES: Array[String] = [
	"隐藏关·陨石宝藏带",
	"隐藏关·异星幽灵哨站",
	"隐藏关·失落天空岛",
	"隐藏关·月球暗面裂谷",
]

const HIDDEN_MODIFIERS: Array[Dictionary] = [
	{"id": "treasure", "name": "宝藏秘境", "desc": "障碍与宝箱密集，掉落双倍道具与体力", "drop_bonus": 0.22, "speed_mult": 1.0, "extra_gold": 80},
	{"id": "rush", "name": "极速突袭", "desc": "敌军移速+15%，赏金与掉落大幅提升", "drop_bonus": 0.18, "speed_mult": 1.15, "extra_gold": 120},
	{"id": "overcharge", "name": "能量风暴", "desc": "全塔初始携带超频加持，全障碍可出体力包", "drop_bonus": 0.16, "speed_mult": 1.0, "extra_gold": 100},
]

const MODULES: Dictionary = {
	"crit_lens": {
		"id": "crit_lens",
		"name": "鹰眼瞄准镜",
		"cost": 0,
		"desc": "全塔暴击率 +12%，暴击伤害 +25%",
		"crit_bonus": 0.12,
		"crit_mult_bonus": 0.25,
		"drop_bonus": 0.0,
		"range_mult": 1.0,
		"fire_mult": 1.0,
	},
	"lucky_radar": {
		"id": "lucky_radar",
		"name": "幸运雷达",
		"cost": 120,
		"desc": "击杀掉落率 +18%，全塔射程 +12%",
		"crit_bonus": 0.04,
		"crit_mult_bonus": 0.0,
		"drop_bonus": 0.18,
		"range_mult": 1.12,
		"fire_mult": 1.0,
	},
	"overdrive_core": {
		"id": "overdrive_core",
		"name": "超频核心",
		"cost": 180,
		"desc": "全塔攻速 +15%，暴击率 +8%，爆率 +8%",
		"crit_bonus": 0.08,
		"crit_mult_bonus": 0.10,
		"drop_bonus": 0.08,
		"range_mult": 1.0,
		"fire_mult": 0.85,
	},
}

const BASES: Dictionary = {
	1: {"id": "standard", "name": "标准合金底座", "color": Color(0.75, 0.82, 0.90), "dmg_mult": 1.0, "range_mult": 1.0, "fire_mult": 1.0, "crit_bonus": 0.0, "drop_bonus": 0.0},
	2: {"id": "power", "name": "聚能强击底座", "color": Color(1.0, 0.58, 0.35), "dmg_mult": 1.12, "range_mult": 1.0, "fire_mult": 1.0, "crit_bonus": 0.0, "drop_bonus": 0.0},
	3: {"id": "scope", "name": "广域雷达底座", "color": Color(0.45, 0.88, 1.0), "dmg_mult": 1.0, "range_mult": 1.16, "fire_mult": 1.0, "crit_bonus": 0.0, "drop_bonus": 0.0},
	4: {"id": "kinetic", "name": "动能加速底座", "color": Color(0.98, 0.85, 0.35), "dmg_mult": 1.0, "range_mult": 1.0, "fire_mult": 0.86, "crit_bonus": 0.0, "drop_bonus": 0.0},
	5: {"id": "crit_pad", "name": "精准暴击底座", "color": Color(0.85, 0.48, 1.0), "dmg_mult": 1.05, "range_mult": 1.0, "fire_mult": 1.0, "crit_bonus": 0.10, "drop_bonus": 0.0},
	6: {"id": "frost_pad", "name": "极寒增幅底座", "color": Color(0.45, 0.96, 0.88), "dmg_mult": 1.08, "range_mult": 1.08, "fire_mult": 0.94, "crit_bonus": 0.0, "drop_bonus": 0.0},
	7: {"id": "overload", "name": "超载脉冲底座", "color": Color(1.0, 0.38, 0.48), "dmg_mult": 1.18, "range_mult": 1.0, "fire_mult": 0.92, "crit_bonus": 0.06, "drop_bonus": 0.0},
	8: {"id": "fortune", "name": "幸运矩阵底座", "color": Color(0.42, 0.96, 0.56), "dmg_mult": 1.08, "range_mult": 1.05, "fire_mult": 1.0, "crit_bonus": 0.12, "drop_bonus": 0.10},
	9: {"id": "aegis", "name": "星穹终极底座", "color": Color(1.0, 0.88, 0.42), "dmg_mult": 1.20, "range_mult": 1.15, "fire_mult": 0.85, "crit_bonus": 0.12, "drop_bonus": 0.08},
}

const LEVEL_UNLOCK_ENEMY: Dictionary = {
	1: "normal",
	2: "fast",
	3: "shield",
	4: "heavy",
	5: "split",
	6: "healer",
	7: "berserker",
	8: "stealth",
	9: "boss",
}

const CHAPTERS: Array[Dictionary] = [
	{"id": 1, "name": "第一章 · 山川险隘", "description": "外星先遣虫群降临地球山脉哨所，依托险峻山道布防。", "level_ids": [1, 2, 3, 4, 5]},
	{"id": 2, "name": "第二章 · 大河流域", "description": "异种沿着全球大河流域推进，利用河岸阵地阻击敌军。", "level_ids": [6, 7, 8, 9, 10]},
	{"id": 3, "name": "第三章 · 浩瀚大洋", "description": "海域防线全面告急，航母打击群与战机驰援大洋岛链。", "level_ids": [11, 12, 13, 14, 15]},
	{"id": 4, "name": "第四章 · 中国名城", "description": "死守北京、上海、泉州、晋江等东方名城与地标，迎战狂暴异种。", "level_ids": [16, 17, 18, 19, 20]},
	{"id": 5, "name": "第五章 · 世界都市", "description": "驰援纽约、伦敦、巴黎、东京等世界名城，守卫人类文明。", "level_ids": [21, 22, 23, 24, 25]},
	{"id": 6, "name": "第六章 · 全球决战", "description": "从极地科考站到地球联合指挥中心，彻底肃清外星母巢！", "level_ids": [26, 27, 28, 29, 30]},
]

const LEVEL_NAMES: Array[String] = [
	"长城烽燧", "泰山天街", "昆仑山口", "阿尔卑斯雪峰", "富士山麓",
	"长江三峡", "黄河壶口", "尼罗河谷", "亚马逊雨林", "多瑙河畔",
	"东海哨岛", "南海珊瑚礁", "马六甲海峡", "太平洋环礁", "百慕大海域",
	"北京·故宫防线", "上海·陆家嘴", "泉州·东西塔防线", "晋江·世纪防区", "香港·维多利亚港",
	"纽约·曼哈顿", "纽约·自由女神岛", "伦敦·泰晤士河", "巴黎·埃菲尔铁塔", "东京·晴空塔",
	"迪拜·哈利法塔", "悉尼·歌剧院湾", "南极·冰穹站", "北极·极光防区", "地球联合指挥部",
]

var _levels: Dictionary = {}
var _paths: Dictionary = {}
var _hidden_level: Dictionary = {}

func _ready() -> void:
	_init_levels()
	roll_hidden_level(4042)

const GRID_COLS: int = 14
const GRID_ROWS: int = 7
const CELL_SIZE: float = 68.0
const GRID_MIN_X: float = -476.0
const GRID_MAX_X: float = 476.0
const GRID_MIN_Y: float = -238.0
const GRID_MAX_Y: float = 238.0

static func cell_to_pos(col: int, row: int) -> Vector2:
	return Vector2((float(col) - 6.5) * CELL_SIZE, (float(row) - 3.0) * CELL_SIZE)

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 == 0.0:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _dist_to_polyline(p: Vector2, pts: Array[Vector2]) -> float:
	var min_d := INF
	for i in range(pts.size() - 1):
		min_d = minf(min_d, _dist_to_segment(p, pts[i], pts[i + 1]))
	return min_d

func _smooth_orthogonal_path(grid_nodes: Array[Vector2i]) -> Array[Vector2]:
	var corners: Array[Vector2] = []
	for gn in grid_nodes:
		corners.append(cell_to_pos(gn.x, gn.y))
	if corners.size() < 3:
		return corners

	var pts: Array[Vector2] = [corners[0]]
	const ARC_SUBS := 14
	for i in range(1, corners.size() - 1):
		var p_prev := corners[i - 1]
		var p_curr := corners[i]
		var p_next := corners[i + 1]
		var v_in := p_curr - p_prev
		var v_out := p_next - p_curr
		var len_in := v_in.length()
		var len_out := v_out.length()
		if len_in < 1.0 or len_out < 1.0:
			continue
		var u_in := v_in / len_in
		var u_out := v_out / len_out
		# Exact constant-radius circular arc around every bend (curved track corners!)
		var arc_r := minf(minf(len_in, len_out) * 0.45, 58.0)
		var t_in := p_curr - u_in * arc_r
		var t_out := p_curr + u_out * arc_r
		# Determine signed 90-degree turn center
		var cross := u_in.x * u_out.y - u_in.y * u_out.x
		if absf(cross) < 0.05:
			pts.append(p_curr)
			continue
		var arc_center := t_in + u_out * arc_r
		var ang_start := (t_in - arc_center).angle()
		var ang_end := (t_out - arc_center).angle()
		var d_ang := wrapf(ang_end - ang_start, -PI, PI)
		for s in range(ARC_SUBS + 1):
			var frac := float(s) / float(ARC_SUBS)
			var sample := arc_center + Vector2.from_angle(ang_start + d_ang * frac) * arc_r
			if pts.is_empty() or pts[-1].distance_to(sample) > 1.5:
				pts.append(sample)
	if pts[-1].distance_to(corners[-1]) > 1.5:
		pts.append(corners[-1])
	return pts

func _build_unique_path(level_id: int) -> Array[Vector2]:
	# 8 clean non-intersecting orthogonal grid templates on 14x7 board (all segments >= 2 cells so turns form wide circular arcs!)
	var templates: Array = [
		[Vector2i(0, 1), Vector2i(4, 1), Vector2i(4, 5), Vector2i(9, 5), Vector2i(9, 1), Vector2i(13, 1)],
		[Vector2i(0, 5), Vector2i(3, 5), Vector2i(3, 1), Vector2i(7, 1), Vector2i(7, 5), Vector2i(10, 5), Vector2i(10, 2), Vector2i(13, 2)],
		[Vector2i(0, 1), Vector2i(12, 1), Vector2i(12, 5), Vector2i(2, 5), Vector2i(2, 3), Vector2i(10, 3)],
		[Vector2i(0, 1), Vector2i(3, 1), Vector2i(3, 5), Vector2i(6, 5), Vector2i(6, 1), Vector2i(10, 1), Vector2i(10, 5), Vector2i(13, 5)],
		[Vector2i(1, 5), Vector2i(1, 1), Vector2i(12, 1), Vector2i(12, 5), Vector2i(5, 5), Vector2i(5, 3), Vector2i(9, 3)],
		[Vector2i(0, 3), Vector2i(3, 3), Vector2i(3, 1), Vector2i(8, 1), Vector2i(8, 5), Vector2i(13, 5)],
		[Vector2i(0, 1), Vector2i(6, 1), Vector2i(6, 3), Vector2i(2, 3), Vector2i(2, 5), Vector2i(11, 5), Vector2i(11, 2), Vector2i(13, 2)],
		[Vector2i(0, 5), Vector2i(4, 5), Vector2i(4, 3), Vector2i(1, 3), Vector2i(1, 1), Vector2i(9, 1), Vector2i(9, 5), Vector2i(13, 5)],
	]
	var tpl_idx := (level_id - 1) % templates.size()
	var base_nodes: Array = templates[tpl_idx]
	var flip_y := ((level_id - 1) / templates.size()) % 2 == 1
	var flip_x := ((level_id - 1) / (templates.size() * 2)) % 2 == 1

	var nodes: Array[Vector2i] = []
	for pt_v in base_nodes:
		var pt: Vector2i = pt_v
		var nx := (GRID_COLS - 1 - pt.x) if flip_x else pt.x
		var ny := (GRID_ROWS - 1 - pt.y) if flip_y else pt.y
		nodes.append(Vector2i(nx, ny))
	return _smooth_orthogonal_path(nodes)

func _pick_obstacle_kind(rng: RandomNumberGenerator, level_id: int) -> Dictionary:
	var eff_lvl := 15 if level_id > 30 else level_id
	var kinds: Array[String]
	if eff_lvl <= 5:
		kinds = ["bush", "tree", "rock", "crystal", "crate"]
	elif eff_lvl <= 10:
		kinds = ["bush", "tree", "rock", "crate", "barrel", "crystal"]
	elif eff_lvl <= 15:
		kinds = ["barrel", "crate", "rock", "crystal", "bush", "tree"]
	elif eff_lvl <= 27:
		kinds = ["crate", "barrel", "bush", "tree", "rock", "crystal"]
	else:
		kinds = ["crystal", "rock", "barrel", "crate", "bush"]
	var k := kinds[rng.randi_range(0, kinds.size() - 1)]
	match k:
		"bush":
			return {"kind": "bush", "radius": 24.0, "hp_mult": 0.65, "reward_mult": 0.65}
		"barrel":
			return {"kind": "barrel", "radius": 24.0, "hp_mult": 0.72, "reward_mult": 0.75}
		"crate":
			return {"kind": "crate", "radius": 27.0, "hp_mult": 1.00, "reward_mult": 1.00}
		"crystal":
			return {"kind": "crystal", "radius": 28.0, "hp_mult": 1.15, "reward_mult": 1.25}
		"rock":
			return {"kind": "rock", "radius": 29.0, "hp_mult": 1.22, "reward_mult": 1.15}
		_:
			return {"kind": "tree", "radius": 31.0, "hp_mult": 1.45, "reward_mult": 1.50}

func _build_unique_obstacles(level_id: int, pts: Array[Vector2], target_override: int = -1) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = level_id * 104729 + 53

	var near_path_cells: Array[Vector2] = []
	var outer_cells: Array[Vector2] = []
	for col in range(GRID_COLS):
		for row in range(GRID_ROWS):
			var pos := cell_to_pos(col, row)
			var d := _dist_to_polyline(pos, pts)
			if d <= 44.0:
				continue # Road / spawn / goal cell
			if d <= 92.0:
				near_path_cells.append(pos)
			else:
				outer_cells.append(pos)

	# Protect early-path open tower slots near spawn + mid path so Wave 1 is always cleanly playable
	var spawn := pts[0]
	near_path_cells.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(spawn) < b.distance_squared_to(spawn)
	)
	var reserved_early := mini(6, near_path_cells.size())
	var open_near_quota := maxi(12, int(near_path_cells.size() * 0.45))

	var build_candidates: Array[Vector2] = []
	for i in range(near_path_cells.size()):
		if i < reserved_early:
			# Keep several immediate starter cells around spawn clear; only sprinkle obstacles occasionally after first 4
			if i >= 4 and rng.randf() < 0.30:
				build_candidates.append(near_path_cells[i])
		else:
			build_candidates.append(near_path_cells[i])

	# Shuffle outer & remaining near cells deterministically
	for arr in [outer_cells, build_candidates]:
		for i in range(arr.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: Vector2 = arr[i]
			arr[i] = arr[j]
			arr[j] = tmp

	var target_count := target_override if target_override > 0 else (16 + mini(6, int((clampi(level_id, 1, 30) - 1) / 5) + (level_id % 3)))
	var max_near_obs := maxi(0, near_path_cells.size() - open_near_quota)
	var chosen: Array[Vector2] = []

	# Fill ~55% of obstacles on outer strategic cells and ~45% on roadside cells (great risk/reward!)
	var outer_target := mini(outer_cells.size(), int(ceil(float(target_count) * 0.6)))
	for p in outer_cells:
		if chosen.size() >= outer_target or chosen.size() >= target_count:
			break
		chosen.append(p)

	var near_added := 0
	for p in build_candidates:
		if chosen.size() >= target_count:
			break
		if near_added < max_near_obs:
			chosen.append(p)
			near_added += 1

	if chosen.size() < target_count:
		for p in outer_cells:
			if chosen.size() >= target_count:
				break
			if not (p in chosen):
				chosen.append(p)

	var result: Array[Dictionary] = []
	for pos in chosen:
		var spec := _pick_obstacle_kind(rng, level_id)
		result.append({
			"position": pos,
			"radius": spec["radius"],
			"kind": spec["kind"],
			"hp_mult": spec["hp_mult"],
			"reward_mult": spec["reward_mult"],
		})
	return result

func _init_levels() -> void:
	_levels.clear()
	_paths.clear()
	for lvl_id in range(1, 31):
		var path_id := "path-%d" % lvl_id
		var pts := _build_unique_path(lvl_id)
		_paths[path_id] = pts
		var obs := _build_unique_obstacles(lvl_id, pts)

		var avail: Array[String] = ["rapid", "cannon"]
		if lvl_id >= 3:
			avail.append("frost")
		if lvl_id >= 5:
			avail.append("burst")
		if lvl_id >= 7:
			avail.append("sniper")
		if lvl_id >= 10:
			avail.append("mortar")

		var chapter_id := ((lvl_id - 1) / 5) + 1
		var wave_start := 1 + int((lvl_id - 1) / 3)
		var target_wave := 12 + lvl_id
		var start_lives := maxi(10, 22 - int((lvl_id - 1) / 3))
		var start_gold := 240 + (lvl_id - 1) * 16
		var reward := 80 + lvl_id * 25

		_levels[lvl_id] = {
			"id": lvl_id,
			"chapter_id": chapter_id,
			"name": LEVEL_NAMES[lvl_id - 1],
			"starting_lives": start_lives,
			"starting_gold": start_gold,
			"path_id": path_id,
			"wave_start": wave_start,
			"target_wave": target_wave,
			"first_clear_coin_reward": reward,
			"available_tower_types": avail,
			"obstacles": obs,
		}

func get_tower_config(type_id: String) -> Dictionary:
	return TOWERS.get(type_id, TOWERS["rapid"])

func get_enemy_config(type_id: String) -> Dictionary:
	return ENEMIES.get(type_id, ENEMIES["normal"])

func get_level_config(level_id: int) -> Dictionary:
	if level_id == 101 and not _hidden_level.is_empty():
		return _hidden_level
	return _levels.get(level_id, _levels[1])

func roll_hidden_level(custom_seed: int = 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var seed_val := custom_seed if custom_seed > 0 else int((Time.get_ticks_usec() ^ randi()) % 89999 + 10000)
	rng.seed = seed_val
	var pts := _build_unique_path(seed_val)
	_paths["path-hidden"] = pts
	var mod_cfg: Dictionary = HIDDEN_MODIFIERS[rng.randi_range(0, HIDDEN_MODIFIERS.size() - 1)]
	var title: String = HIDDEN_NAMES[rng.randi_range(0, HIDDEN_NAMES.size() - 1)]
	var hid_obs_count := 24 if str(mod_cfg.get("id", "")) == "treasure" else 20
	var obs := _build_unique_obstacles(seed_val, pts, hid_obs_count)
	var bg_lvl := rng.randi_range(1, 30)
	_hidden_level = {
		"id": 101,
		"chapter_id": ((bg_lvl - 1) / 5) + 1,
		"bg_level_id": bg_lvl,
		"name": "%s [%s]" % [title, str(mod_cfg["name"])],
		"modifier": mod_cfg,
		"is_hidden": true,
		"starting_lives": 16,
		"starting_gold": 280 + int(mod_cfg.get("extra_gold", 60)),
		"path_id": "path-hidden",
		"wave_start": 1,
		"target_wave": 8,
		"first_clear_coin_reward": 220,
		"available_tower_types": ["rapid", "burst", "frost", "cannon", "sniper", "mortar"],
		"obstacles": obs,
	}
	return _hidden_level

func get_hidden_level() -> Dictionary:
	if _hidden_level.is_empty():
		roll_hidden_level(4042)
	return _hidden_level

func get_tower_tier_summary(type_id: String, tier: int) -> String:
	match type_id:
		"rapid":
			return ["1级(敏捷连射)：单管哨戒，造价低且攻速稳定", "2级(暴击跃升)：双联装火力，暴击率+8%与射速大增", "3级★(双连发弹幕)：三管金翼形态，每次齐射2枚追踪弹！"][clampi(tier - 1, 0, 2)]
		"burst":
			return ["1级(高速压制)：近距高频弹幕", "2级(重击暴伤)：三联装加农，暴击伤害提升+25%", "3级★(三向散射)：四联黄金翼形态，同时打击最多3个目标！"][clampi(tier - 1, 0, 2)]
		"frost":
			return ["1级(冰霜减速)：超音速导弹减速单个敌军", "2级(群体冰冻)：双飞翼导弹，造成48px范围冰冻溅射", "3级★(双发极寒风暴)：星穹冰翼形态，双发大范围强力减速！"][clampi(tier - 1, 0, 2)]
		"cannon":
			return ["1级(重炮溅射)：单炮轰击42px范围溅射", "2级(破盾重炮)：双联穿甲炮，对敌护盾造成2倍伤害", "3级★(超重震荡炮)：三炮黄金甲，大范围溅射附带减速与1.45倍清障！"][clampi(tier - 1, 0, 2)]
		"sniper":
			return ["1级(超远狙击)：单轨轨道激光高暴击单点秒杀", "2级(精密锁敌)：金翼轨道炮，暴击率+12%暴伤+35%", "3级★(贯穿连锁激光)：终极星光核心，命中后弹射连锁攻击2名友军！"][clampi(tier - 1, 0, 2)]
		"mortar":
			return ["1级(舰载轰炸)：斜角甲板范围轰炸68px", "2级(燃烧弹群)：重型黄金舰桥，轰炸扩大至88px并附带暴击", "3级★(双舰洗地)：全甲板3机编队，双倍轰炸次数与1.6倍拆障威力！"][clampi(tier - 1, 0, 2)]
	return ""

func get_quests() -> Array[Dictionary]:
	return QUESTS

func get_all_levels() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var keys := _levels.keys()
	keys.sort()
	for key in keys:
		result.append(_levels[key])
	return result

func get_chapters() -> Array[Dictionary]:
	return CHAPTERS

func get_module_config(module_id: String) -> Dictionary:
	return MODULES.get(module_id, MODULES["crit_lens"])

func get_all_modules() -> Array[Dictionary]:
	return [MODULES["crit_lens"], MODULES["lucky_radar"], MODULES["overdrive_core"]]

func get_guardian_config(guardian_id: String) -> Dictionary:
	return GUARDIANS.get(guardian_id, GUARDIANS["earth"])

func get_all_guardians() -> Array[Dictionary]:
	return [GUARDIANS["earth"], GUARDIANS["titan"], GUARDIANS["paladin"], GUARDIANS["ace"]]

func get_battle_item_config(item_id: String) -> Dictionary:
	return BATTLE_ITEMS.get(item_id, BATTLE_ITEMS["bomb"])

func get_all_battle_items() -> Array[Dictionary]:
	return [BATTLE_ITEMS["bomb"], BATTLE_ITEMS["freeze"], BATTLE_ITEMS["shield"], BATTLE_ITEMS["heal"]]

func get_waypoints(path_id: String = "path-1") -> Array[Vector2]:
	var raw: Array = _paths.get(path_id, _paths.get("path-1", []))
	var result: Array[Vector2] = []
	for pt in raw:
		result.append(pt)
	return result

func get_base_for_level(level_id: int) -> Dictionary:
	var tier := ((clampi(level_id, 1, 30) - 1) % 9) + 1
	var b: Dictionary = BASES.get(tier, BASES[1]).duplicate()
	var scale_bonus := float((level_id - 1) / 9) * 0.06
	b["dmg_mult"] = float(b["dmg_mult"]) + scale_bonus
	b["crit_bonus"] = float(b["crit_bonus"]) + scale_bonus * 0.5
	return b

func get_unlock_enemy_for_level(level_id: int) -> Dictionary:
	var tier := ((clampi(level_id, 1, 30) - 1) % 9) + 1
	var e_id := str(LEVEL_UNLOCK_ENEMY.get(tier, "normal"))
	return get_enemy_config(e_id)

func create_wave_definition(wave: int, level_id: int = 9) -> Dictionary:
	var total: int = 10 + wave * 3
	var entries: Array[Dictionary] = []

	if wave % 5 == 0:
		var escort_heavy: int = maxi(2, int(floor(wave * 0.6))) if level_id >= 4 else 0
		var escort_healer: int = maxi(1, int(floor(wave * 0.3))) if (level_id >= 6 and wave >= 5) else 0
		var normal_cnt: int = maxi(0, total - escort_heavy - escort_healer - 1)
		if normal_cnt > 0:
			entries.append({"enemy_type": "normal", "count": normal_cnt, "interval": 0.48})
		if escort_heavy > 0:
			entries.append({"enemy_type": "heavy", "count": escort_heavy, "interval": 0.62})
		if escort_healer > 0:
			entries.append({"enemy_type": "healer", "count": escort_healer, "interval": 0.65})
		entries.append({"enemy_type": "boss", "count": 1, "interval": 1.1})
		return {"wave": wave, "entries": entries, "total_count": total}

	var fast_count: int = maxi(2, int(floor(total * 0.24))) if level_id >= 2 else 0
	var shield_count: int = maxi(1, int(floor(total * 0.14))) if (level_id >= 3 and wave >= 2) else 0
	var heavy_count: int = maxi(1, int(floor(total * 0.16))) if (level_id >= 4 and wave >= 3) else 0
	var split_count: int = maxi(1, int(floor(total * 0.12))) if (level_id >= 5 and wave >= 4) else 0
	var healer_count: int = maxi(1, int(floor(total * 0.08))) if (level_id >= 6 and wave >= 5) else 0
	var berserker_count: int = maxi(1, int(floor(total * 0.10))) if (level_id >= 7 and wave >= 6) else 0
	var stealth_count: int = maxi(1, int(floor(total * 0.10))) if (level_id >= 8 and wave >= 7) else 0
	var normal_count: int = maxi(0, total - fast_count - heavy_count - shield_count - split_count - healer_count - berserker_count - stealth_count)

	if normal_count > 0:
		entries.append({"enemy_type": "normal", "count": normal_count, "interval": 0.50})
	if fast_count > 0:
		entries.append({"enemy_type": "fast", "count": fast_count, "interval": 0.38})
	if shield_count > 0:
		entries.append({"enemy_type": "shield", "count": shield_count, "interval": 0.58})
	if split_count > 0:
		entries.append({"enemy_type": "split", "count": split_count, "interval": 0.54})
	if healer_count > 0:
		entries.append({"enemy_type": "healer", "count": healer_count, "interval": 0.64})
	if berserker_count > 0:
		entries.append({"enemy_type": "berserker", "count": berserker_count, "interval": 0.55})
	if stealth_count > 0:
		entries.append({"enemy_type": "stealth", "count": stealth_count, "interval": 0.45})
	if heavy_count > 0:
		entries.append({"enemy_type": "heavy", "count": heavy_count, "interval": 0.68})

	return {"wave": wave, "entries": entries, "total_count": total}
