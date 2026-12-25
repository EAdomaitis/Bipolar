class_name MusicPage
extends Node2D
## Pick an artist, how their songs follow each other, or one song. Opened from the title and the pause menu.

signal closed

const PER_PAGE := 5
const ORDER_NAMES := {"in order": "In order", "shuffle": "Shuffle", "repeat": "Repeat one song"}
const ORDER_HELP := {"in order": "Plays all of the artist's songs, one after another.", "shuffle": "Plays all of the artist's songs, in a mixed-up order.", "repeat": "Plays the same song again and again."}
const ARTIST_ROW := 0
const ORDER_ROW := 1
const FIRST_SONG := 2

var _list := MenuList.new()
var _music: MusicReactor
var _page := 0
## The song each row is about: null for rows that are not songs.
var _rows: Array = []


func setup(music: MusicReactor) -> void:
	_music = music
	_list.wide = 392.0
	_list.row = 18.0
	_list.letter = 1.5
	_list.position = Vector2(0, 46)
	add_child(_list)
	_list.backed.connect(_close)
	# The song can move on by itself while this is open.
	_music.song_changed.connect(func(_title: String) -> void:
		if visible:
			_show_songs(_list.picked))
	open()


func open() -> void:
	visible = true
	# Keep playing in the pause menu, so a choice can be heard.
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_page = maxi(_songs().find(_playing()), 0) / PER_PAGE
	_show_songs()


func _close() -> void:
	_music.settings.save()
	_music.process_mode = Node.PROCESS_MODE_INHERIT
	visible = false
	closed.emit()


func _playing() -> Dictionary:
	return MusicLibrary.song_at(_music.settings.song_path)


func _artist() -> Dictionary:
	return MusicLibrary.artist(_playing().get("artist", ""))


## The songs of whoever is playing.
func _songs() -> Array:
	return MusicLibrary.songs_by(_artist().get("id", ""))


func _show_songs(first := 0) -> void:
	var items: Array[Dictionary] = []
	_rows = []
	_add(items, {"label": "Artist", "value": _artist_name, "adjust": _change_artist})
	_add(items, {"label": "Play", "value": func() -> String: return ORDER_NAMES[_music.settings.order], "adjust": _change_order})
	var songs := _songs()
	_page = clampi(_page, 0, maxi(ceili(songs.size() / float(PER_PAGE)) - 1, 0))
	for song: Dictionary in songs.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE):
		_rows.append(song)
		items.append({"label": song.title, "value": func() -> String: return "" if _playing() != song else "Loading" if _music.is_waiting() else "Playing", "act": _play.bind(song)})
	if songs.size() > PER_PAGE:
		_add(items, {"label": "More songs", "act": func() -> void:
			_page = (_page + 1) % ceili(songs.size() / float(PER_PAGE))
			_show_songs(FIRST_SONG)})
	_add(items, {"label": "Volume", "value": func() -> String: return "%d%%" % _music.settings.volume, "adjust": func(by: int) -> void:
		_music.settings.volume = clampf(_music.settings.volume + by * 5.0, 0.0, 100.0)
		_music.apply_volume()})
	var artist := _artist()
	if artist.has("link"):
		_add(items, {"label": "Hear more on " + artist.place, "act": func() -> void: OS.shell_open(artist.link)})
	_add(items, {"label": "Back", "act": _close})
	_list.show_items(items, first)


func _add(items: Array[Dictionary], item: Dictionary) -> void:
	_rows.append(null)
	items.append(item)


func _artist_name() -> String:
	if _music.settings.song_path == "":
		return "No songs here"
	return _artist().get("name", "Your own song")


## Goes through the artists, and starts playing them.
func _change_artist(by: int) -> void:
	var ids: Array = MusicLibrary.artists().map(func(entry: Dictionary) -> String: return entry.id)
	if ids.is_empty():
		return
	var id: String = ids[posmod(maxi(ids.find(_artist().get("id", "")), 0) + by, ids.size())]
	_page = 0
	var songs := MusicLibrary.songs_by(id)
	_play(songs.pick_random() if _music.settings.order == "shuffle" else songs[0])


func _change_order(by: int) -> void:
	var orders := MusicSettings.ORDERS
	_music.settings.order = orders[posmod(orders.find(_music.settings.order) + by, orders.size())]
	_music.apply_order()


func _play(song: Dictionary) -> void:
	_music.play_file(MusicLibrary.path_of(song))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-222, 6, 444, 326), Color(0.05, 0.03, 0.12, 0.76))
	PixelLetters.draw_centered(self, "MUSIC", Vector2(0, 14), 3.0, Color.WHITE)
	var top := 262.0
	draw_rect(Rect2(-196, top - 10, 392, 1), Color(1, 1, 1, 0.25))
	var hot: Color = KelvinState.BRIGHT[KelvinState.FIRE]
	# Who made the song under the cursor, or the one playing.
	var row: Variant = _rows[_list.picked] if _list.picked < _rows.size() else null
	var song: Dictionary = row if row != null else _playing()
	if _list.picked == ORDER_ROW:
		PixelLetters.draw_centered(self, ORDER_NAMES[_music.settings.order].to_upper(), Vector2(0, top), 1.5, Color.WHITE)
		PixelLetters.draw_centered(self, ORDER_HELP[_music.settings.order].to_upper(), Vector2(0, top + 18), 1.0, MenuList.QUIET)
	elif song.is_empty():
		var is_own := _music.settings.song_path != ""
		PixelLetters.draw_centered(self, "YOUR OWN SONG" if is_own else "NO SONGS HERE", Vector2(0, top), 1.5, Color.WHITE)
		PixelLetters.draw_centered(self, _music.title.to_upper() if is_own else "PUT THEM IN THE SONGS FOLDER", Vector2(0, top + 18), 1.0, MenuList.QUIET)
	else:
		var is_ai := MusicLibrary.is_ai(song)
		PixelLetters.draw_centered(self, MusicLibrary.credit_of(song).to_upper(), Vector2(0, top), 1.5, Color.WHITE)
		PixelLetters.draw_centered(self, "MADE WITH AI" if is_ai else "REAL ARTIST", Vector2(0, top + 18), 1.0, KelvinState.COLORS[KelvinState.ICE] if is_ai else hot)
		PixelLetters.draw_centered(self, str(MusicLibrary.artist(song.artist).about).to_upper(), Vector2(0, top + 32), 1.0, MenuList.QUIET)
	if _music.settings.volume <= 0.0:
		PixelLetters.draw_centered(self, "THE VOLUME IS AT 0, SO YOU WON'T HEAR ANYTHING", Vector2(0, 316), 1.0, hot)
