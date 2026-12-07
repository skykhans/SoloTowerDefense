class_name Bullet
extends Node2D

const TRAIL_STYLE := {
	"rapid": &"streak", "burst": &"double", "frost": &"mist",
	"artillery": &"smoke", "cannon": &"smoke", "mortar": &"double",
	"sniper": &"beam", "space_carrier": &"double", "ufo": &"rings",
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
var _trail_style: StringName
var _trail_color: Color
var _body_size: float
static var _proj_tex_cache: Dictionary = {}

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
	if not _proj_tex_cache.has(source_tower_type):
		_proj_tex_cache[source_tower_type] = load("res://assets/textures/effects/projectiles/%s.png" % source_tower_type)
	sprite.texture = _proj_tex_cache[source_tower_type]
	_trail_style = TRAIL_STYLE[source_tower_type]
	_trail_color = ConfigService.get_tower_config(source_tower_type)["color"]
	_body_size = (18.0 if splash_radius > 0.0 else 14.0) + (tier_level - 1) * 5.0
	sprite.scale = Vector2.ONE * _body_size / sprite.texture.get_width()
	queue_redraw()

func _draw() -> void:
	var tail := _body_size * 0.4
	var length := 9.0 + (tier_level - 1) * 7.0
	var tint := Color(_trail_color, 0.8)
	match _trail_style:
		&"smoke", &"mist":
			for i in range(tier_level + 2):
				var offset := float(i) * 4.0
				var cloud := Color(tint, 0.65 - float(i) * 0.10)
				draw_circle(Vector2(-tail - offset, sin(float(i) * 1.8) * 2.0), 2.1 + offset * 0.13, cloud, true, -1.0, true)
		&"rings":
			for i in range(tier_level):
				draw_arc(Vector2(-tail - float(i) * 6.5, 0), 4.0 + i, PI * 0.5, PI * 1.5, 12, tint, 1.5, true)
		&"double":
			for y in [-3.0, 3.0]:
				draw_line(Vector2(-tail, y), Vector2(-tail - length, y * 1.35), tint, 1.3 + tier_level * 0.45, true)
		&"streak", &"beam":
			var width := 2.0 + tier_level * (1.2 if _trail_style == &"beam" else 0.55)
			draw_line(Vector2(-tail, 0), Vector2(-tail - length, 0), tint, width, true)
			if tier_level >= 2:
				draw_line(Vector2(-tail, 0), Vector2(-tail - length * 0.7, 0), Color("#fff0ca"), 1.5, true)
	if tier_level == 3:
		for y in [-5.5, 5.5]:
			var center := Vector2(-tail - 6.0, y)
			draw_colored_polygon(PackedVector2Array([center + Vector2(-6, 0), center + Vector2(0, -1.5), center + Vector2(3, 0), center + Vector2(0, 1.5)]), Color("#eac687"))
