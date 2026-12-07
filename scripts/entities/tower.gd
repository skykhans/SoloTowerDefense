class_name Tower
extends Node2D

const MAX_LEVEL := 4

const TEXTURE_MAP: Dictionary = {
	"rapid": "res://assets/textures/towers/tower-rapid-placeholder.png",
	"cannon": "res://assets/textures/towers/tower-cannon-placeholder.png",
	"frost": "res://assets/textures/towers/tower-frost-placeholder.png",
	"burst": "res://assets/textures/towers/tower-burst-placeholder.png",
	"sniper": "res://assets/textures/towers/tower-sniper-placeholder.png",
	"mortar": "res://assets/textures/towers/tower-mortar-placeholder.png",
}

@onready var base_sprite: Sprite2D = $BaseSprite
@onready var turret_sprite: Sprite2D = $TurretSprite
@onready var level_label: Label = $LevelLabel

var tower_id: String = ""
var tower_type: String = "rapid"
var level: int = 1
var attack_range: float = 0.0
var damage: int = 0
var fire_interval: float = 0.0
var projectile_speed: float = 0.0
var splash_radius: float = 0.0
var slow_factor: float = 1.0
var slow_duration: float = 0.0
var crit_chance: float = 0.1
var crit_multiplier: float = 1.75
var base_color: Color = Color.WHITE
var cooldown: float = 0.0
var spent_gold: int = 0
var target_mode: String = "furthest" # furthest, lowest_hp, highest_hp
var is_selected: bool = false
var upgrade_ready: bool = false
var growth_tier: int = 0
var upgrade_discount: float = 0.0

func setup(params: Dictionary) -> void:
	tower_id = params.get("tower_id", "")
	tower_type = params.get("tower_type", "rapid")
	level = 1
	attack_range = float(params.get("range", 120.0))
	damage = int(params.get("damage", 10))
	fire_interval = float(params.get("fire_interval", 0.5))
	projectile_speed = float(params.get("projectile_speed", 360.0))
	splash_radius = float(params.get("splash_radius", 0.0))
	slow_factor = float(params.get("slow_factor", 1.0))
	slow_duration = float(params.get("slow_duration", 0.0))
	crit_chance = float(params.get("crit_chance", 0.1))
	crit_multiplier = float(params.get("crit_multiplier", 1.75))
	base_color = params.get("base_color", Color.WHITE)
	cooldown = 0.0
	spent_gold = int(params.get("spent_gold", 70))
	position = params.get("position", Vector2.ZERO)

	if is_inside_tree():
		_apply_visuals()
	else:
		ready.connect(_apply_visuals, CONNECT_ONE_SHOT)

func _apply_visuals() -> void:
	var tex_path: String = TEXTURE_MAP.get(tower_type, TEXTURE_MAP["rapid"])
	if ResourceLoader.exists(tex_path):
		turret_sprite.texture = load(tex_path)
	turret_sprite.modulate = Color.WHITE
	if turret_sprite.texture != null and turret_sprite.texture.get_size().x > 0.0:
		var s := 48.0 / turret_sprite.texture.get_size().x
		turret_sprite.scale = Vector2(s, s)
	if base_sprite.texture != null and base_sprite.texture.get_size().x > 0.0:
		var bs := 54.0 / base_sprite.texture.get_size().x
		base_sprite.scale = Vector2(bs, bs)
	base_sprite.modulate = base_color
	level_label.visible = false
	queue_redraw()

func tick_cooldown(dt: float) -> void:
	cooldown = maxf(0.0, cooldown - dt)

func can_fire() -> bool:
	return cooldown <= 0.0

func mark_fired(target_pos: Vector2) -> void:
	cooldown = fire_interval
	if turret_sprite != null:
		var aim_angle := (target_pos - global_position).angle() + PI * 0.5
		turret_sprite.rotation = aim_angle
		var kick_dir := Vector2.DOWN.rotated(aim_angle) * 4.5
		turret_sprite.position = kick_dir
		var tween := turret_sprite.create_tween()
		tween.tween_property(turret_sprite, "position", Vector2.ZERO, minf(0.14, fire_interval * 0.45)).set_ease(Tween.EASE_OUT)

func get_upgrade_cost() -> int:
	var level_step := level - 1
	var raw_cost := spent_gold * 0.24 + 24.0 + level_step * 26.0
	return maxi(12, roundi(raw_cost * (1.0 - upgrade_discount)))

func apply_growth_tier(new_tier: int) -> void:
	if new_tier <= growth_tier:
		return
	var gained := new_tier - growth_tier
	growth_tier = new_tier
	upgrade_discount = minf(0.45, float(growth_tier) * 0.10)
	for _i in range(gained):
		damage = maxi(damage + 1, roundi(float(damage) * 1.06))
		fire_interval = maxf(0.14, fire_interval * 0.96)
	queue_redraw()

func get_sell_value() -> int:
	return roundi(spent_gold * 0.7)

func can_upgrade() -> bool:
	return level < MAX_LEVEL

func upgrade(cost: int) -> void:
	if not can_upgrade():
		return
	spent_gold += cost
	level += 1
	match tower_type:
		"rapid":
			damage = roundi(damage * 1.2 + 2.0)
			attack_range += 6.0
			fire_interval = maxf(0.2, fire_interval * 0.88)
			projectile_speed += 18.0
		"cannon":
			damage = roundi(damage * 1.32 + 6.0)
			attack_range += 10.0
			fire_interval = maxf(0.72, fire_interval * 0.94)
			splash_radius += 8.0
			projectile_speed += 12.0
		"frost":
			damage = roundi(damage * 1.18 + 2.0)
			attack_range += 12.0
			fire_interval = maxf(0.62, fire_interval * 0.92)
			slow_factor = maxf(0.34, slow_factor - 0.06)
			slow_duration += 0.2
			projectile_speed += 15.0
		"burst":
			damage = roundi(damage * 1.16 + 1.0)
			attack_range += 4.0
			fire_interval = maxf(0.14, fire_interval * 0.9)
			projectile_speed += 16.0
		"sniper":
			damage = roundi(damage * 1.28 + 8.0)
			attack_range += 12.0
			fire_interval = maxf(1.05, fire_interval * 0.95)
			projectile_speed += 25.0
		"mortar":
			damage = roundi(damage * 1.24 + 7.0)
			attack_range += 8.0
			fire_interval = maxf(1.0, fire_interval * 0.96)
			splash_radius += 10.0
			projectile_speed += 10.0
	if level_label != null:
		level_label.text = "Lv.%d" % level
	queue_redraw()

func set_selected(selected: bool) -> void:
	is_selected = selected
	queue_redraw()

func set_upgrade_ready(ready_state: bool) -> void:
	if upgrade_ready != ready_state:
		upgrade_ready = ready_state
		queue_redraw()

func cycle_target_mode() -> void:
	match target_mode:
		"furthest":
			target_mode = "lowest_hp"
		"lowest_hp":
			target_mode = "highest_hp"
		_:
			target_mode = "furthest"

func get_target_mode_label() -> String:
	match target_mode:
		"lowest_hp":
			return "血量最少"
		"highest_hp":
			return "血量最多"
		_:
			return "最靠前"

func _draw() -> void:
	if is_selected:
		draw_circle(Vector2.ZERO, attack_range, Color(0.35, 0.78, 1.0, 0.12))
		draw_arc(Vector2.ZERO, attack_range, 0.0, TAU, 48, Color(0.45, 0.85, 1.0, 0.65), 2.0)
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.35, 0.95), 2.5)
	# Level pips at bottom of base
	var pip_spacing := 9.0
	var start_x := -(level - 1) * pip_spacing * 0.5
	for i in range(level):
		var px := start_x + i * pip_spacing
		draw_circle(Vector2(px, 24.0), 3.4, Color(1.0, 0.84, 0.25, 0.98))
		draw_arc(Vector2(px, 24.0), 3.4, 0.0, TAU, 12, Color(0.12, 0.14, 0.18, 0.9), 1.0)
	if upgrade_ready:
		draw_circle(Vector2(20.0, -20.0), 5.5, Color(0.25, 0.95, 0.48))
		draw_arc(Vector2(20.0, -20.0), 5.5, 0.0, TAU, 12, Color(0.08, 0.15, 0.1, 0.9), 1.2)
