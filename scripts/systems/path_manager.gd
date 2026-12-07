class_name PathManager
extends Node2D

var waypoints: Array[Vector2] = []

func load_path(path_id: String = "path-1") -> void:
	waypoints = ConfigService.get_waypoints(path_id)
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
	var packed := PackedVector2Array(waypoints)
	# Outer shadow & curb
	draw_polyline(packed, Color(0.06, 0.08, 0.11, 0.92), 52.0, true)
	draw_polyline(packed, Color(0.18, 0.22, 0.28, 1.0), 44.0, true)
	# Road surface
	draw_polyline(packed, Color(0.26, 0.31, 0.39, 1.0), 36.0, true)
	# Dashed tactical centerline
	for i in range(waypoints.size() - 1):
		var a := waypoints[i]
		var b := waypoints[i + 1]
		var seg_len := a.distance_to(b)
		var dir := (b - a).normalized()
		var d := 12.0
		while d < seg_len - 12.0:
			var p1 := a + dir * d
			var p2 := a + dir * minf(d + 14.0, seg_len - 12.0)
			draw_line(p1, p2, Color(0.55, 0.64, 0.78, 0.35), 2.0)
			d += 28.0

	# Spawn Portal (blue-cyan)
	var spawn := waypoints[0]
	draw_circle(spawn, 22.0, Color(0.15, 0.55, 0.85, 0.35))
	draw_arc(spawn, 22.0, 0.0, TAU, 32, Color(0.35, 0.82, 1.0, 0.9), 2.5)
	draw_circle(spawn, 10.0, Color(0.55, 0.92, 1.0, 0.95))

	# Base Core (crimson-gold)
	var goal := waypoints[-1]
	draw_circle(goal, 24.0, Color(0.85, 0.22, 0.28, 0.35))
	draw_arc(goal, 24.0, 0.0, TAU, 32, Color(1.0, 0.45, 0.42, 0.95), 3.0)
	draw_circle(goal, 12.0, Color(1.0, 0.78, 0.35, 0.95))
