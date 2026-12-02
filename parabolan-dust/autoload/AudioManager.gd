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
	"combat_first": "res://assets/audio/music/FirstEncounter.ogg",
	"combat_boss": "res://assets/audio/music/rebel.ogg",
	"combat_heavy": "res://assets/audio/music/uponyour unglyheir.ogg",
	"combat_urgent": "res://assets/audio/music/WHAT ARE YOUWAINTINFOOOOR.ogg",
	"shop_nyanbert": "res://assets/audio/music/nyanbert.ogg",
	"dialog_duo_literacy": "res://assets/audio/music/duo of literacy.ogg",
	"dialog_duo_loneliness": "res://assets/audio/music/duo of loneliness.ogg",
	"dialog_mother_sorry": "res://assets/audio/music/sorry.ogg",
}

const TRACK_BPM: Dictionary = {
	"main_menu": 110.0,
	"main_menu_plain": 110.0,
	"intro": 92.0,
	"rare_intro": 96.0,
	"explore": 105.0,
	"explore_alt": 98.0,
	"combat_first": 128.0,
	"combat_boss": 142.0,
	"combat_heavy": 150.0,
	"combat_urgent": 160.0,
	"shop_nyanbert": 118.0,
	"dialog_duo_literacy": 102.0,
	"dialog_duo_loneliness": 88.0,
	"dialog_mother_sorry": 84.0,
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
	"defend_block": "",                                         # PLACEHOLDER: shield / defend
	"enemy_death": "",                                          # PLACEHOLDER: enemy defeated
	"player_death": "",                                         # PLACEHOLDER: loop reset / death
	"bsod_crash": "",                                           # PLACEHOLDER: Win95 BSOD trigger

	# --- Items, Pickups & Shop ---
	"item_attained": "res://assets/audio/sfx/item_attained.ogg",
	"pickup": "res://assets/audio/sfx/item_attained.ogg",
	"item_shiny": "res://assets/audio/sfx/oohhhhshiine.ogg",
	"chest_open": "res://assets/audio/sfx/oohhhhshiine.ogg",
	"heal_med": "res://assets/audio/sfx/heal.ogg",
	"bomb_explode": "res://assets/audio/sfx/BOOOOM.ogg",
	"info_attained": "res://assets/audio/sfx/thiswasagoodtalk(infoattained).ogg",
	"shop_buy": "",                                             # PLACEHOLDER: purchase chime

	# --- Rooms & Doors ---
	"door_open": "res://assets/audio/sfx/doorssss.ogg",
	"room_enter": "res://assets/audio/sfx/doorssss.ogg",
	"boss_door_wake": "res://assets/audio/sfx/doorssss.ogg",    # Boss Door ambush hook
	"footstep": "res://assets/audio/sfx/footstep.ogg",
	"door_locked": "",                                          # PLACEHOLDER: locked door rattle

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
	"tablet_zoom": "",                                          # PLACEHOLDER: Ctrl +/-

	# --- Character Voices ---
	"voice_duo_1": "res://assets/audio/sfx/duo1.ogg",
	"voice_duo_2": "res://assets/audio/sfx/duo2.ogg",
	"voice_nyanbert": "res://assets/audio/sfx/nyanbert speaks.ogg",
}

const SFX_VOLUME_SCALE: Dictionary = {
	"key_type": 0.22,
	"key_enter": 0.25,
	"menu_move": 0.22,
	"menu_select": 0.28,
	"tablet_flip": 0.35,
	"tablet_zoom": 0.30,
	"dvd_bounce": 0.22,
}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
var _stream_cache: Dictionary = {}
var _sfx_volume_linear: float = 0.85
var _music_volume_linear: float = 0.80
var _current_track: String = ""
var _last_beat_idx: int = -1
var _bpm_override: float = 0.0
var _music_tween: Tween = null
const SFX_POOL_SIZE: int = 10

func _process(_delta: float) -> void:
	if _music_a == null or not _music_a.playing:
		return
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

func is_boss_music() -> bool:
	return _current_track in ["combat_boss", "combat_heavy", "combat_urgent"]

func set_bpm_override(bpm: float) -> void:
	_bpm_override = maxf(bpm, 0.0)
	_last_beat_idx = -1

func _ready() -> void:
	var music_bus := "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	var sfx_bus := "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"

	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicA"
	_music_a.bus = music_bus
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicB"
	_music_b.bus = music_bus
	add_child(_music_b)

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
	_last_beat_idx = -1
	_music_b.stream = stream
	_music_b.volume_db = -60.0
	_music_b.play()
	var old_player := _music_a
	var new_player := _music_b
	var tw := create_tween().set_parallel(true)
	_music_tween = tw
	tw.tween_method(func(w: float) -> void:
		var vol := maxf(_music_volume_linear, 0.0001)
		old_player.volume_db = linear_to_db(maxf(sqrt(1.0 - w) * vol, 0.0001))
		new_player.volume_db = linear_to_db(maxf(sqrt(w) * vol, 0.0001))
	, 0.0, 1.0, crossfade_sec)
	tw.chain().tween_callback(old_player.stop)
	_music_a = new_player
	_music_b = old_player
	return true

func stop_music() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_current_track = ""
	if _music_a: _music_a.stop()
	if _music_b: _music_b.stop()

func get_music_position() -> float:
	if _music_a and _music_a.playing:
		return _music_a.get_playback_position()
	return 0.0

func seek_music(pos_sec: float) -> void:
	if _music_a and _music_a.playing:
		_music_a.seek(maxf(pos_sec, 0.0))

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
	player.volume_db = linear_to_db(maxf(_sfx_volume_linear * scale, 0.0001))
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()
	if max_duration > 0.0:
		var token := Time.get_ticks_msec()
		player.set_meta("clip_token", token)
		var t := get_tree().create_timer(max_duration)
		t.timeout.connect(func() -> void:
			if is_instance_valid(player) and int(player.get_meta("clip_token", 0)) == token:
				player.stop()
		)
	return true

func set_music_volume(linear_0_to_1: float) -> void:
	_music_volume_linear = clampf(linear_0_to_1, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(_music_volume_linear, 0.0001)))
	elif _music_a and _music_a.playing:
		_music_a.volume_db = linear_to_db(maxf(_music_volume_linear, 0.0001))

func set_sfx_volume(linear_0_to_1: float) -> void:
	_sfx_volume_linear = clampf(linear_0_to_1, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(_sfx_volume_linear, 0.0001)))
	for p in _sfx_pool:
		p.volume_db = linear_to_db(maxf(_sfx_volume_linear, 0.0001))

func get_placeholder_sfx_ids() -> Array[String]:
	var out: Array[String] = []
	for k in SFX_CLIPS.keys():
		if str(SFX_CLIPS[k]).is_empty():
			out.append(str(k))
	return out
