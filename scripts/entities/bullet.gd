class_name Bullet
extends Node2D

const TEXTURE_MAP: Dictionary = {
	"rapid": "res://assets/textures/effects/bullet-rapid-placeholder.png",
	"cannon": "res://assets/textures/effects/bullet-cannon-placeholder.png",
	"frost": "res://assets/textures/effects/bullet-frost-placeholder.png",
	"burst": "res://assets/textures/effects/bullet-rapid-placeholder.png",
	"sniper": "res://assets/textures/effects/bullet-rapid-placeholder.png",
	"mortar": "res://assets/textures/effects/bullet-cannon-placeholder.png",
}

@onready var sprite: Sprite2D = $Sprite2D

var target: Enemy = null
var obstacle_pos: Vector2 = Vector2.ZERO
var is_obstacle_shot: bool = false
var speed: float = 360.0
var damage: int = 10
var splash_radius: float = 0.0
var slow_factor: float = 1.0
var slow_duration: float = 0.0
var crit_chance: float = 0.1
var crit_multiplier: float = 1.75
var source_tower_type: String = "rapid"
var shield_mult: float = 1.0
var splash_slow: bool = false
var chain_hits: int = 0
var obstacle_mult: float = 1.0
var tier_level: int = 1

func setup(params: Dictionary) -> void:
	position = params.get("position", Vector2.ZERO)
	target = params.get("target", null)
	obstacle_pos = params.get("obstacle_pos", Vector2.ZERO)
	is_obstacle_shot = params.get("is_obstacle_shot", false)
	speed = float(params.get("speed", 360.0))
	damage = int(params.get("damage", 10))
	splash_radius = float(params.get("splash_radius", 0.0))
	slow_factor = float(params.get("slow_factor", 1.0))
	slow_duration = float(params.get("slow_duration", 0.0))
	crit_chance = float(params.get("crit_chance", 0.1))
	crit_multiplier = float(params.get("crit_multiplier", 1.75))
	source_tower_type = params.get("source_tower_type", "rapid")
	shield_mult = float(params.get("shield_mult", 1.0))
	splash_slow = bool(params.get("splash_slow", false))
	chain_hits = int(params.get("chain_hits", 0))
	obstacle_mult = float(params.get("obstacle_mult", 1.0))
	tier_level = int(params.get("tier_level", 1))

	if is_inside_tree():
		_apply_visuals()
	else:
		ready.connect(_apply_visuals, CONNECT_ONE_SHOT)

func _apply_visuals() -> void:
	var tex_path: String = TEXTURE_MAP.get(source_tower_type, TEXTURE_MAP["rapid"])
	if ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	if sprite.texture != null and sprite.texture.get_size().x > 0.0:
		var target_size := (16.0 if splash_radius > 0.0 else 11.0) + float(tier_level - 1) * 2.5
		var s := target_size / sprite.texture.get_size().x
		sprite.scale = Vector2(s, s)
	var cfg: Dictionary = ConfigService.get_tower_config(source_tower_type)
	var base_col: Color = cfg.get("color", Color.WHITE)
	sprite.modulate = base_col.lerp(Color(1.0, 0.94, 0.55), 0.4) if tier_level >= 3 else base_col
