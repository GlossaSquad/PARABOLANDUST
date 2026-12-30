extends RefCounted

## Pure GDScript procedural retro Windows SFX synthesizer (zero external assets, zero copyright).
## Returns cached 16-bit signed mono 22050 Hz AudioStreamWAV clips.
## Loaded via preload() (no class_name) so fresh clones run without editor re-import.

const SAMPLE_RATE := 22050
const ALL_IDS: Array[String] = [
	"xp_crit",
	"xp_error",
	"xp_ding",
	"xp_balloon",
	"xp_unplug",
	"xp_startup",
	"xp_tada",
	"ram_tick",
	"parry_clang",
]

static var _cache: Dictionary = {}

static func get_all_ids() -> Array[String]:
	return ALL_IDS.duplicate()

static func get_stream(sound_id: String) -> AudioStreamWAV:
	if _cache.has(sound_id):
		return _cache[sound_id] as AudioStreamWAV
	var stream: AudioStreamWAV = null
	match sound_id:
		"xp_crit":
			stream = _build_xp_crit()
		"xp_error":
			stream = _build_xp_error()
		"xp_ding":
			stream = _build_xp_ding()
		"xp_balloon":
			stream = _build_xp_balloon()
		"xp_unplug":
			stream = _build_xp_unplug()
		"xp_startup":
			stream = _build_xp_startup()
		"xp_tada":
			stream = _build_xp_tada()
		"ram_tick":
			stream = _build_ram_tick()
		"parry_clang":
			stream = _build_parry_clang()
		_:
			return null
	if stream != null:
		_cache[sound_id] = stream
	return stream

static func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n := samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var s := clampf(samples[i], -1.0, 1.0)
		var v := int(round(s * 32767.0))
		if v < 0:
			v += 65536
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

static func _alloc(dur: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(maxi(1, int(round(dur * float(SAMPLE_RATE)))))
	return buf

static func _add_tone(buf: PackedFloat32Array, start_t: float, dur: float, freq0: float, freq1: float, amp: float, wave: String = "sine", decay: float = 5.0) -> void:
	var i0 := maxi(0, int(round(start_t * float(SAMPLE_RATE))))
	var count := int(round(dur * float(SAMPLE_RATE)))
	var i1 := mini(buf.size(), i0 + count)
	if i1 <= i0:
		return
	var phase := 0.0
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	for i in range(i0, i1):
		var local := float(i - i0) * inv_sr
		var u := local / maxf(dur, 0.0001)
		var freq := lerpf(freq0, freq1, u)
		phase += TAU * freq * inv_sr
		var raw := 0.0
		match wave:
			"square":
				raw = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				var cyc := fposmod(phase / TAU, 1.0)
				raw = cyc * 2.0 - 1.0
			"tri":
				var cyc := fposmod(phase / TAU, 1.0)
				raw = 4.0 * absf(cyc - 0.5) - 1.0
			_:
				raw = sin(phase)
		var attack := minf(1.0, local / 0.005)
		var env := attack * exp(-decay * u) * (1.0 - maxf(0.0, (u - 0.9) / 0.1))
		buf[i] += raw * amp * env

static func _build_xp_crit() -> AudioStreamWAV:
	# Low square+saw descending dissonant chord (critical stop sting)
	var buf := _alloc(0.38)
	_add_tone(buf, 0.0, 0.16, 220.0, 185.0, 0.28, "square", 3.2)
	_add_tone(buf, 0.0, 0.18, 207.65, 174.61, 0.22, "saw", 3.5)
	_add_tone(buf, 0.08, 0.28, 146.83, 110.0, 0.34, "saw", 4.0)
	_add_tone(buf, 0.08, 0.28, 138.59, 103.83, 0.24, "square", 4.5)
	return _make_wav(buf)

static func _build_xp_error() -> AudioStreamWAV:
	# Short hollow dual-tone thump (exclamation/alert)
	var buf := _alloc(0.24)
	_add_tone(buf, 0.0, 0.14, 330.0, 310.0, 0.35, "tri", 5.5)
	_add_tone(buf, 0.0, 0.16, 247.0, 233.0, 0.28, "sine", 5.0)
	_add_tone(buf, 0.06, 0.16, 196.0, 185.0, 0.24, "tri", 6.0)
	return _make_wav(buf)

static func _build_xp_ding() -> AudioStreamWAV:
	# Crisp sine bell with fast exponential decay
	var buf := _alloc(0.26)
	_add_tone(buf, 0.0, 0.25, 1046.5, 1046.5, 0.42, "sine", 7.0)
	_add_tone(buf, 0.0, 0.18, 2093.0, 2093.0, 0.18, "sine", 9.0)
	return _make_wav(buf)

static func _build_xp_balloon() -> AudioStreamWAV:
	# Quick upward pitch-swept pop for Clippy / toast tooltips
	var buf := _alloc(0.14)
	_add_tone(buf, 0.0, 0.12, 420.0, 880.0, 0.38, "sine", 6.5)
	_add_tone(buf, 0.02, 0.09, 640.0, 1280.0, 0.16, "tri", 8.0)
	return _make_wav(buf)

static func _build_xp_unplug() -> AudioStreamWAV:
	# Classic descending two-note hardware-disconnect boop
	var buf := _alloc(0.30)
	_add_tone(buf, 0.0, 0.11, 587.33, 587.33, 0.34, "tri", 4.0)
	_add_tone(buf, 0.11, 0.17, 392.0, 370.0, 0.36, "tri", 4.5)
	return _make_wav(buf)

static func _build_xp_startup() -> AudioStreamWAV:
	# Warm rising arpeggio chord when escalating 95 -> 98 -> XP
	var buf := _alloc(0.72)
	var notes := [261.63, 329.63, 392.0, 523.25, 659.25]
	for idx in range(notes.size()):
		var f: float = notes[idx]
		var st := float(idx) * 0.085
		_add_tone(buf, st, 0.38, f, f, 0.22, "sine", 3.0)
		_add_tone(buf, st, 0.30, f * 1.004, f * 1.004, 0.10, "tri", 3.5)
	return _make_wav(buf)

static func _build_xp_tada() -> AudioStreamWAV:
	# Triumphant brassy 4-note major fanfare on boss victory
	var buf := _alloc(0.75)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var starts := [0.0, 0.11, 0.22, 0.34]
	var durs := [0.14, 0.14, 0.15, 0.38]
	for idx in range(notes.size()):
		var f: float = notes[idx]
		_add_tone(buf, starts[idx], durs[idx], f, f, 0.24, "saw", 3.2)
		_add_tone(buf, starts[idx], durs[idx], f * 0.5, f * 0.5, 0.18, "tri", 3.0)
	return _make_wav(buf)

static func _build_ram_tick() -> AudioStreamWAV:
	# Tiny high blip for fake progress bar ticks
	var buf := _alloc(0.055)
	_add_tone(buf, 0.0, 0.05, 1320.0, 1480.0, 0.22, "square", 11.0)
	return _make_wav(buf)

static func _build_parry_clang() -> AudioStreamWAV:
	# Metallic chime layered with parry SFX when deflecting an error popup
	var buf := _alloc(0.28)
	_add_tone(buf, 0.0, 0.26, 1174.66, 1174.66, 0.30, "sine", 5.5)
	_add_tone(buf, 0.0, 0.22, 1760.0, 1740.0, 0.22, "tri", 6.5)
	_add_tone(buf, 0.0, 0.14, 2793.83, 2720.0, 0.14, "square", 10.0)
	return _make_wav(buf)
