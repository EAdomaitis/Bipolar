class_name BrowserSong
extends Node
## Plays the song in the browser version, in place of an AudioStreamPlayer. The browser does all the work by
## itself, apart from the game, so a busy phone cannot break the song up. It also carries on while screens change.
## Has the parts of AudioStreamPlayer that MusicReactor uses.

signal finished
## This browser cannot play it, so the game has to.
signal broke

## How much of a song is handed over each frame. All at once would stop the game for a moment.
const PIECE := 96 * 1024
## A new screen asks for the song from where it was. Closer than this to where it is now, it just carries on.
const NEAR := 7.0
const NEW := 2.0
## The browser measures loudness on another scale than AudioEffectSpectrumAnalyzer.
const LIKE_THE_GAME := 3.37

const CODE := """
(() => {
	if (window.bipolarPlayer) return true;
	const Context = window.AudioContext || window.webkitAudioContext;
	if (!Context || !window.Blob || !window.URL) return false;
	// Its own context, with the long buffer browsers keep for music. Nothing but the browser's own code runs in it.
	const context = new Context({ latencyHint: 'playback' });
	const song = new Audio();
	song.preload = 'auto';
	const ear = context.createAnalyser();
	ear.fftSize = 4096;
	ear.smoothingTimeConstant = 0;
	const volume = context.createGain();
	context.createMediaElementSource(song).connect(ear);
	ear.connect(volume).connect(context.destination);
	const heard = new Float32Array(ear.frequencyBinCount);
	const pieces = {}, songs = {};
	let name = '', wanted = false, failed = false, ended = false, leaving = 0;
	const start = () => {
		if (!wanted || document.hidden) return;
		const play = () => { if (wanted && !document.hidden) song.play().catch((err) => { if (err.name === 'NotSupportedError') failed = true; }); };
		if (context.state === 'running') play(); else context.resume().then(play, () => {});
	};
	// Browsers only allow sound after a tap or a key.
	const touched = () => {
		if (!wanted || (context.state === 'running' && !song.paused)) return;
		context.resume();
		if (!song.ended) song.play().catch(() => {});
	};
	for (const kind of ['pointerdown', 'pointerup', 'touchend', 'keydown', 'click']) addEventListener(kind, touched, { capture: true, passive: true });
	document.addEventListener('visibilitychange', () => { if (document.hidden) song.pause(); else start(); });
	song.addEventListener('ended', () => { ended = true; });
	song.addEventListener('error', () => { if (name) failed = true; });
	window.bipolarPlayer = {
		has: (which) => which in songs,
		// How many pieces of a song are here. A screen that closes early leaves the rest to the next one.
		count: (which) => (pieces[which] || []).length,
		add: (which, text) => {
			const raw = atob(text), bytes = new Uint8Array(raw.length);
			for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
			(pieces[which] = pieces[which] || []).push(bytes);
		},
		done: (which) => {
			songs[which] = URL.createObjectURL(new Blob(pieces[which], { type: 'audio/mpeg' }));
			// Another song may have been left halfway. Its pieces would never be thrown away.
			for (const other in pieces) delete pieces[other];
		},
		forget: (which) => { delete pieces[which]; },
		// `carry`: a new screen, so the same song goes on from where it is.
		play: (which, at, carry) => {
			clearTimeout(leaving);
			wanted = true;
			ended = false;
			if (!(carry && which === name && !song.ended)) {
				if (which !== name) {
					name = which;
					song.src = songs[which];
				}
				song.currentTime = at;
			}
			start();
		},
		pause: (is) => { clearTimeout(leaving); wanted = !is; if (is) song.pause(); else start(); },
		leave: () => { clearTimeout(leaving); leaving = setTimeout(() => { wanted = false; song.pause(); }, 6000); },
		seek: (at) => { ended = false; song.currentTime = at; start(); },
		at: () => song.currentTime,
		volume: (to) => { volume.gain.setTargetAtTime(to, context.currentTime, 0.02); },
		// What is happening, how far in, how late it is heard, then how loud each layer is.
		tick: (loop, layers) => {
			song.loop = loop;
			const news = [failed ? 2 : ended ? 1 : 0, song.currentTime, Math.min(context.outputLatency || context.baseLatency || 0, 0.5)];
			ended = false;
			const each = JSON.parse(layers), step = context.sampleRate / ear.fftSize;
			ear.getFloatFrequencyData(heard);
			for (const [low, high] of each) {
				let most = -200;
				for (let i = Math.floor(low / step); i <= Math.min(Math.floor(high / step), heard.length - 1); i++) most = Math.max(most, heard[i]);
				news.push(song.paused ? 0 : Math.pow(10, most / 20));
			}
			return news.join(',');
		},
	};
	return true;
})()
"""

static var is_broken := false

var stream: AudioStream
var bus: StringName
var volume_db := 0.0: set = _set_volume_db
## The player's own music volume, from 0 to 1.
var loudness := 1.0: set = _set_loudness
var playing := false
var stream_paused := false: set = _set_paused
## How loud each layer of SongEar is.
var layers := {}

var _js: JavaScriptObject
var _layers_asked := ""
var _at := 0.0
var _late := 0.0
var _name := ""
## How much of the song the browser has, or -1 when it has all of it.
var _given := -1
var _age := 0.0
var _is_first := true


## The browser's player, or null where the game has to play the song itself.
static func make() -> BrowserSong:
	if not OS.has_feature("web") or is_broken or not JavaScriptBridge.eval(CODE, true):
		return null
	var song := BrowserSong.new()
	song._js = JavaScriptBridge.get_interface("bipolarPlayer")
	song._layers_asked = JSON.stringify(SongEar.LAYERS.values().map(func(pitch: Vector2) -> Array: return [pitch.x, pitch.y]))
	return song if song._js != null else null


func play(from := 0.0) -> void:
	if not stream is AudioStreamMP3:
		_break()
		return
	if _given >= 0:
		_js.forget(_name)
	var data: PackedByteArray = stream.data
	_name = "%d-%d" % [data.size(), hash(data.slice(data.size() >> 1, (data.size() >> 1) + 4096))]
	_at = from
	playing = true
	stream_paused = false
	_given = -1 if _js.has(_name) else int(_js.count(_name)) * PIECE
	if _given < 0:
		_begin()
	while _given >= 0 and is_inside_tree() and not can_process(): # Picked while the game is paused.
		_hand_over()


func _begin() -> void:
	_js.play(_name, _at, _is_first)
	_is_first = false
	_set_volume_db(volume_db)
	_at = _js.at()


func stop() -> void:
	playing = false
	_js.pause(true)


func seek(seconds: float) -> void:
	if _given < 0:
		if _age < NEW and absf(seconds - float(_js.at())) < NEAR:
			return
		_js.seek(seconds)
	_at = seconds


func get_playback_position() -> float:
	return _at


## The part of the song coming out of the speaker right now.
func heard_at() -> float:
	return _at - _late


func _process(delta: float) -> void:
	_age += delta
	if not playing:
		return
	if _given >= 0:
		_hand_over()
		return
	var news: PackedFloat64Array = str(_js.tick(stream.get("loop") == true, _layers_asked)).split_floats(",")
	if news.size() < 3 + SongEar.LAYERS.size() or news[0] == 2.0:
		_break()
		return
	_at = news[1]
	_late = news[2]
	var i := 3
	for layer: String in SongEar.LAYERS:
		layers[layer] = news[i] * LIKE_THE_GAME
		i += 1
	if news[0] == 1.0:
		playing = false
		finished.emit()


func _hand_over() -> void:
	var data: PackedByteArray = stream.data
	_given = int(_js.count(_name)) * PIECE # The last screen may still be handing it over too.
	_js.add(_name, Marshalls.raw_to_base64(data.slice(_given, _given + PIECE)))
	_given += PIECE
	if _given >= data.size():
		_given = -1
		_js.done(_name)
		_begin()
		if stream_paused:
			_js.pause(true)


func _break() -> void:
	push_warning("The browser could not play the song by itself, so the game plays it.")
	is_broken = true
	playing = false
	_js.pause(true)
	broke.emit()


func _set_volume_db(to: float) -> void:
	volume_db = to
	if _js != null:
		_js.volume(db_to_linear(volume_db) * loudness)


func _set_loudness(to: float) -> void:
	loudness = to
	_set_volume_db(volume_db)


func _set_paused(to: bool) -> void:
	if stream_paused != to:
		stream_paused = to
		if playing and _given < 0:
			_js.pause(to)


func _notification(what: int) -> void:
	if _js == null or not playing or _given >= 0 or stream_paused:
		return
	match what:
		NOTIFICATION_EXIT_TREE:
			_js.leave() # The next screen has a moment to take it over.
		NOTIFICATION_ENTER_TREE, NOTIFICATION_UNPAUSED:
			_js.pause(false)
		NOTIFICATION_PAUSED:
			_js.pause(true)
