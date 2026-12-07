class_name WaveSpawnSystem
extends RefCounted

var _wave: Dictionary = {}
var _entry_index: int = 0
var _spawned_in_entry: int = 0
var _timer: float = 0.0
var _active: bool = false

func start_wave(wave_def: Dictionary) -> void:
	_wave = wave_def
	_entry_index = 0
	_spawned_in_entry = 0
	_timer = 0.0
	_active = true

func stop() -> void:
	_wave = {}
	_active = false

func is_active() -> bool:
	return _active

func tick(dt: float) -> Array[Dictionary]:
	if _wave.is_empty() or not _active:
		return []

	var spawned: Array[Dictionary] = []
	var entries: Array = _wave.get("entries", [])
	_timer -= dt

	while _active and _timer <= 0.0:
		if _entry_index >= entries.size():
			_active = false
			break
		var entry: Dictionary = entries[_entry_index]
		if int(entry["count"]) <= 0:
			_entry_index += 1
			_spawned_in_entry = 0
			continue
		spawned.append(entry)
		_spawned_in_entry += 1

		if _spawned_in_entry >= int(entry["count"]):
			_entry_index += 1
			_spawned_in_entry = 0

		var interval := float(entry["interval"])
		if _entry_index < entries.size() and _spawned_in_entry == 0:
			interval = maxf(interval, 0.85)
		_timer += interval

	return spawned
