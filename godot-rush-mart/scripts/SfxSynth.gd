extends AudioStreamPlayer

var playback: AudioStreamGeneratorPlayback
var tones: Array = []
var clock := 0.0
const RATE := 22050.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = RATE
	generator.buffer_length = 0.12
	stream = generator
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	volume_db = -7
	play()
	playback = get_stream_playback()

func _exit_tree() -> void:
	if playback != null:
		stop()
		playback = null

func cue(kind: String) -> void:
	if playback == null:
		return
	var notes: Array
	match kind:
		"scan": notes = [[0, 1640, 0.085], [0.095, 1120, 0.09], [0.16, 1680, 0.17]]
		"restock": notes = [[0, 420, 0.12]]
		"upgrade": notes = [[0, 523, 0.14], [0.09, 659, 0.14], [0.18, 784, 0.26]]
		"fever": notes = [[0, 523, 0.18], [0.12, 784, 0.18], [0.24, 988, 0.18], [0.36, 1047, 0.35], [0.36, 784, 0.32]]
	for n in notes:
		tones.append([clock + float(n[0]), float(n[1]), float(n[2]), kind == "restock"])

func _process(_delta: float) -> void:
	if playback == null:
		return
	var count := playback.get_frames_available()
	if count <= 0:
		return
	var frames := PackedVector2Array()
	frames.resize(count)
	if tones.is_empty():
		clock = 0.0
	else:
		for i in count:
			var value := 0.0
			for n in tones:
				var t := clock - float(n[0])
				if t >= 0 and t < float(n[2]):
					var cycles := float(n[1]) * t
					if n[3]:
						cycles -= 1050.0 * t * t
					value += 0.3 * sin(TAU * cycles) * minf(1, t * 180) * pow(1 - t / float(n[2]), 2)
			frames[i] = Vector2.ONE * value
			clock += 1.0 / RATE
		tones = tones.filter(func(n): return clock < float(n[0]) + float(n[2]))
	playback.push_buffer(frames)
