extends RefCounted

enum Kind {
	PLAY, PAUSE, BOOK, QUESTS, LOADOUT,
	PREV, NEXT, PIN, PORTAL, RESTART,
	CLOSE, SETTINGS, HOME, HELP, EXIT,
	TARGET, UPGRADE, SELL, AUTO, SPEED,
	SOUND, MUTE, CHECK, GIFT, SPARK,
}

const ATLAS := preload("res://assets/textures/ui/actions.png")
const TILE_SIZE := 48
const COLUMNS := 5

static var _textures: Array[AtlasTexture] = _build_textures()

static func _build_textures() -> Array[AtlasTexture]:
	var textures: Array[AtlasTexture] = []
	for index in range(Kind.size()):
		@warning_ignore("integer_division")
		var origin := Vector2(index % COLUMNS, index / COLUMNS) * TILE_SIZE
		var tile := AtlasTexture.new()
		tile.atlas = ATLAS
		tile.region = Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE))
		tile.filter_clip = true
		textures.append(tile)
	return textures

static func texture(kind: Kind) -> AtlasTexture:
	return _textures[kind]

static func apply(button: Button, kind: Kind, hint: String, icon_size: int = 26) -> void:
	apply_texture(button, texture(kind), hint, icon_size)

static func apply_texture(button: Button, icon: Texture2D, hint: String, icon_size: int) -> void:
	button.icon = icon
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_value(button, button.text)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", icon_size)
	describe(button, hint)

static func set_value(button: Button, value: String) -> void:
	button.text = value
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if value.is_empty() else HORIZONTAL_ALIGNMENT_LEFT

static func describe(button: Button, hint: String) -> void:
	button.tooltip_text = hint
	button.accessibility_name = hint
