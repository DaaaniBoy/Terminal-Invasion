extends Node
## Efeitos sonoros procedurais (ondas quadradas lo-fi), sem arquivos de áudio.

const RATE := 22050
const SOUNDS := {
	"hover": ["square", 1200.0, 0.025, 0.0, 0.25],
	"click": ["square", 880.0, 0.05, 0.0, 0.5],
	"card": ["square", 520.0, 0.07, 260.0, 0.5],
	"uncard": ["square", 620.0, 0.07, -260.0, 0.5],
	"data": ["square", 660.0, 0.08, 120.0, 0.45],
	"clock": ["square", 330.0, 0.18, 700.0, 0.5],
	"react": ["sine", 440.0, 0.16, -200.0, 0.7],
	"fail": ["square", 170.0, 0.22, -70.0, 0.5],
	"upload": ["sine", 200.0, 0.35, 700.0, 0.7],
	"hit": ["noise", 0.0, 0.25, 0.0, 0.5],
	"buy": ["sine", 990.0, 0.14, 300.0, 0.6],
	"deny": ["square", 140.0, 0.12, 0.0, 0.4],
	"win": ["square", 523.0, 0.5, 520.0, 0.45],
	"lose": ["square", 300.0, 0.8, -260.0, 0.5],
	"note": ["square", 523.0, 0.16, 0.0, 0.4],
	"tick": ["square", 1400.0, 0.03, -400.0, 0.3],
	"stamp": ["noise", 0.0, 0.35, 0.0, 0.6],
	"discard": ["noise", 0.0, 0.12, 0.0, 0.3],
}

var _players: Array = []
var _cache := {}
var muted := false


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -16.0
		add_child(p)
		_players.append(p)


func play(name: String, pitch := 1.0) -> void:
	if muted or not SOUNDS.has(name):
		return
	if not _cache.has(name):
		var s: Array = SOUNDS[name]
		_cache[name] = _make(s[0], s[1], s[2], s[3], s[4])
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			p.stream = _cache[name]
			p.pitch_scale = pitch
			p.play()
			return


func _make(kind: String, freq: float, dur: float, slide: float, vol: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var ph := 0.0
	var hold := 0.0
	for i in n:
		var t := float(i) / n
		ph += (freq + slide * t) / RATE
		var v := 0.0
		match kind:
			"square":
				v = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"sine":
				v = sin(ph * TAU)
			"noise":
				if i % 3 == 0:
					hold = randf() * 2.0 - 1.0
				v = hold
		var env := (1.0 - t) * minf(1.0, i / (RATE * 0.004))
		bytes.encode_s16(i * 2, int(clampf(v * env * vol, -1.0, 1.0) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w
