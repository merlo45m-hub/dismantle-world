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
var volume_step: int = 2 # 2 = 100%, 1 = 50% (-6dB), 0 = MUTED
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _boss_pulse_timer: float = 0.0
var _boss_beat_count: int = 0
var _boss_scan_timer: float = 0.0
var _boss_in_range: bool = false
var _ambient_player: AudioStreamPlayer = null
var _current_ambient_region: int = -1
var _drone_cache: Dictionary = {}
var _last_play_ms: Dictionary = {}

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
	
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientDrone"
	_ambient_player.bus = "Master"
	_ambient_player.volume_db = -19.0
	add_child(_ambient_player)
	
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		set_volume_step(save.saved_volume_step)
	
	var wp = get_node_or_null("/root/WorldProgression")
	var initial_region = wp.current_region if wp != null else 1
	update_ambient_region(initial_region)

func _generate_drone_wav(region_id: int) -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	
	var sample_count: int = 44100
	wav.loop_begin = 0
	wav.loop_end = sample_count
	
	var base_freq: float = 65.4
	var overtone_freq: float = 130.8
	match region_id:
		2:
			base_freq = 43.65
			overtone_freq = 87.3
		3:
			base_freq = 55.0
			overtone_freq = 110.0
		4:
			base_freq = 73.42
			overtone_freq = 146.83
		_:
			base_freq = 65.4
			overtone_freq = 130.8
	
	var data = PackedByteArray()
	data.resize(sample_count * 2)
	var two_pi: float = TAU
	var inv_rate: float = 1.0 / 22050.0
	
	for i in range(sample_count):
		var t: float = float(i) * inv_rate
		var trem: float = 0.85 + 0.15 * sin(two_pi * 0.5 * t)
		var s1: float = sin(two_pi * base_freq * t) * 0.60
		var s2: float = sin(two_pi * overtone_freq * t) * 0.25
		var s3: float = sin(two_pi * (base_freq * 3.0) * t) * 0.10
		var val: float = (s1 + s2 + s3) * trem
		var s16: int = clampi(int(val * 22000.0), -32768, 32767)
		data.encode_s16(i * 2, s16)
	
	wav.data = data
	return wav

func update_ambient_region(region_id: int) -> void:
	if _current_ambient_region == region_id and _ambient_player != null and _ambient_player.playing:
		return
	_current_ambient_region = region_id
	if _ambient_player == null:
		return
	var stream: AudioStreamWAV = _drone_cache.get(region_id) as AudioStreamWAV
	if stream == null:
		stream = _generate_drone_wav(region_id)
		_drone_cache[region_id] = stream
	_ambient_player.stream = stream
	if not is_muted:
		_ambient_player.play()

func _process(delta: float) -> void:
	if is_muted:
		return
	_boss_scan_timer -= delta
	if _boss_scan_timer <= 0.0:
		_boss_scan_timer = 0.25
		_boss_in_range = false
		var tree := get_tree()
		if tree != null:
			var players = tree.get_nodes_in_group("player")
			var has_player: bool = not players.is_empty() and is_instance_valid(players[0]) and players[0] is Node3D
			var ppos: Vector3 = (players[0] as Node3D).global_position if has_player else Vector3.ZERO
			for b in tree.get_nodes_in_group("boss"):
				if is_instance_valid(b) and b is EnemyUnit and b.current_health > 0:
					if not has_player or b.global_position.distance_to(ppos) <= 28.0:
						_boss_in_range = true
						break
	
	if _boss_in_range:
		_boss_pulse_timer -= delta
		if _boss_pulse_timer <= 0.0:
			_boss_pulse_timer = 0.65
			_boss_beat_count += 1
			if _boss_beat_count % 2 == 1:
				play("deflect", 0.03, -16.0)
			else:
				play("hit_metal", 0.04, -18.0)
	else:
		_boss_pulse_timer = 0.4
		_boss_beat_count = 0

func set_volume_step(step: int) -> void:
	volume_step = clampi(step, 0, 2)
	is_muted = (volume_step == 0)
	AudioServer.set_bus_mute(0, is_muted)
	match volume_step:
		2:
			AudioServer.set_bus_volume_db(0, 0.0)
		1:
			AudioServer.set_bus_volume_db(0, -6.0)
		0:
			AudioServer.set_bus_volume_db(0, -80.0)
	if _ambient_player != null:
		if is_muted:
			_ambient_player.stop()
		elif _current_ambient_region > 0 and not _ambient_player.playing:
			_ambient_player.play()

func set_muted(muted: bool) -> void:
	set_volume_step(0 if muted else 2)

func cycle_volume() -> int:
	var next_step = 2 if volume_step == 0 else (volume_step - 1)
	set_volume_step(next_step)
	return volume_step

func get_volume_label() -> String:
	match volume_step:
		2:
			return "Audio: 100%"
		1:
			return "Audio: 50%"
		_:
			return "Audio: MUTED"

func play(sfx_name: String, pitch_jitter: float = 0.08, volume_db: float = -4.0) -> void:
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_ms.get(sfx_name, -1000))
	if now_ms - prev_ms < 30:
		return
	_last_play_ms[sfx_name] = now_ms
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = clampf(1.0 + randf_range(-pitch_jitter, pitch_jitter), 0.5, 2.0)
	p.play()

func play_cue(cue_name: String) -> void:
	match cue_name:
		"laser":
			play("hit_metal", 0.04, -5.0)
		"enrage":
			play("hurt", 0.02, -2.0)
		"boss_enrage":
			play("hurt", 0.02, 2.0)
		"cook":
			play("upgrade", 0.06, -4.0)
		"poi":
			play("pickup", 0.03, -2.0)
		"footstep":
			play("hit_wood", 0.16, -22.0)
		"swing":
			play("deflect", 0.14, -14.0)
		"mine_set":
			play("hit_metal", 0.06, -6.0)
		"refine":
			play("upgrade", 0.08, -3.0)
		"klaxon":
			play("hurt", 0.04, 1.0)
		"overload":
			play("break", 0.05, 0.5)
		"supply_drop":
			play("hop", 0.04, -2.0)
		"boss_summon":
			play("hurt", 0.08, -1.0)
		"trade":
			play("pickup", 0.05, -3.0)
		_:
			play("pickup", 0.08, -5.0)

func set_combat_intensity(intensity: float) -> void:
	if _ambient_player == null:
		return
	var t: float = clampf(intensity, 0.0, 1.0)
	_ambient_player.pitch_scale = lerpf(1.0, 1.18, t)
	_ambient_player.volume_db = lerpf(-19.0, -13.0, t)

func _exit_tree() -> void:
	clear_caches()

func clear_caches() -> void:
	for p in _players:
		if p != null:
			p.stop()
			p.stream = null
	if _ambient_player != null:
		_ambient_player.stop()
		_ambient_player.stream = null
	_drone_cache.clear()
	_streams.clear()
