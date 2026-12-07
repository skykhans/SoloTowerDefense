class_name TowerCombatSystem
extends Node2D

signal obstacle_hit(pos: Vector2, damage: float)

const BULLET_SCENE := preload("res://scenes/entities/Bullet.tscn")
const HIT_EFFECT_SCENE := preload("res://scenes/entities/HitEffect.tscn")

@export var bullet_layer: Node2D
@export var effect_layer: Node2D
@export var path_manager: PathManager
@export var build_spot_manager: BuildSpotManager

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
		var target := _pick_target(tower, enemies)
		if target != null:
			var bullet: Bullet = BULLET_SCENE.instantiate()
			bullet_layer.add_child(bullet)
			bullet.setup({
				"position": tower.position,
				"target": target,
				"speed": tower.projectile_speed,
				"damage": tower.damage,
				"source_tower_type": tower.tower_type,
				"splash_radius": tower.splash_radius,
				"slow_factor": tower.slow_factor,
				"slow_duration": tower.slow_duration,
			})
			bullets.append(bullet)
			tower.mark_fired(target.global_position)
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
				obstacle_hit.emit(bullet.obstacle_pos, float(bullet.damage))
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
			target.apply_damage(bullet.damage)
			_spawn_hit_effect(target.position)
			AudioManager.play_sfx("hit")
			if bullet.slow_factor < 1.0:
				target.apply_slow(bullet.slow_factor, bullet.slow_duration)
			if bullet.splash_radius > 0.0:
				_apply_splash_damage(target, enemies, bullet.splash_radius, roundi(bullet.damage * 0.45))
			bullet.queue_free()
			bullets.remove_at(i)
			continue

		var dir := diff.normalized()
		bullet.position += dir * step
		bullet.rotation = dir.angle()

func _pick_target(tower: Tower, enemies: Array[Enemy]) -> Enemy:
	var best_target: Enemy = null
	var best_wp := -1
	var best_dist_sq := INF
	var best_hp := INF if tower.target_mode == "lowest_hp" else -1.0
	var range_sq := tower.attack_range * tower.attack_range
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		if tower.position.distance_squared_to(enemy.position) > range_sq:
			continue
		match tower.target_mode:
			"lowest_hp":
				if enemy.hp < best_hp:
					best_hp = enemy.hp
					best_target = enemy
			"highest_hp":
				if enemy.hp > best_hp:
					best_hp = enemy.hp
					best_target = enemy
			_:
				var wp_dist_sq := INF
				if path_manager != null:
					var next_wp: Variant = path_manager.get_waypoint(enemy.waypoint_index)
					if next_wp != null:
						wp_dist_sq = enemy.position.distance_squared_to(next_wp)
				if enemy.waypoint_index > best_wp or (enemy.waypoint_index == best_wp and wp_dist_sq < best_dist_sq):
					best_wp = enemy.waypoint_index
					best_dist_sq = wp_dist_sq
					best_target = enemy
	return best_target

func _apply_splash_damage(primary: Enemy, enemies: Array[Enemy], radius: float, splash_damage: int) -> void:
	var radius_sq := radius * radius
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy == primary or enemy.is_dead:
			continue
		if primary.position.distance_squared_to(enemy.position) <= radius_sq:
			enemy.apply_damage(splash_damage)

func _spawn_hit_effect(pos: Vector2) -> void:
	if effect_layer == null:
		return
	var fx: HitEffect = HIT_EFFECT_SCENE.instantiate()
	fx.position = pos
	effect_layer.add_child(fx)
