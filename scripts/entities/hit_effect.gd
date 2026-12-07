class_name HitEffect
extends Node2D

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	scale = Vector2(0.4, 0.4)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.18)
	tween.chain().tween_callback(queue_free)
