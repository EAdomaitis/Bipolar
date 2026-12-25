class_name SongDownloads
extends Node
## The browser version has only the first song built in, so it plays at once. It gets the others one at a time,
## each before its turn, so the first download is about half as big. tools/pack_songs.py packs them next to the game.
## Lives outside the screens, so a download carries on while they change.

signal arrived(path: String)
signal failed(path: String)

const TRIES := 3

## Whether songs come this way. Tests turn it on.
static var is_on := OS.has_feature("web")
## Songs that are here, by path.
static var _streams := {}
static var _made: SongDownloads

## Requests on their way, by path.
var _coming := {}


static func here(tree: SceneTree) -> SongDownloads:
	if not is_instance_valid(_made):
		_made = SongDownloads.new()
		_made.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_made)
	return _made


## The song if it has arrived, or null.
static func stream_of(path: String) -> AudioStream:
	return _streams.get(path)


## True for one of the game's songs that has to be downloaded first.
static func needs(path: String) -> bool:
	return is_on and not _streams.has(path) and not ResourceLoader.exists(path) and not MusicLibrary.song_at(path).is_empty()


func ask(path: String) -> void:
	if needs(path) and not _coming.has(path):
		_coming[path] = 0
		_send.call_deferred(path)


func _send(path: String) -> void:
	_coming[path] += 1
	var request := HTTPRequest.new()
	# The browser already unpacks what the server packed.
	request.accept_gzip = false
	add_child(request)
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		take(path, body if result == HTTPRequest.RESULT_SUCCESS and code == 200 else PackedByteArray()))
	if request.request(_address(path)) != OK:
		request.queue_free()
		take(path, PackedByteArray())


static func _address(path: String) -> String:
	var song := path.get_file().get_basename()
	if not OS.has_feature("web"):
		return "http://127.0.0.1:9/%s.song" % song
	# tools/host_files.py lists where each song is. Without it, they are next to the game.
	return str(JavaScriptBridge.eval("(window.bipolarSong || {})['%s'] || new URL('songs/%s.song', document.baseURI).href" % [song, song], true))


## What came back for a song. Nothing, or something broken, is asked for again a few times.
func take(path: String, packed: PackedByteArray) -> void:
	var stream := unpack(packed)
	if stream != null:
		_coming.erase(path)
		_streams[path] = stream
		arrived.emit(path)
	elif _coming.get(path, TRIES) < TRIES:
		_send.call_deferred(path)
	else:
		_coming.erase(path)
		failed.emit(path)


## A packed song: how long it is unpacked, in 4 bytes, then the MP3, deflated.
static func unpack(packed: PackedByteArray) -> AudioStreamMP3:
	if packed.size() < 8:
		return null
	var size := packed.decode_u32(0)
	if size == 0 or size > 40_000_000:
		return null
	var bytes := packed.slice(4).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	if bytes.size() != size:
		return null
	var stream := AudioStreamMP3.new()
	stream.data = bytes
	return stream if stream.get_length() > 0.0 else null
