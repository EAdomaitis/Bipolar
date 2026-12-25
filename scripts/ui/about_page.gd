class_name AboutPage
extends Node2D
## Why the game exists, and who made it.

signal closed

const WIDE := 440.0
const STORY := [
	["WHY THIS EXISTS", "My girlfriend wanted me to find a game I couldn't easily beat. So I decided to vibe code one: a free game where anyone can build maps, puzzles and challenges for me, by hand or with AI.", "ice"],
	["THE MUSIC", "The other reason is my brother. MinkyBoodle makes real music, and I wanted to show it off inside the kind of game we both love.", "fire"],
	["THE DEAL", "Bipolar will always be free, and it will be open source. Pick Build on the title screen, and make something SpankyMcCracken can't beat.", "flow"],
]

## Names as the players know them, where the music list has another.
const MAKERS := {"spanky_mc": "SpankyMcCracken"}
const CHANNEL := "https://www.youtube.com/@SpankyMcCracken"

var _list := MenuList.new()
var _time := 0.0


func _ready() -> void:
	var items: Array[Dictionary] = []
	for artist: Dictionary in MusicLibrary.artists():
		if artist.has("link"):
			items.append(_link(MAKERS.get(artist.id, artist.name) + "'s music", artist.place, artist.link))
	items.append(_link("SpankyMcCracken's videos", "YouTube", CHANNEL))
	items.append({"label": "Back", "act": func() -> void: closed.emit()})
	_list.position = Vector2(0, 268)
	_list.wide = WIDE
	_list.letter = 1.5
	_list.show_items(items)
	_list.backed.connect(func() -> void: closed.emit())
	add_child(_list)


## A row that opens a web page.
static func _link(label: String, place: String, address: String) -> Dictionary:
	return {"label": label, "value": place, "act": func() -> void: OS.shell_open(address)}


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-WIDE * 0.5 - 18, 6, WIDE + 36, 346), Color(0.05, 0.03, 0.12, 0.72))
	PixelLetters.draw_centered(self, "HI! I'M SPANKYMCCRACKEN!", Vector2(0, 16), 2.5, Color.WHITE)
	var font := ThemeDB.fallback_font
	var y := 52.0
	for part: Array in STORY:
		PixelLetters.draw_shaded(self, part[0], Vector2(-WIDE * 0.5, y), 1.5, KelvinState.COLORS[StringName(part[2])])
		y += 25.0
		draw_multiline_string(font, Vector2(-WIDE * 0.5, y), part[1], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11, -1, Color("e6e0f8"))
		y += font.get_multiline_string_size(part[1], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11).y + 8.0
	PixelLetters.draw_centered(self, "GAME BY SPANKYMCCRACKEN     MUSIC BY MINKYBOODLE", Vector2(0, 250), 1.0, Color.WHITE)
