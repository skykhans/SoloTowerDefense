extends Node

const SAVE_PATH := "user://save_data.json"
const INITIAL_STAMINA := 100
const MAX_STAMINA := 100
const STAMINA_REGEN_SECONDS := 300
const STAGE_ENTRY_COST := 5

signal stamina_changed(current: int, max_val: int, secs_to_next: int)

var data: Dictionary = {}
var _regen_accum: float = 0.0

func _ready() -> void:
	load_save()

func _process(delta: float) -> void:
	_regen_accum += delta
	if _regen_accum >= 1.0:
		_regen_accum -= 1.0
		_sync_stamina_regen(true)

func create_default_save() -> Dictionary:
	var all_lvls: Array[int] = []
	for i in range(1, 31):
		all_lvls.append(i)
	var now_ts := int(Time.get_unix_time_from_system())
	return {
		"version": 2,
		"best_wave": 1,
		"unlocked_levels": all_lvls,
		"selected_level": 1,
		"stamina": INITIAL_STAMINA,
		"stamina_last_ts": now_ts,
		"coins": 0,
		"gems": 0,
		"commander_xp": 0,
		"commander_level": 1,
		"unlocked_towers": ["rapid", "cannon", "frost"],
		"unlocked_modules": ["crit_lens"],
		"equipped_module": "crit_lens",
		"selected_guardian": "earth",
		"unlocked_guardians": ["earth", "titan", "paladin", "ace"],
		"battle_items": {"bomb": 5, "freeze": 5, "shield": 5, "heal": 5},
		"quest_stats": {
			"kills": 0,
			"obstacles": 0,
			"wins": 0,
			"all_clears": 0,
			"items_used": 0,
			"hidden_wins": 0,
			"bounty_kills": 0,
		},
		"claimed_quests": [],
		"hidden_discovered": true,
		"tutorial_completed": false,
		"audio_enabled": true,
		"sfx_volume": 0.8,
		"auto_wave_enabled": true,
		"show_crit_text": true,
		"vfx_enabled": true,
		"default_speed": 1.0,
		"level_progress": {},
	}

func load_save() -> Dictionary:
	data = create_default_save()
	if not FileAccess.file_exists(SAVE_PATH):
		save_data()
		return data

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return data

	var text := file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		for key in parsed.keys():
			data[key] = parsed[key]
		# Normalize integer arrays from JSON floats
		var normalized_levels: Array[int] = []
		for lvl in data.get("unlocked_levels", [1]):
			normalized_levels.append(int(lvl))
		if normalized_levels.is_empty():
			normalized_levels.append(1)
		data["unlocked_levels"] = normalized_levels
		data["best_wave"] = int(data.get("best_wave", 1))
		data["selected_level"] = int(data.get("selected_level", 1))
		data["coins"] = int(data.get("coins", 0))
		data["gems"] = int(data.get("gems", 0))
		data["commander_xp"] = int(data.get("commander_xp", 0))
		data["commander_level"] = maxi(1, int(data.get("commander_level", 1)))
		data["sfx_volume"] = clampf(float(data.get("sfx_volume", 0.8)), 0.0, 1.0)
		data["auto_wave_enabled"] = bool(data.get("auto_wave_enabled", true))
		data["show_crit_text"] = bool(data.get("show_crit_text", true))
		data["vfx_enabled"] = bool(data.get("vfx_enabled", true))
		data["default_speed"] = clampf(float(data.get("default_speed", 1.0)), 1.0, 2.0)
		data["stamina"] = clampi(int(data.get("stamina", INITIAL_STAMINA)), 0, MAX_STAMINA)
		var now_ts := int(Time.get_unix_time_from_system())
		var raw_ts := int(data.get("stamina_last_ts", now_ts))
		data["stamina_last_ts"] = mini(raw_ts, now_ts)
		if not ConfigService.GUARDIANS.has(str(data.get("selected_guardian", "earth"))):
			data["selected_guardian"] = "earth"
		data["unlocked_guardians"] = ["earth", "titan", "paladin", "ace"]
		var raw_items: Dictionary = data.get("battle_items", {})
		var norm_items := {"bomb": 5, "freeze": 5, "shield": 5, "heal": 5}
		for ik in norm_items.keys():
			if raw_items.has(ik):
				norm_items[ik] = maxi(0, int(raw_items[ik]))
		data["battle_items"] = norm_items
		var raw_qs: Dictionary = data.get("quest_stats", {})
		var norm_qs := {"kills": 0, "obstacles": 0, "wins": 0, "all_clears": 0, "items_used": 0, "hidden_wins": 0, "bounty_kills": 0}
		for qk in norm_qs.keys():
			norm_qs[qk] = maxi(0, int(raw_qs.get(qk, 0)))
		data["quest_stats"] = norm_qs
		var cq: Array[String] = []
		for qid in data.get("claimed_quests", []):
			cq.append(str(qid))
		data["claimed_quests"] = cq
		data["hidden_discovered"] = bool(data.get("hidden_discovered", true))
	_sync_stamina_regen(false)
	return data

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))

func reset_save() -> Dictionary:
	data = create_default_save()
	save_data()
	return data

func is_level_unlocked(_level_id: int) -> bool:
	return true

func get_level_progress(level_id: int) -> Dictionary:
	var progress_map: Dictionary = data.get("level_progress", {})
	return progress_map.get(str(level_id), {})

func get_cleared_level_count() -> int:
	var count := 0
	var progress_map: Dictionary = data.get("level_progress", {})
	for key in progress_map.keys():
		if progress_map[key].get("cleared", false):
			count += 1
	return count

func get_total_stars() -> int:
	var total := 0
	var progress_map: Dictionary = data.get("level_progress", {})
	for key in progress_map.keys():
		total += int(progress_map[key].get("best_stars", 0))
	return total

func get_xp_for_next_level(level: int) -> int:
	return 100 + (level - 1) * 80

func add_commander_xp(amount: int) -> Dictionary:
	var old_level := maxi(1, int(data.get("commander_level", 1)))
	var xp := int(data.get("commander_xp", 0)) + maxi(0, amount)
	var lvl := old_level
	while lvl < 20 and xp >= get_xp_for_next_level(lvl):
		xp -= get_xp_for_next_level(lvl)
		lvl += 1
	data["commander_xp"] = xp
	data["commander_level"] = lvl
	save_data()
	return {"old_level": old_level, "new_level": lvl, "xp": xp, "next_xp": get_xp_for_next_level(lvl)}

func get_commander_bonuses() -> Dictionary:
	var lvl := maxi(1, int(data.get("commander_level", 1)))
	var step := lvl - 1
	return {
		"level": lvl,
		"damage_mult": 1.0 + float(step) * 0.04,
		"start_gold_bonus": step * 10,
		"gold_gain_mult": 1.0 + float(step) * 0.05,
		"crit_bonus": float(step) * 0.01,
		"wave_gold_bonus": 15 if lvl >= 2 else 0,
		"cd_mult": 0.80 if lvl >= 3 else 1.0,
		"crit_mult_bonus": 0.30 if lvl >= 5 else 0.0,
		"drop_bonus": 0.10 if lvl >= 7 else 0.0,
	}

func get_recommended_level_id(levels: Array[Dictionary]) -> int:
	var unlocked: Array = data.get("unlocked_levels", [1])
	for level in levels:
		var lvl_id := int(level["id"])
		var progress := get_level_progress(lvl_id)
		if lvl_id in unlocked and not progress.get("cleared", false):
			return lvl_id
	var last_unlocked := 1
	for level in levels:
		var lvl_id := int(level["id"])
		if lvl_id in unlocked:
			last_unlocked = lvl_id
	return last_unlocked

func _sync_stamina_regen(emit_signal: bool = true) -> void:
	var now_ts := int(Time.get_unix_time_from_system())
	var cur := clampi(int(data.get("stamina", INITIAL_STAMINA)), 0, MAX_STAMINA)
	var last_ts := int(data.get("stamina_last_ts", now_ts))
	if cur >= MAX_STAMINA:
		data["stamina"] = MAX_STAMINA
		data["stamina_last_ts"] = now_ts
		if emit_signal:
			stamina_changed.emit(MAX_STAMINA, MAX_STAMINA, 0)
		return
	var elapsed := maxi(0, now_ts - last_ts)
	var gained := int(elapsed / STAMINA_REGEN_SECONDS)
	if gained > 0:
		cur = mini(MAX_STAMINA, cur + gained)
		data["stamina"] = cur
		if cur >= MAX_STAMINA:
			data["stamina_last_ts"] = now_ts
		else:
			data["stamina_last_ts"] = last_ts + gained * STAMINA_REGEN_SECONDS
		save_data()
	if emit_signal:
		stamina_changed.emit(cur, MAX_STAMINA, get_stamina_countdown_secs())

func get_stamina() -> int:
	_sync_stamina_regen(false)
	return int(data.get("stamina", INITIAL_STAMINA))

func get_stamina_countdown_secs() -> int:
	var cur := int(data.get("stamina", INITIAL_STAMINA))
	if cur >= MAX_STAMINA:
		return 0
	var now_ts := int(Time.get_unix_time_from_system())
	var last_ts := int(data.get("stamina_last_ts", now_ts))
	var rem := STAMINA_REGEN_SECONDS - (maxi(0, now_ts - last_ts) % STAMINA_REGEN_SECONDS)
	return clampi(rem, 1, STAMINA_REGEN_SECONDS)

func consume_stamina(cost: int = STAGE_ENTRY_COST) -> bool:
	_sync_stamina_regen(false)
	var cur := int(data.get("stamina", INITIAL_STAMINA))
	if cur < cost:
		return false
	var was_full := (cur >= MAX_STAMINA)
	cur -= cost
	data["stamina"] = cur
	if was_full and cur < MAX_STAMINA:
		data["stamina_last_ts"] = int(Time.get_unix_time_from_system())
	save_data()
	stamina_changed.emit(cur, MAX_STAMINA, get_stamina_countdown_secs())
	return true

func add_stamina(amount: int, allow_overflow: bool = false) -> int:
	if amount <= 0:
		return get_stamina()
	_sync_stamina_regen(false)
	var cap := 150 if allow_overflow else MAX_STAMINA
	var cur := mini(cap, int(data.get("stamina", INITIAL_STAMINA)) + amount)
	data["stamina"] = cur
	if cur >= MAX_STAMINA:
		data["stamina_last_ts"] = int(Time.get_unix_time_from_system())
	save_data()
	stamina_changed.emit(cur, MAX_STAMINA, get_stamina_countdown_secs())
	return cur

func get_item_count(item_id: String) -> int:
	var items: Dictionary = data.get("battle_items", {})
	return maxi(0, int(items.get(item_id, 0)))

func add_item(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	var items: Dictionary = data.get("battle_items", {})
	items[item_id] = maxi(0, int(items.get(item_id, 0))) + amount
	data["battle_items"] = items
	save_data()

func consume_item(item_id: String, amount: int = 1) -> bool:
	var items: Dictionary = data.get("battle_items", {})
	var cur := int(items.get(item_id, 0))
	if cur < amount:
		return false
	items[item_id] = cur - amount
	data["battle_items"] = items
	save_data()
	return true

func get_selected_guardian() -> String:
	return str(data.get("selected_guardian", "earth"))

func set_selected_guardian(guardian_id: String) -> void:
	if ConfigService.GUARDIANS.has(guardian_id):
		data["selected_guardian"] = guardian_id
		save_data()

func record_quest_stat(stat_key: String, delta: int = 1, save_now: bool = false) -> void:
	if delta <= 0:
		return
	var qs: Dictionary = data.get("quest_stats", {})
	qs[stat_key] = maxi(0, int(qs.get(stat_key, 0))) + delta
	data["quest_stats"] = qs
	if save_now:
		save_data()

func get_quest_status(quest_cfg: Dictionary) -> Dictionary:
	var qid := str(quest_cfg["id"])
	var stat_key := str(quest_cfg["stat"])
	var target := maxi(1, int(quest_cfg["target"]))
	var repeatable: bool = bool(quest_cfg.get("repeatable", false))
	var qs: Dictionary = data.get("quest_stats", {})
	var cur := maxi(0, int(qs.get(stat_key, 0)))
	var claimed_list: Array = data.get("claimed_quests", [])
	var claimed: bool = (not repeatable) and (qid in claimed_list)
	return {
		"current": mini(cur, target),
		"raw": cur,
		"target": target,
		"ready": (not claimed) and cur >= target,
		"claimed": claimed,
		"repeatable": repeatable,
	}

func get_claimable_quest_count() -> int:
	var n := 0
	for q in ConfigService.get_quests():
		if get_quest_status(q).get("ready", false):
			n += 1
	return n

func claim_quest_reward(quest_id: String) -> Dictionary:
	for q in ConfigService.get_quests():
		if str(q["id"]) != quest_id:
			continue
		var st := get_quest_status(q)
		if not st.get("ready", false):
			return {}
		var reward_stam := int(q.get("reward_stamina", 0))
		var reward_coins := int(q.get("reward_coins", 0))
		var reward_xp := int(q.get("reward_xp", 0))
		var reward_items: Dictionary = q.get("reward_items", {})
		if reward_stam > 0:
			add_stamina(reward_stam, true)
		if reward_coins > 0:
			data["coins"] = int(data.get("coins", 0)) + reward_coins
		if reward_xp > 0:
			add_commander_xp(reward_xp)
		for ik in reward_items.keys():
			add_item(str(ik), int(reward_items[ik]))
		if bool(st.get("repeatable", false)):
			var stat_key := str(q["stat"])
			var qs: Dictionary = data.get("quest_stats", {})
			qs[stat_key] = maxi(0, int(qs.get(stat_key, 0)) - int(st["target"]))
			data["quest_stats"] = qs
		else:
			var claimed_list: Array = data.get("claimed_quests", [])
			if not (quest_id in claimed_list):
				claimed_list.append(quest_id)
			data["claimed_quests"] = claimed_list
		save_data()
		return q
	return {}
