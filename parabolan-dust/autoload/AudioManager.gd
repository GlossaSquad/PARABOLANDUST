extends Node

## Central AudioManager autoload for Parabolan Dust (Godot 4.7).
## Routes Music -> "Music" bus (crossfade A/B) and SFX -> "SFX" bus (polyphonic).
## Drop replacement .ogg/.wav files into res://assets/audio/sfx/ and update SFX_CLIPS below.

const MUSIC_TRACKS: Dictionary = {
	"main_menu": "res://assets/audio/music/mainmenu.ogg",
	"main_menu_plain": "res://assets/audio/music/mainmenuplain.ogg",
	"intro": "res://assets/audio/music/intro.ogg",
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
	"take_damage": "res://assets/audio/sfx/skillisue.ogg",      # placeholder until dedicated hit SFX
	"defend_block": "",                                         # PLACEHOLDER: shield / defend
	"enemy_death": "",                                          # PLACEHOLDER: enemy defeated
	"player_death": "",                                         # PLACEHOLDER: loop reset / death
	"bsod_crash": "",                                           # PLACEHOLDER: Win95 BSOD trigger

	# --- Items, Pickups & Shop ---
	"item_attained": "res://assets/audio/sfx/item_attained.ogg",
	"pickup": "res://assets/audio/sfx/item_attained.ogg",
	"item_shiny": "res://assets/audio/sfx/oohhhhshiine.ogg",
	"chest_open": "res://assets/audio/sfx/oohhhhshiine.ogg",
	"heal_med": "",                                             # PLACEHOLDER: *use med
	"bomb_explode": "",                                         # PLACEHOLDER: *use bmb
	"shop_buy": "",                                             # PLACEHOLDER: purchase chime

	# --- Rooms & Doors ---
	"door_open": "res://assets/audio/sfx/doorssss.ogg",
	"room_enter": "res://assets/audio/sfx/doorssss.ogg",
	"boss_door_wake": "res://assets/audio/sfx/doorssss.ogg",    # Boss Door ambush hook
	"door_locked": "",                                          # PLACEHOLDER: locked door rattle

	# --- Terminal & Tablet UI ---
	"bad_command": "res://assets/audio/sfx/skillisue.ogg",
	"over_limit": "res://assets/audio/sfx/skillisue.ogg",
	"key_type": "",                                             # PLACEHOLDER: terminal keypress
	"key_enter": "",                                            # PLACEHOLDER: terminal submit
	"tablet_flip": "",                                          # PLACEHOLDER: Alt / @flip
	"tablet_zoom": "",                                          # PLACEHOLDER: Ctrl +/-

	# --- Character Voices ---
	"voice_duo_1": "res://assets/audio/sfx/duo1.ogg",
	"voice_duo_2": "res://assets/audio/sfx/duo2.ogg",
	"voice_nyanbert": "res://assets/audio/sfx/nyanbert speaks.ogg",
}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _current_track: String = ""
var _last_beat_idx: int = -1
var _bpm_override: float = 0.0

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

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SfxPlayer"
	_sfx_player.bus = sfx_bus
	_sfx_player.max_polyphony = 6
	add_child(_sfx_player)

func play_music(track_id: String, crossfade_sec: float = 1.2) -> bool:
	if track_id == _current_track and _music_a.playing:
		return true
	var path: String = str(MUSIC_TRACKS.get(track_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	var stream := load(path) as AudioStream
	if stream == null:
		return false
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_current_track = track_id
	_last_beat_idx = -1
	_music_b.stream = stream
	_music_b.volume_db = -40.0
	_music_b.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_music_a, "volume_db", -40.0, crossfade_sec)
	tw.tween_property(_music_b, "volume_db", 0.0, crossfade_sec)
	tw.chain().tween_callback(_music_a.stop)
	var tmp := _music_a
	_music_a = _music_b
	_music_b = tmp
	return true

func stop_music() -> void:
	_current_track = ""
	if _music_a: _music_a.stop()
	if _music_b: _music_b.stop()

func play_sfx(sfx_id: String, pitch_jitter: float = 0.05) -> bool:
	if not SFX_CLIPS.has(sfx_id):
		return false
	var path: String = str(SFX_CLIPS[sfx_id])
	if path.is_empty() or not ResourceLoader.exists(path):
		# Placeholder hook: silent no-op until a file is assigned in SFX_CLIPS
		return false
	var stream := load(path) as AudioStream
	if stream == null:
		return false
	_sfx_player.stream = stream
	_sfx_player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	_sfx_player.play()
	return true

func set_music_volume(linear_0_to_1: float) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear_0_to_1, 0.0001)))

func set_sfx_volume(linear_0_to_1: float) -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear_0_to_1, 0.0001)))

func get_placeholder_sfx_ids() -> Array[String]:
	var out: Array[String] = []
	for k in SFX_CLIPS.keys():
		if str(SFX_CLIPS[k]).is_empty():
			out.append(str(k))
	return out
