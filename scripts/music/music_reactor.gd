class_name MusicReactor
extends Node
## Plays a song and moves the world to it through WorldPulse. The game's own songs have a known BPM, so
## BeatClock keeps time. For the player's own files, SongEar listens for the beat instead.

signal beat(strength: float)
signal song_changed(title: String)

const BUS := &"Music"
## In the browser, the next song is asked for once the current one has played this long.
const ASK_AFTER := 6.0

var settings := MusicSettings.new()
## A smooth 0 to 1 level for the low end. Only the plain look uses it directly.
var bass := 0.0
var title := ""
## Who made it, or "" for the player's own files.
var artist := ""
## What it has learned about this song. Kept while changing screens, like the song itself.
var ear := SongEar.new()
## The shared light built from the song. Glowing things follow this, not the raw levels.
var flow := WorldPulse.new()

## Keeps time for songs with a known BPM.
var clock := BeatClock.new()
## The hits right now: on the beat, and between beats. From 0 to 1.
var on_beat := 0.0
var off_beat := 0.0

## The song and how far into it we were, kept while changing screens.
static var _kept := {"path": "", "stream": null, "at": 0.0, "ear": null, "flow": null}
## Songs still to come in this round of a shuffle.
static var _bag: Array = []
## The song that was picked and is still being downloaded, or "". What was playing goes on until it is here.
static var _waiting := ""
## An AudioStreamPlayer, or BrowserSong, which has the same parts.
var _player: Node
var _spectrum: AudioEffectSpectrumAnalyzerInstance


func _ready() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		var analyzer := AudioEffectSpectrumAnalyzer.new()
		analyzer.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_2048 # Fine enough to tell a kick from a bass line.
		AudioServer.add_bus_effect(bus, analyzer)
	_spectrum = AudioServer.get_bus_effect_instance(bus, 0)
	_add_player(BrowserSong.make())
	if SongDownloads.is_on:
		_ready_downloads()
	apply_volume()


## Without a browser's own player, the game plays the song.
func _add_player(by_browser: BrowserSong) -> void:
	_player = by_browser if by_browser != null else AudioStreamPlayer.new()
	_player.bus = BUS
	add_child(_player)
	_player.finished.connect(play_next)
	if by_browser != null:
		by_browser.broke.connect(func() -> void:
			by_browser.queue_free()
			_add_player(null)
			apply_volume()
			if _kept.stream != null:
				_go_on())


func _ready_downloads() -> void:
	var downloads := SongDownloads.here(get_tree())
	downloads.arrived.connect(func(path: String) -> void:
		if path == _waiting:
			play_file(path))
	downloads.failed.connect(func(path: String) -> void:
		if path == _waiting:
			_give_up())


## Plays one of the game's songs, or a WAV, MP3 or OGG from anywhere on the computer. Returns false if it can't.
func play_file(path: String) -> bool:
	if SongDownloads.needs(path):
		_wait_for(path)
		return true
	_waiting = ""
	var is_ours := path.begins_with("res://")
	var downloaded := SongDownloads.stream_of(path)
	if downloaded == null and not (ResourceLoader.exists(path) if is_ours else FileAccess.file_exists(path)):
		return false
	var stream: AudioStream = _kept.stream if _kept.path == path else downloaded
	match "" if stream != null else path.get_extension().to_lower():
		"wav":
			stream = load(path) if is_ours else AudioStreamWAV.load_from_file(path)
		"mp3":
			stream = load(path) if is_ours else AudioStreamMP3.load_from_file(path)
		"ogg":
			stream = load(path) if is_ours else AudioStreamOggVorbis.load_from_file(path)
	if stream == null or stream.get_length() <= 0.0:
		return false
	settings.song_path = path
	if _kept.path != path or _kept.ear == null:
		_kept = {"path": path, "stream": stream, "at": 0.0, "ear": SongEar.new(), "flow": WorldPulse.new()}
	_kept.at = 0.0
	var song := MusicLibrary.song_at(path)
	artist = MusicLibrary.credit_of(song)
	_bag.erase(path)
	_player.volume_db = clampf(float(song.get("gain", 0.0)), -12.0, 6.0) if _player != null else 0.0
	clock.setup(song)
	_play(stream, song.get("title", path.get_file().get_basename()))
	apply_order()
	return true


## Whatever is playing goes on until the song has been downloaded.
func _wait_for(path: String) -> void:
	_waiting = path
	settings.song_path = path
	if not _player.playing and _kept.stream != null:
		_go_on()
	SongDownloads.here(get_tree()).ask(path)
	song_changed.emit(title)


## The song that was playing on the last screen, from where it was.
func _go_on() -> void:
	var at: float = _kept.at
	var song := MusicLibrary.song_at(_kept.path)
	artist = MusicLibrary.credit_of(song)
	clock.setup(song)
	_player.volume_db = clampf(float(song.get("gain", 0.0)), -12.0, 6.0)
	_play(_kept.stream, song.get("title", str(_kept.path).get_file().get_basename()))
	seek(at)


## The song never came. Stays with the one that is playing.
func _give_up() -> void:
	_waiting = ""
	if _player.playing:
		settings.song_path = _kept.path
		song_changed.emit(title)
	else:
		play_first()


func is_waiting() -> bool:
	return _waiting != ""


## Every song by whoever made the one playing, as paths. Empty for the player's own files.
func playlist() -> Array:
	var song := MusicLibrary.song_at(settings.song_path)
	return [] if song.is_empty() else MusicLibrary.songs_by(song.artist).map(MusicLibrary.path_of)


## A song only goes round by itself on repeat, or when there is nothing else to play.
func apply_order() -> void:
	var stream: AudioStream = _kept.stream
	var is_round := settings.order == "repeat" or playlist().size() < 2
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if is_round else AudioStreamWAV.LOOP_DISABLED
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif stream != null:
		stream.loop = is_round


## What plays after this song. A shuffle goes through all of them before any comes back.
func next_path() -> String:
	var paths := playlist()
	if paths.size() < 2 or settings.order == "repeat":
		return settings.song_path
	if settings.order == "in order":
		return paths[(paths.find(settings.song_path) + 1) % paths.size()]
	_bag = _bag.filter(func(path: String) -> bool: return path in paths and path != settings.song_path)
	if _bag.is_empty():
		_bag = paths.filter(func(path: String) -> bool: return path != settings.song_path)
		_bag.shuffle()
	return _bag[0]


func play_next() -> void:
	if is_waiting():
		_player.play()
	elif settings.song_path != "":
		play_file(next_path())


## The song the player picked, or the first one, carrying on from the last screen.
func play_saved() -> void:
	if is_waiting():
		play_file(_waiting)
		return
	# The playlist may have moved on since the choice was saved.
	if settings.order != "repeat" and _kept.path in playlist():
		settings.song_path = _kept.path
	var at: float = _kept.at
	var before: String = _kept.path
	if settings.song_path.is_empty() or not play_file(settings.song_path):
		play_first()
	if before == settings.song_path and at > 0.0:
		seek(at)


## Seconds into the song.
func position() -> float:
	return _player.get_playback_position()


func seek(seconds: float) -> void:
	_player.seek(seconds)


## What new players hear. Without any song files, as in a fresh copy of the code, it stays quiet.
func play_first() -> void:
	var song := MusicLibrary.first_song()
	if not song.is_empty() and play_file(MusicLibrary.path_of(song)):
		return
	_waiting = ""
	settings.song_path = ""
	title = ""
	artist = ""
	clock.setup({})
	_player.stop()
	song_changed.emit(title)


func _play(stream: AudioStream, song_title: String) -> void:
	title = song_title
	_listen_with(_kept.ear, _kept.flow)
	_player.stream = stream
	_player.play()
	song_changed.emit(title)


func toggle_pause() -> bool:
	_player.stream_paused = not _player.stream_paused
	return _player.stream_paused


## Volume is applied after the analyzer so quiet playback still drives the visuals.
func apply_volume() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), linear_to_db(settings.volume / 100.0))
	if _player is BrowserSong:
		_player.loudness = settings.volume / 100.0


func _process(delta: float) -> void:
	if _player.playing and not _player.stream_paused:
		_kept.at = position()
		if SongDownloads.is_on and not is_waiting() and settings.song_path != "" and _kept.at > ASK_AFTER:
			SongDownloads.here(get_tree()).ask(next_path())
		clock.advance(delta, _player.heard_at() if _player is BrowserSong \
				else position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
	var raw := {}
	for layer: String in SongEar.LAYERS:
		var pitch: Vector2 = SongEar.LAYERS[layer]
		if _player is BrowserSong:
			raw[layer] = _player.layers.get(layer, 0.0) if is_playing() else 0.0
			continue
		raw[layer] = _spectrum.get_magnitude_for_frequency_range(pitch.x, pitch.y).length() \
				if is_playing() and _spectrum != null else 0.0
	feed(raw, delta)


func is_playing() -> bool:
	return _player != null and _player.playing and not _player.stream_paused


func _listen_with(new_ear: SongEar, new_flow: WorldPulse) -> void:
	if ear.beat.is_connected(_on_beat):
		ear.beat.disconnect(_on_beat)
	ear = new_ear
	flow = new_flow
	ear.beat.connect(_on_beat)


func _exit_tree() -> void:
	if ear.beat.is_connected(_on_beat):
		ear.beat.disconnect(_on_beat)


func _on_beat(strength: float) -> void:
	beat.emit(strength)


## Passes on the loudness of each layer. Separate from playback so it can be tested.
func feed(raw: Dictionary, delta: float) -> void:
	if not ear.beat.is_connected(_on_beat):
		ear.beat.connect(_on_beat)
	ear.settle = settings.smoothness
	ear.hear(raw, delta)
	var low := maxf(ear.layers.kick.level, ear.layers.bass.level)
	bass = lerpf(bass, low, 1.0 - exp(-delta / (0.025 if low > bass else settings.smoothness)))
	flow.reaction = settings.reaction
	if clock.is_known():
		on_beat = clock.pulse(settings.smoothness) if is_playing() else 0.0
		off_beat = clock.off_beat(settings.smoothness * 0.6) if is_playing() else 0.0
	else:
		on_beat = ear.pulse
		off_beat = ear.layers.high.punch
	flow.update(delta, ear.fullness, settings.smoothness * 8.0, on_beat)
	flow.off_beat = off_beat * settings.reaction
