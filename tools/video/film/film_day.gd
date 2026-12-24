extends SceneTree
## Films the first test room in an old version of the game, with the same simple inputs each time. Run it with --path set to that version.
## SONG is a file the lights follow, silently. LEVEL plays that level with the version's own bot instead, for versions that have one.
## It prints when the song starts, in seconds of film.

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	root.content_scale_size = Vector2i(360, 320)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var id := OS.get_environment("LEVEL")
	if id != "":
		var game: Object = load("res://scripts/game/game.gd")
		for info: Dictionary in game.built_levels("frost"):
			if info.id == id: game.level = info
	var room: Node = load("res://scenes/movement_room.tscn" if id == "" else "res://scenes/level.tscn").instantiate()
	if "load_saved_settings" in room: room.load_saved_settings = false
	root.add_child(room)
	if room.lab.is_open(): room.lab.toggle()
	room.lab.visible = false
	if room.has_node("PathPreview"): room.get_node("PathPreview").hide()
	room.music.play_file(OS.get_environment("SONG"))
	room.music.settings.volume = 0.0
	room.music.apply_volume()
	for i in 20: await physics_frame
	var p: CharacterBody2D = room.player
	print("song at ", Engine.get_process_frames() / 60.0 - room.music._player.get_playback_position())
	if id != "":
		var bot: Object = load("res://tools/level_bot.gd").new(room)
		p.controls = bot
		bot.play(id)
		for i in 60 * 18: await physics_frame
		quit()
		return
	var left := 0
	var spots := [250.0, 612.0, 768.0, 856.0, 950.0]
	for i in 60 * 8:
		Input.action_press("move_right") # Again each frame, because a window in the background drops its keys.
		await physics_frame
		var x := p.global_position.x
		left -= 1
		if left > 0: Input.action_press("jump")
		elif left == 0: Input.action_release("jump")
		elif not spots.is_empty() and x > spots[0] and p.is_on_floor():
			spots.pop_front()
			Input.action_press("jump")
			left = 24
		if i % 30 == 0: print(i / 60.0, " ", p.global_position.round())
	quit()
