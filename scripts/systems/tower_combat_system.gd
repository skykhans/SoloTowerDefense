class_name TowerCombatSystem
extends Node2D

signal obstacle_hit(pos: Vector2, damage: float)
signal crit_landed(pos: Vector2, damage: int)

const BULLET_SCENE := preload("res://scenes/entities/Bullet.tscn")
const HIT_EFFECT_SCENE := preload("res://scenes/entities/HitEffect.tscn")

@export var bullet_layer: Node2D
@export var effect_layer: Node2D
@export var path_manager: PathManager
@export var build_spot_manager: BuildSpotManager

var bonus_crit_chance: float = 0.0
var bullets: Array[Bullet] = []

func tick(towers: Array[Tower], enemies: Array[Enemy], dt: float) -> void:
	_fire_bullets(towers, enemies, dt)
	_move_bullets(dt, enemies)

func reset() -> void:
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
		var targets := _pick_targets(tower, enemies, tower.shot_count)
		if not targets.is_empty():
			for t_idx in range(targets.size()):
				var target: Enemy = targets[t_idx]
				var bullet: Bullet = BULLET_SCENE.instantiate()
				bullet_layer.add_child(bullet)
				var spread_off := Vector2((float(t_idx) - float(targets.size() - 1) * 0.5) * 6.0, 0.0)
				bullet.setup({
					"position": tower.position + spread_off,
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
			_spawn_muzzle_flash(tower.position, (targets[0].position - tower.position).normalized(), tower.tower_type)
			continue

		if build_spot_manager != null:
			var obs := build_spot_manager.get_target_obstacle()
			if not obs.is_empty():
				var obs_pos: Vector2 = obs["position"]
				if tower.position.distance_squared_to(obs_pos) <= tower.attack_range * tower.attack_range:
					var bullet: Bullet = BULLET_SCENE.instantiate()
					bullet_layer.add_child(bullet)
					bullet.setup({
						"position": tower.position,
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
				_spawn_hit_effect(bullet.obstacle_pos)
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
				final_dmg = roundi(float(bullet.damage) * bullet.crit_multiplier)
				crit_landed.emit(target.position, final_dmg)
			if target.shield_hp > 0.0 and bullet.shield_mult > 1.0:
				target.apply_damage(roundi(float(final_dmg) * bullet.shield_mult))
			else:
				target.apply_damage(final_dmg)
			var cfg := ConfigService.get_tower_config(bullet.source_tower_type)
			var fx_col: Color = Color(1.0, 0.88, 0.25) if is_crit else cfg.get("color", Color(1.0, 0.85, 0.45))
			_spawn_hit_effect(target.position, fx_col, maxf(24.0 if is_crit else 18.0, bullet.splash_radius))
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

func _pick_targets(tower: Tower, enemies: Array[Enemy], max_count: int) -> Array[Enemy]:
	var candidates: Array[Enemy] = []
	var range_sq := tower.attack_range * tower.attack_range
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead and tower.position.distance_squared_to(enemy.position) <= range_sq:
			candidates.append(enemy)
	if candidates.is_empty():
		return []
	candidates.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		match tower.target_mode:
			"lowest_hp":
				return a.hp < b.hp
			"highest_hp":
				return a.hp > b.hp
			_:
				if a.waypoint_index != b.waypoint_index:
					return a.waypoint_index > b.waypoint_index
				return a.position.x > b.position.x
	)
	var out: Array[Enemy] = []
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
		_spawn_hit_effect(best.position, Color(0.88, 0.52, 1.0), 22.0)
		hit_list.append(best)
		last_pos = best.position

func _spawn_hit_effect(pos: Vector2, color: Color = Color(1.0, 0.85, 0.45), ring_radius: float = 18.0) -> void:
	if effect_layer == null:
		return
	var fx: HitEffect = HIT_EFFECT_SCENE.instantiate()
	fx.position = pos
	effect_layer.add_child(fx)
	fx.setup(color, ring_radius)

func _spawn_muzzle_flash(tower_pos: Vector2, dir: Vector2, tower_type: String) -> void:
	if effect_layer == null:
		return
	var cfg := ConfigService.get_tower_config(tower_type)
	var vfx := VfxBurst.new()
	vfx.position = tower_pos + dir * 20.0
	vfx.setup(cfg.get("color", Color(1.0, 0.9, 0.5)), 12.0, 4, 0.12)
	effect_layer.add_child(vfx)
