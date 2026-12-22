extends SceneTree
## Bipolar's trailer, built from the real game. Every cut lands on the song's beat.
## Record a range of beats (24 frames each at 60 frames per second):
##   Godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --write-movie out/f.png --path . \
##     -s tools/trailer/trailer.gd -- 0 72
## The song is the one chosen in the game's music settings. It is added to the video afterwards.

const Text := preload("res://tools/trailer/pixel_text.gd")
const Runner := preload("res://tools/trailer/runner.gd")
const Climber := preload("res://tools/trailer/climber.gd")
const BEAT := 0.4
## Beat 320 of the song, so the trailer's beat 64 is its final hit.
const SONG_START := 128.008

var room: MovementRoom
var beat := 0
var falls := 0
var _layer: CanvasLayer
var _text: Node2D
var _dim: ColorRect
var _song := ""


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
	var shots := [[0, hook], [8, answer], [12, moves], [20, looks], [28, build], [36, dare], [42, miss], [48, title], [56, brother], [64, channel]]
	var ends := [8, 12, 20, 28, 36, 42, 48, 56, 64, 72]
	var asked := OS.get_cmdline_user_args()
	var from := int(asked[0]) if asked.size() > 1 else 0
	var to := int(asked[1]) if asked.size() > 1 else 72
	for i in shots.size():
		if shots[i][0] < from or shots[i][0] >= to:
			continue
		beat = shots[i][0]
		falls = 0
		_dim.color = Color(0, 0, 0, 0)
		await shots[i][1].call()
		assert(beat == ends[i], "shot has the wrong length")
		print("shot %s  beats %d-%d  Kelvin at %s  falls %d" % [shots[i][1].get_method(), shots[i][0], beat, room.player.global_position.round(), falls])
		say([])
	quit()


# --- Shots ---

func hook() -> void:
	open("rebound_room", Vector2(400, 304))
	bot()
	say([["MY GIRLFRIEND SAID", 3, 62]])
	await beats(3)
	say([["\"I'D LOVE TO SEE A GAME", 3, 52], ["YOU {CAN'T FLY THROUGH}\"", 4, 86]])
	await beats(5)


func answer() -> void:
	open("movement_room", Vector2(1136, 304))
	var climber := Climber.new()
	climber.room = room
	room.player.controls = climber
	say([["SO I'M BUILDING ONE", 4, 66]])
	await beats(4)


## One gap, four very different Kelvins. All four are settings the game already has.
func moves() -> void:
	for change: Dictionary in [
			{"jump_height": 150.0, "rise_time": 0.55, "fall_multiplier": 0.6},
			{"run_speed": 400.0, "jump_height": 40.0, "rise_time": 0.2},
			{"dash_speed": 900.0, "dash_time": 0.32},
			{"jump_height": 110.0, "rise_time": 0.24, "fall_multiplier": 3.0, "max_fall_speed": 900.0, "run_speed": 300.0}]:
		open("movement_room", Vector2(560, 304))
		for key: String in change:
			room.player.tuning.set(key, change[key])
		run([[600.0, 40]], [[604.0, 1000.0]] if change.has("dash_speed") else [])
		say([["CHANGE THE {MOVES}", 4, 62], ["REAL SETTINGS, IN THE GAME NOW", 2, 92]], beat > 12)
		await beats(2)


func looks() -> void:
	var at := Vector2(190, 304)
	var speed := Vector2.ZERO
	for look: Array in [["", Color.WHITE], ["luminous_wilds", Color.WHITE], ["luminous_wilds", Color(1.25, 0.72, 0.42)], ["luminous_wilds", Color(0.55, 0.95, 1.25)]]:
		open("movement_room", at, look[0])
		tint(look[1])
		room.player.velocity = speed
		run([], [])
		say([["CHANGE THE {LOOK}", 4, 62]], beat > 20)
		await beats(2)
		at = room.player.global_position
		speed = room.player.velocity


## Every block is really there from the start; only its picture drops in as Kelvin gets close.
func build() -> void:
	var solids := [[-200, 304, 420, 112], [220, 272, 96, 144], [316, 240, 64, 176], [430, 256, 96, 160], [580, 224, 64, 192], [700, 272, 128, 144], [880, 240, 64, 176], [944, 304, 500, 112]]
	open_data({"name": "Trailer", "theme": "luminous_wilds", "spawn": [60, 304], "bounds": [-200, -200, 1500, 416], "solids": solids})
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
		block.sheet = load("res://art/sprites/wilds_stone.png")
		room.add_child(block)
		room.move_child(block, room.get_node("Level").get_index() + 1)
		blocks.append(block)
	var drop := func() -> void:
		for i in blocks.size():
			var ahead: float = blocks[i].level.solids[0].position.x - room.player.global_position.x - 70.0
			blocks[i].position.y = -330.0 * pow(clampf(ahead / 130.0, 0.0, 1.0), 1.6)
	process_frame.connect(drop)
	room.player.tuning.run_speed = 270.0
	run([[190.0, 16], [286.0, 16], [350.0, 26], [496.0, 26], [622.0, 20], [800.0, 26]], [])
	say([["BUILD THE {LEVELS}", 4, 62], ["LEVEL EDITOR COMING", 2, 92]])
	await beats(8)
	process_frame.disconnect(drop)


func dare() -> void:
	open("rebound_room", Vector2(1400, -60))
	bot()
	say([["THEN {DARE ME}", 4, 58], ["TO BEAT THEM", 4, 92]])
	await beats(6)


func miss() -> void:
	open("rebound_room", Vector2(2130, -60))
	run([[2216.0, 30]], [])
	say([["BUILD A LEVEL", 4, 58], ["I {CAN'T BEAT}", 6, 98]])
	await beats(6)


func title() -> void:
	open("movement_room", Vector2(300, 304))
	fade(0.45)
	say([["BIPOLAR", 12, 128], ["THE 2D PLATFORMER {PLAYGROUND}", 3, 200], ["FREE.  OPEN SOURCE.  IN THE WORKS.", 2, 232]])
	await beats(8)


func brother() -> void:
	open("movement_room", Vector2(1690, 208))
	room.music.settings.reaction = 1.8
	fade(0.25)
	say([["MUSIC BY MY LITTLE BROTHER", 3, 56], ["{MINKYBOODLE}", 7, 98], ["LOVE THE SONG?  TIP HIM BELOW", 2, 138]])
	await beats(8)


func channel() -> void:
	open("movement_room", Vector2(200, 304))
	fade(0.55)
	say([["{SUBSCRIBE}", 9, 112], ["THE SPANKY BANK", 5, 176], ["I'LL PLAY YOUR LEVELS", 3, 218]])
	await beats(8)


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
	var path := "user://trailer_level.json"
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


func tint(color: Color) -> void:
	for place: Node in [room, room.get_node("Sky")]:
		var filter := CanvasModulate.new()
		filter.color = color
		place.add_child(filter)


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
