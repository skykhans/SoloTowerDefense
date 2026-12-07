extends Node

var last_result: Dictionary = {}

func set_result(result_data: Dictionary) -> void:
	last_result = result_data.duplicate(true)

func get_result() -> Dictionary:
	return last_result

func clear_result() -> void:
	last_result = {}
