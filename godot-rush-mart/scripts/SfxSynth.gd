extends AudioStreamPlayer
## Cached shop cues and a separate, quiet generative café loop.
const RATE := 22050
const MUSIC_RATE := 16000
const BAR_FRAMES := 48000 # 80 BPM, four beats
const CHORDS := [[130.81, 261.63, 329.63, 392.0, 440.0],
	[110.0, 220.0, 261.63, 329.63, 392.0],
	[87.31, 174.61, 220.0, 261.63, 329.63],
	[98.0, 196.0, 246.94, 293.66, 329.63]]
const MELODY := [[659.25, 783.99, 880.0], [783.99, 659.25, 523.25],
	[587.33, 659.25, 880.0], [783.99, 587.33, 523.25]]
const NOTES := {
	"tip": [[0.0, 880, 0.14], [0.075, 1320, 0.23]],
	"scan": [[0.0, 1640, 0.085], [0.095, 1120, 0.09], [0.16, 1680, 0.17]],
	"restock": [[0.0, 420, 0.12]],
	"purr": [[0.0, 69, 0.32], [0.27, 74, 0.28], [0.52, 63, 0.28]],
	"upgrade": [[0.0, 523, 0.14], [0.09, 659, 0.14], [0.18, 784, 0.26]],
	"gacha": [[0.0, 440, 0.10], [0.08, 554, 0.10], [0.16, 659, 0.12], [0.25, 880, 0.28]],
	"fever": [[0.0, 523, 0.18], [0.12, 784, 0.18], [0.24, 988, 0.18], [0.36, 1047, 0.35], [0.36, 784, 0.32]]
}
var clips := {}
var music: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var music_frame := 0
var enabled := true
var sleeping := false
var fever_mode := false
var awaiting_gesture := OS.has_feature("web")

func _ready() -> void:
	if DisplayServer.get_name() == "headless": return
	for kind: String in NOTES:
		clips[kind] = synthesize(kind)
	music = AudioStreamPlayer.new()
	music.name = "CafeMusic"
	music.volume_db = -17
	music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = MUSIC_RATE
	generator.buffer_length = 0.32
	music.stream = generator
	add_child(music)
	update_music()

func set_enabled(on: bool) -> void:
	enabled = on
	volume_db = -7.0
	if not enabled: stop()
	update_music()

func stream_suspended(on: bool) -> void:
	sleeping = on
	if on: stop()
	update_music()

func set_fever_tempo(active: bool) -> void:
	fever_mode = active

func wake_on_gesture() -> void:
	if not awaiting_gesture or sleeping: return
	awaiting_gesture = false
	update_music()

func update_music() -> void:
	if music == null: return
	if enabled and not sleeping and not awaiting_gesture:
		if not music.playing:
			music.play()
			playback = music.get_stream_playback() as AudioStreamGeneratorPlayback
			fill_music()
	elif music.playing:
		music.stop()
		playback = null

func _process(_delta: float) -> void:
	fill_music()

func fill_music() -> void:
	if playback == null: return
	for i in playback.get_frames_available():
		var bar := floori(float(music_frame) / BAR_FRAMES)
		var offset := music_frame % BAR_FRAMES
		var t := float(offset) / MUSIC_RATE
		var chord: Array = CHORDS[bar]
		var chord_env := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(2.2, 3.0, t))
		var bass_t := fmod(t, 1.5)
		var bass_env := smoothstep(0.0, 0.04, bass_t) * (1.0 - smoothstep(0.4, 1.15, bass_t))
		var bass := 0.13 * bass_env * sin(TAU * chord[0] * bass_t)
		var left := bass
		var right := bass
		for voice in range(1, 5):
			var phase := TAU * float(chord[voice]) * t + 0.12 * sin(TAU * 0.38 * t)
			var key := chord_env * (0.055 * sin(phase) + 0.010 * sin(phase * 2.0))
			left += key * (1.12 if voice % 2 == 0 else 0.75)
			right += key * (0.75 if voice % 2 == 0 else 1.12)
		var note := mini(2, floori(t))
		var melody_t := t - note - 0.18
		if melody_t > 0.0 and melody_t < 0.66:
			var phase := TAU * float(MELODY[bar][note]) * melody_t
			var env := smoothstep(0.0, 0.035, melody_t) * pow(1.0 - melody_t / 0.66, 2)
			var key := (0.09 * sin(phase) + 0.018 * sin(phase * 2.0)) * env
			left += key
			right += key * 0.82
		playback.push_frame(Vector2(left, right))
		var step := 2 if fever_mode and (i % 3 == 0) else 1
		music_frame = (music_frame + step) % (BAR_FRAMES * CHORDS.size())

func cue(kind: String) -> void:
	if not enabled or sleeping or not clips.has(kind): return
	stream = clips[kind]
	play()

func synthesize(kind: String) -> AudioStreamWAV:
	var length := 0.0
	for note: Array in NOTES[kind]:
		length = maxf(length, float(note[0]) + float(note[2]))
	var frames := ceili(length * RATE)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	for i in frames:
		var time := float(i) / RATE
		var sample := 0.0
		for note: Array in NOTES[kind]:
			var t := time - float(note[0])
			var duration := float(note[2])
			if t < 0 or t >= duration: continue
			var phase := TAU * float(note[1]) * t
			if kind == "restock": phase -= TAU * 1050.0 * t * t
			var wave := sin(phase)
			if kind == "purr": wave = (wave * 0.75 + sin(phase * 3.0) * 0.25) * (0.65 + 0.35 * sin(TAU * t * 23.0))
			var envelope := minf(1, t * 180.0) * pow(1.0 - t / duration, 2)
			sample += 0.3 * wave * envelope
		pcm.encode_s16(2 * i, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip
