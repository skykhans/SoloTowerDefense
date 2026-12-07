extends Node

const TOWERS: Dictionary = {
	"rapid": {
		"id": "rapid",
		"name": "速射塔",
		"cost": 70,
		"range": 118.0,
		"fire_interval": 0.34,
		"damage": 13,
		"projectile_speed": 410.0,
		"splash_radius": 0.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"color": Color(0.28, 0.78, 0.96),
	},
	"cannon": {
		"id": "cannon",
		"name": "重炮塔",
		"cost": 115,
		"range": 150.0,
		"fire_interval": 1.0,
		"damage": 40,
		"projectile_speed": 300.0,
		"splash_radius": 42.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"color": Color(0.95, 0.48, 0.24),
	},
	"frost": {
		"id": "frost",
		"name": "减速塔",
		"cost": 95,
		"range": 130.0,
		"fire_interval": 0.9,
		"damage": 9,
		"projectile_speed": 360.0,
		"splash_radius": 0.0,
		"slow_factor": 0.58,
		"slow_duration": 1.8,
		"color": Color(0.45, 0.92, 1.0),
	},
	"burst": {
		"id": "burst",
		"name": "连发塔",
		"cost": 85,
		"range": 96.0,
		"fire_interval": 0.22,
		"damage": 9,
		"projectile_speed": 440.0,
		"splash_radius": 0.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"color": Color(0.98, 0.82, 0.28),
	},
	"sniper": {
		"id": "sniper",
		"name": "狙击塔",
		"cost": 140,
		"range": 210.0,
		"fire_interval": 1.45,
		"damage": 78,
		"projectile_speed": 480.0,
		"splash_radius": 0.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"color": Color(0.76, 0.46, 0.96),
	},
	"mortar": {
		"id": "mortar",
		"name": "迫击塔",
		"cost": 155,
		"range": 170.0,
		"fire_interval": 1.35,
		"damage": 52,
		"projectile_speed": 260.0,
		"splash_radius": 68.0,
		"slow_factor": 1.0,
		"slow_duration": 0.0,
		"color": Color(0.92, 0.28, 0.36),
	},
}

const ENEMIES: Dictionary = {
	"normal": {
		"id": "normal",
		"name": "普通敌人",
		"hp_factor": 1.0,
		"speed_factor": 1.0,
		"reward_bonus": 0,
		"life_damage": 1,
		"radius": 14.0,
		"color": Color(0.86, 0.34, 0.34),
	},
	"fast": {
		"id": "fast",
		"name": "快速敌人",
		"hp_factor": 0.85,
		"speed_factor": 1.52,
		"reward_bonus": 6,
		"life_damage": 1,
		"radius": 12.0,
		"color": Color(0.98, 0.72, 0.24),
	},
	"heavy": {
		"id": "heavy",
		"name": "重甲敌人",
		"hp_factor": 2.25,
		"speed_factor": 0.78,
		"reward_bonus": 12,
		"life_damage": 2,
		"radius": 17.0,
		"color": Color(0.55, 0.42, 0.68),
	},
	"shield": {
		"id": "shield",
		"name": "护盾敌人",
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
		"name": "分裂敌人",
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
		"name": "治疗敌人",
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
	"boss": {
		"id": "boss",
		"name": "Boss",
		"hp_factor": 4.8,
		"speed_factor": 0.74,
		"reward_bonus": 32,
		"life_damage": 4,
		"radius": 21.0,
		"is_boss": true,
		"color": Color(0.95, 0.18, 0.42),
	},
}

const CHAPTERS: Array[Dictionary] = [
	{
		"id": 1,
		"name": "边境守卫",
		"description": "熟悉基础建塔、开波和升级循环。",
		"level_ids": [1, 2, 3],
	},
	{
		"id": 2,
		"name": "前线告急",
		"description": "敌人数量和强度同步抬升，需要更稳定的中期火力。",
		"level_ids": [4, 5, 6],
	},
	{
		"id": 3,
		"name": "钢铁风暴",
		"description": "长线守关与高压波次，要求更完整的炮塔搭配。",
		"level_ids": [7, 8, 9],
	},
]

# Coordinates converted from Cocos (+Y up) to Godot 2D (+Y down, relative to MapRoot at screen center).
const PATHS: Dictionary = {
	"path-1": [
		Vector2(-430, -160),
		Vector2(-250, -160),
		Vector2(-250, 140),
		Vector2(-80, 140),
		Vector2(-80, -140),
		Vector2(100, -140),
		Vector2(100, 140),
		Vector2(280, 140),
		Vector2(280, -60),
		Vector2(440, -60),
	],
	"path-2": [
		Vector2(-430, 140),
		Vector2(-290, 140),
		Vector2(-290, -150),
		Vector2(-100, -150),
		Vector2(-100, 60),
		Vector2(80, 60),
		Vector2(80, -150),
		Vector2(260, -150),
		Vector2(260, 140),
		Vector2(440, 140),
	],
	"path-3": [
		Vector2(-430, 0),
		Vector2(-320, 0),
		Vector2(-320, -170),
		Vector2(-150, -170),
		Vector2(-150, 160),
		Vector2(20, 160),
		Vector2(20, -160),
		Vector2(190, -160),
		Vector2(190, 150),
		Vector2(350, 150),
		Vector2(350, -80),
		Vector2(440, -80),
	],
}

var _levels: Dictionary = {}

func _ready() -> void:
	_init_levels()

func _make_obstacles(raw_positions: Array[Vector2]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in range(raw_positions.size()):
		var pos := raw_positions[i]
		result.append({
			"position": Vector2(pos.x, -pos.y),
			"radius": 36.0 if (i % 3 == 0) else 30.0,
			"kind": "bush" if (i % 2 == 0) else "log",
		})
	return result

func _init_levels() -> void:
	_levels = {
		1: {
			"id": 1, "chapter_id": 1, "name": "边境防线",
			"starting_lives": 20, "starting_gold": 120, "path_id": "path-1",
			"wave_start": 1, "target_wave": 20, "first_clear_coin_reward": 100,
			"available_tower_types": ["rapid", "cannon"],
			"obstacles": _make_obstacles([
				Vector2(-300, 20), Vector2(-140, 40), Vector2(-90, -140), Vector2(50, 150),
				Vector2(140, -30), Vector2(300, 120), Vector2(360, -60), Vector2(410, -220),
			]),
		},
		2: {
			"id": 2, "chapter_id": 1, "name": "双岔路口",
			"starting_lives": 18, "starting_gold": 150, "path_id": "path-2",
			"wave_start": 2, "target_wave": 25, "first_clear_coin_reward": 150,
			"available_tower_types": ["rapid", "cannon"],
			"obstacles": _make_obstacles([
				Vector2(-320, 90), Vector2(-220, -40), Vector2(-60, 120), Vector2(10, -120),
				Vector2(170, 60), Vector2(250, -150), Vector2(360, 100), Vector2(430, -40),
			]),
		},
		3: {
			"id": 3, "chapter_id": 2, "name": "护盾前线",
			"starting_lives": 16, "starting_gold": 170, "path_id": "path-3",
			"wave_start": 3, "target_wave": 30, "first_clear_coin_reward": 220,
			"available_tower_types": ["rapid", "cannon", "frost"],
			"obstacles": _make_obstacles([
				Vector2(-350, 130), Vector2(-260, -20), Vector2(-110, 120), Vector2(-20, -150),
				Vector2(120, 50), Vector2(210, -120), Vector2(330, 110), Vector2(430, -90),
			]),
		},
		4: {
			"id": 4, "chapter_id": 2, "name": "峡口阻击",
			"starting_lives": 18, "starting_gold": 185, "path_id": "path-1",
			"wave_start": 4, "target_wave": 22, "first_clear_coin_reward": 260,
			"available_tower_types": ["rapid", "cannon", "frost"],
			"obstacles": _make_obstacles([
				Vector2(-330, 80), Vector2(-210, -10), Vector2(-120, 150), Vector2(20, -130),
				Vector2(120, 110), Vector2(210, -60), Vector2(310, 140), Vector2(400, -170),
			]),
		},
		5: {
			"id": 5, "chapter_id": 2, "name": "双桥封锁",
			"starting_lives": 17, "starting_gold": 200, "path_id": "path-2",
			"wave_start": 5, "target_wave": 24, "first_clear_coin_reward": 320,
			"available_tower_types": ["rapid", "cannon", "frost", "burst"],
			"obstacles": _make_obstacles([
				Vector2(-340, 120), Vector2(-250, -70), Vector2(-110, 60), Vector2(-30, -150),
				Vector2(120, 140), Vector2(190, -40), Vector2(320, 70), Vector2(420, -120),
			]),
		},
		6: {
			"id": 6, "chapter_id": 2, "name": "寒霜断层",
			"starting_lives": 16, "starting_gold": 215, "path_id": "path-3",
			"wave_start": 6, "target_wave": 26, "first_clear_coin_reward": 380,
			"available_tower_types": ["rapid", "cannon", "frost", "burst", "sniper"],
			"obstacles": _make_obstacles([
				Vector2(-350, 150), Vector2(-280, 20), Vector2(-150, -120), Vector2(-40, 140),
				Vector2(70, -150), Vector2(190, 70), Vector2(300, -80), Vector2(420, 120),
			]),
		},
		7: {
			"id": 7, "chapter_id": 3, "name": "钢铁阵线",
			"starting_lives": 16, "starting_gold": 230, "path_id": "path-1",
			"wave_start": 7, "target_wave": 30, "first_clear_coin_reward": 460,
			"available_tower_types": ["rapid", "cannon", "frost", "burst", "sniper"],
			"obstacles": _make_obstacles([
				Vector2(-340, 40), Vector2(-220, 140), Vector2(-150, -120), Vector2(-20, 90),
				Vector2(90, -140), Vector2(190, 130), Vector2(310, -40), Vector2(420, -180),
			]),
		},
		8: {
			"id": 8, "chapter_id": 3, "name": "风暴核心",
			"starting_lives": 15, "starting_gold": 245, "path_id": "path-2",
			"wave_start": 8, "target_wave": 34, "first_clear_coin_reward": 560,
			"available_tower_types": ["rapid", "cannon", "frost", "burst", "sniper", "mortar"],
			"obstacles": _make_obstacles([
				Vector2(-340, 90), Vector2(-230, -110), Vector2(-130, 140), Vector2(-20, -40),
				Vector2(110, -150), Vector2(170, 80), Vector2(320, 150), Vector2(430, -40),
			]),
		},
		9: {
			"id": 9, "chapter_id": 3, "name": "终局防区",
			"starting_lives": 15, "starting_gold": 260, "path_id": "path-3",
			"wave_start": 9, "target_wave": 38, "first_clear_coin_reward": 680,
			"available_tower_types": ["rapid", "cannon", "frost", "burst", "sniper", "mortar"],
			"obstacles": _make_obstacles([
				Vector2(-360, 130), Vector2(-280, -30), Vector2(-170, 150), Vector2(-40, -170),
				Vector2(80, 40), Vector2(180, -130), Vector2(320, 120), Vector2(430, -100),
			]),
		},
	}

func get_tower_config(type_id: String) -> Dictionary:
	return TOWERS.get(type_id, TOWERS["rapid"])

func get_enemy_config(type_id: String) -> Dictionary:
	return ENEMIES.get(type_id, ENEMIES["normal"])

func get_level_config(level_id: int) -> Dictionary:
	return _levels.get(level_id, _levels[1])

func get_all_levels() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var keys := _levels.keys()
	keys.sort()
	for key in keys:
		result.append(_levels[key])
	return result

func get_chapters() -> Array[Dictionary]:
	return CHAPTERS

func get_waypoints(path_id: String = "path-1") -> Array[Vector2]:
	var raw: Array = PATHS.get(path_id, PATHS["path-1"])
	var result: Array[Vector2] = []
	for pt in raw:
		result.append(pt)
	return result

func create_wave_definition(wave: int) -> Dictionary:
	var total: int = 10 + wave * 3
	var entries: Array[Dictionary] = []

	if wave % 5 == 0:
		var escort_heavy: int = maxi(2, int(floor(wave * 0.6)))
		var escort_healer: int = maxi(1, int(floor(wave * 0.3))) if wave >= 5 else 0
		var normal_cnt: int = maxi(0, total - escort_heavy - escort_healer - 1)
		if normal_cnt > 0:
			entries.append({"enemy_type": "normal", "count": normal_cnt, "interval": 0.48})
		entries.append({"enemy_type": "heavy", "count": escort_heavy, "interval": 0.62})
		if escort_healer > 0:
			entries.append({"enemy_type": "healer", "count": escort_healer, "interval": 0.65})
		entries.append({"enemy_type": "boss", "count": 1, "interval": 1.1})
		return {"wave": wave, "entries": entries, "total_count": total}

	var fast_count: int = maxi(2, int(floor(total * 0.28)))
	var shield_count: int = maxi(1, int(floor(total * 0.14))) if wave >= 2 else 0
	var heavy_count: int = maxi(1, int(floor(total * 0.18))) if wave >= 3 else 0
	var split_count: int = maxi(1, int(floor(total * 0.12))) if wave >= 4 else 0
	var healer_count: int = maxi(1, int(floor(total * 0.08))) if wave >= 5 else 0
	var normal_count: int = maxi(0, total - fast_count - heavy_count - shield_count - split_count - healer_count)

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
	if heavy_count > 0:
		entries.append({"enemy_type": "heavy", "count": heavy_count, "interval": 0.68})

	return {"wave": wave, "entries": entries, "total_count": total}
