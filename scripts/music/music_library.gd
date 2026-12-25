class_name MusicLibrary
extends RefCounted
## The songs that come with the game and who made them. Plain data from data/music.json.

const FOLDER := "res://songs/"

static var catalog_path := "res://data/music.json"
static var _catalog := {}


static func catalog() -> Dictionary:
	if _catalog.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(catalog_path))
		_catalog = data if data is Dictionary else {"artists": [], "songs": []}
	return _catalog


static func path_of(song: Dictionary) -> String:
	# Only a plain file name, so a song entry can never point somewhere else.
	return FOLDER + str(song.file).get_file()


## Songs whose files are on this computer, or that the browser version can download.
static func songs() -> Array:
	return catalog().songs.filter(func(song: Dictionary) -> bool: return SongDownloads.is_on or ResourceLoader.exists(path_of(song)))


## What new players hear: the first song in the list, MinkyBoodle's Rebalance 2. Empty if no songs are here.
static func first_song() -> Dictionary:
	var here := songs()
	return here[0] if not here.is_empty() else {}


## The entry for a playing song, or an empty one for the player's own files.
static func song_at(path: String) -> Dictionary:
	for song: Dictionary in catalog().songs:
		if path_of(song) == path:
			return song
	return {}


static func artist(id: String) -> Dictionary:
	for entry: Dictionary in catalog().artists:
		if entry.id == id:
			return entry
	return {}


## The full credit, such as "Spanky M C Cracken (Produced by Suno)".
static func credit(entry: Dictionary) -> String:
	if entry.is_empty():
		return ""
	return "%s (Produced by %s)" % [entry.name, entry.made_with] if not is_real(entry) else str(entry.name)


## A person made the music, not an AI tool.
static func is_real(entry: Dictionary) -> bool:
	return entry.get("kind", "") == "person"


## Artists with at least one song on this computer.
static func artists() -> Array:
	return catalog().artists.filter(func(entry: Dictionary) -> bool: return not songs_by(entry.id).is_empty())


static func songs_by(artist_id: String) -> Array:
	return songs().filter(func(song: Dictionary) -> bool: return song.artist == artist_id)


## Who to credit for one song. A cover made with an AI tool always says so.
static func credit_of(song: Dictionary) -> String:
	var text := credit(artist(song.get("artist", "")))
	return "%s (Cover made with %s)" % [text, song.cover_by] if song.has("cover_by") else text


## The sound itself was made with an AI tool, even if a person wrote the song.
static func is_ai(song: Dictionary) -> bool:
	return song.has("cover_by") or not is_real(artist(song.get("artist", "")))
