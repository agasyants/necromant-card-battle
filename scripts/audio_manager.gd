extends Node

signal settings_changed

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const SETTINGS_PATH := "user://audio_settings.cfg"
const EXTENSIONS := [".ogg", ".wav", ".mp3"]
const SFX_POOL_SIZE := 12
const BASE_ATTENUATION_DB := -6.0 # Ровно в 2 раза тише базово

var master_volume: float = 1.0
var music_volume: float = 0.75
var sfx_volume: float = 0.9
var is_muted: bool = false

var _music_bus_idx: int = -1
var _sfx_bus_idx: int = -1

var _music_players: Array[AudioStreamPlayer] = []
var _active_music_idx: int = 0
var _current_music_cue: String = ""
var _current_music_path: String = ""
var _current_music_loop: bool = true
var _music_tween: Tween = null

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
var _stream_cache: Dictionary = {}
var _last_variation_idx: Dictionary = {}
var _last_sfx_time_ms: Dictionary = {}

func _ready() -> void:
	_ensure_buses()
	_setup_players()
	load_settings()
	_apply_bus_volumes()

func _exit_tree() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	for p in _music_players:
		p.stop()
		p.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
	_stream_cache.clear()

func _ensure_buses() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	_music_bus_idx = AudioServer.get_bus_index("Music")
	_sfx_bus_idx = AudioServer.get_bus_index("SFX")

func _setup_players() -> void:
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.name = "MusicPlayer%d" % i
		p.bus = "Music"
		p.finished.connect(_on_music_player_finished.bind(i))
		add_child(p)
		_music_players.append(p)
	
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)

func _on_music_player_finished(idx: int) -> void:
	if idx == _active_music_idx and _current_music_loop and not _current_music_path.is_empty():
		var p := _music_players[idx]
		if p.stream != null:
			p.play()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master", 1.0)), 0.0, 1.0)
		music_volume = clampf(float(cfg.get_value("audio", "music", 0.75)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 0.9)), 0.0, 1.0)
		is_muted = bool(cfg.get_value("audio", "muted", false))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "muted", is_muted)
	cfg.save(SETTINGS_PATH)

func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volumes()
	save_settings()
	settings_changed.emit()

func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volumes()
	save_settings()
	settings_changed.emit()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volumes()
	save_settings()
	settings_changed.emit()

func set_muted(muted: bool) -> void:
	is_muted = muted
	_apply_bus_volumes()
	save_settings()
	settings_changed.emit()

func _apply_bus_volumes() -> void:
	AudioServer.set_bus_mute(0, is_muted)
	AudioServer.set_bus_volume_db(0, _linear_to_db_safe(master_volume) + BASE_ATTENUATION_DB)
	if _music_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_music_bus_idx, _linear_to_db_safe(music_volume))
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, _linear_to_db_safe(sfx_volume))

func _linear_to_db_safe(val: float) -> float:
	if val <= 0.001:
		return -80.0
	return linear_to_db(val)

func _resolve_cue_paths(base_dir: String, cue: String) -> Array[String]:
	var paths: Array[String] = []
	for ext in EXTENSIONS:
		var direct: String = base_dir + cue + str(ext)
		if ResourceLoader.exists(direct):
			paths.append(direct)
	for n in range(1, 9):
		for ext in EXTENSIONS:
			var variant: String = "%s%s_%d%s" % [base_dir, cue, n, str(ext)]
			if ResourceLoader.exists(variant):
				paths.append(variant)
	return paths

func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	var res := ResourceLoader.load(path)
	if res is AudioStream:
		_stream_cache[path] = res
		return res
	return null

func _configure_stream_loop(stream: AudioStream, loop: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop

func play_music(cue: String, fade_sec: float = 1.0, loop: bool = true, fallback_cue: String = "") -> void:
	var paths := _resolve_cue_paths(MUSIC_DIR, cue)
	var chosen_cue := cue
	if paths.is_empty() and not fallback_cue.is_empty():
		paths = _resolve_cue_paths(MUSIC_DIR, fallback_cue)
		chosen_cue = fallback_cue
	
	if paths.is_empty():
		return
	
	if chosen_cue == _current_music_cue and _music_players[_active_music_idx].playing:
		return
	
	var path: String = paths[0]
	if paths.size() > 1:
		path = paths[randi() % paths.size()]
	if path == _current_music_path and _music_players[_active_music_idx].playing:
		return
	
	var stream := _load_stream(path)
	if stream == null:
		return
	
	_configure_stream_loop(stream, loop)
	_start_music_stream(stream, chosen_cue, path, fade_sec, loop)

func next_music_track(fade_sec: float = 1.4) -> void:
	if _current_music_cue.is_empty():
		return
	var paths := _resolve_cue_paths(MUSIC_DIR, _current_music_cue)
	if paths.size() <= 1:
		return
	var next_idx := (paths.find(_current_music_path) + 1) % paths.size()
	var next_path := paths[next_idx]
	var stream := _load_stream(next_path)
	if stream == null:
		return
	_configure_stream_loop(stream, _current_music_loop)
	_start_music_stream(stream, _current_music_cue, next_path, fade_sec, _current_music_loop)

func _start_music_stream(stream: AudioStream, chosen_cue: String, path: String, fade_sec: float, loop: bool) -> void:
	_current_music_cue = chosen_cue
	_current_music_path = path
	_current_music_loop = loop
	
	var old_idx := _active_music_idx
	var new_idx := 1 - _active_music_idx
	_active_music_idx = new_idx
	
	var old_player := _music_players[old_idx]
	var new_player := _music_players[new_idx]
	new_player.stream = stream
	
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	
	if fade_sec <= 0.05 or not old_player.playing:
		old_player.stop()
		new_player.volume_db = 0.0
		new_player.play()
		return
	
	new_player.volume_db = -40.0
	new_player.play()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(new_player, "volume_db", 0.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_music_tween.tween_property(old_player, "volume_db", -40.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_music_tween.chain().tween_callback(old_player.stop)

func stop_music(fade_sec: float = 0.8) -> void:
	_current_music_cue = ""
	_current_music_path = ""
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	var active := _music_players[_active_music_idx]
	if not active.playing:
		return
	if fade_sec <= 0.05:
		active.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(active, "volume_db", -40.0, fade_sec)
	_music_tween.tween_callback(active.stop)

func play_sfx(cue: String, pitch_variance: float = 0.05, volume_db: float = 0.0, min_interval_ms: int = 0, fallback_cue: String = "") -> void:
	var now_ms := Time.get_ticks_msec()
	if min_interval_ms > 0:
		var last_ms: int = int(_last_sfx_time_ms.get(cue, -99999))
		if now_ms - last_ms < min_interval_ms:
			return
	
	var paths := _resolve_cue_paths(SFX_DIR, cue)
	if paths.is_empty() and not fallback_cue.is_empty():
		paths = _resolve_cue_paths(SFX_DIR, fallback_cue)
	if paths.is_empty():
		return
	
	var pick_idx := 0
	if paths.size() > 1:
		var prev_idx: int = int(_last_variation_idx.get(cue, -1))
		pick_idx = randi() % paths.size()
		if pick_idx == prev_idx:
			pick_idx = (pick_idx + 1) % paths.size()
		_last_variation_idx[cue] = pick_idx
	
	var stream := _load_stream(paths[pick_idx])
	if stream == null:
		return
	
	_last_sfx_time_ms[cue] = now_ms
	var player := _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % SFX_POOL_SIZE
	player.stream = stream
	var extra_db := -10.0 if cue == "ui_click" else 0.0
	player.volume_db = volume_db + extra_db
	player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance) if pitch_variance > 0.0 else 1.0
	player.play()
