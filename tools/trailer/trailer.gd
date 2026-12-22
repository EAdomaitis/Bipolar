extends SceneTree
## Bipolar's trailer, built from the real game. Every cut lands on the song's beat.
## Record a range of beats (24 frames each at 60 frames per second):
##   Godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --write-movie out/f.png --path . \
##     -s tools/trailer/trailer.gd -- 0 74
## The song is the one chosen in the game's music settings. It is added to the video afterwards.

const Text := preload("res://tools/trailer/pixel_text.gd")
const Runner := preload("res://tools/trailer/runner.gd")
const Footage := preload("res://tools/trailer/footage.gd")
const Climber := preload("res://tools/trailer/climber.gd")
const BEAT := 0.4
## Beat 316 of the song, so its final hit lands on "SUBSCRIBE".
const SONG_START := 126.408

## Real recorded footage: [clip, start ms, speed, part of the video, place on screen, border].
const KILL := [
	["win", 5401400, 1.0, Rect2(190, 408, 804, 452), Rect2(0, 0, 640, 360), false],
	["win", 5401400, 1.0, Rect2(0, 864, 1080, 800), Rect2(14, 14, 200, 148), true]]
const US := [["win", 5383480, 0.3, Rect2(0, 1045, 1080, 456), Rect2(0, 0, 640, 270), false]]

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
	var shots := [[0, win], [10, wish], [20, promise], [24, play], [28, invite], [32, build], [38, looks], [46, miss], [50, dare], [56, title], [62, brother], [68, channel]]
	var ends := [10, 20, 24, 28, 32, 38, 46, 50, 56, 62, 68, 74]
	var asked := OS.get_cmdline_user_args()
	var from := int(asked[0]) if asked.size() > 1 else 0
	var to := int(asked[1]) if asked.size() > 1 else 74
	for i in shots.size():
		if shots[i][0] < from or shots[i][0] >= to:
			continue
		beat = shots[i][0]
		falls = 0
		_dim.color = Color(0, 0, 0, 0)
		if _film != null:
			_film.queue_free()
			_film = null
		await shots[i][1].call()
		assert(beat == ends[i], "shot has the wrong length")
		print("shot %s  beats %d-%d  Kelvin at %s  falls %d" % [shots[i][1].get_method(), shots[i][0], beat, room.player.global_position.round() if room != null else Vector2.ZERO, falls])
		say([])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://trailer_level_%d.json" % OS.get_process_id()))
	quit()


# --- Shots ---
# Words and action take turns: read a line over something still, then watch with no words.

func win() -> void:
	footage(KILL)
	await beats(6)
	say([["{FIRST TRY.}", 8, 312]])
	await beats(4)


func wish() -> void:
	footage(US)
	say([["\"I WISH SOMEONE WOULD MAKE", 2.5, 293], ["A GAME YOU {COULDN'T BEAT} EASILY\"", 2.5, 318], ["- MY GIRLFRIEND", 1.5, 343]])
	await beats(10)


func promise() -> void:
	still(Vector2(300, 304))
	say([["SO I'M MAKING ONE.", 5, 130]])
	await beats(4)


func play() -> void:
	open("movement_room", Vector2(1136, 304))
	var climber := Climber.new()
	climber.room = room
	room.player.controls = climber
	await beats(4)


func invite() -> void:
	still(Vector2(300, 304), "frost_citadel")
	say([["{YOU} BUILD THE LEVELS", 4, 122], ["LEVEL EDITOR COMING", 2, 164]])
	await beats(4)


## The same run through four looks, under one line that never moves.
func looks() -> void:
	var at := Vector2(190, 304)
	var speed := Vector2.ZERO
	for world: String in ["luminous_wilds", "ember_sanctum", "frost_citadel", "astral_ruins"]:
		open("movement_room", at, world)
		room.player.velocity = speed
		run([[622.0, 40]], [])
		say([["ANY LOOK. ANY MUSIC.", 4, 62], ["AI GUIDES COMING", 2, 94]], beat > 38)
		await beats(2)
		at = room.player.global_position
		speed = room.player.velocity


func build() -> void:
	var solids := [[-200, 304, 420, 112], [220, 272, 96, 144], [316, 240, 64, 176], [430, 256, 96, 160], [580, 224, 64, 192], [700, 272, 128, 144], [880, 240, 64, 176], [944, 304, 500, 112]]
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
	run([[190.0, 16], [296.0, 20], [356.0, 26], [492.0, 15], [628.0, 20], [800.0, 26]], [])
	if OS.is_debug_build() and DisplayServer.get_name() == "headless":
		for i in 6:
			await beats(1)
			print("  build ", room.player.global_position.round())
	else:
		await beats(6)
	process_frame.disconnect(drop)


func miss() -> void:
	open("rebound_room", Vector2(2130, -60), "ember_sanctum")
	run([[2216.0, 30]], [])
	await beats(4)


func dare() -> void:
	still(Vector2(300, 304), "ember_sanctum", 0.75)
	say([["MAKE SOMETHING", 6, 130], ["{I CAN'T BEAT}", 8, 200]])
	await beats(6)


func title() -> void:
	still(Vector2(300, 304), "luminous_wilds", 0.45)
	say([["BIPOLAR", 12, 140], ["FREE.  OPEN SOURCE.", 3, 214]])
	await beats(6)


func brother() -> void:
	open("movement_room", Vector2(1690, 208), "astral_ruins")
	room.music.settings.reaction = 1.8
	fade(0.4)
	say([["MUSIC BY MY BROTHER", 3, 100], ["{MINKYBOODLE}", 8, 150], ["LIKE IT?  LEAVE HIM A TIP", 3, 206]])
	await beats(6)


func channel() -> void:
	still(Vector2(200, 304), "frost_citadel", 0.55)
	say([["{SUBSCRIBE}", 9, 130], ["THE SPANKY BANK", 5, 196]])
	await beats(6)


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
