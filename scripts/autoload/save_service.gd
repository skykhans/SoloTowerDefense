extends Node

const SAVE_PATH := "user://save_data.json"

var data: Dictionary = {}

func _ready() -> void:
	load_save()

func create_default_save() -> Dictionary:
	return {
		"version": 1,
		"best_wave": 1,
		"unlocked_levels": [1],
		"selected_level": 1,
		"coins": 0,
		"gems": 0,
		"unlocked_towers": ["rapid", "cannon", "frost"],
		"tutorial_completed": false,
		"audio_enabled": true,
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
	return data

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))

func reset_save() -> Dictionary:
	data = create_default_save()
	save_data()
	return data

func is_level_unlocked(level_id: int) -> bool:
	return level_id in data.get("unlocked_levels", [1])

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
