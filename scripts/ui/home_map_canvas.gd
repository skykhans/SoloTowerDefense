class_name HomeMapCanvas
extends Control

var node_positions: Array[Vector2] = []

func set_nodes(positions: Array[Vector2]) -> void:
	node_positions = positions
	queue_redraw()

func _draw() -> void:
	if node_positions.size() < 2:
		return
	var curve_pts := PackedVector2Array()
	var steps := 14
	for i in range(node_positions.size() - 1):
		var p0 := node_positions[maxi(0, i - 1)]
		var p1 := node_positions[i]
		var p2 := node_positions[i + 1]
		var p3 := node_positions[mini(node_positions.size() - 1, i + 2)]
		for s in range(steps):
			var t := float(s) / float(steps)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			curve_pts.append(pt)
	curve_pts.append(node_positions[-1])

	# Smooth winding Carrot-Fantasy world map trail!
	draw_polyline(curve_pts, Color(0.28, 0.16, 0.08, 0.35), 34.0, true)
	draw_polyline(curve_pts, Color(0.98, 0.92, 0.78, 0.92), 26.0, true)
	draw_polyline(curve_pts, Color(0.96, 0.78, 0.42, 0.85), 10.0, true)
