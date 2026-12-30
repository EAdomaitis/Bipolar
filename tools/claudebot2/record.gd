extends SceneTree
## Lets the basic bot play and keeps the buttons it pressed, so the improver can start on a level no person has played.
##   LEVELS=magma,drones godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/record.gd
## Tapes go to builds/claudebot2/tapes/<level>.txt, or into the folder named by TO.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	var rooms := RunRoom.new(self)
	var folder := "res://builds/claudebot2/%s" % (OS.get_environment("TO") if OS.has_environment("TO") else "tapes")
	DirAccess.make_dir_recursive_absolute(folder)
	for id in OS.get_environment("LEVELS").split(",", false):
		rooms.info = RunRoom.find(id)
		var result := await rooms.play(PackedInt32Array(), 6000, Callable(), func(room: MovementRoom) -> PlayerControls:
			var bot := LevelBot.new(room)
			bot.play(id)
			return bot, true)
		if result.done:
			FileAccess.open("%s/%s.txt" % [folder, id], FileAccess.WRITE).store_string(Tape.pack(rooms.tape.keys))
		print("%s %s %d" % [id, "DONE" if result.done else "lost", result.ticks])
	RunRoom.clean_scratch()
	quit()
