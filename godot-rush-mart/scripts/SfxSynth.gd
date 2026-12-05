extends AudioStreamPlayer
## Short synthesized cues, cached once instead of running an always-on stream.
const RATE := 22050
const NOTES := {
	"scan": [[0.0, 1640, 0.085], [0.095, 1120, 0.09], [0.16, 1680, 0.17]],
	"restock": [[0.0, 420, 0.12]],
	"purr": [[0.0, 69, 0.32], [0.27, 74, 0.28], [0.52, 63, 0.28]],
	"upgrade": [[0.0, 523, 0.14], [0.09, 659, 0.14], [0.18, 784, 0.26]],
	"fever": [[0.0, 523, 0.18], [0.12, 784, 0.18], [0.24, 988, 0.18], [0.36, 1047, 0.35], [0.36, 784, 0.32]]
}
var clips := {}

func _ready() -> void:
	if DisplayServer.get_name() == "headless": return
	for kind: String in NOTES:
		clips[kind] = synthesize(kind)

func cue(kind: String) -> void:
	if not clips.has(kind): return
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
