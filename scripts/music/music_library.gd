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


## Songs whose files are on this computer.
static func songs() -> Array:
	return catalog().songs.filter(func(song: Dictionary) -> bool: return ResourceLoader.exists(path_of(song)))


## The entry for a playing song, or an empty one for the demo beat and the player's own files.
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


## Their tip page, or "" if there is none. Only ordinary secure web pages are ever opened.
static func tip_page(entry: Dictionary) -> String:
	var link := str(entry.get("tip", ""))
	return link if link.begins_with("https://") else ""
