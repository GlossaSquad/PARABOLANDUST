extends SceneTree

## Headless checks for "Make Your Own Game (It Sucks Anyway)" Minigame:
##  1. MiniBeatSynth produces valid non-empty 16-bit 22050Hz AudioStreamWAV for all 4 voices
##  2. Random map generator (trees=6, rocks=6, water=6 max density) ALWAYS passes BFS reachability
##     from Hero spawn to Sword tile across 50 random seeds
##  3. Reward classifier maps empty, music-heavy, dense-sword, and balanced games to the exact 4
##     rare story relic IDs, and all 4 are registered in GameDB
## Run: godot --headless --path . -s res://tests/test_game_maker.gd

const MiniBeatSynth = preload("res://scripts/audio/MiniBeatSynth.gd")
const GameMakerScript = preload("res://scripts/ui/GameMakerMinigame.gd")

var failures: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# --- 1. MiniBeatSynth all 4 voices
	var voices := MiniBeatSynth.get_all_voice_ids()
	_check(voices.size() == 4, "1: expected 4 voices, got %d" % voices.size())
	for v in voices:
		var wav := MiniBeatSynth.get_voice_stream(v, 2)
		_check(wav != null and wav is AudioStreamWAV, "1: voice '%s' must return AudioStreamWAV" % v)
		if wav != null:
			_check(wav.format == AudioStreamWAV.FORMAT_16_BITS, "1: voice '%s' must be 16-bit" % v)
			_check(wav.mix_rate == MiniBeatSynth.SAMPLE_RATE, "1: voice '%s' mix_rate must be %d" % [v, MiniBeatSynth.SAMPLE_RATE])
			_check(wav.data.size() > 100, "1: voice '%s' must have PCM data (%d bytes)" % [v, wav.data.size()])

	var rgrid := MiniBeatSynth.randomize_grid(1337)
	_check(MiniBeatSynth.count_notes(rgrid) > 0, "1: randomize_grid must place at least 1 note")

	# --- 2. BFS Reachability across 50 seeds at max density (6 trees, 6 rocks, 6 water)
	for s in range(50):
		var m: Dictionary = GameMakerScript.generate_map(6, 6, 6, 1000 + s)
		var g: Array = m["grid"]
		var sp: Vector2i = m["spawn"]
		var sw: Vector2i = m["sword"]
		_check(GameMakerScript.is_reachable(g, sp, sw), "2: seed %d at max density (6,6,6) must be reachable" % (1000 + s))

	# --- 3. Reward classifier & GameDB registration
	_check(GameMakerScript.classify_reward(0, 0) == "story_vaporware", "3: empty game -> story_vaporware")
	_check(GameMakerScript.classify_reward(2, 20) == "story_vaporware", "3: <4 notes -> story_vaporware")
	_check(GameMakerScript.classify_reward(12, 3) == "story_vaporware", "3: <6 sword pixels -> story_vaporware")
	_check(GameMakerScript.classify_reward(24, 18) == "story_mixtape", "3: >=20 notes -> story_mixtape")
	_check(GameMakerScript.classify_reward(10, 48) == "story_sketch_blade", "3: >=40 sword pixels -> story_sketch_blade")
	_check(GameMakerScript.classify_reward(10, 18) == "story_indie_flop", "3: balanced -> story_indie_flop")

	var db := root.get_node_or_null("GameDB")
	_check(db != null, "3: GameDB autoload must exist")
	if db != null:
		for rid in ["story_vaporware", "story_mixtape", "story_sketch_blade", "story_indie_flop"]:
			var it = db.get_item_by_code(rid)
			_check(it != null, "3: GameDB missing rare story relic '%s'" % rid)

	# --- 4. Forever-looping music editor + L-add / R-delete notes
	var gm: Control = GameMakerScript.new()
	root.add_child(gm)
	gm.start_minigame()
	_check(bool(gm.is_music_looping()) == true, "4: music stage must start looping forever immediately")
	gm.music_set_note(0, 4, true)
	gm.music_set_note(2, 8, true)
	_check(MiniBeatSynth.count_notes(gm._beat_grid) == 2, "4: L-click add must place 2 notes")
	gm.music_set_note(0, 4, false)
	_check(MiniBeatSynth.count_notes(gm._beat_grid) == 1, "4: R-click delete must remove note cleanly")
	gm.queue_free()

	if failures.is_empty():
		print("GAME_MAKER: ALL PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
		quit(1)
		return
	quit(0)
