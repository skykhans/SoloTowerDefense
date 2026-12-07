class_name LootDrop
extends Node2D

const GOLD_TEX: Texture2D = preload("res://assets/textures/ui/icon_gold.png")
const CHIP_TEX: Texture2D = preload("res://assets/textures/ui/icon_boost.png")
const REPAIR_TEX: Texture2D = preload("res://assets/textures/ui/icon_lives.png")
const STAMINA_TEX: Texture2D = preload("res://assets/textures/ui/icon_stamina.png")
const BOMB_TEX: Texture2D = preload("res://assets/textures/ui/icon_orbital.png")
const FREEZE_TEX: Texture2D = preload("res://assets/textures/ui/icon_freeze.png")
const SHIELD_TEX: Texture2D = preload("res://assets/textures/ui/icon_shield.png")
const HEAL_TEX: Texture2D = preload("res://assets/textures/ui/icon_heal.png")

signal collected(drop_type: String, value: int, pos: Vector2)

var drop_type: String = "gold" # gold, chip, repair, stamina, item_bomb, item_freeze, item_shield, item_heal
var value: int = 30
var _life: float = 0.72
var _elapsed: float = 0.0
var _collected: bool = false
var _start_pos: Vector2 = Vector2.ZERO
var _fly_target: Vector2 = Vector2(-180.0, -320.0)

func setup(type_id: String, pos: Vector2, val: int) -> void:
	drop_type = type_id
	position = pos
	_start_pos = pos
	value = val
	_life = 0.65 if type_id == "gold" else 0.95
	_elapsed = 0.0
	_collected = false
	_fly_target = Vector2(-180.0, -315.0) if type_id == "gold" else pos + Vector2(0.0, -45.0)

func try_collect_at(local_pos: Vector2, radius: float = 28.0) -> bool:
	if _collected:
		return false
	if position.distance_squared_to(local_pos) <= radius * radius:
		_collect()
		return true
	return false

func _collect() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(drop_type, value, position)
	queue_free()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed <= 0.25:
		# Little pop bounce up on spawn
		var hop := sin((_elapsed / 0.25) * PI) * 18.0
		position = _start_pos + Vector2(0.0, -hop)
	else:
		# Auto-magnetize smoothly to collection point & pick up automatically
		var fly_t := clampf((_elapsed - 0.25) / maxf(0.15, _life - 0.25), 0.0, 1.0)
		position = _start_pos.lerp(_fly_target, fly_t * fly_t)
	if _elapsed >= _life:
		_collect()
		return
	queue_redraw()

func _draw() -> void:
	var bob := sin(_elapsed * 5.0) * 3.0
	var center := Vector2(0.0, bob)
	var col := Color(1.0, 0.85, 0.25)
	if drop_type == "chip":
		col = Color(0.75, 0.45, 1.0)
	elif drop_type == "repair":
		col = Color(0.32, 0.95, 0.55)
	elif drop_type == "stamina":
		col = Color(0.28, 0.92, 0.64)
	elif drop_type.begins_with("item_"):
		col = Color(0.36, 0.82, 1.0)

	var pulse := 1.0 + sin(_elapsed * 6.0) * 0.12
	draw_circle(center, 16.0 * pulse, Color(col.r, col.g, col.b, 0.22))
	draw_arc(center, 14.0 * pulse, 0.0, TAU, 20, Color(col.r, col.g, col.b, 0.9), 1.8)
	var tex := GOLD_TEX
	match drop_type:
		"chip":
			tex = CHIP_TEX
		"repair":
			tex = REPAIR_TEX
		"stamina":
			tex = STAMINA_TEX
		"item_bomb":
			tex = BOMB_TEX
		"item_freeze":
			tex = FREEZE_TEX
		"item_shield":
			tex = SHIELD_TEX
		"item_heal":
			tex = HEAL_TEX
	draw_texture_rect(tex, Rect2(center - Vector2(10.0, 10.0), Vector2(20.0, 20.0)), false)
