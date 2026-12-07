class_name TerrainBackdrop
extends Node2D

var biome: String = "mountain" # mountain, river, ocean, city_bj, city_sh, city_ny, city_world, polar, citadel
var level_id: int = 1
var _time: float = 0.0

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
	queue_redraw()

func _process(delta: float) -> void:
	if biome in ["ocean", "river", "polar", "citadel"]:
		_time += delta
		queue_redraw()

func _draw() -> void:
	match biome:
		"ocean":
			var wave_pulse := 1.0 + 0.04 * sin(_time * 2.0)
			for isl in [Vector2(-470, -180), Vector2(480, -160), Vector2(-460, 190), Vector2(470, 180)]:
				draw_arc(isl, 72.0 * wave_pulse, 0.0, TAU, 28, Color(0.75, 0.96, 1.0, 0.25), 2.0)
		"polar":
			var shift := sin(_time * 1.4) * 18.0
			var aurora := PackedVector2Array([
				Vector2(-640, -250 + shift), Vector2(-220, -290 - shift),
				Vector2(220, -240 + shift), Vector2(640, -280 - shift)
			])
			draw_polyline(aurora, Color(0.28, 0.95, 0.68, 0.20), 32.0, true)
		"citadel":
			var pulse := 0.22 + 0.12 * sin(_time * 2.5)
			draw_arc(Vector2.ZERO, 260.0, 0.0, TAU, 64, Color(0.32, 0.82, 1.0, pulse), 2.5)
			draw_arc(Vector2.ZERO, 330.0, 0.0, TAU, 64, Color(1.0, 0.78, 0.32, pulse * 0.8), 2.0)

func _draw_mountains() -> void:
	var peaks := [Vector2(-490, -220), Vector2(490, -200), Vector2(-500, 210), Vector2(500, 220), Vector2(0, -255)]
	for p in peaks:
		draw_circle(p, 95.0, Color(0.18, 0.23, 0.20, 0.45))
		draw_circle(p + Vector2(-8, -8), 64.0, Color(0.28, 0.34, 0.32, 0.45))
		draw_circle(p + Vector2(-12, -12), 28.0, Color(0.86, 0.92, 0.98, 0.42))

func _draw_river() -> void:
	var pts := PackedVector2Array([
		Vector2(-640, 230), Vector2(-340, 160), Vector2(-60, 220),
		Vector2(240, 140), Vector2(640, 210)
	])
	draw_polyline(pts, Color(0.62, 0.56, 0.42, 0.45), 96.0, true)
	draw_polyline(pts, Color(0.12, 0.44, 0.68, 0.75), 72.0, true)
	var shimmer := 0.35 + 0.15 * sin(_time * 2.2)
	draw_polyline(pts, Color(0.32, 0.74, 0.94, shimmer), 28.0, true)

func _draw_ocean() -> void:
	draw_rect(Rect2(Vector2(-640, -360), Vector2(1280, 720)), Color(0.06, 0.24, 0.42, 0.52))
	var isles := [Vector2(-470, -180), Vector2(480, -160), Vector2(-460, 190), Vector2(470, 180)]
	var wave_pulse := 1.0 + 0.04 * sin(_time * 2.0)
	for isl in isles:
		draw_circle(isl, 80.0 * wave_pulse, Color(0.22, 0.68, 0.78, 0.35))
		draw_circle(isl, 52.0, Color(0.84, 0.76, 0.54, 0.62))
		draw_circle(isl, 32.0, Color(0.22, 0.52, 0.30, 0.75))

func _draw_polar() -> void:
	draw_rect(Rect2(Vector2(-640, -360), Vector2(1280, 720)), Color(0.14, 0.24, 0.34, 0.52))
	var floes := [Vector2(-490, -190), Vector2(490, -180), Vector2(-490, 190), Vector2(490, 190)]
	for f in floes:
		draw_circle(f, 74.0, Color(0.74, 0.88, 0.98, 0.42))
		draw_circle(f + Vector2(-8, -6), 46.0, Color(0.90, 0.96, 1.0, 0.55))
	# Animated Aurora Borealis ribbons
	var shift := sin(_time * 1.4) * 18.0
	var aurora := PackedVector2Array([
		Vector2(-640, -250 + shift), Vector2(-220, -290 - shift),
		Vector2(220, -240 + shift), Vector2(640, -280 - shift)
	])
	draw_polyline(aurora, Color(0.28, 0.95, 0.68, 0.22), 36.0, true)

func _draw_citadel() -> void:
	draw_rect(Rect2(Vector2(-640, -360), Vector2(1280, 720)), Color(0.06, 0.09, 0.16, 0.55))
	var pulse := 0.25 + 0.12 * sin(_time * 2.5)
	draw_arc(Vector2.ZERO, 260.0, 0.0, TAU, 64, Color(0.32, 0.82, 1.0, pulse), 2.5)
	draw_arc(Vector2.ZERO, 330.0, 0.0, TAU, 64, Color(1.0, 0.78, 0.32, pulse * 0.8), 2.0)

func _draw_city(accent_a: Color, accent_b: Color, city_key: String) -> void:
	draw_rect(Rect2(Vector2(-640, -360), Vector2(1280, 720)), Color(0.08, 0.10, 0.14, 0.48))
	var blocks := [
		Rect2(Vector2(-580, -240), Vector2(110, 85)),
		Rect2(Vector2(470, -240), Vector2(110, 85)),
		Rect2(Vector2(-580, 150), Vector2(110, 85)),
		Rect2(Vector2(470, 150), Vector2(110, 85)),
	]
	for b in blocks:
		draw_rect(b, Color(0.16, 0.20, 0.26, 0.78), true)
		draw_rect(b, Color(accent_a.r, accent_a.g, accent_a.b, 0.65), false, 2.0)

	match city_key:
		"bj":
			var palace := Vector2(-525, -198)
			draw_rect(Rect2(palace - Vector2(36, 22), Vector2(72, 44)), Color(0.68, 0.16, 0.14, 0.9), true)
			draw_rect(Rect2(palace - Vector2(28, 14), Vector2(56, 28)), Color(0.96, 0.76, 0.22, 0.92), true)
			var tiantan := Vector2(525, 192)
			draw_circle(tiantan, 32.0, Color(0.88, 0.88, 0.92, 0.55))
			draw_circle(tiantan, 20.0, Color(0.18, 0.42, 0.86, 0.92))
			draw_circle(tiantan, 7.0, Color(1.0, 0.84, 0.28, 0.95))
		"sh":
			var river := PackedVector2Array([Vector2(-640, 260), Vector2(0, 220), Vector2(640, 250)])
			draw_polyline(river, Color(0.12, 0.36, 0.58, 0.65), 60.0, true)
			var pearl := Vector2(525, -195)
			draw_circle(pearl, 28.0, Color(0.24, 0.30, 0.42, 0.8))
			draw_circle(pearl, 18.0, Color(0.96, 0.38, 0.66, 0.9))
			draw_circle(pearl, 8.0, Color(0.98, 0.82, 0.95, 0.95))
		"ny":
			var liberty := Vector2(-525, 192)
			draw_circle(liberty, 34.0, Color(0.16, 0.45, 0.62, 0.6))
			draw_circle(liberty, 20.0, Color(0.36, 0.84, 0.70, 0.92))
			draw_circle(liberty, 8.0, Color(1.0, 0.84, 0.35, 0.95))
		"qz":
			# Quanzhou: Twin Stone Pagodas (Kaiyuan Temple East & West Pagodas) + Quanzhou Bay
			var bay := PackedVector2Array([Vector2(-640, 265), Vector2(0, 235), Vector2(640, 260)])
			draw_polyline(bay, Color(0.14, 0.44, 0.66, 0.62), 55.0, true)
			for px in [-545.0, -505.0]:
				var pg := Vector2(px, -198.0)
				draw_circle(pg, 18.0, Color(0.45, 0.42, 0.38, 0.88))
				draw_circle(pg, 11.0, Color(0.72, 0.66, 0.56, 0.94))
				draw_circle(pg, 4.5, Color(1.0, 0.85, 0.38, 0.98))
		"jj":
			# Jinjiang: Minnan Red-Brick Ancient Courtyard + Jinjiang River Bridge
			var river_jj := PackedVector2Array([Vector2(-640, -265), Vector2(0, -235), Vector2(640, -255)])
			draw_polyline(river_jj, Color(0.14, 0.42, 0.68, 0.62), 52.0, true)
			var wudian := Vector2(525, 192)
			draw_rect(Rect2(wudian - Vector2(36, 22), Vector2(72, 44)), Color(0.78, 0.24, 0.18, 0.92), true)
			draw_rect(Rect2(wudian - Vector2(26, 12), Vector2(52, 24)), Color(0.95, 0.68, 0.28, 0.94), true)
		_:
			var spire := Vector2(525, -195)
			draw_circle(spire, 26.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.25))
			draw_arc(spire, 26.0, 0.0, TAU, 24, accent_b, 2.0)
			draw_circle(spire, 9.0, accent_b)
