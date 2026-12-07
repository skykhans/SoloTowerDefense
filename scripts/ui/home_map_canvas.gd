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

	draw_polyline(curve_pts, Color("#a47b4c"), 29.0, true)
	draw_polyline(curve_pts, Color("#ffe9b5"), 25.0, true)
	draw_polyline(curve_pts, Color("#edc485"), 18.0, true)
