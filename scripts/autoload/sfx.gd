extends Node
## Every sound is generated here in code, so the project ships no audio files
## and there are no licences to track. Each law has its own sound.

const RATE := 22050
const VOICES := 10

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _room_hum: AudioStreamPlayer
var _echo_hum: AudioStreamPlayer
var _hum_wanted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	# Lightness rises, Stillness is one flat held tone.
	_sounds["take_light"] = _tone(0.45, [420.0, 630.0], 1.7, 3.0, 0.0)
	_sounds["give_light"] = _tone(0.55, [320.0, 480.0, 640.0], 2.0, 3.0, 0.0)
	_sounds["take_still"] = _tone(0.40, [520.0, 523.0], 1.0, 4.0, 0.0)
	_sounds["give_still"] = _tone(0.70, [260.0, 390.0, 262.0], 1.0, 4.0, 0.02)
	_sounds["swap_in"] = _tone(0.80, [220.0, 331.0, 110.0], 0.5, 2.2, 0.10)
	_sounds["swap_out"] = _tone(0.80, [110.0, 166.0, 220.0], 2.0, 2.2, 0.10)
	_sounds["step"] = _tone(0.09, [95.0], 0.6, 9.0, 0.35)
	_sounds["land"] = _tone(0.16, [70.0], 0.6, 7.0, 0.4)
	_sounds["thud"] = _tone(0.35, [52.0, 78.0], 0.6, 6.0, 0.35)
	_sounds["door"] = _tone(1.30, [48.0, 72.0, 97.0], 1.25, 1.2, 0.18)
	_sounds["plate"] = _tone(0.30, [180.0, 90.0], 0.8, 6.0, 0.08)
	_sounds["fragment"] = _tone(1.30, [659.0, 988.0, 1319.0], 1.0, 2.5, 0.0)
	_sounds["deny"] = _tone(0.20, [150.0, 158.0], 0.9, 5.0, 0.03)
	_sounds["click"] = _tone(0.06, [700.0], 0.8, 8.0, 0.0)
	_sounds["hint"] = _tone(0.50, [494.0, 740.0], 1.0, 3.5, 0.0)
	_room_hum = _hum([55.0, 82.5, 110.0], 0.5)
	_echo_hum = _hum([49.0, 98.5, 147.0, 233.0], 0.25)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _sounds[sound]
	player.volume_db = volume_db - 8.0
	player.pitch_scale = pitch
	player.play()


func set_ambience(on: bool) -> void:
	_hum_wanted = on


func _process(delta: float) -> void:
	var room_level := (1.0 - Echo.blend) if _hum_wanted else 0.0
	var echo_level := Echo.blend if _hum_wanted else 0.0
	_fade(_room_hum, room_level, delta)
	_fade(_echo_hum, echo_level, delta)


func _fade(player: AudioStreamPlayer, target: float, delta: float) -> void:
	var level := move_toward(db_to_linear(player.volume_db), target * 0.22, delta * 0.4)
	player.volume_db = linear_to_db(maxf(level, 0.0001))
	if level > 0.001 and not player.playing:
		player.play()
	elif level <= 0.001 and player.playing:
		player.stop()


## `glide` is how far the pitch travels by the end: 2.0 is up an octave.
func _tone(seconds: float, notes: Array, glide: float, decay: float, noise: float) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phases := PackedFloat32Array()
	phases.resize(notes.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(notes)
	var rough := 0.0
	for i in count:
		var t := float(i) / count
		var bend := lerpf(1.0, glide, t)
		var sample := 0.0
		for n in notes.size():
			phases[n] += TAU * notes[n] * bend / RATE
			sample += sin(phases[n])
		sample /= notes.size()
		rough = lerpf(rough, rng.randf_range(-1.0, 1.0), 0.25)
		sample = sample * (1.0 - noise) + rough * noise * 2.0
		sample *= minf(t * 60.0, 1.0) * exp(-decay * t) * minf((1.0 - t) * 12.0, 1.0)
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 26000.0))
	return _wav(data, RATE)


## A four second drone. Pitches are rounded so that the loop has no click.
func _hum(notes: Array, tremble: float) -> AudioStreamPlayer:
	var rate := 11025
	var seconds := 4.0
	var count := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var sample := 0.0
		for n in notes.size():
			var pitch := roundf(notes[n] * seconds) / seconds
			sample += sin(TAU * pitch * t) * (0.6 + 0.4 * sin(TAU * tremble * (n + 1) * t)) / (n + 1)
		data.encode_s16(i * 2, int(clampf(sample / 2.5, -1.0, 1.0) * 26000.0))
	var stream := _wav(data, rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -80.0
	add_child(player)
	return player


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream
