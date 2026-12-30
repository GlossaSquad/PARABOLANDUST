extends RefCounted

## Pure GDScript 4-voice step-sequencer PCM audio synthesizer for GameMakerMinigame.
## Generates cached 16-bit signed mono 22050 Hz AudioStreamWAV clips (zero external assets).
## Loaded via preload() (no class_name) so fresh clones run without editor re-import.

const SAMPLE_RATE := 22050
const NUM_ROWS := 4
const NUM_STEPS := 16
const VOICE_IDS: Array[String] = ["kick", "snare", "lead", "bass"]
const LEAD_SCALE: Array[float] = [523.25, 587.33, 659.25, 783.99, 880.0, 783.99, 659.25, 587.33]
const BASS_SCALE: Array[float] = [130.81, 130.81, 146.83, 164.81, 196.0, 164.81, 146.83, 130.81]

static var _cache: Dictionary = {}

static func get_all_voice_ids() -> Array[String]:
	return VOICE_IDS.duplicate()

static func create_empty_grid() -> Array:
	var grid: Array = []
	for _r in range(NUM_ROWS):
		var row: Array[bool] = []
		row.resize(NUM_STEPS)
		row.fill(false)
		grid.append(row)
	return grid

static func count_notes(grid: Array) -> int:
	var n := 0
	for row in grid:
		if row is Array:
			for cell in row:
				if bool(cell):
					n += 1
	return n

static func randomize_grid(seed_val: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	var grid := create_empty_grid()
	for s in range(NUM_STEPS):
		# Kick: strong on 0, 4, 8, 12 with occasional syncopation
		(grid[0] as Array)[s] = (s % 4 == 0) or (rng.randf() < 0.14)
		# Snare: backbeat on 4, 12
		(grid[1] as Array)[s] = (s % 8 == 4) or (rng.randf() < 0.12)
		# Lead: catchy chiptune sparse melody
		(grid[2] as Array)[s] = rng.randf() < 0.36
		# Bass: pulsing eighth/quarter groove
		(grid[3] as Array)[s] = (s % 2 == 0 and rng.randf() < 0.55) or (rng.randf() < 0.15)
	return grid

static func get_voice_stream(voice_id: String, step_idx: int = 0) -> AudioStreamWAV:
	var key := voice_id
	if voice_id == "lead" or voice_id == "bass":
		key = "%s_%d" % [voice_id, posmod(step_idx, 8)]
	if _cache.has(key):
		return _cache[key] as AudioStreamWAV
	var stream: AudioStreamWAV = null
	match voice_id:
		"kick":
			stream = _build_kick()
		"snare":
			stream = _build_snare()
		"lead":
			stream = _build_lead(LEAD_SCALE[posmod(step_idx, LEAD_SCALE.size())])
		"bass":
			stream = _build_bass(BASS_SCALE[posmod(step_idx, BASS_SCALE.size())])
		_:
			return null
	if stream != null:
		_cache[key] = stream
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

static func _build_kick() -> AudioStreamWAV:
	var dur := 0.16
	var buf := _alloc(dur)
	var phase := 0.0
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	for i in range(buf.size()):
		var t := float(i) * inv_sr
		var u := t / dur
		var freq := 42.0 + 115.0 * exp(-18.0 * u)
		phase += TAU * freq * inv_sr
		var env := minf(1.0, t / 0.003) * exp(-7.5 * u)
		buf[i] = sin(phase) * 0.62 * env
	return _make_wav(buf)

static func _build_snare() -> AudioStreamWAV:
	var dur := 0.14
	var buf := _alloc(dur)
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var phase := 0.0
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var lp := 0.0
	for i in range(buf.size()):
		var t := float(i) * inv_sr
		var u := t / dur
		phase += TAU * 185.0 * inv_sr
		var raw_noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_noise, 0.55)
		var hp := raw_noise - lp * 0.4
		var env_n := exp(-11.0 * u)
		var env_b := exp(-16.0 * u)
		buf[i] = (hp * 0.36 * env_n) + (sin(phase) * 0.24 * env_b)
	return _make_wav(buf)

static func _build_lead(freq: float) -> AudioStreamWAV:
	var dur := 0.15
	var buf := _alloc(dur)
	var phase := 0.0
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	for i in range(buf.size()):
		var t := float(i) * inv_sr
		var u := t / dur
		phase += TAU * freq * inv_sr
		var sq := 1.0 if sin(phase) >= 0.0 else -1.0
		var env := minf(1.0, t / 0.004) * exp(-6.0 * u) * (1.0 - maxf(0.0, (u - 0.85) / 0.15))
		buf[i] = sq * 0.24 * env
	return _make_wav(buf)

static func _build_bass(freq: float) -> AudioStreamWAV:
	var dur := 0.19
	var buf := _alloc(dur)
	var phase := 0.0
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	for i in range(buf.size()):
		var t := float(i) * inv_sr
		var u := t / dur
		phase += TAU * freq * inv_sr
		var cyc := fposmod(phase / TAU, 1.0)
		var tri := 4.0 * absf(cyc - 0.5) - 1.0
		var env := minf(1.0, t / 0.006) * exp(-4.8 * u)
		buf[i] = tri * 0.40 * env
	return _make_wav(buf)
