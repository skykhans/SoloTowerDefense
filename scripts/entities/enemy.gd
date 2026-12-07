class_name Enemy
extends Node2D

const TEXTURE_MAP: Dictionary = {
	"normal": "res://assets/textures/enemies/enemy-normal-placeholder.png",
	"fast": "res://assets/textures/enemies/enemy-fast-placeholder.png",
	"heavy": "res://assets/textures/enemies/enemy-heavy-placeholder.png",
	"shield": "res://assets/textures/enemies/enemy-shield-placeholder.png",
	"split": "res://assets/textures/enemies/enemy-split-placeholder.png",
	"healer": "res://assets/textures/enemies/enemy-healer-placeholder.png",
	"berserker": "res://assets/textures/enemies/enemy-berserker-placeholder.png",
	"stealth": "res://assets/textures/enemies/enemy-stealth-placeholder.png",
	"boss": "res://assets/textures/enemies/enemy-boss-placeholder.png",
}

@onready var sprite: Sprite2D = $Sprite2D

var enemy_type: String = "normal"
var hp: float = 0.0
var max_hp: float = 0.0
var base_speed: float = 0.0
var reward: int = 0
var life_damage: int = 1
var shield_hp: float = 0.0
var max_shield_hp: float = 0.0
var split_into: String = ""
var split_count: int = 0
var has_split: bool = false
var heal_amount: float = 0.0
var heal_radius: float = 0.0
var heal_interval: float = 0.0
var heal_timer: float = 0.0
var waypoint_index: int = 1
var slow_factor: float = 1.0
var slow_timer: float = 0.0
var radius: float = 14.0
var is_dead: bool = false
var _walk_phase: float = 0.0
var _base_sprite_scale: Vector2 = Vector2.ONE

func setup(params: Dictionary) -> void:
	enemy_type = params.get("enemy_type", "normal")
	hp = float(params.get("hp", 30.0))
	max_hp = hp
	base_speed = float(params.get("speed", 50.0))
	reward = int(params.get("reward", 10))
	life_damage = int(params.get("life_damage", 1))
	shield_hp = float(params.get("shield_hp", 0.0))
	max_shield_hp = shield_hp
	split_into = params.get("split_into", "")
	split_count = int(params.get("split_count", 0))
	has_split = false
	heal_amount = float(params.get("heal_amount", 0.0))
	heal_radius = float(params.get("heal_radius", 0.0))
	heal_interval = float(params.get("heal_interval", 0.0))
	heal_timer = heal_interval
	waypoint_index = int(params.get("waypoint_index", 1))
	slow_factor = 1.0
	slow_timer = 0.0
	is_dead = false
	position = params.get("position", Vector2.ZERO)

	var cfg: Dictionary = ConfigService.get_enemy_config(enemy_type)
	radius = float(cfg.get("radius", 14.0))

	if is_inside_tree():
		_apply_visuals()
	else:
		ready.connect(_apply_visuals, CONNECT_ONE_SHOT)

func _apply_visuals() -> void:
	var tex_path: String = TEXTURE_MAP.get(enemy_type, TEXTURE_MAP["normal"])
	if ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	var target_diameter := radius * 2.1
	if sprite.texture != null:
		var tex_size := sprite.texture.get_size()
		if tex_size.x > 0.0:
			var s := target_diameter / tex_size.x
			_base_sprite_scale = Vector2(s, s)
			sprite.scale = _base_sprite_scale
	sprite.modulate.a = 0.82 if enemy_type == "stealth" else 1.0
	queue_redraw()

func _process(delta: float) -> void:
	if is_dead or sprite == null:
		return
	_walk_phase += delta * (9.5 if slow_factor >= 1.0 else 5.0)
	sprite.rotation = sin(_walk_phase) * 0.10
	var squash := 1.0 + sin(_walk_phase * 2.0) * 0.07
	sprite.scale = Vector2(_base_sprite_scale.x / squash, _base_sprite_scale.y * squash)

func apply_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var remaining := amount
	if shield_hp > 0.0:
		var absorbed := minf(shield_hp, remaining)
		shield_hp -= absorbed
		remaining -= absorbed
	if remaining > 0.0:
		hp -= remaining
	if hp <= 0.0:
		hp = 0.0
		is_dead = true
	queue_redraw()

func apply_slow(factor: float, duration: float) -> void:
	var eff_factor := 1.0 - (1.0 - factor) * 0.5 if enemy_type == "stealth" else factor
	slow_factor = minf(slow_factor, eff_factor)
	slow_timer = maxf(slow_timer, duration)
	if sprite != null:
		sprite.modulate = Color(0.72, 0.91, 1.0, sprite.modulate.a)

func tick_slow(dt: float) -> void:
	if slow_timer <= 0.0:
		return
	slow_timer = maxf(0.0, slow_timer - dt)
	if slow_timer == 0.0:
		slow_factor = 1.0
		if sprite != null:
			sprite.modulate = Color(1.0, 1.0, 1.0, sprite.modulate.a)

func tick_support(dt: float) -> void:
	if can_heal():
		heal_timer = maxf(0.0, heal_timer - dt)

func get_current_speed() -> float:
	var rage := 1.6 if (enemy_type == "berserker" and hp <= max_hp * 0.5) else 1.0
	return base_speed * slow_factor * rage

func can_heal() -> bool:
	return heal_amount > 0.0 and heal_radius > 0.0 and heal_interval > 0.0

func can_trigger_heal() -> bool:
	return can_heal() and heal_timer <= 0.0 and not is_dead

func reset_heal_timer() -> void:
	heal_timer = heal_interval

func receive_heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	hp = minf(max_hp, hp + amount)
	queue_redraw()

func consume_split() -> Dictionary:
	if not is_dead or has_split or split_into.is_empty() or split_count <= 0:
		return {}
	has_split = true
	return {"enemy_type": split_into, "count": split_count}

func _draw() -> void:
	draw_set_transform(Vector2(1.0, radius * 0.56), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, radius * 0.83, Color(0.28, 0.18, 0.13, 0.27), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

	var bar_w := maxf(28.0, radius * 2.0)
	var bar_pos := Vector2(-bar_w * 0.5, -radius - 10.0)
	var hp_ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_draw_meter(bar_pos, bar_w, hp_ratio, Color("#93be64"))

	if max_shield_hp > 0.0 and shield_hp > 0.0:
		var shield_ratio := clampf(shield_hp / max_shield_hp, 0.0, 1.0)
		_draw_meter(bar_pos - Vector2(0.0, 6.0), bar_w, shield_ratio, Color("#8cc9df"))

	if enemy_type == "healer":
		draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 24, Color(0.50, 0.74, 0.45, 0.68), 1.5, true)

func _draw_meter(start: Vector2, width: float, ratio: float, tint: Color) -> void:
	var end := start + Vector2(width, 0.0)
	draw_line(start, end, Color("#583c31"), 5.0, true)
	draw_circle(start, 2.5, Color("#583c31"), true, -1.0, true)
	draw_circle(end, 2.5, Color("#583c31"), true, -1.0, true)
	draw_line(start, start.lerp(end, ratio), tint, 3.0, true)
