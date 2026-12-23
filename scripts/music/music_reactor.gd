class_name MusicReactor
extends Node
## Plays a song and turns it into smooth 0 to 1 levels for bass, mids and highs.
## Levels adapt to the song's loudness, so quiet and loud tracks both work.

signal beat(strength: float)
signal song_changed(title: String)

const BANDS := {"bass": Vector2(30, 150), "mid": Vector2(250, 2000), "high": Vector2(3000, 10000)}
const BEAT_GAP := 0.2
const BUS := &"Music"

var settings := MusicSettings.new()
var bass := 0.0
var mid := 0.0
var high := 0.0
var title := ""
## The slow, shared rhythm built from the song. Glowing things follow this, not the raw levels.
var flow := WorldBreath.new()

## The song and how far into it we were, kept while changing screens.
static var _kept := {"path": "", "stream": null, "at": 0.0}
var _player: AudioStreamPlayer
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _loudest := {"bass": 0.001, "mid": 0.001, "high": 0.001}
var _bass_average := 0.0
var _beat_wait := 0.0


func _ready() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.add_bus_effect(bus, AudioEffectSpectrumAnalyzer.new())
	_spectrum = AudioServer.get_bus_effect_instance(bus, 0)
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	add_child(_player)
	apply_volume()


## Plays a WAV, MP3 or OGG from anywhere on the computer. Returns false if it can't.
func play_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var stream: AudioStream = _kept.stream if _kept.path == path else null
	match "" if stream != null else path.get_extension().to_lower():
		"wav":
			stream = AudioStreamWAV.load_from_file(path)
			if stream != null:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_end = int(stream.get_length() * stream.mix_rate)
		"mp3":
			stream = AudioStreamMP3.load_from_file(path)
			if stream != null:
				stream.loop = true
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
			if stream != null:
				stream.loop = true
	if stream == null or stream.get_length() <= 0.0:
		return false
	settings.song_path = path
	_kept = {"path": path, "stream": stream, "at": 0.0}
	_play(stream, path.get_file().get_basename())
	return true


## The player's own song if there is one, or the demo beat, carrying on from the last screen.
func play_saved() -> void:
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
	if _kept.path != "" or _kept.stream == null:
		_kept = {"path": "", "stream": DemoBeat.create(), "at": 0.0}
	_play(_kept.stream, "Demo beat")


func _play(stream: AudioStream, song_title: String) -> void:
	title = song_title
	for band: String in _loudest:
		_loudest[band] = 0.001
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
	var raw := {}
	for band: String in BANDS:
		var energy := 0.0
		if _player.playing and not _player.stream_paused and _spectrum != null:
			energy = _spectrum.get_magnitude_for_frequency_range(BANDS[band].x, BANDS[band].y).length()
		raw[band] = energy
	feed(raw.bass, raw.mid, raw.high, delta)


## Turns raw loudness into levels and beats. Separate from playback so it can be tested.
func feed(raw_bass: float, raw_mid: float, raw_high: float, delta: float) -> void:
	bass = _follow(bass, _normalize("bass", raw_bass, delta), delta)
	mid = _follow(mid, _normalize("mid", raw_mid, delta), delta)
	high = _follow(high, _normalize("high", raw_high, delta), delta)
	var now := raw_bass / float(_loudest.bass)
	_beat_wait -= delta
	if now > 0.45 and now > _bass_average * 1.35 and _beat_wait <= 0.0:
		_beat_wait = BEAT_GAP
		flow.beat(clampf(now, 0.0, 1.0))
		beat.emit(clampf(now, 0.0, 1.0))
	flow.amount = settings.breath
	flow.reaction = settings.reaction
	flow.update(delta, minf(bass * 0.45 + mid * 0.40 + high * 0.25, 1.0), settings.smoothness * 8.0)
	_bass_average = lerpf(_bass_average, now, 1.0 - exp(-delta * 5.0))


func _normalize(band: String, value: float, delta: float) -> float:
	_loudest[band] = maxf(maxf(value, 0.001), float(_loudest[band]) * exp(-delta * 0.08))
	if value < 0.0005:
		return 0.0
	# Ignore the steady quiet part of the sound so each hit stands out.
	return clampf(inverse_lerp(0.4, 1.0, sqrt(value / float(_loudest[band]))), 0.0, 1.0)


func _follow(level: float, target: float, delta: float) -> float:
	var time := 0.025 if target > level else settings.smoothness
	return lerpf(level, target, 1.0 - exp(-delta / time))
