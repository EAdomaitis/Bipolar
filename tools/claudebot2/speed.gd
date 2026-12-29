extends SceneTree
## Checks that a tape replays exactly, and how fast.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	RunRoom.use_scratch()
	var rooms := RunRoom.new(self)
	for id in OS.get_environment("LEVELS").split(","):
		rooms.open(RunRoom.find(id))
		var first := await rooms.play(PackedInt32Array(), 6000, Callable(), func(room: MovementRoom) -> PlayerControls:
			var bot := LevelBot.new(room)
			bot.play(id)
			return bot)
		var keys := rooms.tape.keys.duplicate()
		print(id, " bot ", first)
		var t := Time.get_ticks_msec()
		var n := rooms.played
		var seen := {}
		for i in int(OS.get_environment("TIMES")) if OS.has_environment("TIMES") else 10:
			var r := await rooms.play(keys)
			seen[str(r)] = seen.get(str(r), 0) + 1
		print("  restart ", seen, " steps a second ", (rooms.played - n) * 1000.0 / (Time.get_ticks_msec() - t))
		if OS.get_environment("DUMP") != "":
			FileAccess.open(OS.get_environment("DUMP") + id + ".txt", FileAccess.WRITE).store_string(Tape.pack(keys))
		print("  fresh ", await rooms.play(keys, 0, Callable(), Callable(), true))
	RunRoom.clean_scratch()
	quit()
