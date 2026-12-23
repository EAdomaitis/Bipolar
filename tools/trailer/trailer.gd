extends SceneTree
## Bipolar's trailer, built from the real game. Every cut lands on the song's beat.
## Record a range of beats (24 frames each at 60 frames per second):
##   Godot --audio-driver Dummy --disable-vsync --fixed-fps 60 --write-movie out/f.png --path . \
##     -s tools/trailer/trailer.gd -- 0 138
## The song is the one chosen in the game's music settings. It is added to the video afterwards.
## Ice and Fire State scenes use state_stage.gd, which shows the plan before the rules are built.

const Text := preload("res://tools/trailer/pixel_text.gd")
const Stunt := preload("res://tools/trailer/stunt.gd")
const Stage := preload("res://tools/trailer/state_stage.gd")
const Footage := preload("res://tools/trailer/footage.gd")
const BEAT := 0.4
const LENGTH := 138
## Chosen so the song's final hit (its beat 384) lands on "SUBSCRIBE", 10 beats before the end.
const SONG_START := (384 - (LENGTH - 10)) * BEAT + 0.008

const ICE := Color("7fd6ff")
const FIRE := Color("ff9a3c")
const FLOW := Color("d3a2ff")
const GOLD := Color("ffd27a")

## Real recorded footage: [clip, start ms, speed, part of the video, place on screen, border].
const GAME := Rect2(190, 408, 804, 452)
const FACES := Rect2(0, 864, 1080, 800)
const FULL := Rect2(0, 0, 640, 360)
const CORNER := Rect2(522, 8, 110, 81)
const COUCH := Rect2(0, 1000, 1080, 607)

var room: MovementRoom
var stage: Stage
var beat := 0
var falls := 0
var _layer: CanvasLayer
var _text: Node2D
var _dim: ColorRect
var _shade: TextureRect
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
	_shade = _bottom_shade()
	_layer.add_child(_shade)
	# Each shot and its length in beats.
	var shots := [
		[wish, 8], [kill, 7], [promise, 5], [title, 7],
		[flow, 9], [ice, 13], [fire, 11], [too_far, 6],
		[build, 9], [looks, 12], [songs, 7], [chain, 12], [dare, 8],
		[free_game, 6], [brother, 8], [channel, 10]]
	var asked := OS.get_cmdline_user_args()
	var from := int(asked[0]) if asked.size() > 1 else 0
	var to := int(asked[1]) if asked.size() > 1 else LENGTH
	var start := 0
	for shot: Array in shots:
		var end: int = start + shot[1]
		if start < from or start >= to:
			start = end
			continue
		beat = start
		falls = 0
		fade(0.0)
		if _film != null:
			_film.queue_free()
			_film = null
		await shot[0].call()
		if beat != end:
			push_error("Shot has the wrong length")
		print("shot %s  beats %d-%d  Kelvin at %s  falls %d" % [shot[0].get_method(), start, beat, room.player.global_position.round() if room != null else Vector2.ZERO, falls])
		say([])
		start = end
	if start != LENGTH:
		push_error("LENGTH should be %d" % start)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://trailer_level_%d.json" % OS.get_process_id()))
	quit()


# --- Shots ---
# The action never stops for words. Captions stay small, along the bottom.

# Why this exists: her line is on screen from the very first frame.

func wish() -> void:
	footage([["win", 5402100, 1.0, GAME, FULL, false], ["win", 5402100, 1.0, FACES, CORNER, true]])
	caption("MY GIRLFRIEND: \"I WISH SOMEONE WOULD MAKE", "A GAME YOU {COULDN'T BEAT} EASILY\"")
	await beats(8)


func kill() -> void:
	footage([["jelly", 7883300, 1.0, GAME, FULL, false], ["jelly", 7883300, 1.0, FACES, CORNER, true]])
	await beats(4)
	caption("{FIRST TRY}")
	await beats(3)


func promise() -> void:
	footage([["hug", 5194300, 1.0, COUCH, FULL, false]])
	caption("SO I'M {MAKING ONE}")
	await beats(5)


func title() -> void:
	open("movement_room", Vector2(180, 304))
	stage_on(3)
	zoom(1.7)
	run([[606.0, 40]], [])
	say([["BIPOLAR", 9, 128]])
	await beats(2)
	stage.go_to(2)
	await beats(2)
	stage.go_to(4)
	await beats(2)
	stage.go_to(3)
	await beats(1)


# What the game is: the temperature bar.

func flow() -> void:
	open_data({"name": "Flow", "theme": "luminous_wilds", "spawn": [60, 304], "bounds": [-200, -300, 1700, 416],
		"solids": [[-200, 304, 500, 112], [560, 260, 1140, 156]],
		"targets": [{"type": "float", "at": [390, 215]}]})
	stage_on(3)
	zoom(1.4)
	stage.carriers = [[&"flow", false]]
	run([[280.0, 26]], [[110.0, 250.0], [640.0, 1000.0]], [Vector2(1, -1)])
	caption("YOUR {TEMPERATURE} IS YOUR HEALTH AND YOUR POWER")
	await beats(9)


## A moth's ice carries him into Ice State, and the lake freezes under his feet.
func ice() -> void:
	open_data({"name": "Ice", "theme": "luminous_wilds", "spawn": [160, 304], "bounds": [-200, -200, 1900, 416],
		"solids": [[-200, 304, 480, 112], [280, 314, 860, 102], [1140, 304, 760, 112]],
		"targets": [{"type": "float", "at": [360, 222]}]})
	hide_scenery_under(280, 1140)
	stage_on(3)
	stage.water = [Rect2(280, 314, 860, 102)] as Array[Rect2]
	zoom(1.5)
	stage.carriers = [[&"ice", true]]
	stage.changes = [[1190.0, 3]]
	run([[255.0, 22], [820.0, 18], [1105.0, 14]], [[520.0, 700.0], [930.0, 1080.0]], [Vector2(1, 0)])
	await beats(2)
	caption("{ICE STATE}  FREEZE THE WATER UNDER YOU", "", ICE)
	await beats(11)


## A fire moth lights him up, and he burns straight through the ice.
func fire() -> void:
	open_data({"name": "Fire", "theme": "frost_citadel", "spawn": [150, 304], "bounds": [-200, -200, 1900, 416],
		"solids": [[-200, 304, 460, 112], [470, 304, 1430, 112]],
		"targets": [{"type": "float", "at": [345, 222]}]})
	stage_on(3)
	zoom(1.5)
	stage.carriers = [[&"fire", true]]
	for x: float in [700.0, 880.0, 1060.0]:
		stage.add_wall(x, 304.0)
	stage.changes = [[1230.0, 3]]
	run([[235.0, 22]], [[600.0, 1180.0]], [Vector2(1, 0)])
	await beats(2)
	caption("{FIRE STATE}  BURN THROUGH WHAT'S IN YOUR WAY", "", FIRE)
	await beats(9)


func too_far() -> void:
	open_data({"name": "Too far", "theme": "ember_sanctum", "spawn": [60, 304], "bounds": [-200, -200, 1500, 416],
		"solids": [[-200, 304, 1700, 112]], "targets": [{"type": "float", "at": [400, 222]}]})
	stage_on(4)
	zoom(1.5)
	stage.carriers = [[&"fire", true]]
	run([[290.0, 22]], [[120.0, 280.0]], [Vector2(1, -1)])
	caption("TOO {HOT} OR TOO COLD AND YOU'RE DEAD", "", FIRE)
	await beats(6)


# What players can do with it.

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
	caption("BUILD YOUR OWN {LEVELS}", "WITH AI GUIDES TO HELP YOU")
	run([[190.0, 16], [296.0, 20], [356.0, 26], [492.0, 15], [628.0, 20], [878.0, 26]], [])
	if OS.is_debug_build() and DisplayServer.get_name() == "headless":
		for i in 9:
			await beats(1)
			print("  build ", room.player.global_position.round())
	else:
		await beats(9)
	process_frame.disconnect(drop)


func looks() -> void:
	for stop: Array in [
			["luminous_wilds", "movement_room", Vector2(190, 304)],
			["ember_sanctum", "movement_room", Vector2(480, 304)],
			["astral_ruins", "rebound_room", Vector2(400, 304)]]:
		open(stop[1], stop[2], stop[0])
		if stop[1] == "rebound_room":
			bot()
		else:
			run([[616.0, 40]], [])
		caption("CHANGE THE {WHOLE WORLD}")
		if stop[0] != "luminous_wilds":
			_text.age = 1.0
		await beats(4)


func songs() -> void:
	open("movement_room", Vector2(100, 304), "frost_citadel")
	room.music.settings.reaction = 1.8
	run([[616.0, 40]], [])
	caption("PLAY IT TO {YOUR MUSIC}")
	await beats(7)


# The dare: a run that keeps switching states, and still ends badly.

func chain() -> void:
	var spots := [[230, 215], [350, 140], [470, 65], [620, 60], [745, -10], [870, -85], [1020, -85], [1150, -150]]
	var targets := []
	for spot: Array in spots:
		targets.append({"type": "float", "at": spot})
	open_data({"name": "Chain", "theme": "astral_ruins", "spawn": [40, 304], "bounds": [-200, -560, 1700, 416],
		"solids": [[-200, 304, 380, 112]], "targets": targets})
	stage_on(3)
	stage.carriers = [[&"ice", true], [&"fire", true], [&"fire", true], [&"ice", true], [&"ice", true], [&"fire", true], [&"fire", true], [&"fire", true]]
	zoom(1.25)
	var up := Vector2(1, -1)
	run([[130.0, 26]], [], [up, up, Vector2(1, 0), up, up, Vector2(1, 0), up, up])
	await beats(12)


func dare() -> void:
	still(Vector2(300, 304), "ember_sanctum", 0.8)
	say([["MAKE SOMETHING", 3.5, 160], ["{I CAN'T BEAT}", 3.5, 196]])
	await beats(8)


func free_game() -> void:
	still(Vector2(300, 304), "luminous_wilds", 0.4)
	say([["BIPOLAR", 9, 160], ["FREE.  GOING OPEN SOURCE.", 2, 214]])
	await beats(6)


func brother() -> void:
	open("movement_room", Vector2(1690, 208), "astral_ruins")
	room.music.settings.reaction = 1.8
	fade(0.25)
	caption("MUSIC BY MY BROTHER, {MINKYBOODLE}", "LIKE IT?  LEAVE HIM A TIP")
	await beats(8)


func channel() -> void:
	still(Vector2(200, 304), "frost_citadel", 0.45)
	say([["{SUBSCRIBE}", 6, 150], ["THE SPANK BANK", 3, 196], ["MADE BY SPANKYLABS", 2, 320], ["GAME IN DEVELOPMENT", 1.5, 342]])
	await beats(10)


# --- Helpers ---

func beats(count: int) -> void:
	for i in count * 24:
		await process_frame
		if OS.get_cmdline_user_args().has("trace") and i % 12 == 0 and room != null:
			var p := room.player
			print("   %.1f  %s  v %s  floor %s  step %s%s" % [beat + i / 24.0, p.global_position.round(), p.velocity.round(), p.is_on_floor(), stage.step if stage != null else 0, "  FLIP" if room.get_node("KelvinArt").is_flipping() else ""])
	beat += count


## One or two small lines at the bottom, over a soft shade so they read on any picture.
func caption(line: String, second := "", accent := GOLD) -> void:
	say([[line, 2, 336]] if second == "" else [[line, 2, 318], [second, 2, 338]], accent)
	_shade.show()


## Lines are [text, size, height].
func say(lines: Array, accent := GOLD) -> void:
	_shade.hide()
	if _text != null:
		_text.queue_free()
		_text = null
	if lines.is_empty():
		return
	_text = Text.new()
	_text.accent = accent
	for line: Array in lines:
		_text.lines.append({"text": line[0], "size": line[1], "y": line[2]})
	_layer.add_child(_text)


func _bottom_shade() -> TextureRect:
	var colors := Gradient.new()
	colors.set_color(0, Color(0.03, 0.01, 0.08, 0.0))
	colors.set_color(1, Color(0.03, 0.01, 0.08, 0.78))
	var art := GradientTexture2D.new()
	art.gradient = colors
	art.fill_to = Vector2(0, 1)
	art.width = 4
	var shade := TextureRect.new()
	shade.texture = art
	shade.position = Vector2(0, 286)
	shade.size = Vector2(640, 74)
	shade.hide()
	return shade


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
		stage = null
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


## Adds the temperature bar and everything that goes with it, starting at `step`.
func stage_on(step: int) -> void:
	stage = Stage.new()
	room.add_child(stage)
	room.move_child(stage, room.get_node("KelvinArt").get_index())
	stage.setup(room, _layer, step)


## Moves the view closer, so Kelvin's changes are easy to see.
func zoom(amount: float) -> void:
	room.get_node("Camera").zoom = Vector2(amount, amount)


## Clears plants and stone pictures between two places, for water.
func hide_scenery_under(from: float, to: float) -> void:
	for child in room.get_children():
		if child is SceneryStone:
			var level := LevelData.new()
			level.bounds = room.level.bounds
			for rect in room.level.solids:
				if rect.position.x < from or rect.position.x >= to:
					level.solids.append(rect)
			child.level = level
		if child is SceneryPlants:
			child.plants.assign(child.plants.filter(func(p: Dictionary) -> bool: return p.at.x < from - 10.0 or p.at.x > to + 10.0))


func run(jumps: Array, dashes: Array, aims := []) -> void:
	var stunt := Stunt.new()
	stunt.room = room
	stunt.jumps = jumps
	stunt.dashes = dashes
	stunt.aims = aims
	room.player.controls = stunt


func bot() -> void:
	var player: PlayerControls = load("res://tests/test_rebound.gd").Bot.new()
	player.room = room
	room.player.controls = player
