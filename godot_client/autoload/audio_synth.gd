extends Node
## Zero-Asset Procedural Pixel SFX Synthesizer (Godot 4.3, v1.1.0 Polish).
## Expanded 0.65s audio buffer prevents fanfare truncation, adds BPM quarter-note beat ticks,
## foil tear ticks, progressive subgrade flip chimes, and crisp 「识破！」 stamp hits.

var muted: bool = false
var _player: AudioStreamPlayer
var _gen: AudioStreamGenerator
var _headless: bool = false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		return
	_gen = AudioStreamGenerator.new()
	_gen.mix_rate = 22050.0
	_gen.buffer_length = 0.65
	_player = AudioStreamPlayer.new()
	_player.stream = _gen
	add_child(_player)


func play_tone(freq_hz: float, duration_s: float = 0.08, volume: float = 0.16, square: bool = false) -> void:
	if muted or _headless or _player == null:
		return
	if not _player.playing:
		_player.play()
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var rate := _gen.mix_rate
	var frames := mini(int(rate * duration_s), pb.get_frames_available())
	var phase := 0.0
	var inc := freq_hz / rate
	for i in range(frames):
		var env := 1.0 - float(i) / maxf(float(frames), 1.0)
		var sample := (1.0 if sin(phase * TAU) >= 0.0 else -1.0) if square else sin(phase * TAU)
		pb.push_frame(Vector2.ONE * (sample * env * volume))
		phase = fmod(phase + inc, 1.0)


func play_arpeggio(freqs: Array, step_s: float = 0.08, volume: float = 0.16, square: bool = false) -> void:
	for f in freqs:
		play_tone(float(f), step_s, volume, square)


func play_click() -> void:
	play_tone(640.0, 0.035, 0.10, true)


func play_spot_stamp() -> void:
	play_arpeggio([220.0, 145.0], 0.08, 0.22, true)


func play_beat_tick(accent: bool = false) -> void:
	play_tone(520.0 if accent else 360.0, 0.03, 0.09 if accent else 0.06, true)


func play_hit_perfect() -> void:
	play_arpeggio([784.0, 1046.5], 0.045, 0.14, false)


func play_hit_miss() -> void:
	play_tone(150.0, 0.11, 0.15, true)


func play_reveal_flip(sub_idx: int) -> void:
	var scale := [440.0, 493.88, 587.33, 659.25]
	play_tone(scale[clampi(sub_idx, 0, 3)], 0.075, 0.15, false)


func play_tear_zip() -> void:
	play_arpeggio([320.0, 480.0, 720.0], 0.03, 0.10, true)


func play_bl10_fanfare() -> void:
	# Complete 4-note rising golden chime fitting cleanly inside 0.65s buffer!
	play_arpeggio([523.25, 659.25, 783.99, 1046.50], 0.095, 0.17, false)


func play_hammer_sold() -> void:
	play_arpeggio([330.0, 440.0], 0.08, 0.18, true)
