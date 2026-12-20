extends Node
## Zero-Asset Procedural Pixel SFX Synthesizer (Godot 4.3).
## Generates crisp retro square/sine chimes for UI clicks, 「识破！」 stamps,
## foil tear ticks, rhythm hits, and BL-10 PRISTINE fanfare.
## Gracefully no-ops in headless dummy audio mode so CI tests remain silent & clean.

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
	_gen.buffer_length = 0.25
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


func play_click() -> void:
	play_tone(620.0, 0.04, 0.10, true)


func play_spot_stamp() -> void:
	play_tone(180.0, 0.14, 0.22, true)


func play_hit_perfect() -> void:
	play_tone(880.0, 0.07, 0.14, false)


func play_hit_miss() -> void:
	play_tone(160.0, 0.10, 0.14, true)


func play_bl10_fanfare() -> void:
	# Quick upward major triad chime (safe single-pass buffer write)
	play_tone(523.25, 0.09, 0.16, false)
	play_tone(659.25, 0.09, 0.16, false)
	play_tone(783.99, 0.14, 0.18, false)


func play_hammer_sold() -> void:
	play_tone(440.0, 0.12, 0.18, true)
