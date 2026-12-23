class_name AboutPage
extends Node2D
## Why the game exists, and who made it.

signal closed

const WIDE := 440.0
const STORY := [
	["WHY THIS EXISTS", "My girlfriend wanted me to find a game I couldn't easily beat. So I decided to vibe code one: a free game where anyone can build maps, puzzles and challenges for me, by hand or with AI.", "ice"],
	["THE MUSIC", "The other reason is my brother. MinkyBoodle makes real music, and I wanted to show it off inside the kind of game we both love.", "fire"],
	["THE DEAL", "Bipolar will always be free, and it will be open source. The level editor is on its way. When it's here: make something I can't beat.", "flow"],
]

var _list := MenuList.new()
var _time := 0.0
## From data/music.json. Until there is one, the page says it is coming.
var _tip_page := MusicLibrary.tip_page(MusicLibrary.artist("minkyboodle"))


func _ready() -> void:
	var items: Array[Dictionary] = []
	if _tip_page != "":
		items.append({"label": "Tip MinkyBoodle", "act": func() -> void: OS.shell_open(_tip_page)})
	items.append({"label": "Back", "act": func() -> void: closed.emit()})
	_list.position = Vector2(0, 304 if _tip_page == "" else 290)
	_list.show_items(items)
	_list.backed.connect(func() -> void: closed.emit())
	add_child(_list)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-WIDE * 0.5 - 18, 6, WIDE + 36, 322), Color(0.05, 0.03, 0.12, 0.72))
	PixelLetters.draw_centered(self, "ABOUT THE CREATOR", Vector2(0, 16), 3.0, Color.WHITE)
	var font := ThemeDB.fallback_font
	var y := 52.0
	for part: Array in STORY:
		PixelLetters.draw_shaded(self, part[0], Vector2(-WIDE * 0.5, y), 1.5, KelvinState.COLORS[StringName(part[2])])
		y += 25.0
		draw_multiline_string(font, Vector2(-WIDE * 0.5, y), part[1], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11, -1, Color("e6e0f8"))
		y += font.get_multiline_string_size(part[1], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11).y + 8.0
	PixelLetters.draw_centered(self, "GAME BY SPANKYMCCRACKEN     MUSIC BY MINKYBOODLE", Vector2(0, 254), 1.0, Color.WHITE)
	if _tip_page == "":
		PixelLetters.draw_centered(self, "TIP JAR FOR MINKYBOODLE'S MUSIC: COMING SOON", Vector2(0, 272), 1.0, KelvinState.BRIGHT[KelvinState.FIRE])
