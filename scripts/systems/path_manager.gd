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
var _road_style: String = "stone" # stone, street, bridge, citadel
var _polyline := PackedVector2Array()
var _shadow_poly := PackedVector2Array()
var _decor_samples: Array[Dictionary] = []
var _street_dashes: Array[PackedVector2Array] = []

func load_path(path_id: String = "path-1", _chapter_id: int = 1, level_id: int = 1) -> void:
	waypoints = ConfigService.get_waypoints(path_id)
	if level_id >= 28:
		_road_style = "citadel"
	elif level_id >= 16 and level_id <= 27:
		_road_style = "street"
	elif level_id >= 11 and level_id <= 15:
		_road_style = "bridge"
	else:
		_road_style = "stone"
	_rebuild_curve_cache()
	queue_redraw()

func _rebuild_curve_cache() -> void:
	_polyline = PackedVector2Array()
	_shadow_poly = PackedVector2Array()
	_decor_samples.clear()
	_street_dashes.clear()
	if waypoints.size() < 2:
		return

	var shadow_offset := Vector2(0.0, 5.0)
	for wp in waypoints:
		_polyline.append(wp)
		_shadow_poly.append(wp + shadow_offset)

	# Build uniformly spaced centerline samples strictly inside the smooth curve
	var accum := 0.0
	var next_dist := 18.0
	var step := 22.0
	for i in range(waypoints.size() - 1):
		var a := waypoints[i]
		var b := waypoints[i + 1]
		var seg_len := a.distance_to(b)
		if seg_len <= 0.001:
			continue
		var dir := (b - a) / seg_len
		var perp := Vector2(-dir.y, dir.x)
		while accum + seg_len >= next_dist:
			var t := (next_dist - accum) / seg_len
			_decor_samples.append({
				"pos": a.lerp(b, t),
				"dir": dir,
				"perp": perp,
				"dist": next_dist,
			})
			next_dist += step
		accum += seg_len

	# Build curved dash chains along the smooth centerline for city roads
	var dash_pts := PackedVector2Array()
	for idx in range(_decor_samples.size()):
		var sp: Vector2 = _decor_samples[idx]["pos"]
		if idx % 2 == 0:
			dash_pts = PackedVector2Array([sp])
		else:
			dash_pts.append(sp)
			if dash_pts.size() >= 2:
				_street_dashes.append(dash_pts)
			dash_pts = PackedVector2Array()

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
	if _polyline.size() < 2:
		return

	var outline_col := Color(0.28, 0.21, 0.16, 1.0)
	var curb_col := Color(0.95, 0.90, 0.78, 1.0)
	var bed_col := Color(0.83, 0.76, 0.62, 1.0)
	var core_col := Color(0.88, 0.82, 0.68, 1.0)

	if _road_style == "street":
		outline_col = Color(0.22, 0.24, 0.30, 1.0)
		curb_col = Color(0.76, 0.80, 0.86, 1.0)
		bed_col = Color(0.36, 0.41, 0.50, 1.0)
		core_col = Color(0.41, 0.46, 0.56, 1.0)
	elif _road_style == "bridge":
		outline_col = Color(0.32, 0.18, 0.10, 1.0)
		curb_col = Color(0.96, 0.82, 0.54, 1.0)
		bed_col = Color(0.82, 0.58, 0.34, 1.0)
		core_col = Color(0.88, 0.66, 0.40, 1.0)
	elif _road_style == "citadel":
		outline_col = Color(0.14, 0.24, 0.38, 1.0)
		curb_col = Color(0.42, 0.82, 0.98, 1.0)
		bed_col = Color(0.24, 0.34, 0.48, 1.0)
		core_col = Color(0.30, 0.42, 0.58, 1.0)

	# 1. Soft drop shadow beneath continuous curved ribbon
	draw_polyline(_shadow_poly, Color(0.12, 0.10, 0.08, 0.22), 54.0, true)

	# 2. Dark Q-style outer cartoon outline + round endpoint caps (zero protruding box corners!)
	draw_polyline(_polyline, outline_col, 52.0, true)
	draw_circle(waypoints[0], 26.0, outline_col)
	draw_circle(waypoints[-1], 26.0, outline_col)

	# 3. Light outer stone/curb bevel rim
	draw_polyline(_polyline, curb_col, 44.0, true)
	draw_circle(waypoints[0], 22.0, curb_col)
	draw_circle(waypoints[-1], 22.0, curb_col)

	# 4. Smooth main road bed + subtle inner sheen ribbon
	draw_polyline(_polyline, bed_col, 38.0, true)
	draw_circle(waypoints[0], 19.0, bed_col)
	draw_circle(waypoints[-1], 19.0, bed_col)
	draw_polyline(_polyline, core_col, 24.0, true)

	# 5. Curved interior road details that stay strictly inside the smooth rounded ribbon
	match _road_style:
		"street":
			var dash_col := Color(0.98, 0.88, 0.42, 0.92)
			for seg in _street_dashes:
				draw_polyline(seg, dash_col, 3.5, true)
		"bridge":
			var seam_col := Color(0.54, 0.32, 0.16, 0.45)
			var rail_dot := Color(0.58, 0.36, 0.18, 0.85)
			for idx in range(_decor_samples.size()):
				var s: Dictionary = _decor_samples[idx]
				var pos: Vector2 = s["pos"]
				var perp: Vector2 = s["perp"]
				draw_line(pos - perp * 15.0, pos + perp * 15.0, seam_col, 2.0, true)
				if idx % 2 == 0:
					draw_circle(pos + perp * 19.5, 2.4, rail_dot)
					draw_circle(pos - perp * 19.5, 2.4, rail_dot)
		"citadel":
			draw_polyline(_polyline, Color(0.52, 0.94, 1.0, 0.72), 4.5, true)
			for idx in range(0, _decor_samples.size(), 2):
				var p: Vector2 = _decor_samples[idx]["pos"]
				draw_circle(p, 3.2, Color(0.86, 0.98, 1.0, 0.85))
		_:
			# Rounded organic cobblestones smoothly distributed along the curve
			for idx in range(_decor_samples.size()):
				var s: Dictionary = _decor_samples[idx]
				var pos: Vector2 = s["pos"]
				var perp: Vector2 = s["perp"]
				var shift := 7.0 if (idx % 2 == 0) else -7.5
				var col_pebble := Color(0.72, 0.65, 0.52, 0.55) if (idx % 3 == 0) else Color(0.92, 0.88, 0.78, 0.55)
				draw_circle(pos + perp * shift, 4.2, col_pebble)
				draw_circle(pos - perp * (shift * 0.55), 2.8, Color(0.70, 0.62, 0.50, 0.38))

	# 6. Spawn Portal Pad + Directional Entry Chevron
	var spawn := waypoints[0]
	var entry_dir := (waypoints[1] - spawn).normalized()
	draw_circle(spawn, 27.0, Color(0.45, 0.22, 0.68, 0.24))
	draw_texture_rect(PORTAL_TEX, Rect2(spawn - Vector2(27.0, 27.0), Vector2(54.0, 54.0)), false)
	var chev_pos := spawn + entry_dir * 34.0
	var chev_perp := Vector2(-entry_dir.y, entry_dir.x)
	draw_polyline(PackedVector2Array([
		chev_pos - entry_dir * 5.0 + chev_perp * 6.0,
		chev_pos + entry_dir * 5.0,
		chev_pos - entry_dir * 5.0 - chev_perp * 6.0,
	]), Color(1.0, 0.92, 0.45, 0.90), 2.6, true)

	# 7. Selected Guardian Pedestal + Clean HP & Shield Badges
	var goal := waypoints[-1]
	draw_circle(goal, 29.0, Color(1.0, 0.86, 0.48, 0.28))
	draw_arc(goal, 28.0, 0.0, TAU, 32, Color(0.96, 0.78, 0.34, 0.85), 2.4)
	var guard_tex := _guardian_tex if _guardian_tex != null else CORE_TEX
	draw_texture_rect(guard_tex, Rect2(goal - Vector2(30.0, 31.0), Vector2(60.0, 60.0)), false)

	var badge_pos := goal + Vector2(-26.0, 22.0)
	draw_rect(Rect2(badge_pos, Vector2(52.0, 21.0)), Color(0.98, 0.94, 0.86, 0.95), true)
	draw_rect(Rect2(badge_pos, Vector2(52.0, 21.0)), Color(0.52, 0.32, 0.16, 1.0), false, 1.8)
	draw_texture_rect(HEART_TEX, Rect2(badge_pos + Vector2(3.0, 2.0), Vector2(17.0, 17.0)), false)
	draw_string(ThemeDB.fallback_font, badge_pos + Vector2(22.0, 15.0), str(base_lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.42, 0.20, 0.12))

	if base_max_shield > 0 or base_shield > 0:
		var s_pos := goal + Vector2(-25.0, -45.0)
		draw_rect(Rect2(s_pos, Vector2(50.0, 19.0)), Color(0.86, 0.95, 1.0, 0.95), true)
		draw_rect(Rect2(s_pos, Vector2(50.0, 19.0)), Color(0.22, 0.52, 0.80, 1.0), false, 1.8)
		draw_texture_rect(SHIELD_TEX, Rect2(s_pos + Vector2(3.0, 1.5), Vector2(15.0, 15.0)), false)
		draw_string(ThemeDB.fallback_font, s_pos + Vector2(21.0, 14.0), str(base_shield), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.12, 0.32, 0.54))
