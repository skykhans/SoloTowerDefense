class_name PathManager
extends Node2D

const PORTAL_TEX: Texture2D = preload("res://assets/textures/map/portal_spawn.png")
const CORE_TEX: Texture2D = preload("res://assets/textures/map/core_base.png")
const HEART_TEX: Texture2D = preload("res://assets/textures/ui/icon_lives.png")
const SHIELD_TEX: Texture2D = preload("res://assets/textures/ui/icon_shield.png")

var waypoints: Array[Vector2] = []
var base_lives: int = 20
var base_max_lives: int = 20
var base_shield: int = 0
var base_max_shield: int = 0
var _guardian_tex: Texture2D = CORE_TEX
var _road_style: String = "stone" # stone, street, bridge
var _tile_points: Array[Dictionary] = []

func load_path(path_id: String = "path-1", _chapter_id: int = 1, level_id: int = 1) -> void:
	waypoints = ConfigService.get_waypoints(path_id)
	if level_id >= 16 and level_id <= 27:
		_road_style = "street"
	elif level_id >= 11 and level_id <= 15:
		_road_style = "bridge"
	else:
		_road_style = "stone"
	_rebuild_tiles()
	queue_redraw()

func _rebuild_tiles() -> void:
	_tile_points.clear()
	if waypoints.size() < 2:
		return
	var accum := 0.0
	var next_dist := 0.0
	var step := 26.0
	for i in range(waypoints.size() - 1):
		var a := waypoints[i]
		var b := waypoints[i + 1]
		var seg_len := a.distance_to(b)
		if seg_len <= 0.001:
			continue
		var ang := (b - a).angle()
		while accum + seg_len >= next_dist:
			var t := (next_dist - accum) / seg_len
			_tile_points.append({"pos": a.lerp(b, t), "angle": ang})
			next_dist += step
		accum += seg_len
	_tile_points.append({"pos": waypoints[-1], "angle": (waypoints[-1] - waypoints[-2]).angle()})

func set_guardian(tex_path: String, shield: int, max_shield: int) -> void:
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		_guardian_tex = load(tex_path)
	else:
		_guardian_tex = CORE_TEX
	base_shield = maxi(0, shield)
	base_max_shield = maxi(0, max_shield)
	queue_redraw()

func set_base_defense(lives: int, max_lives: int, shield: int, max_shield: int) -> void:
	base_lives = maxi(0, lives)
	base_max_lives = maxi(1, max_lives)
	base_shield = maxi(0, shield)
	base_max_shield = maxi(base_max_shield, base_shield)
	queue_redraw()

func set_base_lives(lives: int, max_lives: int) -> void:
	base_lives = lives
	base_max_lives = maxi(1, max_lives)
	queue_redraw()

func get_waypoint(index: int) -> Variant:
	if index >= 0 and index < waypoints.size():
		return waypoints[index]
	return null

func get_spawn_point() -> Vector2:
	if waypoints.is_empty():
		return Vector2.ZERO
	return waypoints[0]

func _draw() -> void:
	if waypoints.size() < 2:
		return

	# Colors per biome road style
	var outline_col := Color(0.24, 0.24, 0.28, 0.92)
	var fill_col := Color(0.68, 0.72, 0.76, 1.0)
	var hi_col := Color(0.84, 0.87, 0.90, 0.9)
	if _road_style == "street":
		outline_col = Color(0.22, 0.24, 0.30, 0.95)
		fill_col = Color(0.42, 0.46, 0.54, 1.0)
		hi_col = Color(0.64, 0.68, 0.76, 0.85)
	elif _road_style == "bridge":
		outline_col = Color(0.34, 0.20, 0.10, 0.95)
		fill_col = Color(0.84, 0.64, 0.40, 1.0)
		hi_col = Color(0.96, 0.82, 0.56, 0.85)

	# Draw soft drop shadow under blocks
	for tp in _tile_points:
		var p: Vector2 = tp["pos"]
		draw_circle(p + Vector2(0.0, 5.0), 21.0, Color(0.14, 0.12, 0.10, 0.24))

	# Draw individual rounded bevelled stone/brick/plank path blocks (Carrot Fantasy style!)
	for idx in range(_tile_points.size()):
		var tp: Dictionary = _tile_points[idx]
		var p: Vector2 = tp["pos"]
		var ang: float = tp["angle"]
		draw_set_transform(p, ang, Vector2.ONE)
		var outer := Rect2(Vector2(-15.0, -21.0), Vector2(30.0, 42.0))
		var inner := Rect2(Vector2(-13.0, -19.0), Vector2(26.0, 38.0))
		var top_bevel := Rect2(Vector2(-11.0, -17.0), Vector2(22.0, 8.0))
		draw_rect(outer, outline_col, true)
		draw_rect(inner, fill_col, true)
		draw_rect(top_bevel, hi_col, true)
		if _road_style == "street" and idx % 2 == 0:
			draw_rect(Rect2(Vector2(-6.0, -2.0), Vector2(12.0, 4.0)), Color(0.98, 0.88, 0.42, 0.9), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Spawn Portal sprite
	var spawn := waypoints[0]
	draw_texture_rect(PORTAL_TEX, Rect2(spawn - Vector2(28.0, 28.0), Vector2(56.0, 56.0)), false)

	# Selected Guardian Character sprite + Heart HP & Shield Badges
	var goal := waypoints[-1]
	var guard_tex := _guardian_tex if _guardian_tex != null else CORE_TEX
	draw_texture_rect(guard_tex, Rect2(goal - Vector2(32.0, 34.0), Vector2(64.0, 64.0)), false)
	var badge_pos := goal + Vector2(-42.0, 18.0)
	draw_rect(Rect2(badge_pos, Vector2(52.0, 22.0)), Color(0.98, 0.94, 0.86, 0.94), true)
	draw_rect(Rect2(badge_pos, Vector2(52.0, 22.0)), Color(0.56, 0.34, 0.18, 1.0), false, 1.8)
	draw_texture_rect(HEART_TEX, Rect2(badge_pos + Vector2(3.0, 2.0), Vector2(18.0, 18.0)), false)
	draw_string(ThemeDB.fallback_font, badge_pos + Vector2(23.0, 16.0), str(base_lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.42, 0.20, 0.12))
	if base_max_shield > 0 or base_shield > 0:
		var s_pos := goal + Vector2(-42.0, -48.0)
		draw_rect(Rect2(s_pos, Vector2(50.0, 20.0)), Color(0.86, 0.95, 1.0, 0.94), true)
		draw_rect(Rect2(s_pos, Vector2(50.0, 20.0)), Color(0.22, 0.52, 0.80, 1.0), false, 1.8)
		draw_texture_rect(SHIELD_TEX, Rect2(s_pos + Vector2(3.0, 2.0), Vector2(16.0, 16.0)), false)
		draw_string(ThemeDB.fallback_font, s_pos + Vector2(22.0, 15.0), str(base_shield), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.12, 0.32, 0.54))
