class_name BuildSpotManager
extends Node2D

const OBSTACLE_TEXTURES: Dictionary = {
	"bush": preload("res://assets/textures/map/obstacle_bush.png"),
	"crate": preload("res://assets/textures/map/obstacle_crate.png"),
	"tree": preload("res://assets/textures/map/obstacle_tree.png"),
	"rock": preload("res://assets/textures/map/obstacle_rock.png"),
	"crystal": preload("res://assets/textures/map/obstacle_crystal.png"),
	"barrel": preload("res://assets/textures/map/obstacle_barrel.png"),
	"pebbles": preload("res://assets/textures/map/obstacle_pebbles.png"),
	"grass": preload("res://assets/textures/map/obstacle_grass.png"),
	"flowers": preload("res://assets/textures/map/obstacle_flowers.png"),
	"fern": preload("res://assets/textures/map/obstacle_fern.png"),
	"sapling": preload("res://assets/textures/map/obstacle_sapling.png"),
	"spruce": preload("res://assets/textures/map/obstacle_spruce.png"),
	"mushrooms": preload("res://assets/textures/map/obstacle_mushrooms.png"),
	"reeds": preload("res://assets/textures/map/obstacle_reeds.png"),
	"dryshrub": preload("res://assets/textures/map/obstacle_dryshrub.png"),
}

const GRID_COLS := ConfigService.GRID_COLS
const GRID_ROWS := ConfigService.GRID_ROWS
const CELL_SIZE := ConfigService.CELL_SIZE
const MAP_MIN_X := ConfigService.GRID_MIN_X
const MAP_MAX_X := ConfigService.GRID_MAX_X
const MAP_MIN_Y := ConfigService.GRID_MIN_Y
const MAP_MAX_Y := ConfigService.GRID_MAX_Y
const TOWER_RADIUS := 30.0
const PATH_SAFE_DISTANCE := 44.0

var obstacles: Array[Dictionary] = []
var target_obstacle_index: int = -1
var path_manager: PathManager = null
var hover_pos: Vector2 = Vector2.ZERO
var show_preview: bool = false
var preview_valid: bool = false
var preview_range: float = 0.0
var preview_tex: Texture2D = null
var quick_build_pos: Vector2 = Vector2.INF
var _preview_valid_style: StyleBoxFlat
var _preview_invalid_style: StyleBoxFlat
var _qb_outer_style: StyleBoxFlat
var _qb_inner_style: StyleBoxFlat

func is_inside_grid(pos: Vector2) -> bool:
	return pos.x >= MAP_MIN_X and pos.x <= MAP_MAX_X and pos.y >= MAP_MIN_Y and pos.y <= MAP_MAX_Y

func snap_to_grid(pos: Vector2) -> Vector2:
	var col := clampi(floori((pos.x - MAP_MIN_X) / CELL_SIZE), 0, GRID_COLS - 1)
	var row := clampi(floori((pos.y - MAP_MIN_Y) / CELL_SIZE), 0, GRID_ROWS - 1)
	return ConfigService.cell_to_pos(col, row)

func load_level(level_id: int) -> void:
	var level := ConfigService.get_level_config(level_id)
	obstacles.clear()
	target_obstacle_index = -1
	quick_build_pos = Vector2.INF
	# Fix hidden level 101 scaling bug by clamping effective scaling tier
	var eff_lvl := 12 if level_id == 101 else clampi(level_id, 1, 30)
	var base_hp := 150.0 + float(eff_lvl) * 30.0
	var base_reward := 24 + eff_lvl * 4
	for raw in level.get("obstacles", []):
		var hp_mult := float(raw.get("hp_mult", 1.0))
		var reward_mult := float(raw.get("reward_mult", 1.0))
		var obs_hp := maxf(60.0, roundf(base_hp * hp_mult))
		var obs_reward := maxi(12, roundi(float(base_reward) * reward_mult))
		obstacles.append({
			"position": raw["position"],
			"radius": float(raw["radius"]),
			"kind": str(raw["kind"]),
			"hp": obs_hp,
			"max_hp": obs_hp,
			"reward": obs_reward,
		})
	queue_redraw()

func set_preview(active: bool, pos: Vector2 = Vector2.ZERO, valid: bool = false, range_radius: float = 0.0, tex: Texture2D = null) -> void:
	show_preview = active
	hover_pos = pos
	preview_valid = valid
	preview_range = range_radius
	preview_tex = tex
	queue_redraw()

func set_quick_build_marker(pos: Vector2 = Vector2.INF) -> void:
	if quick_build_pos != pos:
		quick_build_pos = pos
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
	if not is_inside_grid(pos):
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
	if show_preview:
		# Subtle tactical grid overlay while placing a tower
		var grid_col := Color(0.37, 0.38, 0.24, 0.17)
		for col in range(GRID_COLS + 1):
			var gx := MAP_MIN_X + float(col) * CELL_SIZE
			draw_line(Vector2(gx, MAP_MIN_Y), Vector2(gx, MAP_MAX_Y), grid_col, 1.2)
		for row in range(GRID_ROWS + 1):
			var gy := MAP_MIN_Y + float(row) * CELL_SIZE
			draw_line(Vector2(MAP_MIN_X, gy), Vector2(MAP_MAX_X, gy), grid_col, 1.2)

	for i in range(obstacles.size()):
		var obstacle := obstacles[i]
		var obs_pos: Vector2 = obstacle["position"]
		var obs_rad: float = float(obstacle["radius"])
		var kind := str(obstacle["kind"])
		var tex: Texture2D = OBSTACLE_TEXTURES[kind]
		var sz := obs_rad * 2.2
		# Soft contact shadow beneath obstacle
		draw_set_transform(obs_pos + Vector2(0.0, obs_rad * 0.55), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, obs_rad * 0.84, Color(0.28, 0.18, 0.13, 0.24), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(tex, Rect2(obs_pos - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false)

		var hp := float(obstacle.get("hp", 100.0))
		var max_hp := float(obstacle.get("max_hp", 100.0))
		if hp < max_hp:
			var bw := obs_rad * 1.55
			var bpos := obs_pos + Vector2(-bw * 0.5, -obs_rad - 8.0)
			draw_rect(Rect2(bpos - Vector2(1.0, 1.0), Vector2(bw + 2.0, 6.0)), Color(0.18, 0.12, 0.09, 0.90))
			draw_rect(Rect2(bpos, Vector2(bw * clampf(hp / maxf(1.0, max_hp), 0.0, 1.0), 4.0)), Color("#dbad60"))

		if i == target_obstacle_index:
			draw_arc(obs_pos, obs_rad + 5.0, 0.0, TAU, 32, Color("#aa5748"), 2.5)
			draw_line(obs_pos + Vector2(-obs_rad - 10.0, 0.0), obs_pos + Vector2(-obs_rad - 2.0, 0.0), Color("#ffe8b5"), 2.2)
			draw_line(obs_pos + Vector2(obs_rad + 2.0, 0.0), obs_pos + Vector2(obs_rad + 10.0, 0.0), Color("#ffe8b5"), 2.2)
			draw_line(obs_pos + Vector2(0.0, -obs_rad - 10.0), obs_pos + Vector2(0.0, -obs_rad - 2.0), Color("#ffe8b5"), 2.2)
			draw_line(obs_pos + Vector2(0.0, obs_rad + 2.0), obs_pos + Vector2(0.0, obs_rad + 10.0), Color("#ffe8b5"), 2.2)

	if show_preview:
		var border := Color("#49734a") if preview_valid else Color("#b75548")
		var cell_rect := Rect2(hover_pos - Vector2(CELL_SIZE * 0.46, CELL_SIZE * 0.46), Vector2(CELL_SIZE * 0.92, CELL_SIZE * 0.92))
		if preview_valid and _preview_valid_style == null:
			_preview_valid_style = _make_cell_style(Color(Color("#49734a"), 0.22), Color("#49734a"), 12, 2)
		elif not preview_valid and _preview_invalid_style == null:
			_preview_invalid_style = _make_cell_style(Color(Color("#b75548"), 0.22), Color("#b75548"), 12, 2)
		draw_style_box(_preview_valid_style if preview_valid else _preview_invalid_style, cell_rect)
		if preview_range > 0.0:
			draw_circle(hover_pos, preview_range, Color(border.r, border.g, border.b, 0.10))
			draw_arc(hover_pos, preview_range, 0.0, TAU, 48, Color(border.r, border.g, border.b, 0.62), 2.0)
		if preview_tex != null:
			draw_texture_rect(preview_tex, Rect2(hover_pos - Vector2(24.0, 24.0), Vector2(48.0, 48.0)), false, Color(1, 1, 1, 0.82) if preview_valid else Color(1, 0.45, 0.45, 0.72))

	if quick_build_pos != Vector2.INF:
		var box_sz := Vector2(CELL_SIZE * 0.88, CELL_SIZE * 0.88)
		var cell_rect := Rect2(quick_build_pos - box_sz * 0.5, box_sz)
		if _qb_outer_style == null:
			_qb_outer_style = _make_cell_style(Color(0.286, 0.451, 0.290, 0.24), Color("#3f5c3f"), 10, 2)
			_qb_inner_style = _make_cell_style(Color(0, 0, 0, 0), Color(0.99, 0.94, 0.81, 0.88), 8, 1)
		draw_style_box(_qb_outer_style, cell_rect)
		draw_style_box(_qb_inner_style, cell_rect.grow(-3.0))

func _make_cell_style(bg: Color, border: Color, radius: int, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	return sb
