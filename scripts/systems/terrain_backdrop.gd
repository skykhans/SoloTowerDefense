class_name TerrainBackdrop
extends Node2D

var _time: float = 0.0
var _particles: Array[Dictionary] = []

func setup(lvl_id: int) -> void:
	_particles.clear()
	_time = 0.0
	if lvl_id in [5, 25]:
		for i in range(8):
			_particles.append({"kind": "petal", "x": lerpf(-450.0, 450.0, float(i) / 7.0), "y": lerpf(-220.0, 210.0, float((i * 3) % 8) / 8.0), "spd": 18.0 + float(i % 3) * 6.0, "phase": float(i) * 0.9})
	elif lvl_id in [3, 4, 28, 29, 30]:
		for i in range(10):
			_particles.append({"kind": "snow", "x": lerpf(-460.0, 460.0, float(i) / 9.0), "y": lerpf(-220.0, 220.0, float((i * 3) % 10) / 10.0), "spd": 20.0 + float(i % 4) * 5.0, "phase": float(i) * 0.7})
	set_process(not _particles.is_empty())
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	for p in _particles:
		p["y"] = float(p["y"]) + float(p["spd"]) * delta
		p["x"] = float(p["x"]) + sin(_time * 1.4 + float(p["phase"])) * 10.0 * delta
		if float(p["y"]) > 240.0:
			p["y"] = -240.0
	queue_redraw()

func _draw() -> void:
	for p in _particles:
		var pos := Vector2(float(p["x"]), float(p["y"]))
		if str(p["kind"]) == "petal":
			draw_set_transform(pos, _time + float(p["phase"]), Vector2(0.65, 1.0))
			draw_circle(Vector2.ZERO, 3.5, Color(0.97, 0.67, 0.70, 0.62), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(pos, 2.7, Color(0.96, 0.99, 1.0, 0.66), true, -1.0, true)
