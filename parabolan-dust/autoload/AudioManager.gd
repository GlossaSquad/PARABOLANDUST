extends Node

## Central AudioManager autoload for Parabolan Dust (Godot 4.7).
## Routes Music -> "Music" bus (crossfade A/B) and SFX -> "SFX" bus (polyphonic).
## Drop replacement .ogg/.wav files into res://assets/audio/sfx/ and update SFX_CLIPS below.

const MUSIC_TRACKS: Dictionary = {
	"pc_boot": "res://assets/audio/sfx/startup.ogg",
	"main_menu": "res://assets/audio/music/mainmenu.ogg",
	"main_menu_plain": "res://assets/audio/music/mainmenuplain.ogg",
	"intro": "res://assets/audio/music/intro.ogg",
	"rare_intro": "res://assets/audio/music/rare intro.ogg",
	"explore": "res://assets/audio/music/walktrhouht.ogg",
	"explore_alt": "res://assets/audio/music/waldkfr2.ogg",
	"explore_deep": "res://assets/audio/music/thefurtehdskls.ogg",
	"explore_dercdes": "res://assets/audio/music/dercdes.ogg",
	"explore_uppeal": "res://assets/audio/music/uppeal.ogg",
	"explore_testautoeq": "res://assets/audio/music/testautoeq.ogg",
	"explore_shoegaze": "res://assets/audio/music/shoegaze example.ogg",
	"explore_starving": "res://assets/audio/music/badhabit.ogg",
	"flat_ambient": "res://assets/audio/music/plsssgetfrompccc.ogg",
	"combat_first": "res://assets/audio/music/FirstEncounter.ogg",
	"combat_boss": "res://assets/audio/music/rebel.ogg",
	"combat_heavy": "res://assets/audio/music/uponyour unglyheir.ogg",
	"combat_urgent": "res://assets/audio/music/WHAT ARE YOUWAINTINFOOOOR.ogg",
	"shop_nyanbert": "res://assets/audio/music/purrrrrweyour.ogg",
	"shop_nyanbert_alt": "res://assets/audio/music/nyaaaanveryooour.ogg",
	"dialog_duo_literacy": "res://assets/audio/music/duo of literacy.ogg",
	"dialog_duo_loneliness": "res://assets/audio/music/duo of loneliness.ogg",
	"dialog_mother_sorry": "res://assets/audio/music/sorry.ogg",
	"door_sad": "res://assets/audio/music/does doors dream of no kicks.ogg",
	"door_romance": "res://assets/audio/music/you adoorable.ogg", # Drop 'you adoorable.ogg' here; falls back gracefully if missing
	"boss_door": "res://assets/audio/music/avery.ogg",
	"boss_bsod": "res://assets/audio/music/deception.ogg",
	"boss_bsod_rare": "res://assets/audio/music/Project_5.ogg",
	"boss_pencil": "res://assets/audio/music/avery.ogg",
	"rhythm_part1": "res://assets/audio/music/Project_9.ogg",
	"rhythm_part2": "res://assets/audio/music/completewaste.ogg",
	"ending_credits": "res://assets/audio/music/Project_19.ogg",
}

const TRACK_BPM: Dictionary = {
	"main_menu": 110.0,
	"main_menu_plain": 110.0,
	"intro": 92.0,
	"rare_intro": 96.0,
	"explore": 105.0,
	"explore_alt": 98.0,
	"explore_deep": 96.0,
	"explore_starving": 90.0,
	"flat_ambient": 94.0,
	"combat_first": 128.0,
	"combat_boss": 142.0,
	"combat_heavy": 150.0,
	"combat_urgent": 160.0,
	"shop_nyanbert": 118.0,
	"dialog_duo_literacy": 102.0,
	"dialog_duo_loneliness": 88.0,
	"dialog_mother_sorry": 84.0,
	"boss_door": 138.0,
	"boss_bsod": 140.0,
	"boss_pencil": 112.0,
	"rhythm_part1": 136.0,
	"rhythm_part2": 148.0,
}

const TRACK_LOOP_END: Dictionary = {
	"explore": 39.0, # walktrhouht.ogg loops cleanly at 39s so 40th sec wraps to 0.0
	"main_menu_plain": 51.0, # plays 0-51s once, then chains into main_menu loop
}

const TRACK_CHAIN_NEXT: Dictionary = {
	"main_menu_plain": "main_menu",
}

signal beat_hit(beat_index: int, bpm: float)

## All gameplay sound-insert points.
## Real OGGs are wired now; "" entries are explicit placeholder hooks ready for future SFX.
const SFX_CLIPS: Dictionary = {
	# --- Combat ---
	"attack": "res://assets/audio/sfx/goodoneshot.ogg",
	"attack_crit": "res://assets/audio/sfx/NICCCCCCCCESHOT.ogg",
	"attack_pipe": "res://assets/audio/sfx/NICCCCCCCCESHOT.ogg",
	"take_damage": "res://assets/audio/sfx/hurtem.ogg",
	"heartbeat": "res://assets/audio/sfx/heartbeat(fatsrr and fstr).ogg",
	"verge_of_death": "res://assets/audio/sfx/onvergeofdeath.ogg",
	"defend_block": "res://assets/audio/sfx/terminteraction.ogg",
	"enemy_death": "res://assets/audio/sfx/NICCCCCCCCESHOT.ogg",
	"player_death": "res://assets/audio/sfx/turningoffthepc.ogg",
	"bsod_crash": "res://assets/audio/sfx/skillisue.ogg",
	# Tablet parry QTE (placeholders reuse existing clips; swap for dedicated ones)
	"enemy_windup": "", # enemy starts its attack wind-up
	"parry": "res://assets/audio/sfx/goodoneshot.ogg", # F in time: strike bounces off the tablet
	"parry_whiff": "res://assets/audio/sfx/tabletrotatert.ogg", # F too early
	"tablet_smash": "res://assets/audio/sfx/bonk.mp3", # two-handed counter connects
	# Trap room: the tablet breaks, commands are written on paper (generated clips)
	"tablet_break": "res://assets/audio/sfx/tablet_break.ogg",
	"tablet_snap": "res://assets/audio/sfx/tablet_snap.ogg",
	"pen_write": "res://assets/audio/sfx/pen_write.ogg",
	"pen_tap": "res://assets/audio/sfx/pen_tap.ogg",
	"paper_crumple": "res://assets/audio/sfx/paper_crumple.ogg",
	"paper_fold": "res://assets/audio/sfx/paper_fold.ogg",
	"plane_throw": "res://assets/audio/sfx/plane_throw.ogg",
	"paper_rip": "res://assets/audio/sfx/paper_rip.ogg",

	# --- Items, Pickups & Shop ---
	"item_attained": "res://assets/audio/sfx/item_attained.ogg",
	"pickup": "res://assets/audio/sfx/item_attained.ogg",
	"item_shiny": "res://assets/audio/sfx/oohhhhshiine.ogg",
	"chest_open": "res://assets/audio/sfx/oohhhhshiine.ogg",
	"heal_med": "res://assets/audio/sfx/heal.ogg",
	"bomb_explode": "res://assets/audio/sfx/BOOOOM.ogg",
	"info_attained": "res://assets/audio/sfx/thiswasagoodtalk(infoattained).ogg",
	"shop_buy": "res://assets/audio/sfx/oohhhhshiine.ogg",

	# --- Rooms & Doors ---
	"door_open": "res://assets/audio/sfx/doorssss.ogg",
	"room_enter": "res://assets/audio/sfx/doorssss.ogg",
	"boss_door_wake": "res://assets/audio/sfx/doorssss.ogg",    # Boss Door ambush hook
	"footstep": "res://assets/audio/sfx/footstep.ogg",
	"door_locked": "res://assets/audio/sfx/skillisue.ogg",

	# --- PC State, Terminal & Tablet UI ---
	"pc_boot": "res://assets/audio/sfx/startup.ogg",
	"pc_shutdown": "res://assets/audio/sfx/turningoffthepc.ogg",
	"bad_command": "res://assets/audio/sfx/skillisue.ogg",
	"over_limit": "res://assets/audio/sfx/skillisue.ogg",
	"key_type": "res://assets/audio/sfx/tabletwriting.ogg",
	"key_enter": "res://assets/audio/sfx/terminteraction.ogg",
	"menu_move": "res://assets/audio/sfx/terminteraction.ogg",
	"menu_select": "res://assets/audio/sfx/terminteraction.ogg",
	"dvd_bounce": "res://assets/audio/sfx/terminteraction.ogg",
	"tablet_flip": "res://assets/audio/sfx/tabletrotatert.ogg",
	"tablet_zoom": "res://assets/audio/sfx/tabletwriting.ogg",

	# --- Character Voices ---
	"voice_duo_1": "res://assets/audio/sfx/duo1.ogg",
	"voice_duo_2": "res://assets/audio/sfx/duo2.ogg",
	"voice_nyanbert": "res://assets/audio/sfx/nyanbert speaks.ogg",
}

const MUSIC_MASTER_SCALE: float = 0.25

const TRACK_VOLUME_MULT: Dictionary = {}

const EXPLORE_VARIANTS: Array[String] = [
	"explore",
	"explore_alt",
	"explore_dercdes",
	"explore_uppeal",
	"explore_testautoeq",
	"explore_shoegaze",
]

func pick_explore_track() -> String:
	var pool: Array[String] = []
	for t in EXPLORE_VARIANTS:
		if t != _current_track:
			pool.append(t)
	if pool.is_empty():
		pool = EXPLORE_VARIANTS.duplicate()
	return pool[randi() % pool.size()]

func pick_shop_track() -> String:
	return "shop_nyanbert" if randf() < 0.5 else "shop_nyanbert_alt"

func pick_bsod_track() -> String:
	return "boss_bsod_rare" if randf() < 0.15 else "boss_bsod"

const SFX_VOLUME_SCALE: Dictionary = {
	"key_type": 0.45,
	"key_enter": 0.55,
	"menu_move": 0.45,
	"menu_select": 0.60,
	"tablet_flip": 0.75,
	"tablet_zoom": 0.65,
	"dvd_bounce": 0.45,
	"voice_duo_1": 0.70,
	"voice_duo_2": 0.70,
	"voice_nyanbert": 0.70,
	"take_damage": 0.40,
	"parry": 0.40,
	"parry_whiff": 0.40,
	"tablet_smash": 0.35,
	"tablet_break": 0.50,
	"tablet_snap": 0.50,
	"pen_write": 0.35,
	"pen_tap": 0.30,
	"paper_crumple": 0.40,
	"paper_fold": 0.40,
	"plane_throw": 0.40,
	"paper_rip": 0.45,
}

## Seconds to skip at the start of a clip (silence before the actual sound).
const SFX_START_OFFSET: Dictionary = {
	"tablet_smash": 0.51,
}

const SFX_MAX_DURATION: Dictionary = {
	"voice_duo_1": 0.14,
	"voice_duo_2": 0.14,
	"voice_nyanbert": 0.14,
}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _verge_player: AudioStreamPlayer
var _verge_dying_mode: bool = false
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
var _stream_cache: Dictionary = {}
var _sfx_volume_linear: float = 1.0
var _music_volume_linear: float = 0.80
var _current_track: String = ""
var _current_track_loop: bool = true
var _last_beat_idx: int = -1
var _bpm_override: float = 0.0
var _music_tween: Tween = null
const SFX_POOL_SIZE: int = 10

func _process(_delta: float) -> void:
	_update_verge_of_death_audio()
	if _music_a == null or not _music_a.playing:
		return
	if TRACK_LOOP_END.has(_current_track):
		var loop_end := float(TRACK_LOOP_END[_current_track])
		if _music_a.get_playback_position() >= loop_end:
			if TRACK_CHAIN_NEXT.has(_current_track):
				play_music(str(TRACK_CHAIN_NEXT[_current_track]), 0.15, true)
				return
			elif _current_track_loop:
				_last_beat_idx = -1
				_music_a.seek(0.0)
	var bpm := get_current_bpm()
	if bpm <= 0.0:
		return
	var t := _music_a.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	if t < 0.0:
		return
	var beat_idx := int(floor(t * bpm / 60.0))
	if beat_idx != _last_beat_idx:
		_last_beat_idx = beat_idx
		beat_hit.emit(beat_idx, bpm)

func get_current_bpm() -> float:
	if _bpm_override > 0.0:
		return _bpm_override
	return float(TRACK_BPM.get(_current_track, 110.0))

func get_current_track() -> String:
	return _current_track

func is_boss_music() -> bool:
	return _current_track in ["combat_boss", "combat_heavy", "combat_urgent"]

func set_bpm_override(bpm: float) -> void:
	_bpm_override = maxf(bpm, 0.0)
	_last_beat_idx = -1

func _ready() -> void:
	var music_bus_idx := AudioServer.get_bus_index("Music")
	var music_bus := "Music" if music_bus_idx >= 0 else "Master"
	var sfx_bus := "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	if music_bus_idx >= 0:
		set_music_volume(_music_volume_linear)

	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicA"
	_music_a.bus = music_bus
	_music_a.finished.connect(func() -> void: _on_music_player_finished(_music_a))
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicB"
	_music_b.bus = music_bus
	_music_b.finished.connect(func() -> void: _on_music_player_finished(_music_b))
	add_child(_music_b)

	_verge_player = AudioStreamPlayer.new()
	_verge_player.name = "VergeOfDeathPlayer"
	_verge_player.bus = sfx_bus
	_verge_player.finished.connect(func() -> void: _verge_dying_mode = false)
	add_child(_verge_player)

	_sfx_pool.clear()
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = sfx_bus
		add_child(p)
		_sfx_pool.append(p)

func _load_audio_stream(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	var loaded: AudioStream = null
	if path.to_lower().ends_with(".ogg"):
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			loaded = AudioStreamOggVorbis.load_from_file(abs_path)
	elif path.to_lower().ends_with(".mp3"):
		var abs_mp3 := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_mp3):
			loaded = AudioStreamMP3.load_from_file(abs_mp3)
	if loaded == null and ResourceLoader.exists(path):
		loaded = load(path) as AudioStream
	if loaded != null:
		_stream_cache[path] = loaded
	return loaded

func play_music(track_id: String, crossfade_sec: float = 1.2, loop_track: bool = true) -> bool:
	if track_id == _current_track and _music_a.playing:
		return true
	var path: String = str(MUSIC_TRACKS.get(track_id, ""))
	var loaded := _load_audio_stream(path)
	if loaded == null:
		return false
	var stream := loaded.duplicate() as AudioStream
	if stream == null:
		stream = loaded
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop_track
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
		_music_b.stop()
	_current_track = track_id
	_current_track_loop = loop_track
	_last_beat_idx = -1
	_music_b.stream = stream
	_music_b.pitch_scale = 1.0
	_music_b.volume_db = -60.0
	_music_b.play()
	var old_player := _music_a
	var new_player := _music_b
	var tw := create_tween().set_parallel(true)
	_music_tween = tw
	tw.tween_method(func(w: float) -> void:
		var bus_exists := AudioServer.get_bus_index("Music") >= 0
		var base_vol := 1.0 if bus_exists else maxf(_music_volume_linear * MUSIC_MASTER_SCALE, 0.0001)
		var new_mult := float(TRACK_VOLUME_MULT.get(track_id, 1.0))
		old_player.volume_db = linear_to_db(maxf(sqrt(1.0 - w) * base_vol, 0.0001))
		new_player.volume_db = linear_to_db(maxf(sqrt(w) * base_vol * new_mult, 0.0001))
	, 0.0, 1.0, crossfade_sec)
	tw.chain().tween_callback(old_player.stop)
	_music_a = new_player
	_music_b = old_player
	return true

func is_muted() -> bool:
	var master_idx := AudioServer.get_bus_index("Master")
	return AudioServer.is_bus_mute(master_idx) if master_idx >= 0 else false

func set_muted(muted: bool) -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)

func toggle_mute() -> bool:
	var next_muted := not is_muted()
	set_muted(next_muted)
	return next_muted

func stop_music() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_current_track = ""
	_current_track_loop = false
	if _music_a: _music_a.stop()
	if _music_b: _music_b.stop()

func _on_music_player_finished(player: AudioStreamPlayer) -> void:
	if player != _music_a or _current_track.is_empty() or player.stream_paused:
		return
	if TRACK_CHAIN_NEXT.has(_current_track):
		play_music(str(TRACK_CHAIN_NEXT[_current_track]), 0.15, true)
	elif _current_track_loop:
		player.play(0.0)

func get_music_position() -> float:
	if _music_a and _music_a.playing:
		return _music_a.get_playback_position()
	return 0.0

func seek_music(pos_sec: float) -> void:
	if _music_a and _music_a.playing:
		_last_beat_idx = -1
		_music_a.seek(maxf(pos_sec, 0.0))

func set_music_pitch_scale(scale: float) -> void:
	var clamped := clampf(scale, 0.25, 3.0)
	if _music_a:
		_music_a.pitch_scale = clamped

func set_music_paused(paused: bool) -> void:
	if _music_a:
		_music_a.stream_paused = paused
	if _music_b:
		_music_b.stream_paused = paused
	if _verge_player:
		_verge_player.stream_paused = paused

func _ensure_verge_stream() -> AudioStream:
	if _verge_player == null:
		return null
	if _verge_player.stream == null:
		var loaded := _load_audio_stream(str(SFX_CLIPS.get("verge_of_death", "")))
		if loaded != null:
			var dup := loaded.duplicate() as AudioStream
			if dup is AudioStreamOggVorbis:
				(dup as AudioStreamOggVorbis).loop = false
			_verge_player.stream = dup if dup != null else loaded
	return _verge_player.stream

func _update_verge_of_death_audio() -> void:
	if _verge_player != null and _verge_player.playing:
		_verge_player.stop()

func play_verge_death_finale() -> void:
	if _verge_player != null and _verge_player.playing:
		_verge_player.stop()

func sync_needs_music(is_deprived: bool) -> void:
	var explore_tracks := ["explore", "explore_alt", "explore_deep", "explore_dercdes", "explore_uppeal", "explore_testautoeq", "explore_shoegaze", "explore_starving"]
	if not (_current_track in explore_tracks):
		return
	if is_deprived and _current_track != "explore_starving":
		play_music("explore_starving", 0.85, true)
	elif not is_deprived and _current_track == "explore_starving":
		play_music(pick_explore_track(), 0.85, true)

func play_sfx(sfx_id: String, pitch_jitter: float = 0.05, max_duration: float = 0.0, volume_scale: float = 1.0) -> bool:
	if not SFX_CLIPS.has(sfx_id) or _sfx_pool.is_empty():
		return false
	var path: String = str(SFX_CLIPS[sfx_id])
	if path.is_empty():
		return false
	var stream := _load_audio_stream(path)
	if stream == null:
		return false
	var player: AudioStreamPlayer = _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	player.stop()
	player.stream = stream
	var scale := float(SFX_VOLUME_SCALE.get(sfx_id, 1.0)) * volume_scale
	player.volume_db = linear_to_db(maxf(scale, 0.0001)) + 4.0
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play(float(SFX_START_OFFSET.get(sfx_id, 0.0)))
	var eff_max_dur := max_duration
	if SFX_MAX_DURATION.has(sfx_id):
		var cap := float(SFX_MAX_DURATION[sfx_id])
		eff_max_dur = cap if eff_max_dur <= 0.0 else minf(eff_max_dur, cap)
	if eff_max_dur > 0.0:
		var token := Time.get_ticks_msec()
		player.set_meta("clip_token", token)
		var t := get_tree().create_timer(eff_max_dur)
		t.timeout.connect(func() -> void:
			if is_instance_valid(player) and int(player.get_meta("clip_token", 0)) == token:
				player.stop()
		)
	return true

func play_stream(stream: AudioStream, pitch_jitter: float = 0.04, volume_scale: float = 1.0) -> bool:
	if stream == null or _sfx_pool.is_empty():
		return false
	var player: AudioStreamPlayer = _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	player.stop()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(volume_scale, 0.0001)) + 4.0
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play(0.0)
	return true

func set_music_volume(linear_0_to_1: float) -> void:
	_music_volume_linear = clampf(linear_0_to_1, 0.0, 1.0)
	var scaled := maxf(_music_volume_linear * MUSIC_MASTER_SCALE, 0.0001)
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(scaled))
	elif _music_a and _music_a.playing:
		_music_a.volume_db = linear_to_db(scaled)

func set_sfx_volume(linear_0_to_1: float) -> void:
	_sfx_volume_linear = clampf(linear_0_to_1, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		var db := linear_to_db(maxf(_sfx_volume_linear, 0.0001)) + (4.0 if _sfx_volume_linear > 0.01 else 0.0)
		AudioServer.set_bus_volume_db(idx, db)

func get_placeholder_sfx_ids() -> Array[String]:
	var out: Array[String] = []
	for k in SFX_CLIPS.keys():
		if str(SFX_CLIPS[k]).is_empty():
			out.append(str(k))
	return out
