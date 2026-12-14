extends Node
## Cached shop cues and a pre-rendered cozy lo-fi café loop (zero per-frame GDScript DSP).
## Cues play on a small round-robin pool, so overlapping checkout, tip, favorite
## and gacha chimes do not cut each other off.
const SFX_CHANNELS := 3
const SFX_VOLUME_DB := -7.0
const RATE := 22050
const MUSIC_RATE := 16000
const BAR_FRAMES := 48000 # 80 BPM, four beats (3.0s per bar -> 12.0s loop)
const CHORDS := [[130.81, 261.63, 329.63, 392.0, 440.0],
	[110.0, 220.0, 261.63, 329.63, 392.0],
	[87.31, 174.61, 220.0, 261.63, 329.63],
	[98.0, 196.0, 246.94, 293.66, 329.63]]
const MELODY := [[659.25, 783.99, 880.0], [783.99, 659.25, 523.25],
	[587.33, 659.25, 880.0], [783.99, 587.33, 523.25]]
const NOTES := {
	"door": [[0.0, 1047, 0.19], [0.12, 784, 0.26]],
	"hint": [[0.0, 392, 0.09]],
	"rating": [[0.0, 523, 0.22], [0.10, 659, 0.22], [0.20, 784, 0.24], [0.32, 1047, 0.44], [0.43, 1319, 0.55]],
	"tip": [[0.0, 880, 0.14], [0.075, 1320, 0.23]],
	"scan": [[0.0, 1640, 0.085], [0.095, 1120, 0.09], [0.16, 1680, 0.17]],
	"restock": [[0.0, 420, 0.12]],
	"purr": [[0.0, 69, 0.32], [0.27, 74, 0.28], [0.52, 63, 0.28]],
	"upgrade": [[0.0, 523, 0.14], [0.09, 659, 0.14], [0.18, 784, 0.26]],
	"gacha": [[0.0, 440, 0.10], [0.08, 554, 0.10], [0.16, 659, 0.12], [0.25, 880, 0.28]],
	"fever": [[0.0, 523, 0.18], [0.12, 784, 0.18], [0.24, 988, 0.18], [0.36, 1047, 0.35], [0.36, 784, 0.32]]
}

var clips := {}
var channels: Array[AudioStreamPlayer] = []
var next_channel := 0
var music: AudioStreamPlayer
var enabled := true
var sleeping := false
var fever_mode := false
var awaiting_gesture := OS.has_feature("web")

func _ready() -> void:
	for i in SFX_CHANNELS:
		var player := AudioStreamPlayer.new()
		player.name = "Sfx%d" % i
		player.volume_db = SFX_VOLUME_DB
		add_child(player)
		channels.append(player)
	if DisplayServer.get_name() == "headless": return
	for kind: String in NOTES:
		clips[kind] = synthesize(kind)
	music = AudioStreamPlayer.new()
	music.name = "CafeMusic"
	music.volume_db = -17.0
	music.stream = synthesize_cafe_loop()
	add_child(music)
	update_music()

func set_enabled(on: bool) -> void:
	enabled = on
	if not enabled: stop_cues()
	update_music()

func stream_suspended(on: bool) -> void:
	sleeping = on
	if on: stop_cues()
	update_music()

func set_fever_tempo(active: bool) -> void:
	if fever_mode == active: return
	fever_mode = active
	if music != null:
		music.pitch_scale = 1.10 if fever_mode else 1.0

func wake_on_gesture() -> void:
	if not awaiting_gesture or sleeping: return
	awaiting_gesture = false
	update_music()

func update_music() -> void:
	if music == null: return
	music.pitch_scale = 1.10 if fever_mode else 1.0
	if enabled and not sleeping and not awaiting_gesture:
		if not music.playing:
			music.play()
	elif music.playing:
		music.stop()

func cue(kind: String) -> void:
	if not enabled or sleeping or not clips.has(kind) or channels.is_empty(): return
	var player := channels[next_channel]
	next_channel = (next_channel + 1) % channels.size()
	player.stream = clips[kind]
	player.play()

func stop_cues() -> void:
	for player in channels: player.stop()

func synthesize_cafe_loop() -> AudioStreamWAV:
	var total_frames := BAR_FRAMES * CHORDS.size()
	var pcm := PackedByteArray()
	pcm.resize(total_frames * 4) # stereo 16-bit
	for frame in total_frames:
		var bar := floori(float(frame) / float(BAR_FRAMES))
		var offset := frame % BAR_FRAMES
		var t := float(offset) / float(MUSIC_RATE)
		var chord: Array = CHORDS[bar]
		var chord_env := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(2.2, 3.0, t))
		var bass_t := fmod(t, 1.5)
		var bass_env := smoothstep(0.0, 0.04, bass_t) * (1.0 - smoothstep(0.4, 1.15, bass_t))
		var bass := 0.13 * bass_env * sin(TAU * float(chord[0]) * bass_t)
		var left := bass
		var right := bass
		for voice in range(1, 5):
			var phase := TAU * float(chord[voice]) * t + 0.12 * sin(TAU * 0.38 * t)
			var key := chord_env * (0.055 * sin(phase) + 0.010 * sin(phase * 2.0))
			left += key * (1.12 if voice % 2 == 0 else 0.75)
			right += key * (0.75 if voice % 2 == 0 else 1.12)
		var note := mini(2, floori(t))
		var melody_t := t - float(note) - 0.18
		if melody_t > 0.0 and melody_t < 0.66:
			var phase := TAU * float(MELODY[bar][note]) * melody_t
			var env := smoothstep(0.0, 0.035, melody_t) * pow(1.0 - melody_t / 0.66, 2.0)
			var key := (0.09 * sin(phase) + 0.018 * sin(phase * 2.0)) * env
			left += key
			right += key * 0.82
		pcm.encode_s16(frame * 4, roundi(clampf(left, -1.0, 1.0) * 32767.0))
		pcm.encode_s16(frame * 4 + 2, roundi(clampf(right, -1.0, 1.0) * 32767.0))
	var loop := AudioStreamWAV.new()
	loop.format = AudioStreamWAV.FORMAT_16_BITS
	loop.stereo = true
	loop.mix_rate = MUSIC_RATE
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = total_frames
	loop.data = pcm
	return loop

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
