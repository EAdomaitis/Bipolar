extends SceneTree
## Films a bot playing one level, upright. LEVEL, SEED (0 = clean), SONG (a file the lights follow, silently), OUT (json of moments). Run with --write-movie.
var VIEW := Vector2i(540, 960) if OS.get_environment("BIG") != "" else Vector2i(432, 768)
var log := []
var room: MovementRoom

class Clumsy:
	extends LevelBot
	## Sometimes a press comes late, or not at all.
	var rng := RandomNumberGenerator.new()
	var after := 0
	var slip := 0.0
	var lag: Array[String] = []
	var late := 0
	var skip := 0
	func poll() -> void:
		if slip > 0.0 and Engine.get_physics_frames() > after:
			if late <= 0 and skip <= 0 and rng.randf() < slip:
				if rng.randf() < 0.55: late = rng.randi_range(12, 34)
				else: skip = rng.randi_range(8, 26)
			if skip > 0:
				skip -= 1
				keys = keys.replace("j", "").replace("k", "")
			elif late > 0:
				late -= 1
				lag.append(keys)
				keys = lag.pop_front() if lag.size() > 7 else lag[0]
			else: lag.clear()
		super()

func note(what: String, more = 0) -> void:
	var p := room.player
	log.append([Engine.get_process_frames(), what, more, p.temperature.step, int(p.global_position.x), int(p.global_position.y)])

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var id := OS.get_environment("LEVEL"); var seed := int(OS.get_environment("SEED"))
	var tag := "user://test_film_%s_%d" % [id, OS.get_process_id()]
	Records.folder = tag; TuningStore.save_path = tag + "_t.json"; MusicSettings.save_path = tag + "_m.json"; Options.save_path = tag + "_o.json"
	root.content_scale_size = VIEW
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	for w in ["tutorial","wilds","ember","frost","astral","fortress"]:
		for i in Game.built_levels(w):
			if i.id == id: Game.level = i
	room = load(Game.LEVEL_SCENE).instantiate(); room.load_saved_settings = false; root.add_child(room)
	# The floor lights up on the song's beat, as in the game. The song itself stays silent, and the edit adds it in time.
	if not room.music.play_file(OS.get_environment("SONG")): room.music.settings.reaction = 0.0
	room.music.settings.volume = 0.0; room.music.apply_volume()
	Options.shake = 0.0 # The picture never shakes in a video.
	if room.meter != null: room.meter.position.y = 60.0
	for c in room.get_children():
		if c is CanvasLayer and c.get_script() != null and c.get_script().get_global_name() == &"TrialHud": c.offset.y = 34.0
		if c is CanvasLayer and c.get_script() != null and c.get_script().get_global_name() == &"BossBar": c.offset.y = -float(VIEW.y) * 0.17
	Options.switches.show_timer = OS.get_environment("CLOCK") != ""
	if room.meter != null: room.meter.scale = Vector2(1.3, 1.3)
	var p := room.player
	p.temperature.changed.connect(func(s: int, c: StringName) -> void: note("temp", [s, str(c)]))
	p.temperature.died.connect(func(s: int) -> void: note("died", s))
	room.thermal.fell_in.connect(func() -> void: note("splash"))
	p.respawned.connect(func() -> void: note("back"))
	p.was_hurt.connect(func(e: StringName) -> void: note("hurt", str(e)))
	p.rebounded.connect(func(_d: Vector2) -> void: note("rebound"))
	p.slide_started.connect(func() -> void: note("slide"))
	room.combat.killed.connect(func(e: Enemy) -> void: note("kill", [int(e.max_health), e.is_boss]))
	room.combat.boss_woke.connect(func(_b: Enemy) -> void: note("boss"))
	room.combat.slammed.connect(func(_a: Vector2) -> void: note("slam"))
	for s in ["switched", "opened", "lit", "froze", "went_through", "broke"]:
		room.pieces.connect(s, func(_a: Vector2) -> void: note(s))
	if room.trial != null: room.trial.finished.connect(func(t: int, _b: bool) -> void: note("finish", t))
	var bot := Clumsy.new(room)
	bot.rng.seed = seed
	bot.slip = 0.0 if seed == 0 else 0.06 if seed >= 4 else 0.011 + 0.004 * (seed % 4)
	bot.after = 60 * (1 if seed >= 4 else 3 + (seed * 5) % 11)
	p.controls = bot
	for a in InputMap.get_actions(): InputMap.action_erase_events(a)
	for i in 30: await physics_frame
	note("go")
	var song_at := Engine.get_process_frames() / 60.0 - room.music.position() # When the song starts, in seconds of film.
	if seed >= 4:
		bot.play(id)
		for i in 60 * 26:
			await physics_frame
			if bot.has_given_up or room.trial != null and room.trial.phase == TimeTrial.Phase.DONE: break
	else: await bot.play(id)
	note("end", bot.has_given_up)
	for i in 170: await physics_frame
	FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(JSON.stringify({"level": id, "name": Game.level.name, "seed": seed, "song_at": song_at, "frames": Engine.get_process_frames(), "log": log}))
	quit()
