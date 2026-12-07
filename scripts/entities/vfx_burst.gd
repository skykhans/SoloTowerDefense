class_name VfxBurst
extends Node2D

var burst_color: Color = Color(1.0, 0.85, 0.35)
var max_radius: float = 36.0
var duration: float = 0.28
var particle_count: int = 8
var _elapsed: float = 0.0
var _dirs: Array[Vector2] = []

func setup(color: Color, radius: float = 36.0, count: int = 8, life: float = 0.28) -> void:
	burst_color = color
	max_radius = radius
	particle_count = count
	duration = life
	_dirs.clear()
	for i in range(particle_count):
		var ang := (TAU / float(maxi(1, particle_count))) * float(i) + randf_range(-0.2, 0.2)
		_dirs.append(Vector2(cos(ang), sin(ang)) * randf_range(0.65, 1.1))

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var ease_t := 1.0 - pow(1.0 - t, 3.0)
	var alpha := 1.0 - t

	# Expanding shockwave ring
	var ring_r := max_radius * (0.25 + 0.75 * ease_t)
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(burst_color.r, burst_color.g, burst_color.b, alpha * 0.85), 2.5 * (1.0 - t * 0.6))

	# Radial sparks
	for dir in _dirs:
		var p := dir * (max_radius * ease_t)
		var size := 3.5 * (1.0 - t * 0.7)
		draw_circle(p, size, Color(burst_color.r, burst_color.g, burst_color.b, alpha))
