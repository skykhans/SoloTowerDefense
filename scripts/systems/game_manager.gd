class_name GameManager
extends Node2D

signal state_changed
signal tower_selected(tower: Tower)
signal quick_build_requested(local_pos: Vector2)
signal banner_requested(message: String, duration: float)

const INITIAL_AUTO_WAVE_DELAY := 5.0
const BETWEEN_WAVE_AUTO_DELAY := 2.2
const TOWER_CLICK_RADIUS := 30.0
const ITEM_COOLDOWNS := {"bomb": 10.0, "freeze": 12.0, "shield": 14.0, "heal": 16.0}
const OVERCLOCK_DURATION := 5.0

const ENEMY_SCENE := preload("res://scenes/entities/Enemy.tscn")
const TOWER_SCENE := preload("res://scenes/entities/Tower.tscn")

@export var path_manager: PathManager
@export var build_spot_manager: BuildSpotManager
@export var tower_combat_system: TowerCombatSystem
@export var terrain_backdrop: TerrainBackdrop
@export var background_rect: TextureRect
@export var enemy_layer: Node2D
@export var tower_layer: Node2D

var current_level_id: int = 1
var lives: int = 20
var max_lives: int = 20
var guardian_shield: int = 0
var max_guardian_shield: int = 0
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
var all_obstacles_cleared: bool = false
var lives_lost: bool = false
var bonus_crit_chance: float = 0.0
var bonus_drop_rate: float = 0.0
var tactical_boost_level: int = 0
var overclock_remaining: float = 0.0
var item_cooldowns: Dictionary = {"bomb": 0.0, "freeze": 0.0, "shield": 0.0, "heal": 0.0}
var _equipped_module: Dictionary = {}
var _active_base: Dictionary = {}
var _active_guardian: Dictionary = {}
var _shield_regen_timer: float = 0.0
var _guardian_attack_cd: float = 0.0

var enemies: Array[Enemy] = []
var towers: Array[Tower] = []
var loot_drops: Array[LootDrop] = []
var _tower_counter: int = 0
var _battle_epoch: int = 0
var _last_upgrade_gold: int = -1
var _last_auto_wave_sec: int = -1
var _wave_spawn_system := WaveSpawnSystem.new()

func _ready() -> void:
	if build_spot_manager != null:
		build_spot_manager.path_manager = path_manager
	if tower_combat_system != null:
		tower_combat_system.build_spot_manager = build_spot_manager
		tower_combat_system.obstacle_hit.connect(_on_obstacle_hit)
		tower_combat_system.crit_landed.connect(_on_crit_landed)
	reset_battle()

func reset_battle() -> void:
	_battle_epoch += 1
	_last_upgrade_gold = -1
	_last_auto_wave_sec = -1
	_wave_spawn_system.stop()
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	for tower in towers:
		if is_instance_valid(tower):
			tower.queue_free()
	for drop in loot_drops:
		if is_instance_valid(drop):
			drop.queue_free()
	enemies.clear()
	towers.clear()
	loot_drops.clear()
	if enemy_layer != null:
		for child in enemy_layer.get_children():
			if is_instance_valid(child) and not child.is_queued_for_deletion():
				child.queue_free()
	if tower_combat_system != null:
		tower_combat_system.reset()
		if tower_combat_system.effect_layer != null:
			for child in tower_combat_system.effect_layer.get_children():
				if is_instance_valid(child) and not child.is_queued_for_deletion():
					child.queue_free()

	current_level_id = int(SaveService.data.get("selected_level", 1))
	var lvl := ConfigService.get_level_config(current_level_id)
	var hid_mod: Dictionary = lvl.get("modifier", {})
	var eff_base_lvl := current_level_id if current_level_id <= 30 else maxi(14, int(lvl.get("bg_level_id", 21)))
	_active_guardian = ConfigService.get_guardian_config(SaveService.get_selected_guardian())
	_active_base = ConfigService.get_base_for_level(eff_base_lvl)
	var mod_id := str(SaveService.data.get("equipped_module", "crit_lens"))
	_equipped_module = ConfigService.get_module_config(mod_id)
	bonus_crit_chance = float(_equipped_module.get("crit_bonus", 0.0)) + float(_active_base.get("crit_bonus", 0.0)) + float(_active_guardian.get("crit_bonus", 0.0))
	bonus_drop_rate = float(_equipped_module.get("drop_bonus", 0.0)) + float(_active_base.get("drop_bonus", 0.0)) + float(_active_guardian.get("drop_bonus", 0.0)) + float(hid_mod.get("drop_bonus", 0.0))
	tactical_boost_level = 0
	for k in item_cooldowns.keys():
		item_cooldowns[k] = 0.0
	overclock_remaining = 4.0 if str(hid_mod.get("id", "")) == "overcharge" else 0.0
	_shield_regen_timer = 0.0
	_guardian_attack_cd = 0.0
	if tower_combat_system != null:
		tower_combat_system.bonus_crit_chance = bonus_crit_chance

	best_wave = int(SaveService.data.get("best_wave", 1))
	max_lives = int(lvl["starting_lives"]) + int(_active_guardian.get("lives_bonus", 0))
	lives = max_lives
	max_guardian_shield = int(_active_guardian.get("base_shield", 0))
	guardian_shield = max_guardian_shield
	gold = int(lvl["starting_gold"]) + int(_active_guardian.get("gold_bonus", 0))
	wave = int(lvl["wave_start"])
	kills = 0
	is_paused = false
	speed_multiplier = clampf(float(SaveService.data.get("default_speed", 1.0)), 1.0, 2.0)
	_apply_pause_state(false)
	is_game_over = false
	is_victory = false
	phase = "idle"
	pending_enemies = 0
	selected_build_tower_type = ""
	selected_tower = null
	_tower_counter = 0
	all_obstacles_cleared = false
	lives_lost = false
	tutorial_step = "complete" if SaveService.data.get("tutorial_completed", false) else "build"

	var bg_lvl := clampi(int(lvl.get("bg_level_id", current_level_id)), 1, 30)
	if background_rect != null:
		var bg_path := "res://assets/textures/backgrounds/level_%02d.png" % bg_lvl
		if ResourceLoader.exists(bg_path):
			background_rect.texture = load(bg_path)
	if terrain_backdrop != null:
		terrain_backdrop.setup(bg_lvl)
	if path_manager != null:
		path_manager.load_path(str(lvl.get("path_id", "path-1")), int(lvl.get("chapter_id", 1)), bg_lvl)
		path_manager.set_guardian(str(_active_guardian.get("tex", "")), guardian_shield, max_guardian_shield)
		path_manager.set_base_defense(lives, max_lives, guardian_shield, max_guardian_shield)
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
	for item_id in item_cooldowns.keys():
		var cd := float(item_cooldowns[item_id])
		if cd > 0.0:
			item_cooldowns[item_id] = maxf(0.0, cd - sim_delta)
	if overclock_remaining > 0.0:
		overclock_remaining = maxf(0.0, overclock_remaining - sim_delta)
		if overclock_remaining == 0.0:
			_sync_overclock_visuals()
			if tower_combat_system != null:
				tower_combat_system.bonus_crit_chance = bonus_crit_chance
			state_changed.emit()

	var regen_iv := float(_active_guardian.get("shield_regen_interval", 0.0))
	if regen_iv > 0.0 and guardian_shield < max_guardian_shield:
		_shield_regen_timer += sim_delta
		if _shield_regen_timer >= regen_iv:
			_shield_regen_timer -= regen_iv
			guardian_shield += 1
			if path_manager != null:
				path_manager.set_base_defense(lives, max_lives, guardian_shield, max_guardian_shield)
				if path_manager.waypoints.size() > 0:
					_spawn_floating_text(path_manager.waypoints[-1], "+1 护盾", Color(0.45, 0.9, 1.0))
			state_changed.emit()

	var combat_delta := sim_delta * (1.35 if overclock_remaining > 0.0 else 1.0)
	_tick_guardian_defense(combat_delta)

	if _last_upgrade_gold != gold:
		_refresh_tower_upgrade_badges()

	if phase == "idle" and auto_wave_delay_remaining > 0.0:
		if bool(SaveService.data.get("auto_wave_enabled", true)):
			auto_wave_delay_remaining = maxf(0.0, auto_wave_delay_remaining - sim_delta)
			var cur_sec := ceili(auto_wave_delay_remaining)
			if cur_sec != _last_auto_wave_sec or auto_wave_delay_remaining == 0.0:
				_last_auto_wave_sec = cur_sec
				state_changed.emit()
			if auto_wave_delay_remaining == 0.0:
				start_wave()

	if phase == "spawning":
		var spawned_entries := _wave_spawn_system.tick(sim_delta)
		for entry in spawned_entries:
			_spawn_enemy(entry["enemy_type"], null, 1, 1.0, bool(entry.get("elite", false)), entry)
			pending_enemies = maxi(0, pending_enemies - 1)
		if pending_enemies == 0:
			phase = "resolving"
		if not spawned_entries.is_empty() or phase == "resolving":
			state_changed.emit()

	_move_enemies(sim_delta)
	if is_game_over:
		return
	_apply_enemy_support(sim_delta)
	if tower_combat_system != null:
		tower_combat_system.tick(towers, enemies, combat_delta)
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
	var wave_def := ConfigService.create_wave_definition(wave, current_level_id)
	pending_enemies = int(wave_def["total_count"])
	phase = "spawning"
	if tutorial_step == "start_wave":
		tutorial_step = "upgrade"
	_wave_spawn_system.start_wave(wave_def)
	AudioManager.play_sfx("wave")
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

func is_interactive_hover_at(local_pos: Vector2) -> bool:
	if is_game_over:
		return false
	for drop in loot_drops:
		if is_instance_valid(drop) and drop.position.distance_squared_to(local_pos) <= 34.0 * 34.0:
			return true
	if _find_tower_at(local_pos) != null:
		return true
	if not selected_build_tower_type.is_empty():
		if build_spot_manager != null:
			var snap_pos := build_spot_manager.snap_to_grid(local_pos) if build_spot_manager.is_inside_grid(local_pos) else local_pos
			var cfg := ConfigService.get_tower_config(selected_build_tower_type)
			return can_build_at(snap_pos) and gold >= int(cfg["cost"])
		return false
	if _find_enemy_at(local_pos) != null:
		return true
	if build_spot_manager != null and build_spot_manager.find_obstacle_at(local_pos) >= 0:
		return true
	return false

func handle_map_hover(local_pos: Vector2) -> void:
	for i in range(loot_drops.size() - 1, -1, -1):
		var drop := loot_drops[i]
		if not is_instance_valid(drop):
			loot_drops.remove_at(i)
		elif drop.try_collect_at(local_pos, 32.0):
			loot_drops.remove_at(i)

	if build_spot_manager == null:
		return
	if selected_build_tower_type.is_empty():
		build_spot_manager.set_preview(false)
		return
	var snap_pos := build_spot_manager.snap_to_grid(local_pos) if build_spot_manager.is_inside_grid(local_pos) else local_pos
	var cfg := ConfigService.get_tower_config(selected_build_tower_type)
	var valid := can_build_at(snap_pos) and gold >= int(cfg["cost"])
	var tex_path: String = Tower.get_tier_texture_path(selected_build_tower_type, 1)
	var tex: Texture2D = load(tex_path) if (not tex_path.is_empty() and ResourceLoader.exists(tex_path)) else null
	build_spot_manager.set_preview(true, snap_pos, valid, float(cfg["range"]) * float(_equipped_module.get("range_mult", 1.0)) * float(_active_base.get("range_mult", 1.0)) * float(_active_guardian.get("range_mult", 1.0)), tex)

func handle_map_click(local_pos: Vector2) -> void:
	if is_game_over:
		return
	for i in range(loot_drops.size() - 1, -1, -1):
		var drop := loot_drops[i]
		if not is_instance_valid(drop):
			loot_drops.remove_at(i)
		elif drop.try_collect_at(local_pos, 34.0):
			loot_drops.remove_at(i)
			quick_build_requested.emit(Vector2.INF)
			return
	var clicked_tower := _find_tower_at(local_pos)
	if clicked_tower != null:
		quick_build_requested.emit(Vector2.INF)
		if selected_tower == clicked_tower:
			if clicked_tower.can_upgrade() and gold >= clicked_tower.get_upgrade_cost():
				upgrade_selected_tower()
			else:
				select_tower(null)
		else:
			select_tower(clicked_tower)
		return

	if selected_build_tower_type.is_empty():
		var clicked_enemy := _find_enemy_at(local_pos)
		if clicked_enemy != null:
			quick_build_requested.emit(Vector2.INF)
			select_tower(null)
			if build_spot_manager != null:
				build_spot_manager.set_target_obstacle(-1)
			if tower_combat_system != null and tower_combat_system.priority_enemy == clicked_enemy:
				_set_priority_enemy(null)
			else:
				_set_priority_enemy(clicked_enemy)
			return

	if selected_build_tower_type.is_empty() and build_spot_manager != null:
		var obs_idx := build_spot_manager.find_obstacle_at(local_pos)
		if obs_idx >= 0:
			quick_build_requested.emit(Vector2.INF)
			_set_priority_enemy(null)
			build_spot_manager.set_target_obstacle(obs_idx)
			select_tower(null)
			return

	var snap_pos := build_spot_manager.snap_to_grid(local_pos) if (build_spot_manager != null and build_spot_manager.is_inside_grid(local_pos)) else local_pos
	if not selected_build_tower_type.is_empty():
		quick_build_requested.emit(Vector2.INF)
		create_tower(selected_build_tower_type, snap_pos)
		return

	select_tower(null)
	if can_build_at(snap_pos):
		quick_build_requested.emit(snap_pos)
	else:
		quick_build_requested.emit(Vector2.INF)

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
		"range": float(cfg["range"]) * float(_equipped_module.get("range_mult", 1.0)) * float(_active_base.get("range_mult", 1.0)) * float(_active_guardian.get("range_mult", 1.0)),
		"damage": roundi(float(cfg["damage"]) * float(_active_base.get("dmg_mult", 1.0)) * float(_active_guardian.get("damage_mult", 1.0))),
		"fire_interval": float(cfg["fire_interval"]) * float(_equipped_module.get("fire_mult", 1.0)) * float(_active_base.get("fire_mult", 1.0)),
		"projectile_speed": cfg["projectile_speed"],
		"splash_radius": cfg["splash_radius"],
		"slow_factor": cfg["slow_factor"],
		"slow_duration": cfg["slow_duration"],
		"splash_slow": bool(cfg.get("splash_slow", false)),
		"crit_chance": float(cfg.get("crit_chance", 0.1)),
		"crit_multiplier": float(cfg.get("crit_multiplier", 1.75)) + float(_equipped_module.get("crit_mult_bonus", 0.0)),
		"base_color": _active_base.get("color", Color.WHITE),
		"spent_gold": cost,
	})
	towers.append(tower)
	tower.is_aura_paused = is_paused
	tower.set_overclocked(overclock_remaining > 0.0)
	tower.scale = Vector2(0.55, 0.55)
	var pop_tween := tower.create_tween()
	pop_tween.tween_property(tower, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spawn_vfx_burst(pos, Color(0.35, 0.92, 1.0), 42.0, 8, 0.26)
	AudioManager.play_sfx("build")
	if tutorial_step == "build":
		tutorial_step = "start_wave"
	selected_build_tower_type = ""
	if build_spot_manager != null:
		build_spot_manager.set_preview(false)
		build_spot_manager.set_quick_build_marker(Vector2.INF)
	_refresh_tower_upgrade_badges()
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
	_refresh_tower_upgrade_badges()
	_spawn_vfx_burst(selected_tower.position, Color(1.0, 0.86, 0.28), 48.0, 10, 0.32)
	AudioManager.play_sfx("upgrade")
	if tutorial_step == "upgrade":
		tutorial_step = "complete"
		SaveService.data["tutorial_completed"] = true
		SaveService.save_data()
	if not selected_tower.can_upgrade():
		select_tower(null)
	else:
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
	AudioManager.play_sfx("sell")
	_refresh_tower_upgrade_badges()
	select_tower(null)
	state_changed.emit()

func toggle_pause() -> void:
	if is_game_over:
		return
	_apply_pause_state(not is_paused)
	state_changed.emit()

func _apply_pause_state(paused: bool) -> void:
	is_paused = paused
	var mode := Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if enemy_layer != null:
		enemy_layer.process_mode = mode
	if tower_combat_system != null:
		if tower_combat_system.bullet_layer != null:
			tower_combat_system.bullet_layer.process_mode = mode
		if tower_combat_system.effect_layer != null:
			tower_combat_system.effect_layer.process_mode = mode
	for t in towers:
		if is_instance_valid(t):
			t.is_aura_paused = paused

func toggle_speed() -> void:
	if speed_multiplier < 1.25:
		speed_multiplier = 1.5
	elif speed_multiplier < 1.75:
		speed_multiplier = 2.0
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
		SaveService.record_quest_stat("obstacles", 1)
		_spawn_vfx_burst(res["position"], Color(0.95, 0.72, 0.28), 46.0, 10, 0.3)
		AudioManager.play_sfx("enemy_death")
		_spawn_gold_popup(res["position"], reward)
		_spawn_obstacle_surprise_drop(res["position"])
		if res.get("all_cleared", false):
			all_obstacles_cleared = true
			gold += 100
			SaveService.record_quest_stat("all_clears", 1)
			_spawn_floating_text(res["position"] + Vector2(0.0, -24.0), "清障全清 · 金币 +100", Color("#cfe1ad"))
			banner_requested.emit("障碍物已全部清除！金币 +100", 3.5)
		state_changed.emit()

func _tick_guardian_defense(dt: float) -> void:
	if path_manager == null or path_manager.waypoints.is_empty() or enemies.is_empty():
		return
	_guardian_attack_cd = maxf(0.0, _guardian_attack_cd - dt)
	if _guardian_attack_cd > 0.0 or tower_combat_system == null or tower_combat_system.bullet_layer == null:
		return
	var g_pos := path_manager.waypoints[-1]
	var g_range := float(_active_guardian.get("guardian_range", 240.0))
	var range_sq := g_range * g_range
	var target: Enemy = null
	var best_wp := -1
	var best_wp_dist := INF
	for e in enemies:
		if not is_instance_valid(e) or e.is_dead:
			continue
		if g_pos.distance_squared_to(e.position) <= range_sq:
			var wp_pos: Variant = path_manager.get_waypoint(e.waypoint_index)
			var wp_dist := e.position.distance_squared_to(wp_pos) if wp_pos != null else INF
			if e.waypoint_index > best_wp or (e.waypoint_index == best_wp and wp_dist < best_wp_dist):
				best_wp = e.waypoint_index
				best_wp_dist = wp_dist
				target = e
	if target == null:
		return
	var g_dmg := roundi(float(_active_guardian.get("guardian_damage", 18)) * float(_active_base.get("dmg_mult", 1.0)))
	var bullet: Bullet = TowerCombatSystem.BULLET_SCENE.instantiate()
	tower_combat_system.bullet_layer.add_child(bullet)
	bullet.setup({
		"position": g_pos,
		"target": target,
		"speed": 460.0,
		"damage": g_dmg,
		"source_tower_type": "rapid",
		"crit_chance": 0.12,
		"crit_multiplier": 1.65,
		"tier_level": 2,
	})
	tower_combat_system.bullets.append(bullet)
	_guardian_attack_cd = float(_active_guardian.get("guardian_interval", 0.65))

func _find_tower_at(pos: Vector2) -> Tower:
	var click_sq := TOWER_CLICK_RADIUS * TOWER_CLICK_RADIUS
	for tower in towers:
		if is_instance_valid(tower) and tower.position.distance_squared_to(pos) <= click_sq:
			return tower
	return null

func _find_enemy_at(pos: Vector2) -> Enemy:
	var best: Enemy = null
	var best_sq := INF
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var hit_r := maxf(enemy.radius * 1.7 + 6.0, 30.0)
		var dsq := enemy.position.distance_squared_to(pos)
		if dsq <= hit_r * hit_r and dsq < best_sq:
			best_sq = dsq
			best = enemy
	return best

func _set_priority_enemy(enemy: Enemy) -> void:
	if tower_combat_system != null:
		tower_combat_system.set_priority_enemy(enemy)

func _schedule_auto_wave_start(delay_seconds: float) -> void:
	if is_game_over:
		auto_wave_delay_remaining = 0.0
		return
	auto_wave_delay_remaining = maxf(0.0, delay_seconds) if phase == "idle" else 0.0

func _spawn_enemy(type_id: String, pos_override: Variant = null, wp_override: int = 1, reward_scale: float = 1.0, elite: bool = false, extra: Dictionary = {}) -> void:
	if enemy_layer == null or path_manager == null:
		return
	var cfg := ConfigService.get_enemy_config(type_id)
	var lvl_cfg := ConfigService.get_level_config(current_level_id)
	var wave_start := int(lvl_cfg.get("wave_start", 1))
	var round_idx := maxi(1, wave - wave_start + 1)
	var scale_lvl := clampi(current_level_id, 1, 30) if current_level_id <= 30 else clampi(maxi(14, int(lvl_cfg.get("bg_level_id", 21))), 1, 30)
	var diff_scale := 1.28 + float(scale_lvl - 1) * 0.17 + pow(float(scale_lvl - 1) / 29.0, 1.5) * 3.1
	var hp_base := (56.0 + wave * 20.0 + pow(float(wave), 1.52) * 5.2) * diff_scale
	var level_speed_bonus := float(mini(scale_lvl, 30) - 1) * 0.68
	var speed_base := 34.0 + minf(float(round_idx - 1), 15.0) * 4.2 + maxf(0.0, float(round_idx - 16)) * 2.0 + level_speed_bonus
	var is_boss := bool(extra.get("is_boss", false))
	var boss_trait := str(extra.get("boss_trait", ""))
	var is_clone := bool(extra.get("is_clone", false))
	var hp_mult := float(extra.get("hp_mult", 1.0))
	var boss_hp_mult := (2.70 + float(scale_lvl - 1) * 0.04) if (is_boss and type_id != "boss") else (1.75 if is_boss else 1.0)
	var elite_mult := 2.05 if (elite and not is_boss and type_id != "boss") else 1.0
	var hp := maxi(12, roundi(hp_base * float(cfg["hp_factor"]) * boss_hp_mult * elite_mult * hp_mult * (0.45 if (reward_scale < 1.0 and hp_mult == 1.0) else 1.0)))
	var shield_factor := float(cfg.get("shield_factor", 0.0))
	if is_boss and boss_trait == "barrier":
		shield_factor += 0.85
	elif round_idx >= 10 and (type_id == "boss" or type_id == "heavy"):
		shield_factor += 0.45
	var shield_hp := roundi(hp * shield_factor) if (shield_factor > 0.0 and not is_clone) else 0
	var hid_mod: Dictionary = lvl_cfg.get("modifier", {})
	var speed_val := speed_base * float(cfg["speed_factor"]) * float(hid_mod.get("speed_mult", 1.0)) * (0.88 if is_boss else 1.0) * float(extra.get("speed_mult", 1.0))
	if round_idx >= 8 and type_id == "fast" and not is_boss:
		speed_val *= 1.16
	var heal_amount := maxi(1, roundi(hp * float(cfg.get("heal_factor", 0.0)))) if cfg.has("heal_factor") else 0
	var reward := maxi(1, roundi((7 + floori(wave * 1.15) + roundi(float(cfg["reward_bonus"]) * 0.65)) * reward_scale * (1.80 if is_boss else 1.0)))
	var split_into_val := "" if (is_clone or reward_scale < 1.0) else (type_id if (is_boss and boss_trait == "split_swarm") else str(cfg.get("split_into", "")))
	var split_count_val := (4 if scale_lvl >= 16 else 3) if (is_boss and boss_trait == "split_swarm") else int(cfg.get("split_count", 0))
	var split_hp_val := 0.28 if (is_boss and boss_trait == "split_swarm") else 0.36
	var clone_scale_val := float(extra.get("clone_scale", 0.76 if is_clone else 1.0))

	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy_layer.add_child(enemy)
	enemy.setup({
		"enemy_type": type_id,
		"hp": hp,
		"speed": speed_val,
		"reward": reward,
		"life_damage": 1 if is_clone else (maxi(3, int(cfg["life_damage"]) + 2) if is_boss else (int(cfg["life_damage"]) + int(elite and type_id != "boss"))),
		"elite": elite,
		"is_boss": is_boss,
		"boss_trait": boss_trait,
		"clone_scale": clone_scale_val,
		"shield_hp": shield_hp,
		"split_into": split_into_val,
		"split_count": split_count_val,
		"split_hp_scale": split_hp_val,
		"heal_amount": heal_amount,
		"heal_radius": float(cfg.get("heal_radius", 0.0)),
		"heal_interval": float(cfg.get("heal_interval", 0.0)),
		"waypoint_index": wp_override,
		"position": pos_override if pos_override != null else path_manager.get_spawn_point(),
	})
	enemies.append(enemy)
	if (is_boss or type_id == "boss") and not is_clone:
		AudioManager.play_sfx("boss")

func _move_enemies(dt: float) -> void:
	if path_manager == null:
		return
	var reached: Array[Enemy] = []
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var slowed_time := minf(dt, enemy.slow_timer)
		var remaining_dist := enemy.get_current_speed() * slowed_time + enemy.get_current_speed(true) * (dt - slowed_time)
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

		enemy.advance_along_path(pos)
		if target == null:
			reached.append(enemy)

	for enemy in reached:
		var leak_red := int(_active_guardian.get("leak_reduction", 0))
		var eff_dmg := maxi(1, enemy.life_damage - leak_red)
		var sh_absorbed := 0
		if guardian_shield > 0:
			sh_absorbed = mini(guardian_shield, eff_dmg)
			guardian_shield -= sh_absorbed
			eff_dmg -= sh_absorbed
		if eff_dmg > 0:
			lives = maxi(0, lives - eff_dmg)
			lives_lost = true
		if path_manager != null:
			path_manager.set_base_defense(lives, max_lives, guardian_shield, max_guardian_shield)
		if sh_absorbed > 0 and eff_dmg > 0:
			_spawn_floating_text(enemy.position, "护盾 −%d · 生命 −%d" % [sh_absorbed, eff_dmg], Color("#e7a38d"))
		elif sh_absorbed > 0:
			_spawn_floating_text(enemy.position, "护盾抵挡 −%d" % sh_absorbed, Color(0.42, 0.88, 1.0, 1.0))
		else:
			_spawn_floating_text(enemy.position, "生命 −%d" % eff_dmg, Color("#e7a38d"))
		if tower_combat_system != null and tower_combat_system.priority_enemy == enemy:
			_set_priority_enemy(null)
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
		if enemy.can_trigger_heal():
			var heal_rad_sq := enemy.heal_radius * enemy.heal_radius
			for ally in enemies:
				if ally == enemy or not is_instance_valid(ally) or ally.is_dead or ally.hp >= ally.max_hp:
					continue
				if enemy.position.distance_squared_to(ally.position) <= heal_rad_sq:
					ally.receive_heal(enemy.heal_amount)
			enemy.reset_heal_timer()
		if enemy.can_trigger_boss_ability():
			match enemy.boss_trait:
				"barrier":
					if enemy.max_shield_hp > 0.0 and enemy.shield_hp < enemy.max_shield_hp:
						enemy.shield_hp = minf(enemy.max_shield_hp, enemy.shield_hp + enemy.max_shield_hp * 0.22)
						enemy.queue_redraw()
						_spawn_vfx_burst(enemy.position, Color("#63b8e8"), 42.0, 8, 0.28)
						_spawn_floating_text(enemy.position, "铁壁护盾!", Color("#9dd8f2"))
				"frenzy":
					var frenzy_sq := 135.0 * 135.0
					for ally in enemies:
						if is_instance_valid(ally) and not ally.is_dead and enemy.position.distance_squared_to(ally.position) <= frenzy_sq:
							ally.apply_haste(1.8)
					_spawn_vfx_burst(enemy.position, Color("#e06548"), 46.0, 10, 0.30)
					_spawn_floating_text(enemy.position, "战吼疾走!", Color("#f4a488"))
				"summon":
					if enemy.summons_remaining > 0 and enemies.size() < 24:
						enemy.summons_remaining -= 1
						for s_idx in range(2):
							var s_off := Vector2((float(s_idx) - 0.5) * 20.0, randf_range(-8.0, 8.0))
							_spawn_enemy("fast" if s_idx == 1 else "normal", enemy.position + s_off, enemy.waypoint_index, 0.35, false, {"is_clone": true, "hp_mult": 0.40, "clone_scale": 0.78})
						_spawn_vfx_burst(enemy.position, Color("#78c474"), 44.0, 8, 0.28)
						_spawn_floating_text(enemy.position, "召唤援军!", Color("#bce6b0"))
			enemy.reset_boss_ability_timer()

func _cleanup_dead_enemies() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if not is_instance_valid(enemy):
			if tower_combat_system != null and tower_combat_system.priority_enemy == enemy:
				_set_priority_enemy(null)
			enemies.remove_at(i)
			continue
		if not enemy.is_dead:
			continue
		var split_info := enemy.consume_split()
		var g_mult := float(_active_guardian.get("gold_gain_mult", 1.0))
		var coin_drop := maxi(1, roundi(float(enemy.reward) * g_mult))
		kills += 1
		SaveService.record_quest_stat("kills", 1)
		SaveService.record_quest_stat("bounty_kills", 1)
		var e_cfg := ConfigService.get_enemy_config(enemy.enemy_type)
		_spawn_vfx_burst(enemy.position, e_cfg.get("color", Color(1.0, 0.4, 0.4)), 34.0 if enemy.enemy_type != "boss" else 64.0, 10, 0.28)
		AudioManager.play_sfx("enemy_death")
		_create_drop_node("gold", enemy.position + Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 6.0)), coin_drop)
		_try_spawn_loot_drop(enemy.position, enemy.enemy_type)
		if not split_info.is_empty():
			var count := int(split_info["count"])
			var split_type := str(split_info["enemy_type"])
			var hp_s := float(split_info.get("hp_scale", 0.36))
			var is_boss_split: bool = bool(split_info.get("is_boss_split", false))
			for idx in range(count):
				var offset_x := (idx - (count - 1) * 0.5) * 18.0
				var offset_y := (-8.0 if idx % 2 == 0 else 8.0) if count > 2 else 0.0
				_spawn_enemy(split_type, enemy.position + Vector2(offset_x, offset_y), enemy.waypoint_index, 0.40, false, {"is_clone": true, "hp_mult": hp_s, "speed_mult": 1.12, "clone_scale": 0.76})
			if is_boss_split:
				_spawn_floating_text(enemy.position, "分身分裂 ×%d!" % count, Color("#dfb2f2"))
		if tower_combat_system != null and tower_combat_system.priority_enemy == enemy:
			_set_priority_enemy(null)
		enemies.remove_at(i)
		enemy.queue_free()
		state_changed.emit()

func get_tactical_boost_cost() -> int:
	return 80 + tactical_boost_level * 40

func buy_tactical_boost() -> bool:
	var cost := get_tactical_boost_cost()
	if gold < cost or is_game_over:
		return false
	gold -= cost
	tactical_boost_level += 1
	bonus_crit_chance += 0.06
	bonus_drop_rate += 0.08
	_sync_combat_crit()
	AudioManager.play_sfx("upgrade")
	state_changed.emit()
	return true

func get_item_cooldown(item_id: String) -> float:
	return float(item_cooldowns.get(item_id, 0.0))

func has_active_item_cooldowns() -> bool:
	if overclock_remaining > 0.0:
		return true
	for k in item_cooldowns.keys():
		if float(item_cooldowns[k]) > 0.0:
			return true
	return false

func use_battle_item(item_id: String) -> bool:
	if is_paused or is_game_over or get_item_cooldown(item_id) > 0.0:
		return false
	if item_id == "freeze" and enemies.is_empty():
		return false
	var bomb_target: Enemy = null
	if item_id == "bomb":
		var best_wp := -1
		var best_wp_dist := INF
		for e in enemies:
			if is_instance_valid(e) and not e.is_dead:
				var wp_pos: Variant = path_manager.get_waypoint(e.waypoint_index) if path_manager != null else null
				var wp_dist := e.position.distance_squared_to(wp_pos) if wp_pos != null else INF
				if e.waypoint_index > best_wp or (e.waypoint_index == best_wp and wp_dist < best_wp_dist):
					best_wp = e.waypoint_index
					best_wp_dist = wp_dist
					bomb_target = e
		if bomb_target == null:
			return false
	var cfg := ConfigService.get_battle_item_config(item_id)
	var used_gold := false
	if not SaveService.consume_item(item_id, 1):
		var fallback_cost := int(cfg.get("gold_fallback", 80))
		if gold < fallback_cost:
			return false
		gold -= fallback_cost
		used_gold = true

	var base_cd := float(ITEM_COOLDOWNS.get(item_id, 12.0))
	item_cooldowns[item_id] = base_cd * float(_active_guardian.get("cd_mult", 1.0))
	var stage_tier := float(clampi(current_level_id, 1, 30) - 1)
	var stage_mult := 1.0 + stage_tier * 0.11

	match item_id:
		"bomb":
			var center := bomb_target.position
			var radius := 185.0
			var flat_dmg := roundi((130.0 + float(wave) * 28.0) * stage_mult)
			for e in enemies:
				if is_instance_valid(e) and not e.is_dead and e.position.distance_squared_to(center) <= radius * radius:
					var pct_dmg := e.max_hp * (0.16 if e.is_boss else 0.24)
					e.apply_damage(float(flat_dmg) + pct_dmg)
			if build_spot_manager != null:
				var hit_obs: Array[Vector2] = []
				for obs in build_spot_manager.obstacles:
					var op: Vector2 = obs["position"]
					if op.distance_squared_to(center) <= radius * radius:
						hit_obs.append(op)
				for op in hit_obs:
					_on_obstacle_hit(op, float(flat_dmg) * 0.85)
			_spawn_vfx_burst(center, Color(1.0, 0.36, 0.22), radius, 20, 0.46)
			_spawn_floating_text(center, "集束轰炸! -%d%%HP%s" % [24, (" (-%dg)" % int(cfg["gold_fallback"])) if used_gold else ""], Color(1.0, 0.48, 0.28))
			AudioManager.play_sfx("bomb")
		"freeze":
			var frost_dmg := roundf((35.0 + float(wave) * 8.0) * stage_mult)
			for e in enemies:
				if is_instance_valid(e) and not e.is_dead:
					e.apply_slow(0.10, 5.0)
					e.apply_vulnerability(1.35, 5.0)
					e.apply_damage(frost_dmg)
					_spawn_vfx_burst(e.position, Color(0.45, 0.92, 1.0), 30.0, 6, 0.32)
			var f_pos := path_manager.waypoints[int(path_manager.waypoints.size() / 2)] if (path_manager != null and path_manager.waypoints.size() > 0) else Vector2.ZERO
			_spawn_floating_text(f_pos, "绝对零度 5.0s · 受击+35%!", Color("#c6e2e7"))
			AudioManager.play_sfx("freeze")
		"shield":
			var shock_dmg := roundf((55.0 + float(wave) * 12.0) * stage_mult)
			var broken_count := 0
			for e in enemies:
				if is_instance_valid(e) and not e.is_dead:
					var had_shield := e.shield_hp > 0.0
					var stripped := e.shield_hp * 0.75
					if stripped > 0.0:
						e.shield_hp = maxf(0.0, e.shield_hp - stripped)
						broken_count += 1
					if e.can_heal():
						e.heal_timer += 3.5
					if e.is_boss:
						e.boss_ability_timer += 3.5
					e.apply_slow(0.45, 2.5)
					e.apply_damage(shock_dmg + stripped * 0.40)
					if had_shield:
						_spawn_vfx_burst(e.position, Color("#73c8f0"), 34.0, 8, 0.30)
			guardian_shield = mini(max_guardian_shield + 4, guardian_shield + 2)
			overclock_remaining = maxf(overclock_remaining, 6.0)
			_sync_overclock_visuals()
			_sync_combat_crit()
			var s_pos := path_manager.waypoints[-1] if (path_manager != null and path_manager.waypoints.size() > 0) else Vector2.ZERO
			if path_manager != null:
				path_manager.set_base_defense(lives, max_lives, guardian_shield, max_guardian_shield)
			_spawn_vfx_burst(s_pos, Color(0.38, 0.85, 1.0), 54.0, 12, 0.38)
			_spawn_floating_text(s_pos, "破盾打断%s · 全塔超频 6s!" % (" ×%d" % broken_count if broken_count > 0 else ""), Color(0.45, 0.92, 1.0))
			AudioManager.play_sfx("shield")
		"heal":
			for e in enemies:
				if is_instance_valid(e) and not e.is_dead:
					var dps := maxf(12.0, e.max_hp * (0.030 if e.is_boss else 0.045))
					e.apply_poison(dps, 6.0)
					_spawn_vfx_burst(e.position, Color(0.45, 0.88, 0.45), 26.0, 6, 0.28)
			lives = mini(max_lives, lives + 2)
			var h_pos := path_manager.waypoints[-1] if (path_manager != null and path_manager.waypoints.size() > 0) else Vector2.ZERO
			if path_manager != null:
				path_manager.set_base_defense(lives, max_lives, guardian_shield, max_guardian_shield)
			_spawn_vfx_burst(h_pos, Color(0.55, 0.92, 0.55), 48.0, 12, 0.38)
			_spawn_floating_text(h_pos, "全敌腐朽6s · 减疗75% · 生命+2", Color("#b8eca8"))
			AudioManager.play_sfx("heal")

	SaveService.record_quest_stat("items_used", 1)
	state_changed.emit()
	return true

func cast_orbital_strike() -> bool:
	return use_battle_item("bomb")

func cast_overclock_surge() -> bool:
	return use_battle_item("shield")

func get_effective_crit_bonus() -> float:
	return bonus_crit_chance + (0.35 if overclock_remaining > 0.0 else 0.0)

func get_effective_drop_bonus() -> float:
	return bonus_drop_rate + (0.30 if overclock_remaining > 0.0 else 0.0)

func _sync_combat_crit() -> void:
	if tower_combat_system != null:
		tower_combat_system.bonus_crit_chance = get_effective_crit_bonus()

func _on_crit_landed(pos: Vector2, dmg: int) -> void:
	if bool(SaveService.data.get("show_crit_text", true)):
		_spawn_floating_text(pos + Vector2(0.0, -10.0), "暴击 %d" % dmg, Color("#ffdd91"))

func _try_spawn_loot_drop(pos: Vector2, enemy_type: String) -> void:
	var base_chance := 0.12
	if enemy_type == "boss":
		base_chance = 1.0
	elif enemy_type in ["heavy", "shield", "split", "healer"]:
		base_chance = 0.28
	if randf() > minf(0.95, base_chance + get_effective_drop_bonus()):
		return
	var roll := randf()
	var drop_type := "gold"
	var val := 28 + wave * 3
	if roll < 0.28:
		drop_type = "chip"
		val = 5
	elif roll < 0.54:
		var item_pool := ["item_bomb", "item_freeze", "item_shield", "item_heal"]
		drop_type = item_pool[randi() % item_pool.size()]
		val = 1
	_create_drop_node(drop_type, pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)), val)

func _spawn_obstacle_surprise_drop(pos: Vector2) -> void:
	var roll := randf()
	if roll < 0.28:
		var item_pool := ["item_bomb", "item_freeze", "item_shield", "item_heal"]
		_create_drop_node(item_pool[randi() % item_pool.size()], pos, 1)
	elif roll < 0.44:
		_create_drop_node("chip", pos, 5)
	else:
		_create_drop_node("gold", pos, 18 + mini(20, wave * 2))

func _create_drop_node(drop_type: String, pos: Vector2, val: int) -> void:
	var layer := tower_combat_system.effect_layer if (tower_combat_system != null and tower_combat_system.effect_layer != null) else enemy_layer
	if layer == null:
		return
	var drop := LootDrop.new()
	drop.setup(drop_type, pos, val)
	drop.collected.connect(_on_loot_collected)
	layer.add_child(drop)
	loot_drops.append(drop)

func _refresh_tower_upgrade_badges() -> void:
	_last_upgrade_gold = gold
	for t in towers:
		if is_instance_valid(t):
			t.set_upgrade_ready(t.can_upgrade() and gold >= t.get_upgrade_cost())

func _sync_overclock_visuals() -> void:
	var active := overclock_remaining > 0.0
	for t in towers:
		if is_instance_valid(t):
			t.set_overclocked(active)

func _on_loot_collected(drop_type: String, val: int, pos: Vector2) -> void:
	for i in range(loot_drops.size() - 1, -1, -1):
		var d := loot_drops[i]
		if not is_instance_valid(d) or d.is_queued_for_deletion():
			loot_drops.remove_at(i)
	AudioManager.play_sfx("pickup")
	match drop_type:
		"chip":
			bonus_crit_chance = minf(0.55, bonus_crit_chance + 0.05)
			bonus_drop_rate = minf(0.55, bonus_drop_rate + 0.05)
			_sync_combat_crit()
			_spawn_floating_text(pos, "暴击/爆率 +%d%%!" % val, Color("#d7bfda"))
		"repair":
			lives = mini(max_lives, lives + val)
			if path_manager != null:
				path_manager.set_base_defense(lives, max_lives, guardian_shield, max_guardian_shield)
			_spawn_floating_text(pos, "生命 +%d" % val, Color("#cfe1ad"))
		"item_bomb", "item_freeze", "item_shield", "item_heal":
			var iid := drop_type.trim_prefix("item_")
			SaveService.add_item(iid, val)
			var icfg := ConfigService.get_battle_item_config(iid)
			_spawn_floating_text(pos, "获得 %s +%d!" % [str(icfg["name"]), val], Color("#c6e2e7"))
		_:
			gold += val
			_spawn_gold_popup(pos, val)
	state_changed.emit()

func _spawn_vfx_burst(pos: Vector2, color: Color, radius: float, count: int, life: float) -> void:
	if not bool(SaveService.data.get("vfx_enabled", true)):
		return
	var layer := tower_combat_system.effect_layer if (tower_combat_system != null and tower_combat_system.effect_layer != null) else enemy_layer
	if layer == null:
		return
	var vfx := VfxBurst.new()
	vfx.position = pos
	vfx.setup(color, radius, count, life)
	layer.add_child(vfx)

func _spawn_gold_popup(pos: Vector2, amount: int) -> void:
	_spawn_floating_text(pos, "+%dg" % amount, Color("#f4cd82"))

func _spawn_floating_text(pos: Vector2, text: String, color: Color) -> void:
	if enemy_layer == null:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos + Vector2(-20.0, -24.0)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#573927"))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_font_size_override("font_size", 11)
	enemy_layer.add_child(lbl)
	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", lbl.position.y - 26.0, 0.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.6)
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
	var no_life_lost := false
	var cleared_all_obs := all_obstacles_cleared or (build_spot_manager != null and build_spot_manager.obstacles.is_empty())
	var awarded_coins := 0
	var first_clear_reward := 0
	var awarded_item_id := ""
	var unlocked_level_id := 0
	var next_level_id := 0
	var is_hidden: bool = bool(level.get("is_hidden", false))

	if victory:
		AudioManager.play_sfx("victory")
		SaveService.record_quest_stat("wins", 1)
		if is_hidden:
			SaveService.record_quest_stat("hidden_wins", 1)
			ConfigService.roll_hidden_level()
		no_life_lost = (not lives_lost) and (lives >= max_lives)
		stars = 1 + int(cleared_all_obs) + int(no_life_lost)
		var item_keys := ["bomb", "freeze", "shield", "heal"]
		awarded_item_id = item_keys[randi() % item_keys.size()]
		SaveService.add_item(awarded_item_id, 1)

		if not is_hidden:
			var progress_map: Dictionary = save.get("level_progress", {})
			var prev: Dictionary = progress_map.get(str(current_level_id), {})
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
			first_clear_reward = int(level.get("first_clear_coin_reward", 220))
			awarded_coins = 80 + wave * 14 + first_clear_reward
			save["coins"] = int(save.get("coins", 0)) + awarded_coins
	else:
		AudioManager.play_sfx("failure")

	SaveService.save_data()
	GameSession.set_result({
		"result": "victory" if victory else "failure",
		"level_id": current_level_id,
		"bg_level_id": int(level.get("bg_level_id", current_level_id)),
		"level_name": str(level["name"]),
		"is_hidden": is_hidden,
		"guardian_name": str(_active_guardian.get("name", "地球宝宝")),
		"reached_wave": wave,
		"kills": kills,
		"best_wave": int(save["best_wave"]),
		"stars": stars,
		"awarded_coins": awarded_coins,
		"first_clear_reward": first_clear_reward,
		"awarded_item_id": awarded_item_id,
		"unlocked_level_id": unlocked_level_id,
		"next_level_id": next_level_id,
		"all_obstacles_cleared": cleared_all_obs,
		"no_life_lost": no_life_lost,
		"claimable_quests": SaveService.get_claimable_quest_count(),
	})
	var finished_epoch := _battle_epoch
	await get_tree().create_timer(0.65).timeout
	if is_inside_tree() and finished_epoch == _battle_epoch and is_game_over:
		get_tree().change_scene_to_file("res://scenes/ResultScene.tscn")
