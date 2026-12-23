extends SceneTree
## The shared breath, music waves, and plants that wake as Kelvin passes.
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
	_test_breath()
	_test_songs()
	_test_wakes()
	await _test_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_breath() -> void:
	var quiet := WorldBreath.new()
	var low := 9.0
	var high := 0.0
	for i in 600:
		quiet.update(TICK, 0.0, 1.8)
		low = minf(low, quiet.light_at(0.0))
		high = maxf(high, quiet.light_at(0.0))
	check(high - low > 0.3, "the world breathes without music (%.2f to %.2f)" % [low, high])
	check(absf(quiet.light_at(0.0) - quiet.light_at(WorldBreath.LENGTH * 0.5)) > 0.1 , "the breath is at different points in different places")
	# Hard kicks twice a second, as in the demo beat.
	var reactor := MusicReactor.new()
	var biggest := 0.0
	var old_biggest := 0.0
	var before := 0.0
	var bass := 0.0
	high = 0.0
	for i in 1200:
		reactor.feed({"kick": 0.08 if i % 30 < 4 else 0.004, "middle": 0.03 if i % 15 < 5 else 0.005, "high": 0.01}, TICK)
		var light := reactor.flow.light_at(200.0)
		if i > 0:
			biggest = maxf(biggest, absf(light - before))
			old_biggest = maxf(old_biggest, absf(reactor.bass - bass))
		before = light
		bass = reactor.bass
		high = maxf(high, light)
	check(biggest < 0.03 and old_biggest > 0.2, "beats become smooth waves: %.3f a frame at most, where bass alone jumps %.2f" % [biggest, old_biggest])
	check(high > 0.6, "music still brightens the world (%.2f)" % high)
	var beats := reactor.flow._period / 0.5
	check(absf(beats - roundf(beats)) < 0.15, "a breath lasts a whole number of beats (%.2f)" % beats)
	reactor.settings.reaction = 0.0
	reactor.settings.breath = 0.0
	var steady: Array[float] = []
	for i in 400:
		reactor.feed({"kick": 0.08 if i % 30 < 4 else 0.004, "middle": 0.02}, TICK)
		steady.append(reactor.flow.light_at(200.0))
	check(is_equal_approx(steady.min(), steady.max()), "both sliders at zero keep a steady glow")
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
	check(dense.high - dense.low > 0.3, "and the world still breathes all the way (%.2f to %.2f)" % [dense.low, dense.high])
	var hats := _listen(func(t: float) -> Dictionary: return {"kick": 0.05 * noise.randf_range(0.6, 1.4), "bass": 0.08, "high": _hit(t, 0.75, 0.02, 0.001)})
	check(hats.leader == "high" and absf(hats.beat - 0.75) < 0.02, "with no steady kick, another layer leads (%s, %.2f)" % [hats.leader, hats.beat])
	var drone := _listen(func(t: float) -> Dictionary: return {"bass": 0.03 + 0.012 * sin(t * 0.7), "middle": 0.02 + 0.008 * sin(t * 0.45)})
	check(drone.beats < 12 and drone.high - drone.low > 0.3, "music without drums still breathes, with no false beats (%d)" % drone.beats)
	var kept := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.8 if t < 30.0 or t > 32.5 else 0.55, 0.2, 0.01)}, 36.0)
	check(absf(kept.beat - 0.8) < 0.02, "one odd bar does not change the beat (%.2f)" % kept.beat)
	var moved := _listen(func(t: float) -> Dictionary: return {"kick": _hit(t, 0.8 if t < 20.0 else 0.6, 0.2, 0.01)})
	check(absf(moved.beat - 0.6) < 0.02, "but a real change is followed (%.2f)" % moved.beat)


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
