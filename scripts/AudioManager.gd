class_name GameAudioManager
extends Node


const SAMPLE_RATE := 22050
const SFX_NAMES := ["shot", "explosion", "water", "fire", "click", "meteor", "gold_flip", "victory", "card_lift", "star_chime"]

var sfx_streams: Dictionary = {}
var sfx_muted: bool = false
var bgm_muted: bool = false
var no_music_mode: bool = false

var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 9001
	no_music_mode = _detect_no_music_flag()
	_synthesize_all_sfx()
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_players.append(p)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	add_child(_bgm_player)


func _detect_no_music_flag() -> bool:
	for arg in OS.get_cmdline_args():
		if arg == "--no-music":
			return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--no-music":
			return true
	if FileAccess.file_exists("res://data/no_music.flag"):
		return true
	return false


func is_music_disabled() -> bool:
	return no_music_mode or not has_personal_bgm()


func has_personal_bgm() -> bool:
	if no_music_mode:
		return false
	return DirAccess.dir_exists_absolute("res://assets/bgm") and _list_bgm_files().size() > 0


func _list_bgm_files() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open("res://assets/bgm")
	if d == null:
		return out
	d.list_dir_begin()
	var fn := d.get_next()
	while not fn.is_empty():
		if not d.current_is_dir() and (fn.ends_with(".ogg") or fn.ends_with(".mp3") or fn.ends_with(".wav")):
			out.append("res://assets/bgm/" + fn)
		fn = d.get_next()
	d.list_dir_end()
	return out


func set_sfx_muted(muted: bool, persist: bool = true) -> void:
	sfx_muted = muted
	if muted:
		for player in _sfx_players:
			player.stop()
	if persist:
		var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
		if store != null:
			store.set_sfx_muted(muted)


func set_bgm_muted(muted: bool, persist: bool = true) -> void:
	bgm_muted = muted
	if _bgm_player != null and muted:
		_bgm_player.stop()
	if persist:
		var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
		if store != null:
			store.set_bgm_muted(muted)


func play_sfx(name: String, volume_db: float = -6.0) -> bool:
	if sfx_muted or not sfx_streams.has(name):
		return false
	if DisplayServer.get_name() == "headless":
		return true
	for p in _sfx_players:
		if not p.playing:
			p.stream = sfx_streams[name]
			p.volume_db = volume_db
			p.play()
			return true
	if not _sfx_players.is_empty():
		_sfx_players[0].stream = sfx_streams[name]
		_sfx_players[0].volume_db = volume_db
		_sfx_players[0].play()
		return true
	return false


func play_personal_bgm(index: int = 0) -> bool:
	if is_music_disabled() or bgm_muted or _bgm_player == null:
		return false
	var files := _list_bgm_files()
	if files.is_empty():
		return false
	var stream := load(files[index % files.size()]) as AudioStream
	if stream == null:
		return false
	_bgm_player.stream = stream
	_bgm_player.volume_db = -10.0
	if DisplayServer.get_name() != "headless":
		_bgm_player.play()
	return true


func _synthesize_all_sfx() -> void:
	sfx_streams["shot"] = _make_sweep(0.18, 320.0, 70.0, 0.35, 0.45)
	sfx_streams["explosion"] = _make_sweep(0.36, 130.0, 32.0, 0.65, 0.70)
	sfx_streams["water"] = _make_sweep(0.24, 520.0, 210.0, 0.50, 0.30)
	sfx_streams["fire"] = _make_sweep(0.22, 680.0, 340.0, 0.60, 0.25)
	sfx_streams["click"] = _make_tone(0.05, [880.0, 1320.0], 0.28)
	sfx_streams["meteor"] = _make_sweep(0.40, 1200.0, 260.0, 0.22, 0.38)
	sfx_streams["star_chime"] = _make_arpeggio([659.26,987.77,1318.51,1975.53,2637.02], .054, .26)
	sfx_streams["card_lift"] = _make_sweep(.32,285.,1240.,.38,.18)
	sfx_streams["gold_flip"] = _make_tone(0.45, [523.25, 659.25, 783.99, 1046.5], 0.42)
	sfx_streams["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.11, 0.40)


func _build_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	return wav


func _make_sweep(duration: float, f0: float, f1: float, noise_mix: float, gain: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.5)
		var tone := sin(phase) * (1.0 - noise_mix) + _rng.randf_range(-1.0, 1.0) * noise_mix
		var sample := int(clampf(tone * env * gain, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, sample)
	return _build_wav(bytes)


func _make_tone(duration: float, freqs: Array, gain: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(max(1, n - 1))
		var sec := float(i) / float(SAMPLE_RATE)
		var env := minf(1.0, t * 18.0) * pow(1.0 - t, 1.6)
		var acc := 0.0
		for f in freqs:
			acc += sin(TAU * float(f) * sec)
		acc /= float(max(1, freqs.size()))
		var sample := int(clampf(acc * env * gain, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, sample)
	return _build_wav(bytes)


func _make_arpeggio(freqs: Array, step_sec: float, gain: float) -> AudioStreamWAV:
	var total := step_sec * float(freqs.size()) + 0.16
	var n := int(SAMPLE_RATE * total)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var sec := float(i) / float(SAMPLE_RATE)
		var idx := mini(freqs.size() - 1, int(sec / step_sec))
		var local_t := fmod(sec, step_sec) / step_sec
		var env := pow(1.0 - clampf(sec / total, 0.0, 1.0), 1.2) * (0.7 + 0.3 * (1.0 - local_t))
		var freq := float(freqs[idx])
		var wave := sin(TAU * freq * sec) * 0.7 + sin(TAU * freq * 2.0 * sec) * 0.3
		var sample := int(clampf(wave * env * gain, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, sample)
	return _build_wav(bytes)
