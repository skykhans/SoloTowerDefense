class_name HitEffect
extends Node2D

@onready var sprite: Sprite2D = $Sprite2D

var ring_color: Color = Color(1.0, 0.85, 0.45)
var max_ring_radius: float = 18.0
var _elapsed: float = 0.0
var _duration: float = 0.22

func setup(color: Color, ring_radius: float = 18.0) -> void:
	ring_color = color
	max_ring_radius = ring_radius
	if sprite != null:
		sprite.modulate = color

func _ready() -> void:
	scale = Vector2(0.45, 0.45)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), _duration).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate:a", 0.0, _duration)
	tween.chain().tween_callback(queue_free)

func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()

func _draw() -> void:
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var r := max_ring_radius * (0.3 + 0.7 * t)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(ring_color.r, ring_color.g, ring_color.b, (1.0 - t) * 0.85), 2.2)
