class_name Tower
extends Node2D

const MAX_LEVEL := 3

# Recoil in pixels, length compression, and recovery duration by weapon.
const FIRING_MOTION := {
	"rapid": Vector3(5.0, 0.06, 0.12), "burst": Vector3(3.0, 0.08, 0.10),
	"frost": Vector3(-4.0, -0.11, 0.23), "artillery": Vector3(12.0, 0.12, 0.30),
	"cannon": Vector3(8.0, 0.08, 0.23), "mortar": Vector3(2.0, 0.12, 0.28),
	"sniper": Vector3(-2.0, -0.15, 0.24), "space_carrier": Vector3(2.0, 0.18, 0.33),
	"ufo": Vector3(0.0, 0.20, 0.27),
}

static func get_tier_texture_path(type_id: String, tier: int) -> String:
	return "res://assets/textures/towers/tiers/tower_%s_lv%d.png" % [type_id, tier]

@onready var base_sprite: Sprite2D = $BaseSprite
@onready var turret_sprite: Sprite2D = $TurretSprite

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
var shot_count: int = 1
var chain_hits: int = 0
var shield_mult: float = 1.0
var splash_slow: bool = false
var obstacle_mult: float = 1.0
var _aura_phase: float = 0.0
var _upgrade_pulse: float = 0.0
var is_aura_paused: bool = false
var is_overclocked: bool = false
var _resting_scale: Vector2
var _firing_tween: Tween
static var _tier_tex_cache: Dictionary = {}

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
	shot_count = 1
	chain_hits = 0
	shield_mult = 1.0
	splash_slow = bool(params.get("splash_slow", false))
	obstacle_mult = 1.0
	_aura_phase = 0.0
	position = params.get("position", Vector2.ZERO)

	if is_inside_tree():
		_apply_visuals()
	else:
		ready.connect(_apply_visuals, CONNECT_ONE_SHOT)

func _process(delta: float) -> void:
	if is_aura_paused:
		return
	var redraw := false
	if level >= 2 or is_overclocked:
		_aura_phase += delta * ((1.1 if level == 2 else 1.8) * (1.35 if is_overclocked else 1.0))
		redraw = true
	if upgrade_ready:
		_upgrade_pulse += delta * 4.5
		redraw = true
	if redraw:
		queue_redraw()

func _apply_visuals() -> void:
	var tpath := get_tier_texture_path(tower_type, level)
	if not _tier_tex_cache.has(tpath):
		_tier_tex_cache[tpath] = load(tpath)
	turret_sprite.texture = _tier_tex_cache[tpath]
	var visual_size := 47.0 + 12.0 * (level - 1)
	_resting_scale = Vector2.ONE * visual_size / turret_sprite.texture.get_width()
	if _firing_tween and _firing_tween.is_valid():
		_firing_tween.kill()
	turret_sprite.position = Vector2.ZERO
	turret_sprite.scale = _resting_scale
	if base_sprite.texture != null and base_sprite.texture.get_size().x > 0.0:
		var bs := (52.0 if level < 3 else 58.0) / base_sprite.texture.get_size().x
		base_sprite.scale = Vector2(bs, bs)
	base_sprite.modulate = Color.WHITE.lerp(base_color, 0.44)
	queue_redraw()

func tick_cooldown(dt: float) -> void:
	cooldown = maxf(0.0, cooldown - dt)

func can_fire() -> bool:
	return cooldown <= 0.0

func mark_fired(target_pos: Vector2) -> void:
	cooldown = fire_interval
	var motion: Vector3 = FIRING_MOTION[tower_type]
	var aim := (target_pos - global_position).angle() + PI * 0.5
	var power := 1.0 + (level - 1) * 0.22
	if _firing_tween and _firing_tween.is_valid():
		_firing_tween.kill()
	turret_sprite.rotation = aim
	turret_sprite.position = Vector2.DOWN.rotated(aim) * motion.x * power
	var stretch := Vector2(1.0 + motion.y * power * 0.7, 1.0 - motion.y * power)
	if tower_type == "ufo":
		stretch = Vector2.ONE * (1.0 + motion.y * power)
	turret_sprite.scale = _resting_scale * stretch
	_firing_tween = turret_sprite.create_tween().set_parallel(true)
	var finish := minf(motion.z, fire_interval * 0.85)
	_firing_tween.tween_property(turret_sprite, "position", Vector2.ZERO, finish).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_firing_tween.tween_property(turret_sprite, "scale", _resting_scale, finish).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func get_upgrade_cost() -> int:
	var level_step := level - 1
	return roundi(spent_gold * 0.36 + 38.0 + level_step * 38.0)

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
			damage = roundi(damage * 1.28 + 3.0)
			attack_range += 10.0
			fire_interval = maxf(0.18, fire_interval * 0.85)
			projectile_speed += 25.0
			if level == 2:
				crit_chance = minf(0.65, crit_chance + 0.08)
			elif level == 3:
				shot_count = 2
				crit_chance = minf(0.75, crit_chance + 0.12)
		"cannon":
			damage = roundi(damage * 1.38 + 8.0)
			attack_range += 12.0
			fire_interval = maxf(0.72, fire_interval * 0.92)
			projectile_speed += 16.0
			if level == 2:
				splash_radius = maxf(splash_radius + 16.0, 64.0)
				shield_mult = 2.2
			elif level == 3:
				splash_radius = maxf(splash_radius + 18.0, 82.0)
				shield_mult = 2.4
				splash_slow = true
				slow_factor = 0.68
				slow_duration = 1.3
				obstacle_mult = 1.50
		"artillery":
			damage = roundi(damage * 1.42 + 12.0)
			attack_range += 16.0
			fire_interval = maxf(1.10, fire_interval * 0.93)
			projectile_speed += 14.0
			crit_multiplier += 0.20
			if level == 2:
				splash_radius = maxf(splash_radius + 20.0, 82.0)
				shield_mult = 1.8
				obstacle_mult = 1.50
				slow_factor = maxf(0.60, slow_factor - 0.08)
			elif level == 3:
				splash_radius = maxf(splash_radius + 20.0, 102.0)
				shield_mult = 2.2
				obstacle_mult = 1.80
				slow_factor = maxf(0.54, slow_factor - 0.08)
				slow_duration = 1.5
		"frost":
			damage = roundi(damage * 1.22 + 2.0)
			attack_range += 14.0
			fire_interval = maxf(0.50, fire_interval * 0.88)
			slow_factor = maxf(0.32, slow_factor - 0.08)
			slow_duration += 0.45
			projectile_speed += 22.0
			if level == 2:
				splash_radius = 54.0
				splash_slow = true
			elif level == 3:
				splash_radius = 78.0
				splash_slow = true
				shot_count = 2
		"burst":
			damage = roundi(damage * 1.24 + 2.0)
			attack_range += 8.0
			fire_interval = maxf(0.13, fire_interval * 0.86)
			projectile_speed += 22.0
			if level == 2:
				crit_chance = minf(0.75, crit_chance + 0.06)
				crit_multiplier += 0.30
			elif level == 3:
				shot_count = 3
				crit_multiplier += 0.25
		"sniper":
			damage = roundi(damage * 1.38 + 14.0)
			attack_range += 20.0
			fire_interval = maxf(1.05, fire_interval * 0.92)
			projectile_speed += 40.0
			if level == 2:
				crit_chance = minf(0.80, crit_chance + 0.14)
				crit_multiplier += 0.45
			elif level == 3:
				chain_hits = 2
				crit_chance = minf(0.85, crit_chance + 0.14)
				crit_multiplier += 0.50
		"ufo":
			damage = roundi(damage * 1.28 + 8.0)
			attack_range += 15.0
			fire_interval = maxf(0.50, fire_interval * 0.88)
			splash_radius += 16.0
			slow_factor = maxf(0.30, slow_factor - 0.10)
			slow_duration += 0.4
			crit_chance = minf(0.85, crit_chance + 0.06)
			splash_slow = true
			if level == 2:
				chain_hits = 1
			elif level == 3:
				chain_hits = 3
		"mortar":
			damage = roundi(damage * 1.28 + 9.0)
			attack_range += 12.0
			fire_interval = maxf(0.92, fire_interval * 0.92)
			projectile_speed += 14.0
			if level == 2:
				splash_radius = maxf(splash_radius + 16.0, 92.0)
				slow_factor = maxf(0.64, slow_factor - 0.08)
				crit_chance = minf(0.65, crit_chance + 0.05)
			elif level == 3:
				splash_radius = maxf(splash_radius + 20.0, 112.0)
				shot_count = 2
				obstacle_mult = 1.60
		"space_carrier":
			damage = roundi(damage * 1.36 + 14.0)
			attack_range += 16.0
			fire_interval = maxf(0.82, fire_interval * 0.90)
			projectile_speed += 20.0
			crit_chance = minf(0.75, crit_chance + 0.08)
			crit_multiplier += 0.22
			if level == 2:
				splash_radius = maxf(splash_radius + 12.0, 90.0)
				shot_count = 2
			elif level == 3:
				splash_radius = maxf(splash_radius + 16.0, 106.0)
				shot_count = 3
				crit_multiplier += 0.28
	_apply_visuals()
	if turret_sprite != null:
		var base_s := turret_sprite.scale
		turret_sprite.scale = base_s * 1.28
		var tw := turret_sprite.create_tween()
		tw.tween_property(turret_sprite, "scale", base_s, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()

func get_tier_trait_label() -> String:
	match tower_type:
		"rapid":
			return "敏捷连射" if level == 1 else ("暴击提升" if level == 2 else "★ 双连发弹幕")
		"cannon":
			return "范围重炮" if level == 1 else ("破盾2.0x" if level == 2 else "★ 震荡减速/清障")
		"frost":
			return "单体减速" if level == 1 else ("群体冰冻" if level == 2 else "★ 双发极寒风暴")
		"burst":
			return "高速压制" if level == 1 else ("重击暴伤" if level == 2 else "★ 三向扇形散射")
		"sniper":
			return "超远狙击" if level == 1 else ("精密锁敌" if level == 2 else "★ 贯穿连锁激光")
		"mortar":
			return "大域轰炸" if level == 1 else ("燃烧溅射" if level == 2 else "★ 双舰洗地/拆障")
		"artillery":
			return ["范围重击", "扩大溅射·破盾", "★ 攻城震荡"][level - 1]
		"space_carrier":
			return ["舰载轰炸", "广域爆破", "★ 双机强袭"][level - 1]
		"ufo":
			return ["减速脉冲", "广域减速", "★ 跳跃脉冲"][level - 1]
	return ""

func set_selected(selected: bool) -> void:
	is_selected = selected
	queue_redraw()

func set_upgrade_ready(ready_state: bool) -> void:
	if upgrade_ready != ready_state:
		upgrade_ready = ready_state
		if not upgrade_ready:
			_upgrade_pulse = 0.0
		queue_redraw()

func set_overclocked(active: bool) -> void:
	if is_overclocked != active:
		is_overclocked = active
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
	if level == 2:
		draw_arc(Vector2.ZERO, 29.0, _aura_phase, _aura_phase + PI * 1.4, 24, Color("#7cb2b5"), 2.2, true)
	elif level >= 3:
		draw_arc(Vector2.ZERO, 32.0, _aura_phase, _aura_phase + TAU, 36, Color("#d9a650"), 2.3, true)
		for k in range(4):
			var ang := _aura_phase + float(k) * (PI * 0.5)
			var orb_pos := Vector2(cos(ang), sin(ang)) * 32.0
			draw_circle(orb_pos, 3.0, Color("#fff1cc"), true, -1.0, true)
	if is_selected:
		draw_circle(Vector2.ZERO, attack_range, Color(0.28, 0.55, 0.52, 0.10), true, -1.0, true)
		draw_arc(Vector2.ZERO, attack_range, 0.0, TAU, 64, Color(0.25, 0.51, 0.47, 0.76), 2.0, true)
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color("#fff1cc"), 2.5, true)
	if upgrade_ready:
		var pulse := 0.5 + 0.5 * sin(_upgrade_pulse)
		draw_arc(Vector2.ZERO, 26.5, 0.0, TAU, 28, Color(0.45, 0.84, 0.42, 0.42 + pulse * 0.42), 2.2, true)
		var bob := sin(_upgrade_pulse) * 2.5
		var mark := Vector2(21.0, -21.0 + bob)
		draw_circle(mark + Vector2(0.0, 1.8), 9.8, Color(0.14, 0.10, 0.07, 0.32), true, -1.0, true)
		draw_circle(mark, 9.8, Color("#fff7d6"), true, -1.0, true)
		draw_circle(mark, 8.0, Color("#498b44"), true, -1.0, true)
		draw_polyline(PackedVector2Array([mark + Vector2(-4.0, 3.2), mark + Vector2(0.0, -0.6), mark + Vector2(4.0, 3.2)]), Color("#fff7d6"), 2.0, true)
		draw_polyline(PackedVector2Array([mark + Vector2(-4.0, -0.4), mark + Vector2(0.0, -4.2), mark + Vector2(4.0, -0.4)]), Color("#fff7d6"), 2.0, true)
	if is_overclocked:
		draw_arc(Vector2.ZERO, 35.0, -_aura_phase, -_aura_phase + PI * 1.1, 20, Color(0.45, 0.90, 1.0, 0.75), 2.0, true)
