class_name BuildSpotManager
extends Node2D

const MAP_MIN_X := -428.0
const MAP_MAX_X := 428.0
const MAP_MIN_Y := -220.0
const MAP_MAX_Y := 220.0
const TOWER_RADIUS := 34.0
const PATH_SAFE_DISTANCE := 56.0

var obstacles: Array[Dictionary] = []
var target_obstacle_index: int = -1
var path_manager: PathManager = null
var hover_pos: Vector2 = Vector2.ZERO
var show_preview: bool = false
var preview_valid: bool = false
var preview_range: float = 0.0

func load_level(level_id: int) -> void:
	var level := ConfigService.get_level_config(level_id)
	obstacles.clear()
	target_obstacle_index = -1
	var obs_hp := 160.0 + float(level_id) * 35.0
	var obs_reward := 28 + level_id * 5
	for raw in level.get("obstacles", []):
		obstacles.append({
			"position": raw["position"],
			"radius": float(raw["radius"]),
			"kind": raw.get("kind", "bush"),
			"hp": obs_hp,
			"max_hp": obs_hp,
			"reward": obs_reward,
		})
	queue_redraw()

func set_preview(active: bool, pos: Vector2 = Vector2.ZERO, valid: bool = false, range_radius: float = 0.0) -> void:
	show_preview = active
	hover_pos = pos
	preview_valid = valid
	preview_range = range_radius
	queue_redraw()

func find_obstacle_at(pos: Vector2) -> int:
	for i in range(obstacles.size()):
		var obs := obstacles[i]
		var r := float(obs["radius"]) + 8.0
		if pos.distance_squared_to(obs["position"]) <= r * r:
			return i
	return -1

func set_target_obstacle(idx: int) -> void:
	if target_obstacle_index == idx:
		target_obstacle_index = -1
	else:
		target_obstacle_index = idx if (idx >= 0 and idx < obstacles.size()) else -1
	queue_redraw()

func get_target_obstacle() -> Dictionary:
	if target_obstacle_index >= 0 and target_obstacle_index < obstacles.size():
		return obstacles[target_obstacle_index]
	return {}

func damage_obstacle_at(pos: Vector2, amount: float) -> Dictionary:
	for i in range(obstacles.size()):
		var obs := obstacles[i]
		if pos.distance_squared_to(obs["position"]) <= 4.0:
			obs["hp"] = maxf(0.0, float(obs["hp"]) - amount)
			if float(obs["hp"]) <= 0.0:
				var reward := int(obs["reward"])
				var obs_pos: Vector2 = obs["position"]
				obstacles.remove_at(i)
				if target_obstacle_index == i:
					target_obstacle_index = -1
				elif target_obstacle_index > i:
					target_obstacle_index -= 1
				queue_redraw()
				return {"destroyed": true, "position": obs_pos, "reward": reward, "all_cleared": obstacles.is_empty()}
			queue_redraw()
			return {"destroyed": false}
	return {}

func can_build_at(pos: Vector2, occupied_positions: Array[Vector2]) -> bool:
	if pos.x < MAP_MIN_X or pos.x > MAP_MAX_X:
		return false
	if pos.y < MAP_MIN_Y or pos.y > MAP_MAX_Y:
		return false

	for obstacle in obstacles:
		var obs_pos: Vector2 = obstacle["position"]
		var min_dist := float(obstacle["radius"]) + TOWER_RADIUS
		if pos.distance_squared_to(obs_pos) <= min_dist * min_dist:
			return false

	var min_tower_dist_sq := (TOWER_RADIUS * 2.0) * (TOWER_RADIUS * 2.0)
	for tower_pos in occupied_positions:
		if pos.distance_squared_to(tower_pos) <= min_tower_dist_sq:
			return false

	if path_manager != null and path_manager.waypoints.size() >= 2:
		var pts := path_manager.waypoints
		for i in range(pts.size() - 1):
			if _distance_to_segment(pos, pts[i], pts[i + 1]) <= PATH_SAFE_DISTANCE:
				return false

	return true

func _distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq == 0.0:
		return point.distance_to(a)
	var t := clampf((point - a).dot(ab) / len_sq, 0.0, 1.0)
	var proj := a + ab * t
	return point.distance_to(proj)

func _draw() -> void:
	var rect := Rect2(Vector2(MAP_MIN_X, MAP_MIN_Y), Vector2(MAP_MAX_X - MAP_MIN_X, MAP_MAX_Y - MAP_MIN_Y))
	draw_rect(rect, Color(0.12, 0.17, 0.15, 0.42), true)
	var grid_col := Color(0.28, 0.42, 0.36, 0.14)
	var gx := MAP_MIN_X + 40.0
	while gx < MAP_MAX_X:
		draw_line(Vector2(gx, MAP_MIN_Y), Vector2(gx, MAP_MAX_Y), grid_col, 1.0)
		gx += 40.0
	var gy := MAP_MIN_Y + 40.0
	while gy < MAP_MAX_Y:
		draw_line(Vector2(MAP_MIN_X, gy), Vector2(MAP_MAX_X, gy), grid_col, 1.0)
		gy += 40.0
	draw_rect(rect, Color(0.32, 0.52, 0.44, 0.55), false, 2.0)

	for i in range(obstacles.size()):
		var obstacle := obstacles[i]
		var obs_pos: Vector2 = obstacle["position"]
		var obs_rad: float = float(obstacle["radius"])
		var is_bush: bool = obstacle.get("kind", "bush") == "bush"
		draw_circle(obs_pos + Vector2(3.0, 5.0), obs_rad, Color(0.04, 0.06, 0.05, 0.45))
		if is_bush:
			draw_circle(obs_pos, obs_rad, Color(0.16, 0.36, 0.22, 0.95))
			draw_circle(obs_pos + Vector2(-obs_rad * 0.28, -obs_rad * 0.2), obs_rad * 0.58, Color(0.24, 0.52, 0.30, 0.95))
			draw_circle(obs_pos + Vector2(obs_rad * 0.26, -obs_rad * 0.15), obs_rad * 0.52, Color(0.28, 0.58, 0.34, 0.9))
			draw_arc(obs_pos, obs_rad, 0.0, TAU, 24, Color(0.38, 0.72, 0.44, 0.75), 1.5)
		else:
			var log_rect := Rect2(obs_pos - Vector2(obs_rad * 0.85, obs_rad * 0.48), Vector2(obs_rad * 1.7, obs_rad * 0.96))
			draw_rect(log_rect, Color(0.38, 0.26, 0.16, 0.96), true)
			draw_rect(log_rect, Color(0.62, 0.44, 0.28, 0.85), false, 2.0)
			draw_circle(obs_pos + Vector2(obs_rad * 0.65, 0.0), obs_rad * 0.34, Color(0.56, 0.40, 0.24, 0.95))

		var hp := float(obstacle.get("hp", 100.0))
		var max_hp := float(obstacle.get("max_hp", 100.0))
		if hp < max_hp:
			var bw := obs_rad * 1.5
			var bpos := obs_pos + Vector2(-bw * 0.5, -obs_rad - 9.0)
			draw_rect(Rect2(bpos, Vector2(bw, 4.0)), Color(0.1, 0.1, 0.14, 0.85))
			draw_rect(Rect2(bpos, Vector2(bw * clampf(hp / maxf(1.0, max_hp), 0.0, 1.0), 4.0)), Color(0.95, 0.65, 0.22))

		if i == target_obstacle_index:
			draw_arc(obs_pos, obs_rad + 6.0, 0.0, TAU, 28, Color(1.0, 0.32, 0.28, 0.95), 2.5)
			draw_line(obs_pos + Vector2(-obs_rad - 10.0, 0), obs_pos + Vector2(-obs_rad - 2.0, 0), Color(1.0, 0.82, 0.3), 2.0)
			draw_line(obs_pos + Vector2(obs_rad + 2.0, 0), obs_pos + Vector2(obs_rad + 10.0, 0), Color(1.0, 0.82, 0.3), 2.0)
			draw_line(obs_pos + Vector2(0, -obs_rad - 10.0), obs_pos + Vector2(0, -obs_rad - 2.0), Color(1.0, 0.82, 0.3), 2.0)
			draw_line(obs_pos + Vector2(0, obs_rad + 2.0), obs_pos + Vector2(0, obs_rad + 10.0), Color(1.0, 0.82, 0.3), 2.0)

	if show_preview:
		var color := Color(0.28, 0.92, 0.48, 0.32) if preview_valid else Color(0.95, 0.28, 0.32, 0.32)
		var border := Color(0.35, 1.0, 0.55, 0.85) if preview_valid else Color(1.0, 0.35, 0.38, 0.85)
		if preview_range > 0.0:
			draw_circle(hover_pos, preview_range, Color(border.r, border.g, border.b, 0.09))
			draw_arc(hover_pos, preview_range, 0.0, TAU, 48, Color(border.r, border.g, border.b, 0.45), 1.5)
		draw_circle(hover_pos, TOWER_RADIUS, color)
		draw_arc(hover_pos, TOWER_RADIUS, 0.0, TAU, 32, border, 2.0)
