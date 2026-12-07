class_name GameManager
extends Node2D

signal state_changed
signal tower_selected(tower: Tower)

const INITIAL_AUTO_WAVE_DELAY := 5.0
const BETWEEN_WAVE_AUTO_DELAY := 2.2
const TOWER_CLICK_RADIUS := 30.0

const ENEMY_SCENE := preload("res://scenes/entities/Enemy.tscn")
const TOWER_SCENE := preload("res://scenes/entities/Tower.tscn")

@export var path_manager: PathManager
@export var build_spot_manager: BuildSpotManager
@export var tower_combat_system: TowerCombatSystem
@export var enemy_layer: Node2D
@export var tower_layer: Node2D

var current_level_id: int = 1
var lives: int = 20
var gold: int = 120
var wave: int = 1
var kills: int = 0
var best_wave: int = 1
var is_paused: bool = false
var speed_multiplier: float = 1.0
var is_game_over: bool = false
var is_victory: bool = false
var phase: String = "idle" # idle, spawning, resolving, game_over
var pending_enemies: int = 0
var selected_build_tower_type: String = ""
var selected_tower: Tower = null
var auto_wave_delay_remaining: float = 0.0
var tutorial_step: String = "build"

var enemies: Array[Enemy] = []
var towers: Array[Tower] = []
var _tower_counter: int = 0
var _wave_spawn_system := WaveSpawnSystem.new()

func _ready() -> void:
	if build_spot_manager != null:
		build_spot_manager.path_manager = path_manager
	if tower_combat_system != null:
		tower_combat_system.build_spot_manager = build_spot_manager
		tower_combat_system.obstacle_hit.connect(_on_obstacle_hit)
	reset_battle()

func reset_battle() -> void:
	_wave_spawn_system.stop()
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	for tower in towers:
		if is_instance_valid(tower):
			tower.queue_free()
	enemies.clear()
	towers.clear()
	if tower_combat_system != null:
		tower_combat_system.reset()

	current_level_id = int(SaveService.data.get("selected_level", 1))
	best_wave = int(SaveService.data.get("best_wave", 1))
	var level := ConfigService.get_level_config(current_level_id)
	lives = int(level["starting_lives"])
	gold = int(level["starting_gold"])
	wave = int(level["wave_start"])
	kills = 0
	is_paused = false
	speed_multiplier = 1.0
	is_game_over = false
	is_victory = false
	phase = "idle"
	pending_enemies = 0
	selected_build_tower_type = ""
	selected_tower = null
	_tower_counter = 0
	tutorial_step = "complete" if SaveService.data.get("tutorial_completed", false) else "build"

	if path_manager != null:
		path_manager.load_path(str(level.get("path_id", "path-1")))
	if build_spot_manager != null:
		build_spot_manager.load_level(current_level_id)
		build_spot_manager.set_preview(false)

	_schedule_auto_wave_start(INITIAL_AUTO_WAVE_DELAY)
	tower_selected.emit(null)
	state_changed.emit()

func _process(delta: float) -> void:
	if is_paused or is_game_over:
		return

	var sim_delta := delta * speed_multiplier

	for tower in towers:
		if is_instance_valid(tower):
			tower.set_upgrade_ready(tower.can_upgrade() and gold >= tower.get_upgrade_cost())

	if phase == "idle" and auto_wave_delay_remaining > 0.0:
		auto_wave_delay_remaining = maxf(0.0, auto_wave_delay_remaining - sim_delta)
		state_changed.emit()
		if auto_wave_delay_remaining == 0.0:
			start_wave()

	if phase == "spawning":
		var spawned_types := _wave_spawn_system.tick(sim_delta)
		for enemy_type in spawned_types:
			_spawn_enemy(enemy_type)
			pending_enemies = maxi(0, pending_enemies - 1)
		if pending_enemies == 0:
			phase = "resolving"
		state_changed.emit()

	_move_enemies(sim_delta)
	_apply_enemy_support(sim_delta)
	if tower_combat_system != null:
		tower_combat_system.tick(towers, enemies, sim_delta)
	_cleanup_dead_enemies()

	if phase == "resolving" and enemies.is_empty():
		var level := ConfigService.get_level_config(current_level_id)
		if wave >= int(level["target_wave"]):
			_finish_battle(true)
			return
		_record_wave_clear()
		_wave_spawn_system.stop()
		_schedule_auto_wave_start(BETWEEN_WAVE_AUTO_DELAY)
		state_changed.emit()

func start_wave() -> void:
	if phase != "idle" or is_paused or is_game_over:
		return
	auto_wave_delay_remaining = 0.0
	selected_build_tower_type = ""
	if build_spot_manager != null:
		build_spot_manager.set_preview(false)
	var wave_def := ConfigService.create_wave_definition(wave)
	pending_enemies = int(wave_def["total_count"])
	phase = "spawning"
	if tutorial_step == "start_wave":
		tutorial_step = "upgrade"
	_wave_spawn_system.start_wave(wave_def)
	state_changed.emit()

func select_build_tower_type(type_id: String) -> void:
	if selected_build_tower_type == type_id:
		selected_build_tower_type = ""
	else:
		selected_build_tower_type = type_id
		select_tower(null)
	if build_spot_manager != null and selected_build_tower_type.is_empty():
		build_spot_manager.set_preview(false)
	state_changed.emit()

func handle_map_hover(local_pos: Vector2) -> void:
	if build_spot_manager == null:
		return
	if selected_build_tower_type.is_empty():
		build_spot_manager.set_preview(false)
		return
	var cfg := ConfigService.get_tower_config(selected_build_tower_type)
	var valid := can_build_at(local_pos) and gold >= int(cfg["cost"])
	build_spot_manager.set_preview(true, local_pos, valid, float(cfg["range"]))

func handle_map_click(local_pos: Vector2) -> void:
	if is_game_over:
		return
	var clicked_tower := _find_tower_at(local_pos)
	if clicked_tower != null:
		if selected_tower == clicked_tower and clicked_tower.can_upgrade() and gold >= clicked_tower.get_upgrade_cost():
			upgrade_selected_tower()
		else:
			select_tower(clicked_tower)
		return

	if selected_build_tower_type.is_empty() and build_spot_manager != null:
		var obs_idx := build_spot_manager.find_obstacle_at(local_pos)
		if obs_idx >= 0:
			build_spot_manager.set_target_obstacle(obs_idx)
			select_tower(null)
			return

	if not selected_build_tower_type.is_empty():
		create_tower(selected_build_tower_type, local_pos)
		return

	select_tower(null)

func can_build_at(pos: Vector2) -> bool:
	if build_spot_manager == null:
		return false
	var occupied: Array[Vector2] = []
	for tower in towers:
		if is_instance_valid(tower):
			occupied.append(tower.position)
	return build_spot_manager.can_build_at(pos, occupied)

func create_tower(type_id: String, pos: Vector2) -> Tower:
	if tower_layer == null:
		return null
	var level := ConfigService.get_level_config(current_level_id)
	if not (type_id in level.get("available_tower_types", [])):
		return null
	if not can_build_at(pos):
		return null
	var cfg := ConfigService.get_tower_config(type_id)
	var cost := int(cfg["cost"])
	if gold < cost:
		return null

	gold -= cost
	var tower: Tower = TOWER_SCENE.instantiate()
	tower_layer.add_child(tower)
	_tower_counter += 1
	tower.setup({
		"tower_id": "tower-%d" % _tower_counter,
		"tower_type": type_id,
		"position": pos,
		"range": cfg["range"],
		"damage": cfg["damage"],
		"fire_interval": cfg["fire_interval"],
		"projectile_speed": cfg["projectile_speed"],
		"splash_radius": cfg["splash_radius"],
		"slow_factor": cfg["slow_factor"],
		"slow_duration": cfg["slow_duration"],
		"spent_gold": cost,
	})
	towers.append(tower)
	AudioManager.play_sfx("build")
	if tutorial_step == "build":
		tutorial_step = "start_wave"
	selected_build_tower_type = ""
	if build_spot_manager != null:
		build_spot_manager.set_preview(false)
	select_tower(tower)
	state_changed.emit()
	return tower

func select_tower(tower: Tower) -> void:
	if selected_tower != null and is_instance_valid(selected_tower):
		selected_tower.set_selected(false)
	selected_tower = tower
	if selected_tower != null and is_instance_valid(selected_tower):
		selected_tower.set_selected(true)
	tower_selected.emit(selected_tower)
	state_changed.emit()

func upgrade_selected_tower() -> bool:
	if selected_tower == null or not is_instance_valid(selected_tower):
		return false
	if not selected_tower.can_upgrade():
		return false
	var cost := selected_tower.get_upgrade_cost()
	if gold < cost:
		return false
	gold -= cost
	selected_tower.upgrade(cost)
	AudioManager.play_sfx("upgrade")
	if tutorial_step == "upgrade":
		tutorial_step = "complete"
		SaveService.data["tutorial_completed"] = true
		SaveService.save_data()
	tower_selected.emit(selected_tower)
	state_changed.emit()
	return true

func sell_selected_tower() -> void:
	if selected_tower == null or not is_instance_valid(selected_tower):
		return
	var refund := selected_tower.get_sell_value()
	gold += refund
	towers.erase(selected_tower)
	selected_tower.queue_free()
	select_tower(null)
	state_changed.emit()

func toggle_pause() -> void:
	if is_game_over:
		return
	is_paused = not is_paused
	state_changed.emit()

func toggle_speed() -> void:
	if speed_multiplier < 1.5:
		speed_multiplier = 2.0
	elif speed_multiplier < 2.5:
		speed_multiplier = 3.0
	else:
		speed_multiplier = 1.0
	state_changed.emit()

func cycle_selected_tower_target_mode() -> void:
	if selected_tower != null and is_instance_valid(selected_tower):
		selected_tower.cycle_target_mode()
		tower_selected.emit(selected_tower)

func _on_obstacle_hit(obs_pos: Vector2, amount: float) -> void:
	if build_spot_manager == null:
		return
	var res := build_spot_manager.damage_obstacle_at(obs_pos, amount)
	if res.get("destroyed", false):
		var reward := int(res.get("reward", 30))
		gold += reward
		AudioManager.play_sfx("enemy_death")
		_spawn_gold_popup(res["position"], reward)
		if res.get("all_cleared", false):
			gold += 100
			_spawn_gold_popup(res["position"] + Vector2(0.0, -20.0), 100)
		state_changed.emit()

func _find_tower_at(pos: Vector2) -> Tower:
	var click_sq := TOWER_CLICK_RADIUS * TOWER_CLICK_RADIUS
	for tower in towers:
		if is_instance_valid(tower) and tower.position.distance_squared_to(pos) <= click_sq:
			return tower
	return null

func _schedule_auto_wave_start(delay_seconds: float) -> void:
	if is_game_over:
		auto_wave_delay_remaining = 0.0
		return
	auto_wave_delay_remaining = maxf(0.0, delay_seconds) if phase == "idle" else 0.0

func _spawn_enemy(type_id: String, pos_override: Variant = null, wp_override: int = 1, reward_scale: float = 1.0) -> void:
	if enemy_layer == null or path_manager == null:
		return
	var cfg := ConfigService.get_enemy_config(type_id)
	var hp_base := 42.0 + wave * 14.0 + pow(float(wave), 1.35) * 3.5
	var speed_base := 52.0 + wave * 4.5
	var hp := roundi(hp_base * float(cfg["hp_factor"]))
	var shield_hp := roundi(hp * float(cfg.get("shield_factor", 0.0))) if cfg.has("shield_factor") else 0
	var heal_amount := maxi(1, roundi(hp * float(cfg.get("heal_factor", 0.0)))) if cfg.has("heal_factor") else 0
	var reward := maxi(1, roundi((12 + floori(wave * 1.8) + int(cfg["reward_bonus"])) * reward_scale))

	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy_layer.add_child(enemy)
	enemy.setup({
		"enemy_type": type_id,
		"hp": hp,
		"speed": speed_base * float(cfg["speed_factor"]),
		"reward": reward,
		"life_damage": int(cfg["life_damage"]),
		"shield_hp": shield_hp,
		"split_into": str(cfg.get("split_into", "")),
		"split_count": int(cfg.get("split_count", 0)),
		"heal_amount": heal_amount,
		"heal_radius": float(cfg.get("heal_radius", 0.0)),
		"heal_interval": float(cfg.get("heal_interval", 0.0)),
		"waypoint_index": wp_override,
		"position": pos_override if pos_override != null else path_manager.get_spawn_point(),
	})
	enemies.append(enemy)

func _move_enemies(dt: float) -> void:
	if path_manager == null:
		return
	var reached: Array[Enemy] = []
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var slowed_time := minf(dt, enemy.slow_timer)
		var remaining_dist := enemy.get_current_speed() * slowed_time + enemy.base_speed * (dt - slowed_time)
		enemy.tick_slow(dt)

		var pos := enemy.position
		var target: Variant = path_manager.get_waypoint(enemy.waypoint_index)
		while target != null:
			var target_vec: Vector2 = target
			var diff := target_vec - pos
			var dist := diff.length()
			if dist > remaining_dist:
				pos += diff.normalized() * remaining_dist
				break
			pos = target_vec
			remaining_dist -= dist
			enemy.waypoint_index += 1
			target = path_manager.get_waypoint(enemy.waypoint_index)

		enemy.position = pos
		if target == null:
			reached.append(enemy)

	for enemy in reached:
		lives = maxi(0, lives - enemy.life_damage)
		enemies.erase(enemy)
		enemy.queue_free()
		state_changed.emit()
		if lives == 0:
			_finish_battle(false)
			return

func _apply_enemy_support(dt: float) -> void:
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		enemy.tick_support(dt)
		if not enemy.can_trigger_heal():
			continue
		var heal_rad_sq := enemy.heal_radius * enemy.heal_radius
		for ally in enemies:
			if ally == enemy or not is_instance_valid(ally) or ally.is_dead or ally.hp >= ally.max_hp:
				continue
			if enemy.position.distance_squared_to(ally.position) <= heal_rad_sq:
				ally.receive_heal(enemy.heal_amount)
		enemy.reset_heal_timer()

func _cleanup_dead_enemies() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if not is_instance_valid(enemy):
			enemies.remove_at(i)
			continue
		if not enemy.is_dead:
			continue
		var split_info := enemy.consume_split()
		gold += enemy.reward
		kills += 1
		AudioManager.play_sfx("enemy_death")
		_spawn_gold_popup(enemy.position, enemy.reward)
		if not split_info.is_empty():
			var count := int(split_info["count"])
			var split_type := str(split_info["enemy_type"])
			for idx in range(count):
				var offset_x := (idx - (count - 1) * 0.5) * 18.0
				_spawn_enemy(split_type, enemy.position + Vector2(offset_x, 0.0), enemy.waypoint_index, 0.55)
		enemies.remove_at(i)
		enemy.queue_free()
		state_changed.emit()

func _spawn_gold_popup(pos: Vector2, amount: int) -> void:
	if enemy_layer == null:
		return
	var lbl := Label.new()
	lbl.text = "+%dg" % amount
	lbl.position = pos + Vector2(-18.0, -24.0)
	lbl.modulate = Color(1.0, 0.88, 0.32, 1.0)
	lbl.add_theme_font_size_override("font_size", 13)
	enemy_layer.add_child(lbl)
	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", lbl.position.y - 24.0, 0.55).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tween.chain().tween_callback(lbl.queue_free)

func _record_wave_clear() -> void:
	if wave > best_wave:
		best_wave = wave
		SaveService.data["best_wave"] = best_wave
		SaveService.save_data()
	wave += 1
	phase = "idle"

func _finish_battle(victory: bool) -> void:
	if is_game_over:
		return
	is_victory = victory
	is_game_over = true
	phase = "game_over"
	auto_wave_delay_remaining = 0.0
	_wave_spawn_system.stop()

	var level := ConfigService.get_level_config(current_level_id)
	var save := SaveService.data
	save["best_wave"] = maxi(int(save.get("best_wave", 1)), wave)
	save["selected_level"] = current_level_id
	if victory:
		save["tutorial_completed"] = true

	var stars := 0
	var awarded_coins := 0
	var first_clear_reward := 0
	var unlocked_level_id := 0
	var next_level_id := 0

	if victory:
		AudioManager.play_sfx("victory")
		var progress_map: Dictionary = save.get("level_progress", {})
		var prev: Dictionary = progress_map.get(str(current_level_id), {})
		var starting_lives := int(level["starting_lives"])
		stars = 3 if lives >= starting_lives else (2 if lives >= ceili(starting_lives * 0.6) else 1)
		var already_claimed: bool = prev.get("cleared", false) or prev.get("first_clear_claimed", false)
		first_clear_reward = 0 if already_claimed else int(level["first_clear_coin_reward"])
		awarded_coins = 50 + wave * 10 + first_clear_reward
		save["coins"] = int(save.get("coins", 0)) + awarded_coins
		progress_map[str(current_level_id)] = {
			"best_stars": maxi(int(prev.get("best_stars", 0)), stars),
			"cleared": true,
			"first_clear_claimed": true,
		}
		save["level_progress"] = progress_map

		var next_lvl_num := current_level_id + 1
		if next_lvl_num <= ConfigService.get_all_levels().size():
			next_level_id = next_lvl_num
			var unlocked: Array = save.get("unlocked_levels", [1])
			if not (next_level_id in unlocked):
				unlocked.append(next_level_id)
				save["unlocked_levels"] = unlocked
				unlocked_level_id = next_level_id
	else:
		AudioManager.play_sfx("failure")

	SaveService.save_data()
	GameSession.set_result({
		"result": "victory" if victory else "failure",
		"level_id": current_level_id,
		"reached_wave": wave,
		"kills": kills,
		"best_wave": int(save["best_wave"]),
		"stars": stars,
		"awarded_coins": awarded_coins,
		"first_clear_reward": first_clear_reward,
		"unlocked_level_id": unlocked_level_id,
		"next_level_id": next_level_id,
	})
	get_tree().change_scene_to_file("res://scenes/ResultScene.tscn")
