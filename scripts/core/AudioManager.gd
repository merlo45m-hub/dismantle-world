extends Node

const SFX_FILES: Dictionary = {
	"hit_wood": "res://assets/audio/hit_wood.wav",
	"hit_metal": "res://assets/audio/hit_metal.wav",
	"deflect": "res://assets/audio/deflect.wav",
	"break": "res://assets/audio/break.wav",
	"pickup": "res://assets/audio/pickup.wav",
	"upgrade": "res://assets/audio/upgrade.wav",
	"hurt": "res://assets/audio/hurt.wav",
	"hop": "res://assets/audio/hop.wav"
}

const POOL_SIZE: int = 6

var is_muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0

func _ready() -> void:
	for key in SFX_FILES:
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	
	for i in range(POOL_SIZE):
		var p = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		set_muted(save.saved_muted)

func set_muted(muted: bool) -> void:
	is_muted = muted
	AudioServer.set_bus_mute(0, is_muted)

func play(sfx_name: String, pitch_jitter: float = 0.08, volume_db: float = -4.0) -> void:
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func play_cue(cue_name: String) -> void:
	match cue_name:
		"laser":
			play("hit_metal", 0.04, -5.0)
		"enrage":
			play("hurt", 0.02, -2.0)
		"cook":
			play("upgrade", 0.06, -4.0)
		"poi":
			play("pickup", 0.03, -2.0)
		_:
			play("pickup", 0.08, -5.0)
