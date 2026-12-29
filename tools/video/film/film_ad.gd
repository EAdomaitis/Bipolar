extends SceneTree
## Films one level for a short, with a camera of its own. Every camera sees the same run, so films of one run match frame for frame.
## LEVEL, SONG (its floor lights, silent), OUT (json), SIZE (game units shown before zoom, "432x384"), ZOOM, SKY (same number, for the scenery).
## PLAY: "bot" plays it through, "watch:<who>" replays a recorded run, or a name in Actor for a scene played for the camera.
## LEVEL_FILE plays a level written out as JSON in place of LEVEL.
## CAM: "kelvin", "fixed:x:y", "shot" (his newest shot, else him) "boss" (between the two), "arena" (all of the boss's room) or "foe" (the first enemy). METER=1 shows the temperature bar.
var room: MovementRoom
var log := []

class Eye:
	extends Node
	var room: MovementRoom
	var mode := "kelvin"
	var zoom := 1.5
	var at := Vector2.INF
	var rest := 0
	func _process(delta: float) -> void:
		var p := room.player
		var him := p.shown_at() + Vector2(0, -float(OS.get_environment("LIFT") if OS.get_environment("LIFT") != "" else "34"))
		var want := him + Vector2(p.velocity.x * 0.12, 0)
		var pull := 9.0
		if mode.begins_with("fixed"):
			var part := mode.split(":")
			want = Vector2(float(part[1]), float(part[2]))
			pull = 1000.0
		elif mode == "shot":
			var lead: CombatField.Shot = null
			for shot in room.combat.shots:
				if not shot.is_over and shot.kind != CombatField.Kind.PELLET: lead = shot
			if lead != null:
				want = lead.shown_at() + lead.way * 40.0
				if at.distance_to(want) > 300.0: at = want # Out of a portal: a clean cut.
				pull = 16.0
				rest = 40
			elif rest > 0:
				rest -= 1
				want = at
		elif mode == "boss":
			var boss := room.combat.boss()
			if boss != null and boss.is_awake:
				want = Vector2(lerpf(him.x, boss.position.x, 0.5), him.y)
				var half := get_viewport().get_visible_rect().size.x * 0.5 / zoom
				want.x = clampf(want.x, him.x - half + 34.0, him.x + half - 34.0)
				want.y = boss.arena.end.y - float(OS.get_environment("LIFT"))
		elif mode == "arena": # The whole room of the boss, so that both ends of it show.
			var boss := room.combat.boss()
			if boss != null and boss.is_awake: want = Vector2(boss.arena.get_center().x, boss.arena.end.y - float(OS.get_environment("LIFT")))
		elif mode == "foe": # Stays on the boss, and on the spot where he falls.
			var foe := room.combat.enemies[0]
			want = at if foe.is_gone and at != Vector2.INF else Vector2(foe.position.x, foe.arena.end.y - float(OS.get_environment("LIFT")))
		at = want if at == Vector2.INF else at.lerp(want, 1.0 - exp(-pull * delta))
		room._camera.offset = Vector2.ZERO
		room._camera.zoom = Vector2.ONE * zoom
		room._camera.global_position = at
		room._backdrop.scroll = at
		if room.scenery != null: room.scenery.scroll = at
		# The Mac stops drawing a window that others cover, and the film would freeze there.
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw.call_deferred(false)

class Actor:
	extends LevelBot
	## Wrong side first, then a small shot, then the one that works.
	func one_shot() -> void:
		await wait(30)
		await go(300, "")
		await wait(8)
		await charge("r")
		await wait(70)
		await go(345, "")
		await jump("r", 22, 455)
		await wait(10)
		await flip("l", 0)
		await wait(235)
		await charge("l")
		await wait(100)
		await go(625, "")
	## Only the right side: a small shot that lights one, a long look at the room, then the one that works.
	func one_shot_slow() -> void:
		await wait(60)
		await go(345, "")
		await jump("r", 22, 455)
		await wait(10)
		await flip("l", 0)
		await wait(330)
		await charge("l")
		await wait(170)
		await go(625, "")
	## Shoots his shield, then turns his back on him and shoots away.
	func knight() -> void:
		var boss := room.combat.enemies[0]
		await until(func() -> bool: return boss.is_awake, "r")
		for i in 8:
			await wait(3, "a")
			await wait(5)
		await over_wave()
		for i in 3:
			await charge("l")
			await wait(12)
			await over_wave()
		await fight(0)

	## Two moths of the same kind in a row: one step too far.
	func too_far() -> void:
		await wait(OS.get_environment("WAIT").to_int()) # A few frames, so that a moment lands on a beat.
		await go(215)
		await grab("r")
		await grab("r", "rs", false)
		await wait(120)
	func dragon() -> void:
		await go(395)
		await grab("r")
		await grab("r", "rs", false)
		await until(func() -> bool: return room.player.is_on_floor())
		await go(880)
		await go(1440)
		await fight(0)
		await go(2330)

	## Waits for the ground wave of a slam and jumps it, if one is coming.
	func over_wave() -> void:
		for i in int(OS.get_environment("WAVE")):
			for threat in room.combat.threats.all:
				if absf(threat.position.x - x()) < 62.0 and threat.position.y > room.player.global_position.y - 60.0:
					await wait(16, "j")
					await until(func() -> bool: return room.player.is_on_floor())
					return
			await wait(1)

## What a player's screen shows, as MovementRoom works it out. SCREEN is how wide it is: 640, or more in a wide window. Plain shots end where it does.
func seen() -> Rect2:
	var half := Vector2(320.0 if OS.get_environment("SCREEN") == "" else float(OS.get_environment("SCREEN")) * 0.5, 180)
	var p := room.player
	var to := p.shown_at() + Vector2(p.velocity.x * 0.18, -50.0)
	var bounds := room.level.bounds
	var boss := room.combat.boss()
	if boss != null and boss.arena.has_point(p.global_position + Vector2(0, -4)):
		bounds = boss.arena.grow_individual(0, 0, 0, 40)
		if boss.arena.size.x > 640.0: to.x = lerpf(to.x, boss.position.x, 0.25)
	to.x = clampf(to.x, bounds.position.x + half.x, maxf(bounds.end.x - half.x, bounds.position.x + half.x))
	to.y = clampf(to.y, bounds.position.y + 180.0, maxf(bounds.end.y - 180.0, bounds.position.y + 180.0))
	return Rect2(to - half, half * 2.0).grow(MovementRoom.SHOT_MARGIN)

func note(what: String, more: Variant = 0) -> void:
	var p := room.player
	log.append([Engine.get_process_frames(), what, more, int(p.global_position.x), int(p.global_position.y)])

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var id := OS.get_environment("LEVEL")
	var play := OS.get_environment("PLAY")
	var tag := "user://test_film_%s_%d" % [id, OS.get_process_id()]
	Records.folder = tag; TuningStore.save_path = tag + "_t.json"; MusicSettings.save_path = tag + "_m.json"; Options.save_path = tag + "_o.json"
	Online.is_on = false; Online.save_path = tag + "_n.json"; MyLevels.folder = tag + "_l" # Never the real server or the player's files.
	var size := OS.get_environment("SIZE").split("x")
	root.content_scale_size = Vector2i(int(size[0]), int(size[1]))
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	for w in JSON.parse_string(FileAccess.get_file_as_string("res://data/worlds.json")).worlds:
		for i in Game.built_levels(w.id):
			if i.id == id: Game.level = i
	if OS.get_environment("LEVEL_FILE") != "": # A level written out as text, taken in as the game would.
		Game.level = MyLevels.info_of(MyLevels.add(MyLevels.from_code(FileAccess.get_file_as_string(OS.get_environment("LEVEL_FILE")))))
	if play.begins_with("watch:"):
		Game.rival = play.trim_prefix("watch:")
		Game.is_watching = true
	seed(7)
	room = load(Game.LEVEL_SCENE).instantiate(); room.load_saved_settings = false; root.add_child(room)
	if not room.music.play_file(OS.get_environment("SONG")): room.music.settings.reaction = 0.0
	room.music.settings.volume = 0.0; room.music.apply_volume()
	Options.shake = 0.0
	Options.switches.show_timer = false
	Options.switches.show_trace = false
	if OS.get_environment("START") != "": # "x:y", to begin partway through a level.
		var from := OS.get_environment("START").split(":")
		room.player.global_position = Vector2(float(from[0]), float(from[1]))
		room._respawn_at = room.player.global_position
	# Shots fly until they leave what a player would see, not what this camera sees.
	room.combat.view = seen
	for c in room.get_children():
		if c is CanvasLayer and c.get_script() != null and c.get_script().get_global_name() in [&"TrialHud", &"BossBar"]: c.visible = false
	if room.meter != null:
		room.meter.visible = OS.get_environment("METER") != ""
		room.meter.position.y = 60.0 if size[1].to_int() > size[0].to_int() else 6.0; room.meter.scale = Vector2(1.2, 1.2)
	if room.trial != null and play.begins_with("watch:"): room.trial._ghost.modulate.a = 0.0
	var eye := Eye.new(); eye.room = room; eye.process_priority = 100
	eye.mode = OS.get_environment("CAM"); eye.zoom = float(OS.get_environment("ZOOM")); root.add_child(eye)
	var p := room.player
	p.rebounded.connect(func(_d: Vector2) -> void: note("rebound"))
	p.was_hurt.connect(func(e: StringName) -> void: note("hurt", str(e)))
	p.temperature.changed.connect(func(s: int, c: StringName) -> void: note("temp", [s, str(c)]))
	p.attack.charged.connect(func(e: StringName) -> void: note("charged", str(e)))
	room.combat.killed.connect(func(e: Enemy) -> void: note("kill", e.is_boss))
	room.combat.boss_woke.connect(func(_b: Enemy) -> void: note("boss"))
	room.combat.hit.connect(func(a: Vector2) -> void: note("hit", [int(a.x), int(a.y)]))
	room.combat.blocked.connect(func(a: Vector2) -> void: note("blocked", [int(a.x), int(a.y)]))
	for s in ["switched", "opened", "lit", "froze", "went_through", "broke"]:
		room.pieces.connect(s, func(a: Vector2) -> void: note(s, [int(a.x), int(a.y)]))
	if room.trial != null: room.trial.finished.connect(func(t: int, _b: bool) -> void: note("finish", t))
	for a in InputMap.get_actions(): InputMap.action_erase_events(a)
	var song_at := Engine.get_process_frames() / 60.0 - room.music.position()
	if OS.get_environment("FRAMES") != "": # Stops early, for a camera that is only needed at the start.
		create_timer(float(OS.get_environment("FRAMES")) / 60.0).timeout.connect(_stop.bind(play, id, song_at))
	if play.begins_with("watch:"):
		note("go")
		while room.trial.phase != TimeTrial.Phase.DONE: await physics_frame
	else:
		var bot := Actor.new(room)
		p.controls = bot
		for i in 30: await physics_frame
		note("go")
		if play == "bot": await bot.play(id)
		else: await bot.call(play)
		note("end", bot.has_given_up)
	for i in 150: await physics_frame
	_stop(play, id, song_at)

func _stop(play: String, id: String, song_at: float) -> void:
	FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(JSON.stringify({"level": id, "play": play, "song_at": song_at, "frames": Engine.get_process_frames(), "log": log}))
	quit()
