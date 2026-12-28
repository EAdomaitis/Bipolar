extends SceneTree
## Sound effects, their volume, and the rich visuals switch.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_sounds.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var own := "user://test_sounds_%d" % OS.get_process_id()
	Options.save_path = own + "_options.json"
	TuningStore.save_path = own + "_tuning.json"
	MusicSettings.save_path = own + "_music.json"
	Records.folder = own
	for sound in SoundBoard.NAMES:
		var stream: AudioStreamWAV = load("res://audio/sfx/%s.wav" % sound)
		if stream == null or stream.get_length() < 0.03 or stream.get_length() > 2.6:
			check(false, "%s is a short sound" % sound)
	check(absf(load("res://audio/sfx/drone_charge.wav").get_length() - Drone.WARN_TIME) < 0.03, "the drone's charge lasts as long as its warning")
	for bus_volume: float in [0.0, 50.0]:
		Options.sounds = bus_volume
		SoundBoard.apply_volume()
		check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundBoard.BUS))), bus_volume / 100.0), "volume %d%% is applied" % bus_volume)
	var file := FileAccess.open(own + "_options.json", FileAccess.WRITE)
	file.store_string('{"sounds": 900, "effects": false}')
	file.close()
	Options._is_loaded = false
	Options.load_saved()
	check(Options.sounds == 100.0 and not Options.switches.effects, "saved volume stays in range, and rich visuals can be saved off")
	Options.switches.effects = true

	var room: MovementRoom = load("res://scenes/combat_room.tscn").instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	await steps(10)
	check(room.sounds.played.get(&"to_flow", 0) == 0, "starting a room is quiet")
	# The browser keeps its own copy of every sound it is given for good, so a second one of any sound is a leak.
	var held := SoundBoard.sound_of(&"jump")
	var other := SoundBoard.new()
	root.add_child(other)
	check(SoundBoard.sound_of(&"jump") == held and other.play(&"jump").stream == held, "every screen plays the same copy of a sound")
	other.free()
	SoundBoard.menu(room, &"menu_move")
	var blip: AudioStreamPlayer = root.get_child(-1)
	check(blip.stream == SoundBoard.sound_of(&"menu_move"), "menus play it too")
	blip.free()
	var polish: ScenePolish = null
	for child in room.get_children():
		if child is ScenePolish:
			polish = child
	check(polish != null and polish.visible, "a dressed level has reflections and glow")
	Options.switches.effects = false
	await steps(3)
	check(not polish.visible, "Settings can turn them off")
	Options.switches.effects = true
	var enemy := room.combat.enemies[0]
	room.player.global_position = enemy.home + Vector2(-90, 10)
	var charged := -1
	var burned := -1
	for i in 200:
		await physics_frame
		if charged < 0 and room.sounds.played.has(&"drone_charge"):
			charged = i
		if burned < 0 and room.sounds.played.has(&"drone_flame"):
			burned = i
	check(charged >= 0 and burned > charged, "a drone is heard charging, then firing")
	check(room.sounds.played.get(&"drone_flame", 0) <= 2, "its flame starts once each time")
	check(room.sounds.played.has(&"hurt") and room.sounds.played.has(&"to_fire"), "being burned is heard")
	room.sounds.played.clear()
	check(room.sounds.play(&"hit", room.player.global_position + Vector2(5000, 0)) == null, "far away things are silent")
	room.sounds.play(&"thorn")
	check(room.sounds.play(&"thorn") == null, "the same sound does not pile up")
	for i in 40:
		room.sounds._last.clear()
		room.sounds.play(&"shot")
	check(room.sounds.get_child_count() == SoundBoard.VOICES, "many sounds share a fixed set of voices")
	room.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(own + "_options.json"))
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
