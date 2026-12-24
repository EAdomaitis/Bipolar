extends SceneTree
## The light that follows the song, and plants that wake as Kelvin passes.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_flow.gd

const TICK := 1.0 / 60.0

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _run() -> void:
	var own := "user://test_flow_%d" % OS.get_process_id()
	Options.save_path = own + "_options.json"
	TuningStore.save_path = own + "_tuning.json"
	MusicSettings.save_path = own + "_music.json"
	Records.folder = own
	_test_hits()
	_test_songs()
	_test_clock()
	_test_wakes()
	await _test_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_hits() -> void:
	var quiet := WorldPulse.new()
	var still: Array[float] = []
	for i in 600:
		quiet.update(TICK, 0.0, 1.8)
		still.append(quiet.light_at(0.0))
	check(is_equal_approx(still.min(), still.max()) and still[0] > 0.2, "without music the light holds steady (%.2f)" % still[0])
	# Hard kicks twice a second, as in the demo beat.
	var reactor := MusicReactor.new()
	var here: Array[float] = []
	var away: Array[float] = []
	for i in 1200:
		reactor.feed({"kick": 0.08 if i % 30 < 4 else 0.004, "middle": 0.03, "high": 0.01}, TICK)
		if i >= 900:
			here.append(reactor.flow.light_at(0.0))
			away.append(reactor.flow.light_at(300.0))
	var jumps := true
	var latest := 0
	for beat in 9:
		var part := here.slice(beat * 30, beat * 30 + 30)
		latest = maxi(latest, part.find(part.max()))
		jumps = jumps and part.max() - part.min() > 0.2
	check(jumps, "every kick can be seen (%.2f to %.2f)" % [here.min(), here.max()])
	check(latest <= 6, "within a tenth of a second (%d frames)" % latest)
	var first := here.slice(0, 30)
	var second := away.slice(0, 60)
	var late := second.find(second.max()) % 30 - first.find(first.max())
	check(late >= 3 and late <= 9, "and rolls outward from Kelvin, well inside one beat (%d frames later, 300 pixels away)" % late)
	check(first[29] < first.max() - 0.15 and first[first.find(first.max()) + 3] > first.max() - 0.2, "each one fades softly instead of flashing off")
	reactor.settings.reaction = 0.0
	var steady: Array[float] = []
	for i in 400:
		reactor.feed({"kick": 0.08 if i % 30 < 4 else 0.004, "middle": 0.02}, TICK)
		steady.append(reactor.flow.light_at(200.0))
	check(is_equal_approx(steady.min(), steady.max()), "with Music reaction at zero the glow is steady")
	reactor.free()


## Plays a made-up song for `seconds` and reports what was learned from its last part.
func _listen(song: Callable, seconds := 40.0) -> Dictionary:
	var reactor := MusicReactor.new()
	var beats := 0
	var counter := [0]
	reactor.beat.connect(func(_s: float) -> void: counter[0] += 1)
	var lights: Array[float] = []
	var steps := int(seconds / TICK)
	for i in steps:
		reactor.feed(song.call(i * TICK), TICK)
		if i > steps / 2:
			lights.append(reactor.flow.light_at(200.0))
	beats = counter[0]
	var result := {"leader": reactor.ear.leader, "beat": reactor.ear.beat_length(), "beats": beats, "low": lights.min(), "high": lights.max(), "levels": reactor.ear.layers}
	reactor.free()
	return result


func _hit(t: float, every: float, loud: float, quiet: float) -> float:
	return maxf(quiet, loud * exp(-fposmod(t, every) * 14.0))


func _test_songs() -> void:
	var noise := RandomNumberGenerator.new()
	noise.seed = 9
	var loud := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.8, 0.2, 0.01), "middle": 0.05 + 0.02 * sin(t)})
	var soft := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.8, 0.002, 0.0001), "middle": 0.0005 + 0.0002 * sin(t)})
	check(absf(loud.high - soft.high) < 0.12 and soft.high - soft.low > 0.35, "a very quiet song moves the world as much as a loud one (%.2f, %.2f)" % [soft.high, loud.high])
	check(absf(loud.beat - 0.8) < 0.02 and absf(soft.beat - 0.8) < 0.02, "both beats are found (%.2f, %.2f)" % [loud.beat, soft.beat])
	var dense := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.6, 0.2, 0.11), "bass": 0.12 * noise.randf_range(0.8, 1.2), "middle": 0.12 * noise.randf_range(0.8, 1.2), "high": 0.02})
	check(absf(dense.beat - 0.6) < 0.02 and dense.leader == "kick", "a beat is found under a wall of sound (%.2f)" % dense.beat)
	check(dense.high - dense.low > 0.2, "and it still shows (%.2f to %.2f)" % [dense.low, dense.high])
	var hats := _listen(func(t: float) -> Dictionary: return {"kick": 0.05 * noise.randf_range(0.6, 1.4), "bass": 0.08, "high": _hit(t, 0.75, 0.02, 0.001)})
	check(hats.leader == "high" and absf(hats.beat - 0.75) < 0.02, "with no steady kick, another layer leads (%s, %.2f)" % [hats.leader, hats.beat])
	var drone := _listen(func(t: float) -> Dictionary: return {"bass": 0.03 + 0.012 * sin(t * 0.7), "middle": 0.02 + 0.008 * sin(t * 0.45)})
	check(drone.beats < 12 and drone.high - drone.low < 0.2, "music without drums keeps a calm light, with no false beats (%d, %.2f to %.2f)" % [drone.beats, drone.low, drone.high])
	var kept := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.8 if t < 30.0 or t > 32.5 else 0.55, 0.2, 0.01)}, 36.0)
	check(absf(kept.beat - 0.8) < 0.02, "one odd bar does not change the beat (%.2f)" % kept.beat)
	var moved := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.8 if t < 20.0 else 0.6, 0.2, 0.01)})
	check(absf(moved.beat - 0.6) < 0.02, "but a real change is followed (%.2f)" % moved.beat)


## The game's own songs keep time by their BPM.
func _test_clock() -> void:
	for song: Dictionary in MusicLibrary.catalog().songs:
		var known := BeatClock.new()
		check(known.setup(song) and known.beat_length > 0.35, "%s has a beat, and never flashes three times a second" % song.title)
	var clock := BeatClock.new()
	clock.setup({"bpm": 150.0, "first_beat": 0.1, "accents": [1.0, 0.5]})
	var hits: Array[float] = []
	var before := 0.0
	for i in 600:
		# The player reports its place unevenly, in steps.
		clock.advance(TICK, floorf(i * TICK / 0.02) * 0.02)
		var pulse := clock.pulse(0.2)
		if pulse > before + 0.2:
			hits.append(i * TICK)
		before = pulse
	var worst := 0.0
	for i in hits.size():
		worst = maxf(worst, absf(hits[i] - (0.1 + i * 0.4)))
	check(hits.size() == 25 and worst < 0.035, "150 BPM gives 25 beats in ten seconds, all on time (%d, %.3f off at most)" % [hits.size(), worst])
	clock.advance(TICK, 60.1 + 0.4 * 3)
	check(clock.pulse(0.2) > 0.4 and clock.pulse(0.2) <= 0.51, "jumping in the song lands on the right beat, with its accent (%.2f)" % clock.pulse(0.2))
	check(not BeatClock.new().setup({}) and BeatClock.new().pulse(0.2) == 0.0, "a song with no BPM is left to the listener")


func _test_wakes() -> void:
	var field := WakeField.new()
	field.setup([Vector2(0, 0), Vector2(100, 0), Vector2(900, 0)] as Array[Vector2], null)
	field.advance(TICK)
	check(field.glow[0] == 0.0, "plants start asleep")
	field.pass_by(Vector2(-10, 0), Vector2(200, 0))
	field.pass_by(Vector2(60000, 0), Vector2.ZERO)
	for i in 12:
		field.advance(TICK)
	check(field.glow[0] > 0.4 and field.glow[1] < 0.01, "running past wakes a plant, and not yet its neighbor")
	check(field.lean[0] > 0.0, "it leans the way he ran")
	var neighbor := 0.0
	for i in 60:
		field.advance(TICK)
		neighbor = maxf(neighbor, field.glow[1])
	check(neighbor > 0.15 and neighbor < 0.5, "the glow is handed on, softer (%.2f)" % neighbor)
	check(field.glow[2] == 0.0, "but not to something far away")
	for i in 900:
		field.advance(TICK)
	check(field.glow[0] < 0.01 and absf(field.lean[0]) < 0.001, "then it falls asleep again")
	field.free()


func _test_room() -> void:
	var finals: Array[Vector2] = []
	# The first room of a run starts one step differently from later ones, so it is not compared.
	for on: bool in [true, true, false]:
		var room: MovementRoom = load("res://scenes/movement_room.tscn").instantiate()
		room.load_saved_settings = false
		root.add_child(room)
		var wakes: Array = room.get_children().filter(func(n: Node) -> bool: return n is WakeField)
		if finals.is_empty():
			check(wakes.size() == 1 and wakes[0].points.size() == room.get_node("StageLights").plants.size() + room.level.crystals.size(), "plants and crystals share one field")
		if not on:
			wakes[0].process_mode = Node.PROCESS_MODE_DISABLED
		await physics_frame
		Input.action_press("move_right")
		for i in 60:
			await physics_frame
		Input.action_release("move_right")
		if finals.is_empty():
			var lit := 0
			for value: float in wakes[0].glow:
				lit += int(value > 0.2)
			check(lit >= 2 and lit < wakes[0].points.size() / 2, "only what he ran past is awake (%d of %d)" % [lit, wakes[0].points.size()])
		finals.append(room.player.global_position)
		room.free()
	check(finals[1] == finals[2], "waking plants never changes how he moves")
