class_name TowerCombatSystem
extends Node2D

signal obstacle_hit(pos: Vector2, damage: float)
signal crit_landed(pos: Vector2, damage: int)

class _ChainBeam extends Node2D:
	var points: PackedVector2Array
	var beam_color: Color
	var _elapsed: float = 0.0
	const DURATION := 0.16

	func _init(pts: PackedVector2Array, col: Color) -> void:
		points = pts
		beam_color = col

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= DURATION:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if points.size() < 2:
			return
		var a := clampf(1.0 - (_elapsed / DURATION), 0.0, 1.0)
		draw_polyline(points, Color(beam_color.r, beam_color.g, beam_color.b, a * 0.85), 4.0, true)
		draw_polyline(points, Color(1.0, 0.96, 0.82, a), 1.6, true)

const BULLET_SCENE := preload("res://scenes/entities/Bullet.tscn")
const HIT_EFFECT_SCENE := preload("res://scenes/entities/HitEffect.tscn")

@export var bullet_layer: Node2D
@export var effect_layer: Node2D
@export var path_manager: PathManager
@export var build_spot_manager: BuildSpotManager

var bonus_crit_chance: float = 0.0
var bullets: Array[Bullet] = []
var priority_enemy: Enemy = null

func set_priority_enemy(enemy: Enemy) -> void:
	if is_instance_valid(priority_enemy):
		priority_enemy.set_priority_target(false)
	priority_enemy = enemy if (is_instance_valid(enemy) and not enemy.is_dead) else null
	if priority_enemy != null:
		priority_enemy.set_priority_target(true)

func tick(towers: Array[Tower], enemies: Array[Enemy], dt: float) -> void:
	if priority_enemy != null and (not is_instance_valid(priority_enemy) or priority_enemy.is_dead):
		set_priority_enemy(null)
	_fire_bullets(towers, enemies, dt)
	_move_bullets(dt, enemies)

func reset() -> void:
	set_priority_enemy(null)
	for bullet in bullets:
		if is_instance_valid(bullet):
			bullet.queue_free()
	bullets.clear()

func _fire_bullets(towers: Array[Tower], enemies: Array[Enemy], dt: float) -> void:
	if bullet_layer == null:
		return
	for tower in towers:
		if not is_instance_valid(tower):
			continue
		tower.tick_cooldown(dt)
		if not tower.can_fire():
			continue
		if build_spot_manager != null:
			var obs := build_spot_manager.get_target_obstacle()
			if not obs.is_empty():
				var obs_pos: Vector2 = obs["position"]
				if tower.position.distance_squared_to(obs_pos) <= tower.attack_range * tower.attack_range:
					var bullet: Bullet = BULLET_SCENE.instantiate()
					bullet_layer.add_child(bullet)
					var aim := obs_pos - tower.position
					var launch := _get_launch_position(tower, aim)
					bullet.rotation = aim.angle()
					bullet.setup({
						"position": launch,
						"obstacle_pos": obs_pos,
						"is_obstacle_shot": true,
						"speed": tower.projectile_speed,
						"damage": tower.damage,
						"source_tower_type": tower.tower_type,
						"obstacle_mult": tower.obstacle_mult,
						"tier_level": tower.level,
					})
					bullets.append(bullet)
					tower.mark_fired(tower.get_parent().to_global(obs_pos) if tower.get_parent() != null else obs_pos)
					_spawn_muzzle_flash(launch, tower)
					continue

		var targets := _pick_targets(tower, enemies, tower.shot_count)
		if not targets.is_empty():
			for t_idx in range(targets.size()):
				var target: Enemy = targets[t_idx]
				var bullet: Bullet = BULLET_SCENE.instantiate()
				bullet_layer.add_child(bullet)
				var aim := target.position - tower.position
				var dir := aim.normalized()
				var spread := (float(t_idx) - float(targets.size() - 1) * 0.5) * 6.0
				var launch := _get_launch_position(tower, aim)
				bullet.rotation = dir.angle()
				bullet.setup({
					"position": launch + dir.orthogonal() * spread,
					"target": target,
					"speed": tower.projectile_speed,
					"damage": tower.damage,
					"source_tower_type": tower.tower_type,
					"splash_radius": tower.splash_radius,
					"slow_factor": tower.slow_factor,
					"slow_duration": tower.slow_duration,
					"crit_chance": tower.crit_chance,
					"crit_multiplier": tower.crit_multiplier,
					"shield_mult": tower.shield_mult,
					"splash_slow": tower.splash_slow,
					"chain_hits": tower.chain_hits,
					"obstacle_mult": tower.obstacle_mult,
					"tier_level": tower.level,
				})
				bullets.append(bullet)
			tower.mark_fired(targets[0].global_position)
			_spawn_muzzle_flash(_get_launch_position(tower, targets[0].position - tower.position), tower)

func _move_bullets(dt: float, enemies: Array[Enemy]) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var bullet := bullets[i]
		if not is_instance_valid(bullet):
			bullets.remove_at(i)
			continue
		if bullet.is_obstacle_shot:
			var diff_obs := bullet.obstacle_pos - bullet.position
			var dist_obs := diff_obs.length()
			var step_obs := bullet.speed * dt
			if dist_obs <= step_obs:
				_spawn_hit_effect(bullet.obstacle_pos, bullet._trail_color, 14.0 + bullet.tier_level * 5.0)
				AudioManager.play_sfx("hit")
				obstacle_hit.emit(bullet.obstacle_pos, float(bullet.damage) * bullet.obstacle_mult)
				bullet.queue_free()
				bullets.remove_at(i)
				continue
			var dir_obs := diff_obs.normalized()
			bullet.position += dir_obs * step_obs
			bullet.rotation = dir_obs.angle()
			continue

		var target := bullet.target
		if target == null or not is_instance_valid(target) or target.is_dead:
			bullet.queue_free()
			bullets.remove_at(i)
			continue

		var diff := target.position - bullet.position
		var distance := diff.length()
		var step := bullet.speed * dt

		if distance <= step:
			var final_dmg := bullet.damage
			var is_crit := randf() < minf(0.85, bullet.crit_chance + bonus_crit_chance)
			if is_crit:
				final_dmg = roundi(float(final_dmg) * bullet.crit_multiplier)
			var impact_damage := final_dmg
			if target.shield_hp > 0.0:
				impact_damage = roundi(float(final_dmg) * bullet.shield_mult)
			target.apply_damage(impact_damage)
			_spawn_hit_effect(target.position, bullet._trail_color, maxf(14.0 + bullet.tier_level * 5.0, bullet.splash_radius))
			if is_crit:
				crit_landed.emit(target.position, impact_damage)
				_spawn_critical_flash(target.position, bullet.tier_level)
				AudioManager.play_sfx("crit")
			else:
				AudioManager.play_sfx("hit")
			if bullet.slow_factor < 1.0:
				target.apply_slow(bullet.slow_factor, bullet.slow_duration)
			if bullet.splash_radius > 0.0:
				_apply_splash_damage(target, enemies, bullet.splash_radius, roundi(final_dmg * 0.45), bullet.splash_slow, bullet.slow_factor, bullet.slow_duration)
			if bullet.chain_hits > 0:
				_apply_chain_laser(target, enemies, bullet.chain_hits, roundi(final_dmg * 0.6))
			bullet.queue_free()
			bullets.remove_at(i)
			continue

		var dir := diff.normalized()
		bullet.position += dir * step
		bullet.rotation = dir.angle()

func _is_better_target(a: Enemy, b: Enemy, mode: String) -> bool:
	match mode:
		"lowest_hp":
			return a.hp < b.hp
		"highest_hp":
			return a.hp > b.hp
		_:
			if a.waypoint_index != b.waypoint_index:
				return a.waypoint_index > b.waypoint_index
			if path_manager != null:
				var wp: Variant = path_manager.get_waypoint(a.waypoint_index)
				if wp != null:
					var wp_vec: Vector2 = wp
					return a.position.distance_squared_to(wp_vec) < b.position.distance_squared_to(wp_vec)
			return a.position.x > b.position.x

func _pick_targets(tower: Tower, enemies: Array[Enemy], max_count: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var range_sq := tower.attack_range * tower.attack_range
	if is_instance_valid(priority_enemy) and not priority_enemy.is_dead and tower.position.distance_squared_to(priority_enemy.position) <= range_sq:
		if max_count <= 1:
			out.append(priority_enemy)
			return out
	var candidates: Array[Enemy] = []
	var best_single: Enemy = null
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead and tower.position.distance_squared_to(enemy.position) <= range_sq:
			if max_count <= 1:
				if best_single == null or _is_better_target(enemy, best_single, tower.target_mode):
					best_single = enemy
			else:
				candidates.append(enemy)
	if max_count <= 1:
		if best_single != null:
			out.append(best_single)
		return out
	if candidates.is_empty():
		return out
	candidates.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return _is_better_target(a, b, tower.target_mode)
	)
	if is_instance_valid(priority_enemy) and not priority_enemy.is_dead:
		var p_idx := candidates.find(priority_enemy)
		if p_idx > 0:
			candidates.remove_at(p_idx)
			candidates.push_front(priority_enemy)
	for i in range(maxi(1, max_count)):
		out.append(candidates[i % candidates.size()])
	return out

func _apply_splash_damage(primary: Enemy, enemies: Array[Enemy], radius: float, splash_damage: int, do_slow: bool = false, slow_f: float = 1.0, slow_d: float = 0.0) -> void:
	var radius_sq := radius * radius
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy == primary or enemy.is_dead:
			continue
		if primary.position.distance_squared_to(enemy.position) <= radius_sq:
			enemy.apply_damage(splash_damage)
			if do_slow and slow_f < 1.0:
				enemy.apply_slow(slow_f, slow_d)

func _apply_chain_laser(primary: Enemy, enemies: Array[Enemy], max_bounces: int, chain_dmg: int) -> void:
	var last_pos := primary.position
	var hit_list: Array[Enemy] = [primary]
	var beam_pts := PackedVector2Array([last_pos])
	var max_dist_sq := 155.0 * 155.0
	for _b in range(max_bounces):
		var best: Enemy = null
		var best_sq := max_dist_sq
		for e in enemies:
			if not is_instance_valid(e) or e.is_dead or (e in hit_list):
				continue
			var dsq := last_pos.distance_squared_to(e.position)
			if dsq <= best_sq:
				best_sq = dsq
				best = e
		if best == null:
			break
		best.apply_damage(chain_dmg)
		_spawn_hit_effect(best.position, Color("#b69ab6"), 23.0)
		beam_pts.append(best.position)
		hit_list.append(best)
		last_pos = best.position
	if beam_pts.size() >= 2 and effect_layer != null and bool(SaveService.data.get("vfx_enabled", true)):
		effect_layer.add_child(_ChainBeam.new(beam_pts, Color("#b69ab6")))

func _spawn_hit_effect(pos: Vector2, color: Color, ring_radius: float) -> void:
	if effect_layer == null or not bool(SaveService.data.get("vfx_enabled", true)):
		return
	var fx: HitEffect = HIT_EFFECT_SCENE.instantiate()
	fx.position = pos
	effect_layer.add_child(fx)
	fx.setup(color, ring_radius)

func _get_launch_position(tower: Tower, aim: Vector2) -> Vector2:
	var offset := 0.0 if tower.tower_type == "ufo" else 17.0 + tower.level * 3.0
	return tower.position + aim.limit_length(minf(offset, aim.length() * 0.5))

func _spawn_muzzle_flash(launch: Vector2, tower: Tower) -> void:
	if effect_layer == null or not bool(SaveService.data.get("vfx_enabled", true)):
		return
	var cfg := ConfigService.get_tower_config(tower.tower_type)
	var vfx := VfxBurst.new()
	vfx.position = launch
	vfx.setup(cfg["color"], 9.0 + tower.level * 3.0, tower.level + 2, 0.12)
	effect_layer.add_child(vfx)

func _spawn_critical_flash(pos: Vector2, tier: int) -> void:
	if effect_layer == null or not bool(SaveService.data.get("vfx_enabled", true)):
		return
	var vfx := VfxBurst.new()
	vfx.position = pos
	vfx.setup(Color("#e4a94f"), 28.0 + tier * 5.0, 9, 0.38, true)
	effect_layer.add_child(vfx)
