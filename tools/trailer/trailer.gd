extends SceneTree
## Bipolar's trailer, built from the real game. Every cut lands on the song's beat.
## Record a range of beats (24 frames each at 60 frames per second):
##   Godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --write-movie out/f.png --path . \
##     -s tools/trailer/trailer.gd -- 0 192
## The song is the one chosen in the game's music settings. It is added to the video afterwards.

const Text := preload("res://tools/trailer/pixel_text.gd")
const Runner := preload("res://tools/trailer/runner.gd")
const Footage := preload("res://tools/trailer/footage.gd")
const Climber := preload("res://tools/trailer/climber.gd")
const BEAT := 0.4
## Beat 202 of the song, so its final hit lands on "SUBSCRIBE".
const SONG_START := 80.808

## Real recorded footage: [clip, start ms, speed, part of the video, place on screen, border].
const GAME := Rect2(190, 408, 804, 452)
const FACES := Rect2(0, 864, 1080, 800)
const FULL := Rect2(0, 0, 640, 360)
const INSET := Rect2(14, 14, 200, 148)
const WIDE := Rect2(0, 1045, 1080, 456)
const ABOVE_WORDS := Rect2(0, 0, 640, 270)

var room: MovementRoom
var beat := 0
var falls := 0
var _layer: CanvasLayer
var _text: Node2D
var _dim: ColorRect
var _song := ""
var _film: Control


func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		# Keeps drawing even when the window is hidden behind others.
		process_frame.connect(func() -> void: RenderingServer.force_draw(false))
	_run.call_deferred()


func _run() -> void:
	var saved := MusicSettings.new()
	saved.load_saved()
	_song = saved.song_path
	_layer = CanvasLayer.new()
	_layer.layer = 50
	root.add_child(_layer)
	_dim = ColorRect.new()
	_dim.size = Vector2(640, 360)
	_layer.add_child(_dim)
	# Each shot and its length in beats.
	var shots := [
		[fight, 8], [finish, 8], [boss, 12], [wish, 12], [promise, 6], [title, 7], [climb, 5],
		[rebounds, 11], [build_card, 6], [build, 10], [rules_card, 6], [rules, 12], [looks_card, 4], [looks, 16],
		[songs, 8], [guides, 12], [falls_short, 12], [dare, 9], [free_card, 8], [brother, 10], [channel, 10]]
	var asked := OS.get_cmdline_user_args()
	var from := int(asked[0]) if asked.size() > 1 else 0
	var to := int(asked[1]) if asked.size() > 1 else 192
	var start := 0
	for shot: Array in shots:
		var end: int = start + shot[1]
		if start < from or start >= to:
			start = end
			continue
		beat = start
		falls = 0
		_dim.color = Color(0, 0, 0, 0)
		if _film != null:
			_film.queue_free()
			_film = null
		await shot[0].call()
		if beat != end:
			push_error("Shot has the wrong length")
		print("shot %s  beats %d-%d  Kelvin at %s  falls %d" % [shot[0].get_method(), start, beat, room.player.global_position.round() if room != null else Vector2.ZERO, falls])
		say([])
		start = end
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://trailer_level_%d.json" % OS.get_process_id()))
	quit()


# --- Shots ---
# Words and action take turns: read a line over something still, then watch with no words.

# Act one: why this exists.

func fight() -> void:
	footage([["win", 5386400, 1.0, GAME, FULL, false], ["win", 5386400, 1.0, FACES, INSET, true]])
	say([["ME, PLAYING SILKSONG", 3, 318], ["SEA OF SORROW", 2, 342]])
	await beats(8)


func finish() -> void:
	footage([["win", 5402100, 1.0, GAME, FULL, false], ["win", 5402100, 1.0, FACES, INSET, true]])
	await beats(8)


func boss() -> void:
	footage([["jelly", 7882900, 1.0, GAME, FULL, false], ["jelly", 7882900, 1.0, FACES, INSET, true]])
	await beats(7)
	say([["{FIRST TRY.}", 8, 312]])
	await beats(5)


func wish() -> void:
	footage([["win", 5383480, 0.25, WIDE, ABOVE_WORDS, false]])
	say([["\"I WISH SOMEONE WOULD MAKE", 2.5, 293], ["A GAME YOU {COULDN'T BEAT} EASILY\"", 2.5, 318], ["- MY GIRLFRIEND", 1.5, 343]])
	await beats(12)


func promise() -> void:
	footage([["hug", 5194300, 0.7, WIDE, ABOVE_WORDS, false]])
	say([["SO I'M {MAKING ONE.}", 5, 315]])
	await beats(6)


func title() -> void:
	still(Vector2(300, 304), "luminous_wilds", 0.45)
	say([["BIPOLAR", 12, 140], ["A 2D PLATFORMER ANYONE CAN BUILD", 3, 214]])
	await beats(7)


# Act two: what you can do with it.

func climb() -> void:
	open("movement_room", Vector2(1136, 304))
	var climber := Climber.new()
	climber.room = room
	room.player.controls = climber
	await beats(5)


func rebounds() -> void:
	open("rebound_room", Vector2(400, 304), "astral_ruins")
	bot()
	await beats(11)


func build_card() -> void:
	card("{BUILD} YOUR OWN LEVELS", "LEVEL EDITOR COMING", "frost_citadel")
	await beats(6)


## Every block is really there from the start; only its picture drops in as Kelvin gets close.
func build() -> void:
	var solids := [[-200, 304, 420, 112], [220, 272, 96, 144], [316, 240, 64, 176], [430, 256, 96, 160], [580, 224, 64, 192], [700, 272, 200, 144], [950, 240, 64, 176], [1014, 304, 440, 112]]
	open_data({"name": "Trailer", "theme": "frost_citadel", "spawn": [60, 304], "bounds": [-200, -200, 1500, 416], "solids": solids})
	for child in room.get_children():
		if child is SceneryStone or child is SceneryPlants:
			child.hide()
	room.get_node("StageLights").hide()
	var blocks: Array[SceneryStone] = []
	for rect in room.level.solids:
		var only := LevelData.new()
		only.bounds = room.level.bounds
		only.solids = [rect]
		var block := SceneryStone.new()
		block.level = only
		block.sheet = load("res://art/sprites/frost_stone.png")
		room.add_child(block)
		room.move_child(block, room.get_node("Level").get_index() + 1)
		blocks.append(block)
	var drop := func() -> void:
		for i in blocks.size():
			var ahead: float = blocks[i].level.solids[0].position.x - room.player.global_position.x - 70.0
			blocks[i].position.y = -330.0 * pow(clampf(ahead / 130.0, 0.0, 1.0), 1.6)
	process_frame.connect(drop)
	room.player.tuning.run_speed = 270.0
	run([[190.0, 16], [296.0, 20], [356.0, 26], [492.0, 15], [628.0, 20], [878.0, 26]], [])
	if OS.is_debug_build() and DisplayServer.get_name() == "headless":
		for i in 10:
			await beats(1)
			print("  build ", room.player.global_position.round())
	else:
		await beats(10)
	process_frame.disconnect(drop)


func rules_card() -> void:
	card("CHANGE THE {RULES}", "REAL SETTINGS, IN THE GAME NOW", "luminous_wilds")
	await beats(6)


## One gap, four very different Kelvins. All four are settings the game already has.
func rules() -> void:
	for change: Array in [
			["FLOAT", {"jump_height": 150.0, "rise_time": 0.55, "fall_multiplier": 0.6}],
			["SPRINT", {"run_speed": 400.0, "jump_height": 40.0, "rise_time": 0.2}],
			["BLINK", {"dash_speed": 900.0, "dash_time": 0.32}],
			["SLAM", {"jump_height": 110.0, "rise_time": 0.24, "fall_multiplier": 3.0, "max_fall_speed": 900.0, "run_speed": 380.0}]]:
		open("movement_room", Vector2(530, 304))
		for key: String in change[1]:
			room.player.tuning.set(key, change[1][key])
		run([[600.0, 40]], [[604.0, 1000.0]] if change[1].has("dash_speed") else [])
		say([["{%s}" % change[0], 5, 50]])
		await beats(3)


func looks_card() -> void:
	card("CHANGE THE {LOOK}", "", "ember_sanctum")
	await beats(4)


func looks() -> void:
	for stop: Array in [
			["luminous_wilds", "movement_room", Vector2(190, 304), []],
			["ember_sanctum", "movement_room", Vector2(1420, 304), [[1508.0, 18], [1572.0, 18], [1636.0, 18]]],
			["frost_citadel", "movement_room", Vector2(430, 304), [[616.0, 40]]]]:
		open(stop[1], stop[2], stop[0])
		run(stop[3], [])
		await beats(4)
	open("rebound_room", Vector2(1400, -60), "astral_ruins")
	bot()
	await beats(4)


func songs() -> void:
	open("movement_room", Vector2(1690, 208), "astral_ruins")
	room.music.settings.reaction = 1.8
	fade(0.3)
	say([["USE {YOUR} MUSIC", 5, 90], ["LEVELS LIGHT UP TO THE SONG", 3, 136]])
	await beats(8)


func guides() -> void:
	still(Vector2(300, 304), "luminous_wilds", 0.7)
	say([["NEVER MADE A GAME?", 5, 150]])
	await beats(5)
	say([["{AI GUIDES} ARE COMING", 4, 130], ["FOR LEVELS, ART AND MUSIC", 3, 176]])
	await beats(7)


# Act three: the dare.

func falls_short() -> void:
	for stop: Array in [["luminous_wilds", Vector2(345, 304), 450.0], ["frost_citadel", Vector2(1400, -60), 1478.0], ["ember_sanctum", Vector2(2130, -60), 2216.0]]:
		open("rebound_room", stop[1], stop[0])
		run([[stop[2], 30]], [])
		await beats(4)


func dare() -> void:
	still(Vector2(300, 304), "ember_sanctum", 0.75)
	say([["MAKE SOMETHING", 6, 130], ["{I CAN'T BEAT}", 8, 200]])
	await beats(9)


func free_card() -> void:
	still(Vector2(300, 304), "luminous_wilds", 0.45)
	say([["BIPOLAR", 12, 140], ["ALWAYS FREE.  GOING OPEN SOURCE.", 3, 214]])
	await beats(8)


func brother() -> void:
	open("movement_room", Vector2(1690, 208), "astral_ruins")
	room.music.settings.reaction = 1.8
	fade(0.4)
	say([["MUSIC BY MY BROTHER", 3, 100], ["{MINKYBOODLE}", 8, 150], ["LIKE IT?  LEAVE HIM A TIP", 3, 206]])
	await beats(10)


func channel() -> void:
	still(Vector2(200, 304), "frost_citadel", 0.55)
	say([["{SUBSCRIBE}", 9, 116], ["THE SPANK BANK", 5, 180], ["I'LL PLAY YOUR LEVELS THERE", 3, 222]])
	await beats(10)


# --- Helpers ---

func beats(count: int) -> void:
	for i in count * 24:
		await process_frame
	beat += count


## Lines are [text, size, height]. `steady` keeps the words still through a quick cut.
func say(lines: Array, steady := false) -> void:
	if _text != null:
		_text.queue_free()
		_text = null
	if lines.is_empty():
		return
	_text = Text.new()
	_text.beat = BEAT
	for line: Array in lines:
		_text.lines.append({"text": line[0], "size": line[1], "y": line[2]})
	if steady:
		_text.age = BEAT * 2.0
	_layer.add_child(_text)


## A quiet, darkened view of the game to read words over.
func still(at: Vector2, theme := "luminous_wilds", dark := 0.65) -> void:
	open("movement_room", at, theme)
	fade(dark)


func card(line: String, note: String, theme: String) -> void:
	still(Vector2(300, 304), theme)
	say([[line, 4, 130], [note, 2.5, 174]] if note != "" else [[line, 5, 140]])


## Each view is the arguments for Footage.add().
func footage(views: Array) -> void:
	_film = Footage.new()
	_layer.add_child(_film)
	_layer.move_child(_film, 0)
	for view: Array in views:
		_film.callv("add", view)


func fade(amount: float) -> void:
	_dim.color = Color(0.06, 0.03, 0.15, amount)


func open(scene: String, at: Vector2, theme := "luminous_wilds") -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % scene))
	data.theme = theme
	data.spawn = [at.x, at.y]
	open_data(data)


func open_data(data: Dictionary) -> void:
	if room != null:
		room.free()
	var path := "user://trailer_level_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	room = load("res://scenes/rebound_room.tscn").instantiate()
	room.level_path = path
	room.load_saved_settings = false
	root.add_child(room)
	room.lab.visible = false
	if room.lab.is_open():
		room.lab.toggle()
	room.get_node("PathPreview").visible = false
	room.level.signs.clear()
	room.get_node("Level").queue_redraw()
	room.player.controls = PlayerControls.new()
	room.player.respawned.connect(func() -> void: falls += 1)
	if room.music.play_file(_song):
		for player: AudioStreamPlayer in room.music.find_children("*", "AudioStreamPlayer", true, false):
			player.seek(SONG_START + beat * BEAT)


func run(jumps: Array, dashes: Array) -> void:
	var runner := Runner.new()
	runner.room = room
	runner.jumps = jumps
	runner.dashes = dashes
	room.player.controls = runner


func bot() -> void:
	var player: PlayerControls = load("res://tests/test_rebound.gd").Bot.new()
	player.room = room
	room.player.controls = player
