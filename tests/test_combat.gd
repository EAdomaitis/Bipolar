extends SceneTree
## Shots, drones, damage, thorns, and hot and cold rooms.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_combat.gd

class Plan extends PlayerControls:
	## Held actions as letters: l r u d directions, j jump, s dash, k rebound, a attack.
	var plan: Callable
	var step := -1
	var _before := ""

	func poll() -> void:
		step += 1
		var now: String = plan.call(step)
		move = float(now.contains("r")) - float(now.contains("l"))
		up = now.contains("u")
		down = now.contains("d")
		jump_held = now.contains("j")
		jump_pressed = jump_held and not _before.contains("j")
		dash_held = now.contains("s")
		dash_pressed = dash_held and not _before.contains("s")
		rebound_held = now.contains("k")
		rebound_pressed = rebound_held and not _before.contains("k")
		attack_held = now.contains("a")
		attack_pressed = attack_held and not _before.contains("a")
		turbo_held = now.contains("t")
		_before = now

const FLOOR := [-2000, 0, 4000, 50]

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_data()
	_test_heights()
	await _test_shots()
	await _test_screen_width()
	await _test_charges()
	await _test_warden()
	await _test_running_away()
	await _test_drone()
	await _test_daze()
	await _test_cracks()
	await _test_turbo()
	await _test_hitboxes()
	await _test_thorns()
	await _test_climate()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func drone(x: float, y: float, roam := 1.0, returns := false) -> Dictionary:
	return {"kind": "drone", "at": [x, y], "roam": roam, "returns": returns}


func _room(data: Dictionary, plan: Callable, step := 3, start := Vector2.ZERO) -> MovementRoom:
	data.merge({"spawn": [start.x, start.y], "bounds": [-2000, -900, 4000, 300], "solids": [FLOOR]})
	var path := "user://test_combat_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var room: MovementRoom = load("res://scenes/combat_room.tscn").instantiate()
	room.level_path = path
	room.load_saved_settings = false
	root.add_child(room)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var controls := Plan.new()
	controls.plan = plan
	room.player.controls = controls
	room.player.temperature.set_step(step)
	return room


func _test_data() -> void:
	var level := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 9, 9], "goal": [1, "x"],
			"enemies": [drone(1, 2), {"kind": "res://x.gd", "at": [0, 0]}, {"kind": "drone"}, 7, {"kind": "moth", "at": [1, 1]}],
			"thorns": [[0, 0, 40, 16], [0, 0, 99999, 99999], "x"],
			"climates": [{"area": [0, 0, 5, 5], "kind": "hot"}, {"area": [0, 0, 5, 5], "kind": "lava"}, {"kind": "cold"}, 3, {"area": [0, 0, 5, 5], "kind": "cold", "every": 0}]})
	check(level.enemies.size() == 1, "broken and unknown enemies in a level file are skipped")
	check(level.goal == Vector2.INF, "a broken goal counts as none")
	check(level.thorns[2] == Rect2(32, 0, 8, 16) and level.thorns.size() == LevelData.MAX_THORNS, "thorns are cut into squares, with a limit")
	check(level.climates.size() == 2 and level.climates[1].every >= 0.5, "broken hot and cold rooms are skipped")
	var field := CombatField.new()
	check(LevelData.ENEMIES.all(func(kind: String) -> bool: return field.kinds.has(kind)) and field.kinds.size() == LevelData.ENEMIES.size(), "every enemy a level can name exists")
	field.free()


## Drones hover where a shot from the ground, or from the top of a jump, always lands.
func _test_heights() -> void:
	var reach: float = CombatField.RADIUS[CombatField.Kind.PELLET] + Drone.new().radius - 3.0
	var peak := 20.0 + MovementTuning.new().jump_height
	# Moving these would clear the creator times on their levels, so they wait for SpankyMcCracken.
	var waiting := ["combat_room 1560", "combat_room 3900", "magma_room 3020"]
	var odd: Array[String] = []
	for file in DirAccess.get_files_at("res://data/levels"):
		var level := LevelData.load_file("res://data/levels/" + file)
		for enemy in level.enemies:
			if enemy.kind not in ["drone", "lancer"]:
				continue
			var is_over_ground := false
			var fits := false
			for rect: Rect2 in level.solids + level.platforms:
				var up: float = rect.position.y - enemy.at.y
				if enemy.at.x < rect.position.x or enemy.at.x > rect.end.x or up < 0.0:
					continue
				is_over_ground = true
				fits = fits or absf(up - 20.0) <= reach or absf(up - peak) <= reach
			# Drones over a gap are stepping stones, placed for the jump instead.
			if is_over_ground and not fits:
				odd.append("%s %d" % [file.get_basename(), enemy.at.x])
	odd.sort()
	check(odd == waiting, "every drone and crossbow is in reach from the ground or the top of a jump (except %s)" % [odd])


func _test_shots() -> void:
	var mash := func(s: int) -> String: return "a" if s % 4 < 2 else ""
	var room := _room({}, mash)
	var most := [0, 0]
	room.player.attack.fired.connect(func() -> void: most[1] += 1)
	for i in 120:
		await physics_frame
		most[0] = maxi(most[0], room.combat.shots.size())
	check(most[0] == 3, "mashing never puts more than three shots out at once")
	var far_count: int = most[1]
	check(room.combat.shots.all(func(s: CombatField.Shot) -> bool: return s.position.y == room.player.chest().y), "shots fly straight ahead")
	room.free()
	# Every shot is drawn leaving his palm, whatever he is doing, and still flies where it always did.
	for how: String in ["", "r", "l"]:
		room = _room({}, func(s: int) -> String: return how + ("a" if s % 20 < 2 and s > 10 else ""))
		var gaps: Array[float] = []
		var art: KelvinSprites = room.get_node("KelvinArt")
		room.player.attack.fired.connect(func() -> void:
			var shot: CombatField.Shot = room.combat.shots[-1]
			gaps.append(shot.drawn(room.player.shown_chest()).distance_to(art.palm()))
			gaps.append(0.0 if shot.position == room.player.chest() else 99.0))
		for i in 60:
			await physics_frame
		check(gaps.size() > 2 and gaps.max() < 6.0, "a shot leaves his palm (%s)" % ("standing" if how == "" else "running " + how))
		room.free()
	var art := KelvinSprites.frame_for(&"idle", 0.0, 0.0, 0.0, KelvinSprites.KICK_TIME)
	check(KelvinSprites.PALMS.size() == KelvinSprites.SHOOT.get_width() / int(KelvinSprites.CELL.x) and art[0] == KelvinSprites.SHOOT, "every shooting picture says where his palm is")
	var blocks := BriefBlocks.new()
	var seen := []
	blocks.rose.connect(func(_a: Rect2) -> void: seen.append("rose"))
	blocks.broke.connect(func(_a: Rect2) -> void: seen.append("broke"))
	blocks.add(Rect2(0, 0, 54, 84), 0.5)
	blocks.step(0.3)
	blocks.step(0.3)
	check(seen == ["rose", "broke"] and blocks.count() == 0, "an ice pillar rises, stands and shatters")
	check((Minotaur.LOW_ICE + Minotaur.HIGH_ICE).all(func(v: Vector3) -> bool: return Vector2(v.z, v.y) in BriefBlocks.SIZES), "every pillar has a picture of its own size")
	blocks.free()
	room = _room({"ice_walls": [[50, 0]]}, mash)
	var near := [0]
	room.player.attack.fired.connect(func() -> void: near[0] += 1)
	await steps(120)
	check(near[0] > far_count * 1.5, "right up close they fire much faster (%d against %d in 2 s)" % [near[0], far_count])
	check(not room.thermal.walls[0].is_gone, "shots do not break ice walls")
	room.free()
	room = _room({}, func(s: int) -> String: return "a" if s >= 5 else "")
	var held := [0]
	room.player.attack.fired.connect(func() -> void: held[0] += 1)
	await steps(90)
	check(held[0] == 1, "holding the button fires once")
	room.free()
	for step: int in [2, 3, 4]:
		room = _room({}, mash, step)
		await steps(60)
		check(room.player.temperature.step == step, "shooting at step %d costs no temperature" % step)
		room.free()
	room = _room({"targets": [{"at": [100, -20], "look": "moth", "element": "ice"}]}, mash)
	await steps(60)
	var moths: ReboundField = room.get_node("ReboundField")
	check(moths.targets[0].rest <= 0.0 and room.player.temperature.step == 3, "shots pass through moths, and moths do no harm")
	room.free()
	room = _room({}, func(s: int) -> String: return "rs" + ("a" if s % 6 < 3 else ""), 3, Vector2(-1500, 0))
	await steps(90)
	check(absf(room.player.velocity.x - room.player.tuning.sprint_speed) < 1.0, "shooting never slows a sprint")
	room.free()


## Held long enough to charge fully, then let go.
func _charge(s: int) -> String:
	return "a" if s >= 3 and s < 55 else ""


## The Mirror Knight has to be shot in the back, through the portals at both ends of his room, on any screen.
func _test_screen_width() -> void:
	var harm := []
	for wide: float in [480.0, 640.0, 1000.0]:
		var room: MovementRoom = load("res://scenes/combat_room.tscn").instantiate()
		room.level_path = "res://data/levels/astral_knight.json"
		room.load_saved_settings = false
		root.add_child(room)
		room.combat.view = func() -> Rect2: return Rect2(room._camera_target() - Vector2(wide, 360) * 0.5, Vector2(wide, 360)).grow(MovementRoom.SHOT_MARGIN)
		var knight: Enemy = room.combat.enemies.filter(func(e: Enemy) -> bool: return e.is_boss)[0]
		var controls := Plan.new()
		controls.plan = func(s: int) -> String: return "l" if s < 3 else ("a" if s % 8 < 2 else "")
		room.player.controls = controls
		room.player.global_position = Vector2(1310, -120)
		await steps(110)
		harm.append(knight.max_health - knight.health)
		room.free()
	check(harm[0] > 0.0 and harm.min() == harm.max(), "shots through the Mirror Knight's portals hit him on every width of screen %s" % [harm])
	# Everywhere else a shot still ends a little past the edge of the screen.
	var room := _room({}, func(s: int) -> String: return "a" if s < 2 else "")
	var far := [0.0]
	for i in 200:
		await physics_frame
		for shot in room.combat.shots:
			far[0] = maxf(far[0], shot.position.x)
	check(far[0] > 100.0 and far[0] < room.combat.view.call().end.x + 30.0 and room.combat.shots.is_empty(), "without a boss, a shot ends past the edge of the screen")
	room.free()


func _test_charges() -> void:
	var room := _room({"enemies": [drone(290, -20)]}, func(s: int) -> String: return "a" if s == 3 else "")
	room.combat.enemies[0].home.x = 700.0
	await steps(40)
	check(room.combat.shots.size() == 1 and room.combat.shots[0].flown > 380.0, "a shot keeps going past half a screen")
	await steps(60)
	check(room.combat.shots.is_empty(), "and is gone once it leaves the screen")
	room.free()
	for case: Array in [[2, KelvinState.ICE], [3, KelvinState.FLOW], [4, KelvinState.FIRE]]:
		room = _room({}, func(s: int) -> String: return "a" if s == 3 else "", case[0])
		await steps(10)
		check(room.combat.shots[0].element == case[1], "in %s State his shots are %s" % [case[1], case[1]])
		room.free()
	for case: Array in [[2, true], [3, false], [4, false]]:
		room = _room({"enemies": [drone(120, -20)]}, func(s: int) -> String: return "a" if s == 3 else "", case[0])
		await steps(25)
		var target: Enemy = room.combat.enemies[0]
		check((target.frozen > 0.0) == case[1], "at step %d a small shot %s" % [case[0], "freezes" if case[1] else "does not freeze"])
		if case[1]:
			check(target.frozen <= CombatField.CHILL_TIME and target.health == target.max_health - 1.0, "for less time than a charged one, and it still hurts")
			await steps(int(CombatField.CHILL_TIME * 60.0) + 5)
			check(target.frozen <= 0.0, "and then it thaws")
		room.free()
	for case: Array in [[30, 0], [55, 1]]:
		room = _room({}, func(s: int) -> String: return "a" if s >= 3 and s < case[0] else "")
		var sent := [0]
		room.player.attack.charged.connect(func(_e: StringName) -> void: sent[0] += 1)
		await steps(70)
		check(sent[0] == case[1], "holding for %d steps lets go %d charged attacks" % [case[0] - 3, case[1]])
		room.free()
	for step: int in [2, 3, 4]:
		room = _room({}, _charge, step)
		await steps(120)
		check(room.player.temperature.step == 3 and is_zero_approx(room.player.temperature.lean()), "a charged shot at step %d ends in Flow State" % step)
		room.free()

	room = _room({"enemies": [drone(230, -20), drone(290, -20)]}, _charge)
	for enemy in room.combat.enemies:
		enemy.frozen = 9.0
	await steps(90)
	check(room.combat.enemies[0].is_gone and room.combat.enemies[1].health == 1.0, "a Flow charge goes through one enemy and hits the next")
	room.free()

	room = _room({"enemies": [drone(110, -20)], "ice_walls": [[250, 0]], "thorns": [[130, -200, 16, 16]]}, _charge, 4)
	room.combat.enemies[0].frozen = 9.0
	await steps(110)
	check(room.combat.enemies[0].is_gone, "a Fire charge melts through a drone")
	check(not room.thermal.walls[0].is_gone, "but reaches only so far")
	check(room.combat.flame.size.x == 0.0 and not room.player.attack.is_busy, "and burns out")
	room.free()
	room = _room({"ice_walls": [[120, 0]]}, _charge, 4)
	await steps(90)
	check(room.thermal.walls[0].is_gone and room.player.temperature.step == 3, "it burns an ice wall even though he is back in Flow State")
	room.free()

	# A block to hit, and drones on each slant from it.
	room = _room({"solids": [FLOOR, [300, -60, 40, 60]], "enemies": [drone(200, -118), drone(120, -20)]}, _charge, 2)
	room.combat.enemies[1].home = Vector2(-600, -20)
	room.combat.enemies[1].position = room.combat.enemies[1].home
	var bursts := [0]
	room.combat.burst.connect(func(_at: Vector2) -> void: bursts[0] += 1)
	await steps(130)
	check(bursts[0] == 1, "an Ice charge bursts on what it hits")
	check(room.combat.enemies[0].frozen > 0.0 and room.combat.enemies[0].health == 4.0, "and its slanted pieces freeze a drone it was not aimed at, without harm")
	check(room.combat.enemies[1].frozen == 0.0, "but not one out of their way")
	room.free()

	room = _room({"enemies": [drone(100, -60)]}, func(_s: int) -> String: return "", 3, Vector2(100, -140))
	room.combat.freeze(room.combat.enemies[0])
	await steps(40)
	check(room.player.is_on_floor() and absf(room.player.global_position.y + 82.0) < 1.0, "Kelvin can stand on a frozen drone, right on top of the ice (%.1f)" % room.player.global_position.y)
	for way: Array in [["r", 40.0, -1.0], ["l", 160.0, 1.0]]:
		var icy := _room({"enemies": [drone(100, -60)]}, func(s: int) -> String: return way[0] + ("j" if s in range(24, 40) else ""), 3, Vector2(way[1], -75))
		icy.combat.freeze(icy.combat.enemies[0])
		var kicks := [0.0]
		icy.player.wall_jumped.connect(func(side: int) -> void: kicks[0] = float(-side))
		await steps(14)
		check(icy.player.is_wall_sliding and absf(icy.player.global_position.x - 100.0) > 30.0, "he slides down the side of a frozen drone (%s)" % icy.player.global_position)
		await steps(16)
		check(kicks[0] == way[2], "and wall jumps away from it (%.0f)" % kicks[0])
		icy.free()
	# Every way of coming at a corner has to end on top or on the side, never inside.
	var keys := [""]
	var corner := _room({"enemies": [drone(0, -300)]}, func(_s: int) -> String: return keys[0], 3, Vector2(-400, 0))
	var fell := 0
	for way: float in [-1.0, 1.0]:
		keys[0] = "r" if way > 0.0 else "l"
		for speed: Vector2 in [Vector2(90, -80), Vector2(90, 200), Vector2(180, 60), Vector2(280, 400), Vector2(440, 200)]:
			for low in range(-6, 14, 2):
				corner.player.respawn(Vector2(-way * (31.0 + speed.x / 15.0), -322.0 + low - speed.y / 15.0))
				corner.combat.enemies[0].frozen = 99.0
				corner.combat._set_perches()
				corner.player.velocity = Vector2(speed.x * way, speed.y)
				for i in 20:
					await physics_frame
					var body := Rect2(corner.player.global_position - Vector2(8, 40), Vector2(16, 40)).grow(-1.5)
					if corner.player.is_on_floor() or corner.player.is_wall_sliding:
						break
					if body.intersects(Rect2(-23, -322, 46, 44)):
						fell += 1
						break
	check(fell == 0, "he never falls through the corner of a frozen drone (%d of 100)" % fell)
	corner.free()
	var past := _room({"enemies": [drone(100, -20)]}, func(_s: int) -> String: return "r")
	past.combat.freeze(past.combat.enemies[0])
	await steps(70)
	check(past.player.global_position.x > 160.0, "on the ground he still walks past one")
	past.free()
	var stages: Array[int] = []
	for left: float in [6.0, 5.9, 4.0, 0.5]:
		stages.append(CombatEffects.ice_frame(left, 1.0))
	check(stages == [0, 1, 2, 4], "ice creeps on, closes, and cracks before it breaks (%s)" % [stages])
	check(room.player.temperature.step == 3, "and it cannot hurt him")
	await steps(int(CombatField.FREEZE_TIME * 60.0))
	check(room.combat.enemies[0].frozen == 0.0 and room.player.global_position.y > -20.0, "until it thaws and drops him")
	room.free()


## A charged shot flies on over what was on screen when he fired, even if he runs the other way.
func _test_running_away() -> void:
	for state: int in [2, 3]:
		var room := _room({"solids": [FLOOR, [360, -60, 40, 60]]}, _charge, state)
		var ends: Array[float] = []
		room.combat.burst.connect(func(at: Vector2) -> void: ends.append(at.x))
		room.combat.shot_ended.connect(func(shot: CombatField.Shot) -> void: ends.append(shot.position.x))
		for i in 130:
			await physics_frame
			if room.combat.shots.any(func(s: CombatField.Shot) -> bool: return s.kind != CombatField.Kind.PELLET):
				break
		ends.clear() # The tap that began the charge fires a small shot too.
		room.player.global_position.x -= 500.0
		await steps(90)
		check(not ends.is_empty() and absf(ends[0] - 357.0) < 5.0, "at step %d a charged shot still lands after he runs the other way (%s)" % [state, ends])
		room.free()


func _test_warden() -> void:
	var warden := [{"kind": "warden", "at": [160, -20]}]
	for step: int in [2, 3, 4]:
		var room := _room({"enemies": warden.duplicate(true)}, func(s: int) -> String: return _charge(s) if s < 60 else ("a" if s % 6 < 3 else ""), step)
		var pings := [0]
		room.combat.blocked.connect(func(_at: Vector2) -> void: pings[0] += 1)
		await steps(150)
		check(pings[0] > 3 and room.combat.enemies[0].health == room.combat.enemies[0].max_health and room.combat.enemies[0].frozen == 0.0, "at step %d nothing that comes straight at a warden gets through" % step)
		room.free()
	var room := _room({"enemies": warden.duplicate(true)}, func(s: int) -> String: return "rs" if s > 3 else "", 4)
	await steps(40)
	check(not room.combat.enemies[0].is_gone and room.player.global_position.x < 160.0, "not even a Fire dash")
	room.free()
	room = _room({"enemies": [{"kind": "warden", "at": [160, -20]}]}, func(_s: int) -> String: return "", 2)
	room.combat._add(CombatField.Kind.CHIP, KelvinState.ICE, Vector2(240, -100), Vector2(-1, 1).normalized())
	await steps(30)
	check(room.combat.enemies[0].frozen > 0.0, "but ice from a slant freezes it")
	room.free()


func _test_drone() -> void:
	for roam: float in [1.0, 8.0]:
		var still := await _room({"enemies": [drone(60, -200, roam)]}, func(_s: int) -> String: return "")
		var watcher: Drone = still.combat.enemies[0]
		var turns := 0
		var before := watcher.side
		for i in 120:
			await physics_frame
			turns += int(watcher.side != before)
			before = watcher.side
		check(turns <= 1 and watcher.side == -1, "a drone with room for %d px faces Kelvin and does not spin (%d turns)" % [roam, turns])
		still.free()
	var idle := func(_s: int) -> String: return ""
	var room := _room({"enemies": [drone(300, -20)]}, func(s: int) -> String: return "a" if s % 30 == 5 else "")
	await steps(100)
	check(not room.combat.enemies[0].is_gone and room.combat.enemies[0].health < 4.0, "a drone takes more than a few shots")
	await steps(60)
	check(room.combat.enemies[0].is_gone, "four shots destroy it")
	await steps(400)
	check(room.combat.enemies[0].is_gone, "it stays gone")
	room.restart()
	await steps(2)
	check(not room.combat.enemies[0].is_gone, "starting over brings it back")
	room.free()
	room = _room({"enemies": [drone(300, -20, 1.0, true)]}, func(s: int) -> String: return "a" if s % 30 == 5 and s < 130 else "")
	await steps(160)
	check(room.combat.enemies[0].is_gone, "one a puzzle needs can be destroyed too")
	await steps(330)
	check(not room.combat.enemies[0].is_gone, "but another arrives")
	room.free()
	room = _room({"enemies": [drone(300, -90)]}, func(s: int) -> String: return "a" if s % 30 == 5 else "")
	await steps(160)
	check(room.combat.enemies[0].health == 4.0, "shots do not bend toward a drone above him")
	room.free()

	room = _room({"enemies": [drone(110, -22)]}, idle)
	var hits := [0]
	room.player.was_hurt.connect(func(_e: StringName) -> void: hits[0] += 1)
	var time := 0
	var warned := 0
	var resting := CombatEffects.core_frame(room.combat.enemies[0], 0.0)
	var core: Array[int] = []
	while hits[0] == 0 and time < 300:
		await physics_frame
		time += 1
		warned += int(room.combat.enemies[0].warning > 0.0 and room.combat.enemies[0].flame.size.x <= 0.0)
		if room.combat.enemies[0].warning > 0.0:
			var frame := CombatEffects.core_frame(room.combat.enemies[0], 0.0)
			if core.is_empty() or core[-1] != frame:
				core.append(frame)
	check(hits[0] == 1 and room.player.temperature.step == 4, "a drone's flame heats him one step")
	check(warned >= 34, "it warned him for %d steps first" % warned)
	check(resting < 2 and core == [2, 3, 4, 5, 6], "its core is dim at rest, fills in four steps, then blazes %s" % [core])
	check(room.player.velocity.x < 0.0 and room.player.velocity.y < 0.0, "and knocked him away")
	check(not room.player.hurt(Vector2.ZERO, &"ice"), "he cannot be hit again right away")
	await steps(12)
	check(room.player.is_blinking(), "he blinks while safe")
	room.free()
	room = _room({"enemies": [drone(120, -22)]}, idle, 4)
	var deaths := [0]
	room.player.temperature.died.connect(func(_s: int) -> void: deaths[0] += 1)
	await steps(150)
	check(deaths[0] == 1, "a flame in Fire State overheats him")
	room.free()
	room = _room({"enemies": [drone(120, -22)]}, func(s: int) -> String: return "j" if s >= 58 and s < 90 else "")
	var struck := [0]
	room.player.was_hurt.connect(func(_e: StringName) -> void: struck[0] += 1)
	await steps(75)
	check(struck[0] == 0, "jumping clears the start of a flame")
	room.free()
	room = _room({"enemies": [drone(100, -20)], "ice_walls": [[50, 0]]}, idle)
	await steps(120)
	check((room.combat.enemies[0] as Drone).doing == Drone.Doing.PATROL, "a drone cannot see through an ice wall")
	room.free()
	room = _room({"enemies": [drone(0, -20)]}, idle)
	await steps(5)
	check(room.player.temperature.step == 3 and room.player.is_safe(), "bumping into a drone only knocks him back")
	room.free()
	room = _room({"enemies": [drone(200, -20)]}, func(s: int) -> String: return "rs" if s >= 5 else "", 4)
	await steps(50)
	check(room.combat.enemies[0].is_gone, "a Fire dash burns a drone it runs into")
	room.free()
	room = _room({"enemies": [drone(300, -20, 40.0)]}, idle)
	var low := 999.0
	var high := -999.0
	for i in 300:
		await physics_frame
		low = minf(low, room.combat.enemies[0].position.x)
		high = maxf(high, room.combat.enemies[0].position.x)
	check(absf(low - 260.0) < 2.0 and absf(high - 340.0) < 2.0, "a drone patrols left and right (%.0f to %.0f)" % [low, high])
	room.free()


## Holding turbo shoots as fast as quick tapping, and never charges.
func _test_turbo() -> void:
	var counts := {}
	for how: String in ["turbo", "taps", "both"]:
		var plan := func(s: int) -> String: return "" if s < 5 else "t" if how == "turbo" else "ta" if how == "both" else "a" if s % 6 < 3 else ""
		var room := _room({"solids": [FLOOR, [60, -200, 40, 200]]}, plan, 2)
		var shots := [0]
		var charged := [0]
		room.player.attack.fired.connect(func() -> void: shots[0] += 1)
		room.player.attack.charged.connect(func(_e: StringName) -> void: charged[0] += 1)
		await steps(125)
		counts[how] = shots[0]
		if how == "turbo":
			check(charged[0] == 0 and room.player.attack.charge == 0.0 and room.player.temperature.step == 2, "turbo never charges or spends his ice")
		if how == "both":
			check(room.player.attack.charge == 1.0, "a held charge still builds with turbo down")
		room.free()
	check(absi(counts.turbo - counts.taps) <= 1 and counts.turbo >= 18, "holding turbo is as fast as ten taps a second (%s)" % counts)
	check(counts.both <= 1, "and it rests while a charge builds")


## A plain hit costs time in every state, and no button gets it back. Ice and fire hits cost temperature instead.
func _test_daze() -> void:
	var stamp := JSON.stringify(Records.official_tuning())
	check(not stamp.contains("daze"), "the daze is not a tuning value, which would clear every saved time")
	var mash := func(s: int) -> String: return "r" + ("sjka" if s % 6 < 3 else "")
	for case: Array in [[KelvinState.FLOW, 3, true], [KelvinState.FIRE, 3, false], [KelvinState.FLOW, 2, true], [KelvinState.FLOW, 4, true]]:
		var room := _room({"targets": [{"at": [40, -20]}]}, mash, case[1])
		var player := room.player
		await steps(4)
		player.is_aiming_rebound = false
		player._safe_left = 0.0
		var did := [0]
		var hit := player.hurt(player.global_position + Vector2(10, 0), case[0])
		player.dashed.connect(func(_way: int) -> void: did[0] += 1)
		player.jumped.connect(func() -> void: did[0] += 1)
		player.rebound_started.connect(func() -> void: did[0] += 1)
		player.attack.fired.connect(func() -> void: did[0] += 1)
		var from := player.global_position.x
		check(hit and player.is_dazed() == case[2], "a %s hit at step %d %s" % [case[0], case[1], "dazes him" if case[2] else "does not daze him"])
		await steps(int(Player.DAZE_TIME * 60.0) - 3)
		if case[2]:
			check(did[0] == 0 and player.is_dazed() and player.global_position.x < from, "mashing every button does not get him out of it")
			check(not player.hurt(Vector2.ZERO, KelvinState.FLOW), "and nothing can hit him while he is down")
			await steps(12)
			check(not player.is_dazed() and did[0] > 0, "then he is up and moving again")
			check(player.is_safe(), "with a moment to get away")
		else:
			check(did[0] > 0, "so he can act right away")
		room.free()


## A plain hit cracks him. Another one before he changes state or reaches a checkpoint shatters him.
func _test_cracks() -> void:
	var still := func(_s: int) -> String: return ""
	var blow := func(player: Player, element: StringName) -> void:
		player._safe_left = 0.0
		player.hurt(player.global_position + Vector2(10, 0), element)
	for step: int in [2, 3, 4]:
		var room := _room({}, still, step)
		var player := room.player
		var art: KelvinSprites = room.get_node("KelvinArt")
		var did := {"cracked": 0, "sealed": 0, "shattered": 0, "back": 0, "broke": 0}
		player.cracked.connect(func(_f: Vector2) -> void: did.cracked += 1)
		player.sealed.connect(func() -> void: did.sealed += 1)
		player.shattered.connect(func(_f: Vector2) -> void: did.shattered += 1)
		player.respawned.connect(func() -> void: did.back += 1)
		art.glass_death.broke.connect(func(_at: Vector2) -> void: did.broke += 1)
		await steps(4)
		blow.call(player, KelvinState.FLOW)
		check(player.is_cracked and did.cracked == 1 and not player.is_out, "a plain hit at step %d cracks him" % step)
		await steps(6)
		check(room.meter != null and room.meter.is_cracked and art.cracks.is_shown(), "his body and the bar both show it")
		await steps(300)
		check(player.is_cracked, "and it does not heal by itself")
		blow.call(player, KelvinState.FLOW)
		check(did.shattered == 1 and player.is_out and art.is_frozen and art.glass_death.is_on, "a second one shatters him")
		await steps(int(MovementRoom.DEATH_TIME * 60.0) + 4)
		check(did.broke == 1 and did.back == 1 and not player.is_out and not player.is_cracked and not room.meter.is_cracked and not art.glass_death.is_on, "he bursts once, and comes back whole")
		check(did.sealed == 0, "which is not a seal")
		room.free()
	# Every way to be sealed, and one that is not enough.
	for case: Array in [[3, KelvinState.FIRE, true], [3, KelvinState.ICE, true], [2, KelvinState.FIRE, true], [4, KelvinState.ICE, true]]:
		var room := _room({}, still, case[0])
		await steps(4)
		blow.call(room.player, KelvinState.FLOW)
		await steps(10)
		blow.call(room.player, case[1])
		check(room.player.is_cracked != case[2] and not room.player.is_out, "a %s hit at step %d changes his state and seals him" % [case[1], case[0]])
		blow.call(room.player, KelvinState.FLOW)
		check(room.player.is_cracked and not room.player.is_out, "so the next plain hit only cracks him again")
		room.free()
	var safe := _room({"checkpoints": [[120, 0]]}, func(s: int) -> String: return "r" if s > 60 else "")
	await steps(4)
	blow.call(safe.player, KelvinState.FLOW)
	await steps(50)
	check(safe.player.is_cracked, "he is cracked on the way to a checkpoint")
	await steps(90)
	check(safe.player.global_position.x > 110.0 and not safe.player.is_cracked, "and the checkpoint seals him")
	safe.free()
	check(not JSON.stringify(Records.official_tuning()).contains("crack"), "cracks are not a tuning value, which would clear every saved time")


## Showing the hitboxes only looks: the same buttons must end in the same place with them on.
func _test_hitboxes() -> void:
	var ends: Array[Vector2] = []
	for is_on: bool in [false, true]:
		Options.switches.show_hitboxes = is_on
		var room := _room({"enemies": [drone(300, -30)], "targets": [{"type": "float", "at": [180, -70], "element": "fire"}]},
				func(at: int) -> String: return "r" + ("j" if at > 20 and at < 40 else "") + ("a" if at % 20 < 3 else ""))
		await steps(120)
		var view: HitboxView = null
		for child in room.get_children():
			if child is HitboxView:
				view = child
		check(view != null and view.visible == is_on, "hitboxes are %s when the setting is" % ("shown" if is_on else "hidden"))
		ends.append(room.player.global_position)
		room.queue_free()
		await steps(2)
	Options.switches.show_hitboxes = false
	check(ends[0] == ends[1], "and showing them changes nothing about the run")


func _test_thorns() -> void:
	var bush := [[100, -96, 32, 96]]
	for case: Array in [[4, true, "a Fire dash burns through thorns"], [3, false, "a Flow dash is stopped by them"], [2, false, "an Ice dash is stopped by them"]]:
		var room := _room({"thorns": bush}, func(s: int) -> String: return "rs" if s >= 3 else "r", case[0])
		await steps(50)
		check((room.player.global_position.x > 150.0) == case[1], case[2])
		if case[1]:
			await steps(60)
			check(room.thermal.thorns.all(func(t: ThermalField.Thorn) -> bool: return t.is_gone), "and all of them burn away")
			room.restart()
			await steps(2)
			check(room.thermal.thorns.all(func(t: ThermalField.Thorn) -> bool: return not t.is_lit), "starting over grows them back")
		room.free()
	var shot := _room({"thorns": bush, "enemies": [drone(156, -20)]}, func(s: int) -> String: return "a" if s % 10 < 3 else "")
	await steps(30)
	check(shot.combat.enemies[0].health == 4.0 and not shot.thermal.thorns[0].is_lit, "shots stop at thorns and do not light them")
	await steps(150)
	check(shot.thermal.thorns.any(func(t: ThermalField.Thorn) -> bool: return t.is_lit), "a drone sees through thorns and burns them open")
	shot.free()
	# A fuse: the flame touches one end, far from the gate at the other.
	var fuse := _room({"thorns": [[80, -200, 200, 16], [264, -200, 16, 200]], "enemies": [drone(0, -192)]}, func(_s: int) -> String: return "", 3, Vector2(60, -172))
	fuse.player.stop()
	fuse.thermal.burn(Rect2(78, -195, 6, 6), 1)
	for i in 120:
		fuse.thermal.spread(1.0 / 60.0)
	check(fuse.thermal.thorns.all(func(t: ThermalField.Thorn) -> bool: return t.is_gone), "fire runs along a trail of thorns to its end")
	fuse.free()
	var apart := _room({"thorns": [[80, -16, 16, 16], [140, -16, 16, 16]]}, func(_s: int) -> String: return "")
	apart.thermal.light(0)
	await steps(60)
	check(apart.thermal.thorns[0].is_gone and not apart.thermal.thorns[1].is_lit, "but does not jump a gap")
	apart.free()


func _test_climate() -> void:
	var idle := func(_s: int) -> String: return ""
	for case: Array in [["hot", 4], ["cold", 2]]:
		var climate := {"climates": [{"area": [-500, -500, 1000, 600], "kind": case[0], "every": 2}]}
		var room := _room(climate, idle)
		await steps(110)
		check(room.player.temperature.step == 3 and absf(room.player.temperature.shown_lean()) > 0.8, "a %s room pulls the marker first" % case[0])
		await steps(20)
		check(room.player.temperature.step == case[1], "then shifts him to step %d" % case[1])
		var deaths := [0]
		room.player.temperature.died.connect(func(_s: int) -> void: deaths[0] += 1)
		await steps(125)
		check(deaths[0] == 1, "and standing still for too long is deadly")
		room.free()
	# Dashing whenever the heat takes hold keeps him alive for as long as he likes.
	var runner := _room({"climates": [{"area": [-2000, -500, 4000, 600], "kind": "hot", "every": 2}]}, func(s: int) -> String: return ("r" if s % 400 < 200 else "l") + "s", 3, Vector2(-500, 0))
	var died := [0]
	runner.player.temperature.died.connect(func(_s: int) -> void: died[0] += 1)
	await steps(1200)
	check(died[0] == 0, "holding dash survives a hot room")
	runner.free()
	var t := Temperature.new()
	t.drift(1, 1.5, 2.0)
	t.settle_drift(5.0)
	t.drift(1, 1.5, 2.0)
	check(t.step == 3, "the pull fades outside the room")
