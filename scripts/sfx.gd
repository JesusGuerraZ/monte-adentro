extends Node
## Grabaciones CC0 (tools/sonido.py) y efectos propios (tools/audio.py): efectos con variaciones, ambiente y música con fundido.
const SR := 32000
static var bank := {}
var pool: Array[AudioStreamPlayer] = []
var amb := AudioStreamPlayer.new()
var chop := AudioStreamPlayer.new()
var mus: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var now := ""
var lp: AudioEffectLowPassFilter

static func wav(n: String, loop := false) -> AudioStream:
	if not bank.has(n):
		for q in ["%s.mp3", "%s0.wav", "%s.wav"]:
			var p: String = "res://assets/audio/" + q % n
			if not ResourceLoader.exists(p): continue
			var r: AudioStream = load(p)
			if q == "%s.mp3": r.loop = loop
			elif q == "%s0.wav":                             # varias tomas: nunca repite la misma dos veces seguidas
				var k := 1; var z := AudioStreamRandomizer.new(); z.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS; z.add_stream(-1, r)
				while ResourceLoader.exists("res://assets/audio/%s%d.wav" % [n, k]): z.add_stream(-1, load("res://assets/audio/%s%d.wav" % [n, k])); k += 1
				r = z
			bank[n] = r; return r
		var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = SR; s.data = FileAccess.get_file_as_bytes("res://assets/snd_%s.dat" % n)
		if loop: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = s.data.size() / 2
		bank[n] = s
	return bank[n]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_effect_count(0) == 0: AudioServer.add_bus_effect(0, AudioEffectLowPassFilter.new())
	lp = AudioServer.get_bus_effect(0, 0); lp.cutoff_hz = 20000
	for i in 18: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for p in [amb, chop] + mus: add_child(p); p.volume_db = -60
	chop.stream = wav("chop", true)

func ambient(n: String) -> void: amb.stream = wav("amb_" + n, true); amb.volume_db = -9; amb.play()

func music(n: String, db := -11.0) -> void:
	if n == now: return
	now = n; mus.reverse(); var tw := create_tween().set_parallel().set_ignore_time_scale(true)
	tw.tween_property(mus[1], "volume_db", -60.0, 1.8)
	if n == "": return
	mus[0].stream = wav("mus_" + n, true); mus[0].volume_db = -40; mus[0].play(); tw.tween_property(mus[0], "volume_db", db, 1.2)

## Oído embotado tras un golpe o una explosión cercana
func muffle(d := 1.4) -> void:
	lp.cutoff_hz = 420; create_tween().set_ignore_time_scale(true).tween_property(lp, "cutoff_hz", 20000.0, d).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

func hit(n: String, db := -6.0, pitch := 1.0) -> void:
	if n == "step": db += 2
	if n == "ric": n = "whiz"
	for p in pool:
		if not p.playing:
			p.stream = wav(n); p.volume_db = db; p.pitch_scale = pitch * randf_range(0.95, 1.05); p.play()
			return
