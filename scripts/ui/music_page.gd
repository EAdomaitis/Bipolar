class_name MusicPage
extends Node2D
## Pick a song, see who made it, and tip them. Opened from the title and from the pause menu.

signal closed

const PER_PAGE := 6

var _list := MenuList.new()
var _music: MusicReactor
var _page := 0
## The song each row is about: {} for the demo beat, null for rows that are not songs.
var _rows: Array = []


func setup(music: MusicReactor) -> void:
	_music = music
	_list.wide = 360.0
	_list.row = 18.0
	_list.position = Vector2(0, 48)
	add_child(_list)
	_list.backed.connect(_close)
	open()


func open() -> void:
	visible = true
	# Keep playing in the pause menu, so a choice can be heard.
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	var at := MusicLibrary.songs().find(_playing())
	_page = maxi(at, 0) / PER_PAGE
	_show_songs(maxi(at, 0) % PER_PAGE)


func _close() -> void:
	_music.settings.save()
	_music.process_mode = Node.PROCESS_MODE_INHERIT
	visible = false
	closed.emit()


func _playing() -> Dictionary:
	return MusicLibrary.song_at(_music.settings.song_path)


func _show_songs(first := 0) -> void:
	var items: Array[Dictionary] = []
	_rows = []
	var songs := MusicLibrary.songs()
	for song: Dictionary in songs.slice(_page * PER_PAGE, (_page + 1) * PER_PAGE):
		_rows.append(song)
		items.append({"label": song.title, "value": func() -> String: return _tag(song), "act": _play.bind(song)})
	if songs.size() > PER_PAGE:
		_add(items, {"label": "More songs", "act": func() -> void:
			_page = (_page + 1) % ceili(songs.size() / float(PER_PAGE))
			_show_songs()})
	_rows.append({})
	items.append({"label": "Demo beat", "value": func() -> String: return "Playing" if _music.settings.song_path == "" else "", "act": _play.bind({})})
	var artist := MusicLibrary.artist(_playing().get("artist", ""))
	if artist.get("wants_tips", false):
		var link := MusicLibrary.tip_page(artist)
		if link != "":
			_add(items, {"label": "Tip " + artist.name, "act": func() -> void: OS.shell_open(link)})
		else:
			_add(items, {"label": "Tip " + artist.name, "value": "Coming soon"})
	_add(items, {"label": "Volume", "value": func() -> String: return "%d%%" % _music.settings.volume, "adjust": func(by: int) -> void:
		_music.settings.volume = clampf(_music.settings.volume + by * 5.0, 0.0, 100.0)
		_music.apply_volume()})
	_add(items, {"label": "Back", "act": _close})
	_list.show_items(items, first)


func _add(items: Array[Dictionary], item: Dictionary) -> void:
	_rows.append(null)
	items.append(item)


func _tag(song: Dictionary) -> String:
	if _playing() == song:
		return "Playing"
	var artist := MusicLibrary.artist(song.artist)
	return "Real artist" if MusicLibrary.is_real(artist) else "Made with AI"


func _play(song: Dictionary) -> void:
	if song.is_empty():
		_music.play_demo()
	elif not _music.play_file(MusicLibrary.path_of(song)):
		return
	_show_songs(_list.picked)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-215, 6, 430, 320), Color(0.05, 0.03, 0.12, 0.76))
	PixelLetters.draw_centered(self, "MUSIC", Vector2(0, 14), 3.0, Color.WHITE)
	# Who made the song under the cursor, or the one playing.
	var row: Variant = _rows[_list.picked] if _list.picked < _rows.size() else null
	var song: Dictionary = row if row != null else _playing()
	var top := 244.0
	draw_rect(Rect2(-190, top - 10, 380, 1), Color(1, 1, 1, 0.25))
	var hot: Color = KelvinState.BRIGHT[KelvinState.FIRE]
	if song.is_empty():
		var is_own := row == null and _music.settings.song_path != ""
		PixelLetters.draw_centered(self, "YOUR OWN SONG" if is_own else "DEMO BEAT", Vector2(0, top), 1.5, Color.WHITE)
		PixelLetters.draw_centered(self, _music.title.to_upper() if is_own else "A SIMPLE BEAT MADE BY THE GAME", Vector2(0, top + 18), 1.0, MenuList.QUIET)
	else:
		var artist := MusicLibrary.artist(song.artist)
		var is_real := MusicLibrary.is_real(artist)
		PixelLetters.draw_centered(self, MusicLibrary.credit(artist).to_upper(), Vector2(0, top), 1.5, Color.WHITE)
		PixelLetters.draw_centered(self, "REAL ARTIST" if is_real else "MADE WITH AI", Vector2(0, top + 18), 1.0, hot if is_real else KelvinState.COLORS[KelvinState.ICE])
		PixelLetters.draw_centered(self, str(artist.about).to_upper(), Vector2(0, top + 32), 1.0, MenuList.QUIET)
	if _music.settings.volume <= 0.0:
		PixelLetters.draw_centered(self, "THE VOLUME IS AT 0, SO YOU WON'T HEAR ANYTHING", Vector2(0, 308), 1.0, hot)
