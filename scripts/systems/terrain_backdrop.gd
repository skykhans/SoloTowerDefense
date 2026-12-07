class_name TerrainBackdrop
extends Node2D

var biome: String = "mountain" # mountain, river, ocean, city_bj, city_sh, city_qz, city_jj, city_ny, city_world, polar, citadel
var level_id: int = 1
var _time: float = 0.0
var _particles: Array[Dictionary] = []

func setup(lvl_id: int) -> void:
	level_id = lvl_id
	if lvl_id <= 5:
		biome = "mountain"
	elif lvl_id <= 10:
		biome = "river"
	elif lvl_id <= 15:
		biome = "ocean"
	elif lvl_id == 16:
		biome = "city_bj"
	elif lvl_id == 17:
		biome = "city_sh"
	elif lvl_id == 18:
		biome = "city_qz"
	elif lvl_id == 19:
		biome = "city_jj"
	elif lvl_id == 20:
		biome = "city_sh"
	elif lvl_id <= 22:
		biome = "city_ny"
	elif lvl_id in [28, 29]:
		biome = "polar"
	elif lvl_id == 30:
		biome = "citadel"
	else:
		biome = "city_world"

	_particles.clear()
	if lvl_id in [5, 25]:
		for i in range(8):
			_particles.append({"kind": "petal", "x": lerpf(-450.0, 450.0, float(i) / 7.0), "y": lerpf(-220.0, 210.0, float((i * 3) % 8) / 8.0), "spd": 18.0 + float(i % 3) * 6.0, "phase": float(i) * 0.9})
	elif lvl_id in [3, 4, 28, 29]:
		for i in range(10):
			_particles.append({"kind": "snow", "x": lerpf(-460.0, 460.0, float(i) / 9.0), "y": lerpf(-220.0, 220.0, float((i * 5) % 10) / 10.0), "spd": 20.0 + float(i % 4) * 5.0, "phase": float(i) * 0.7})
	queue_redraw()

func _process(delta: float) -> void:
	if not _particles.is_empty() or biome in ["ocean", "polar", "citadel"]:
		_time += delta
		for p in _particles:
			p["y"] = float(p["y"]) + float(p["spd"]) * delta
			p["x"] = float(p["x"]) + sin(_time * 1.4 + float(p["phase"])) * 10.0 * delta
			if float(p["y"]) > 240.0:
				p["y"] = -240.0
		queue_redraw()

func _draw() -> void:
	# Subtle 14x7 (68x68) tactical checkerboard grid across the arena so valid spots look organized
	var cs := ConfigService.CELL_SIZE
	var min_x := ConfigService.GRID_MIN_X
	var min_y := ConfigService.GRID_MIN_Y
	var is_dark_floor := (level_id == 30)
	var cell_a := Color(1.0, 1.0, 1.0, 0.045) if not is_dark_floor else Color(0.55, 0.85, 1.0, 0.045)
	var cell_b := Color(0.18, 0.14, 0.08, 0.032) if not is_dark_floor else Color(0.05, 0.10, 0.22, 0.05)

	for col in range(ConfigService.GRID_COLS):
		for row in range(ConfigService.GRID_ROWS):
			var r := Rect2(Vector2(min_x + float(col) * cs, min_y + float(row) * cs), Vector2(cs, cs))
			draw_rect(r, cell_a if ((col + row) % 2 == 0) else cell_b, true)

	match biome:
		"ocean":
			var wave_pulse := 1.0 + 0.04 * sin(_time * 2.0)
			for isl in [Vector2(-564, -140), Vector2(556, -140), Vector2(-564, 175), Vector2(556, 175)]:
				draw_arc(isl, 44.0 * wave_pulse, 0.2, PI - 0.2, 16, Color(0.75, 0.96, 1.0, 0.22), 2.0)
		"polar":
			var shift := sin(_time * 1.4) * 14.0
			var aurora := PackedVector2Array([
				Vector2(-560, -285 + shift), Vector2(-200, -305 - shift),
				Vector2(200, -280 + shift), Vector2(560, -300 - shift)
			])
			draw_polyline(aurora, Color(0.32, 0.95, 0.68, 0.18), 22.0, true)
		"citadel":
			var pulse := 0.14 + 0.08 * sin(_time * 2.2)
			draw_arc(Vector2.ZERO, 170.0, 0.0, TAU, 56, Color(0.35, 0.84, 1.0, pulse), 2.0)
			draw_arc(Vector2.ZERO, 245.0, 0.0, TAU, 64, Color(1.0, 0.80, 0.36, pulse * 0.75), 1.8)

	for p in _particles:
		var pos := Vector2(float(p["x"]), float(p["y"]))
		if str(p["kind"]) == "petal":
			draw_circle(pos, 3.8, Color(1.0, 0.72, 0.84, 0.52))
		else:
			draw_circle(pos, 3.0, Color(0.96, 0.99, 1.0, 0.56))
