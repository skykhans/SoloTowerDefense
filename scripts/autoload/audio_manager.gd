extends Node

const SFX_PATHS: Dictionary = {
	"build": "res://assets/audio/sfx/build.wav",
	"upgrade": "res://assets/audio/sfx/upgrade.wav",
	"hit": "res://assets/audio/sfx/hit.wav",
	"crit": "res://assets/audio/sfx/crit.wav",
	"enemy_death": "res://assets/audio/sfx/enemy-death.wav",
	"victory": "res://assets/audio/sfx/victory.wav",
	"failure": "res://assets/audio/sfx/failure.wav",
	"wave": "res://assets/audio/sfx/wave.wav",
	"boss": "res://assets/audio/sfx/boss.wav",
	"bomb": "res://assets/audio/sfx/bomb.wav",
	"freeze": "res://assets/audio/sfx/freeze.wav",
	"shield": "res://assets/audio/sfx/shield.wav",
	"heal": "res://assets/audio/sfx/heal.wav",
	"sell": "res://assets/audio/sfx/sell.wav",
	"pickup": "res://assets/audio/sfx/pickup.wav",
	"click": "res://assets/audio/sfx/click.wav",
}
const BGM_PATH := "res://assets/audio/sfx/bgm.wav"
const SFX_THROTTLE_MSEC: Dictionary = {
	"hit": 55,
	"crit": 70,
	"pickup": 65,
	"click": 40,
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer = null
var _bgm_stream: AudioStream = null
var _next_player_index: int = 0
var _last_played_msec: Dictionary = {}

func _ready() -> void:
	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	if ResourceLoader.exists(BGM_PATH):
		_bgm_stream = load(BGM_PATH)
		if _bgm_stream is AudioStreamWAV:
			var wav := _bgm_stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = maxi(1, roundi(wav.get_length() * float(wav.mix_rate)))
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.stream = _bgm_stream
	add_child(_bgm_player)
	for _i in range(10):
		var player := AudioStreamPlayer.new()
		player.volume_db = -6.0
		add_child(player)
		_players.append(player)
	sync_audio_settings()

func sync_audio_settings() -> void:
	if _bgm_player == null:
		return
	var bgm_enabled := bool(SaveService.data.get("bgm_enabled", true))
	var bgm_vol := clampf(float(SaveService.data.get("bgm_volume", 0.45)), 0.0, 1.0)
	if not bgm_enabled or bgm_vol <= 0.01 or _bgm_stream == null:
		if _bgm_player.playing:
			_bgm_player.stop()
		return
	_bgm_player.volume_db = linear_to_db(bgm_vol * 0.42)
	if not _bgm_player.playing:
		_bgm_player.play()

func play_sfx(sfx_name: String) -> void:
	if not bool(SaveService.data.get("audio_enabled", true)):
		return
	var vol := clampf(float(SaveService.data.get("sfx_volume", 0.8)), 0.0, 1.0)
	if vol <= 0.01:
		return
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null:
		stream = _streams.get("hit", null) if sfx_name == "crit" else null
	if stream == null or _players.is_empty():
		return
	var min_gap := int(SFX_THROTTLE_MSEC.get(sfx_name, 0))
	if min_gap > 0:
		var now_msec := Time.get_ticks_msec()
		var last_msec := int(_last_played_msec.get(sfx_name, 0))
		if now_msec - last_msec < min_gap:
			return
		_last_played_msec[sfx_name] = now_msec
	var player := _players[_next_player_index]
	_next_player_index = (_next_player_index + 1) % _players.size()
	player.volume_db = linear_to_db(vol * 0.72)
	player.stream = stream
	player.play()
