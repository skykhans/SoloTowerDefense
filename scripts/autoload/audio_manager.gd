extends Node

const SFX_PATHS: Dictionary = {
	"build": "res://assets/audio/sfx/build.wav",
	"upgrade": "res://assets/audio/sfx/upgrade.wav",
	"hit": "res://assets/audio/sfx/hit.wav",
	"enemy_death": "res://assets/audio/sfx/enemy-death.wav",
	"victory": "res://assets/audio/sfx/victory.wav",
	"failure": "res://assets/audio/sfx/failure.wav",
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_index: int = 0

func _ready() -> void:
	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	for i in range(8):
		var player := AudioStreamPlayer.new()
		player.volume_db = -6.0
		add_child(player)
		_players.append(player)

func play_sfx(sfx_name: String) -> void:
	if not SaveService.data.get("audio_enabled", true):
		return
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null or _players.is_empty():
		return
	var player := _players[_next_player_index]
	_next_player_index = (_next_player_index + 1) % _players.size()
	player.stream = stream
	player.play()
