class_name MusicReactor
extends Node
## Plays a song and moves the world to it through WorldPulse. The game's own songs have a known BPM, so
## BeatClock keeps time. For the player's own files, SongEar listens for the beat instead.

signal beat(strength: float)
signal song_changed(title: String)

const BUS := &"Music"

var settings := MusicSettings.new()
## A smooth 0 to 1 level for the low end. Only the plain look uses it directly.
var bass := 0.0
var title := ""
## Who made it, or "" for the demo beat and the player's own files.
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
var _player: AudioStreamPlayer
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
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	add_child(_player)
	_player.finished.connect(play_next)
	apply_volume()


## Plays one of the game's songs, or a WAV, MP3 or OGG from anywhere on the computer. Returns false if it can't.
func play_file(path: String) -> bool:
	var is_ours := path.begins_with("res://")
	if not (ResourceLoader.exists(path) if is_ours else FileAccess.file_exists(path)):
		return false
	var stream: AudioStream = _kept.stream if _kept.path == path else null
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


## Every song by whoever made the one playing, as paths. Empty for the demo beat and the player's own files.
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
	if settings.song_path != "":
		play_file(next_path())


## The player's own song if there is one, or the demo beat, carrying on from the last screen.
func play_saved() -> void:
	# The playlist may have moved on since the choice was saved.
	if settings.order != "repeat" and _kept.path in playlist():
		settings.song_path = _kept.path
	var at: float = _kept.at
	var before: String = _kept.path
	if settings.song_path.is_empty() or not play_file(settings.song_path):
		play_demo()
	if before == settings.song_path and at > 0.0:
		seek(at)


## Seconds into the song.
func position() -> float:
	return _player.get_playback_position()


func seek(seconds: float) -> void:
	_player.seek(seconds)


func play_demo() -> void:
	settings.song_path = ""
	_player.volume_db = 0.0
	if _kept.path != "" or _kept.stream == null:
		_kept = {"path": "", "stream": DemoBeat.create(), "at": 0.0, "ear": SongEar.new(), "flow": WorldPulse.new()}
	artist = ""
	clock.setup({"bpm": DemoBeat.BPM})
	_play(_kept.stream, "Demo beat")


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


func _process(delta: float) -> void:
	if _player.playing and not _player.stream_paused:
		_kept.at = position()
		clock.advance(delta, position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
	var raw := {}
	for layer: String in SongEar.LAYERS:
		var pitch: Vector2 = SongEar.LAYERS[layer]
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
