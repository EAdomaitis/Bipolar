extends SceneTree
## Ice slides: riding, wading, the lip, launches, and the practice room.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_slides.gd

class Plan extends PlayerControls:
	## Held actions as letters: l r directions, j jump, s dash.
	var plan: Callable
	var step := -1
	var _before := ""

	func poll() -> void:
		step += 1
		var now: String = plan.call(step)
		move = float(now.contains("r")) - float(now.contains("l"))
		jump_held = now.contains("j")
		jump_pressed = jump_held and not _before.contains("j")
		dash_held = now.contains("s")
		dash_pressed = dash_held and not _before.contains("s")
		_before = now

const ICE := 2
const FLOW := 3
const FIRE := 4

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _run() -> void:
	_test_data()
	var plain: float = await _test_ride()
	await _test_other_states()
	await _test_leaving(plain)
	await _test_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	var level := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 100, 100], "slides": [
			{"at": [10, 20], "way": "left", "drop": 200, "lip": 90}, {"at": [1, 2], "way": "up"}, "junk", {"way": "right"}]})
	check(level.slides.size() == 1 and level.slides[0].way == -1 and level.slides[0].lip == 60.0, "slides load from plain data, and bad ones are skipped")
	var slope := SlideField.shape(level.slides[0])
	var low := 0.0
	var steepest := 0.0
	for i in slope.points.size() - 1:
		low = maxf(low, slope.points[i].y)
		steepest = maxf(steepest, absf(slope.along(slope.lengths[i] + 0.1).angle_to(slope.along(maxf(slope.lengths[i] - 0.1, 0.0)))))
	check(absf(slope.along(5.0).angle_to(Vector2(-1, 1))) < 0.01, "a slide runs at 45 degrees")
	check(absf(low - 220.0) < 1.0 and steepest < 0.09, "it goes down as far as asked, with a smooth bend (%.1f, %.3f)" % [low, steepest])


## A slide from (0, 0) with level ground before it, and far below it.
func _room(way := 1, lip := 35.0, drop := 320.0) -> MovementRoom:
	var room: MovementRoom = load("res://scenes/level.tscn").instantiate()
	room.load_saved_settings = false
	Game.level = {}
	var floor_y := maxf(520.0, drop + 200.0)
	var data := {"spawn": [-100 * way, 0], "bounds": [-6000, -800, 6000, floor_y + 100.0],
			"solids": [[-1000 if way > 0 else 0, 0, 1000, 60], [-6000, floor_y, 12000, 80]],
			"slides": [{"at": [0, 0], "way": "right" if way > 0 else "left", "drop": drop, "lip": lip, "base": floor_y}]}
	var path := "user://test_slides_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	room.level_path = path
	root.add_child(room)
	DirAccess.remove_absolute(path)
	room.player.tuning.apply_dict(Records.official_tuning())
	return room


## Plays until he has landed after leaving the slope. Returns what happened.
func _play(room: MovementRoom, step: int, plan: Callable, limit := 900) -> Dictionary:
	var player := room.player
	var controls := Plan.new()
	controls.plan = plan
	player.controls = controls
	player.temperature.set_step(step)
	var log := {"top": 0.0, "slid": 0, "rode": 0, "off": Vector2.INF, "perfect": null, "far": 0.0, "speed": 0.0, "peak": INF, "off_line": 0.0, "end": Vector2.ZERO, "flip": 0}
	var art: KelvinSprites = room.get_node("KelvinArt")
	player.slid_off.connect(func(is_perfect: bool) -> void:
		log.perfect = is_perfect or log.perfect == true
		if log.off == Vector2.INF:
			log.off = player.global_position)
	for i in limit:
		await physics_frame
		await process_frame
		if player.ride != null:
			log.rode += 1
			log.slid += int(player.is_sliding())
			log.top = maxf(log.top, player.ride_speed)
			log.off_line = maxf(log.off_line, player.global_position.distance_to(player.ride.point(player.ride_at)))
		elif log.rode > 0:
			if log.off == Vector2.INF:
				log.off = player.global_position
			log.speed = maxf(log.speed, absf(player.velocity.x))
			log.flip += int(art.is_flipping())
			log.peak = minf(log.peak, player.global_position.y)
			if player.is_on_floor():
				log.far = absf(player.global_position.x - log.off.x)
				log.end = player.global_position
				log.landing = absf(player.velocity.x)
				break
	return log


func _test_ride() -> float:
	var distances := []
	for way: int in [1, -1]:
		var room := _room(way)
		await physics_frame
		var go := "r" if way > 0 else "l"
		var log := await _play(room, ICE, func(_s: int) -> String: return go)
		check(log.slid > 20 and log.top > 700.0 and log.top <= SlideField.TOP_SPEED, "%s: in Ice State he slides without any key for it, up to %.0f" % ["right" if way > 0 else "left", log.top])
		check(log.off_line < 1.0, "his feet never leave the ice (%.2f)" % log.off_line)
		check(log.perfect == false and log.far > 700.0 and log.peak < log.off.y - 60.0, "the lip throws him %.0f far and %.0f up" % [log.far, log.off.y - log.peak])
		check(room.player.temperature.step == ICE, "sliding does not use up his ice")
		distances.append(log.far)
		room.free()
	check(absf(distances[0] - distances[1]) < 12.0, "both ways fly the same (%.0f, %.0f)" % distances)

	# Jumping at the lip, a little early and a little late.
	for wait: int in [-4, 3]:
		var room := _room()
		await physics_frame
		var player := room.player
		var since := [-99]
		var log := await _play(room, ICE, func(_s: int) -> String:
			if since[0] > -99:
				since[0] += 1
			elif player.ride != null and player.ride.length - player.ride_at < player.ride_speed * 5.5 / 60.0:
				since[0] = -5
			return "rj" if since[0] >= wait and since[0] < wait + 4 else "r")
		check(log.perfect == true and log.far > distances[0] * 1.25, "jumping %s the lip throws him farther (%.0f)" % ["just before" if wait < 0 else "just after", log.far])
		room.free()

	var braked := _room()
	await physics_frame
	var started := [false]
	var slow := await _play(braked, ICE, func(_s: int) -> String:
		started[0] = started[0] or braked.player.ride != null
		return "l" if started[0] and braked.player.ride != null else "" if started[0] else "r")
	check(slow.top < 700.0 and slow.far < distances[0] * 0.7, "holding back slows the slide (%.0f, lands at %.0f)" % [slow.top, slow.far])
	braked.free()

	var again := []
	for i in 2:
		var room := _room()
		await physics_frame
		again.append((await _play(room, ICE, func(_s: int) -> String: return "r")).end)
		room.free()
	check(again[0] == again[1], "the same slide always lands in the same place")

	# He somersaults off every slide, whenever he dashes.
	for dash_at: int in [-1, 4, 14, 22, 28, 34]:
		var room := _room()
		await physics_frame
		var player := room.player
		var gone := [0]
		var log := await _play(room, ICE, func(_s: int) -> String:
			gone[0] += int(player.ride == null and player.is_flying())
			return "rs" if gone[0] == dash_at else "r")
		check(log.flip >= 15, "he somersaults off a slide, %s (%d frames)" % ["with no dash" if dash_at < 0 else "dashing after %d frames" % dash_at, log.flip])
		room.free()
	return distances[0]


func _test_other_states() -> void:
	for step: int in [FLOW, FIRE]:
		var room := _room()
		await physics_frame
		var log := await _play(room, step, func(_s: int) -> String: return "r")
		check(log.slid == 0 and log.top < 300.0 and log.rode > 150, "in %s he wades slowly (%d steps, %.0f at most)" % [KelvinState.at_step(step), log.rode, log.top])
		check(log.far < 160.0, "and only drops off the lip (%.0f)" % log.far)
		room.free()

	var room := _room()
	await physics_frame
	await _play(room, FLOW, func(s: int) -> String: return "r" if s < 90 else "l", 420)
	check(room.player.ride == null and room.player.global_position.x < 0.0 and absf(room.player.global_position.y) < 1.0, "he can wade back up and out (%s)" % room.player.global_position)
	room.free()

	# He freezes in the middle of the slope.
	room = _room()
	await physics_frame
	var player := room.player
	var steps := [0]
	var log := await _play(room, FLOW, func(_s: int) -> String:
		steps[0] += int(player.ride != null)
		if steps[0] == 40:
			player.temperature.absorb(KelvinState.ICE)
		return "r")
	check(log.slid > 10 and log.top > 400.0, "cooling down on the way starts the slide (%.0f)" % log.top)
	room.free()


## `plain` is how far a launch goes with no dash.
func _test_leaving(plain: float) -> void:
	# A jump in the middle leaves the ice, keeps his speed and can land on it again.
	var room := _room(1, 35.0, 700.0)
	await physics_frame
	var player := room.player
	var jumped := [0.0, false]
	player.jumped.connect(func() -> void: jumped[0] = player.velocity.x)
	player.slide_started.connect(func() -> void: jumped[1] = jumped[0] > 0.0)
	await _play(room, ICE, func(_s: int) -> String: return "rj" if player.ride != null and player.ride_at > 300.0 and player.ride_at < 340.0 else "r", 300)
	check(jumped[0] > 300.0 and jumped[1], "a jump on the way down keeps his speed, and he lands back on the ice (%.0f)" % jumped[0])
	room.free()

	# A hit knocks him down on the ice. He never falls through, and once up he slides on to the end.
	room = _room(1, 35.0, 700.0)
	await physics_frame
	player = room.player
	var was_hit := [false]
	var lowest := [-INF]
	var again := [0]
	var plan := func(_s: int) -> String:
		if player.ride != null and player.ride_at > 200.0 and not was_hit[0]:
			was_hit[0] = true
			player.hurt(player.global_position + Vector2(20, 0), KelvinState.FLOW)
		again[0] += int(was_hit[0] and player.is_sliding())
		if player.global_position.x < 700.0 and player.global_position.x > 0.0:
			lowest[0] = maxf(lowest[0], player.global_position.y - player.global_position.x)
		return "r"
	var log := await _play(room, ICE, plan)
	# That stops where he lands on the ice, so follow him further.
	for i in 240:
		await physics_frame
	check(was_hit[0] and lowest[0] < 60.0, "a hit on the slope never drops him through it (%.0f)" % lowest[0])
	check(again[0] > 20 and player.global_position.x > 900.0, "and once he is up he slides on to the end (%d steps, at %.0f)" % [again[0], player.global_position.x])
	room.free()

	# Dashing off a launch keeps his speed.
	room = _room()
	await physics_frame
	player = room.player
	log = await _play(room, ICE, func(_s: int) -> String: return "rs" if player.is_flying() and player.velocity.y > -40.0 or player.is_dashing else "r")
	check(log.far > plain, "a dash after the launch does not slow him down (%.0f)" % log.far)
	room.free()


func _test_room() -> void:
	Game.level = {}
	for info: Dictionary in Game.built_levels("arena"):
		if info.file == "slide_room":
			Game.level = info
	check(not Game.level.is_empty() and Game.is_lab(), "the slide room is in the Experimental Arena")
	TuningStore.save_path = "user://test_slides_tuning.json"
	Records.folder = "user://test_slides_%d" % OS.get_process_id()
	Online.is_on = false
	var room: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	room.player.tuning.apply_dict(Records.official_tuning())
	await physics_frame
	var player := room.player
	var flights: Array[int] = []
	var starts: Array[int] = []
	player.slide_started.connect(func() -> void: starts.append(roundi(player.global_position.x)))
	var from := [0.0]
	player.slid_off.connect(func(_p: bool) -> void: from[0] = player.global_position.x)
	player.landed.connect(func(_a: float) -> void:
		if from[0] > 0.0:
			flights.append(roundi(absf(player.global_position.x - from[0])))
			from[0] = 0.0)
	var controls := Plan.new()
	controls.plan = func(_s: int) -> String: return "l" if player.global_position.y > 170.0 and player.global_position.x > 6180.0 or starts.size() > 2 else "r"
	player.controls = controls
	player.temperature.set_step(ICE)
	for i in 60 * 45:
		await physics_frame
		if flights.size() == 3:
			break
	check(flights.size() == 3 and player.temperature.step == ICE, "all three slides in the room can be ridden in a row (%s, now at %s)" % [flights, player.global_position])
	# Then along the bottom to the gate, which goes back to the map.
	check(room.way_out != null and not Progress.has_finished(Game.level), "the slide room has a gate")
	controls.plan = func(_s: int) -> String: return "l"
	for i in 60 * 15:
		await physics_frame
		if room.way_out.is_reached:
			break
	check(room.way_out.is_reached and Progress.has_finished(Game.level), "and running on from the last slide reaches it (at %s)" % player.global_position)
	room.free()
	Game.level = {}
	DirAccess.remove_absolute(Progress.path())
