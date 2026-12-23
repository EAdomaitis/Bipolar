extends SceneTree
## Attacks, enemies that hurt, freezing, and a full run of the combat room.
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
		_before = now


## Plays the combat room the way a person would: shoots what threatens it, freezes a path, burns the walls.
class Bot extends PlayerControls:
	var room: MovementRoom
	var clock := 0
	var _jump_left := 0
	var _aim_left := 0
	var _goal := INF
	var _attacked := false

	func poll() -> void:
		clock += 1
		var p := room.player
		var x := p.global_position.x
		var state := p.temperature.state()
		jump_pressed = false
		rebound_pressed = false
		if p.is_aiming_rebound:
			_aim_left -= 1
			rebound_held = _aim_left > 0
			move = 1.0
			return
		rebound_held = false
		move = 1.0
		var wants := &""
		if x > 1560.0 and x < 1760.0:
			wants = KelvinState.ICE
		elif x > 2520.0 and x < 2740.0:
			wants = KelvinState.FIRE
		if wants != &"" and state != wants:
			var goal := 1690.0 if wants == KelvinState.ICE else 2650.0
			if absf(goal - x) < 40.0 and p.is_on_floor():
				_jump()
			elif x > goal + 30.0:
				move = -1.0
			var near := p.rebound_field.nearest(p.chest(), 50.0)
			if near != null and near.element == wants and not p.is_on_floor():
				rebound_pressed = true
				rebound_held = true
				_aim_left = 4
		var attack := false
		if x > 1870.0 and x < 2350.0:
			attack = true
			# Only step out once the next moth is ice.
			var next: Enemy = null
			for enemy in room.combat.enemies:
				var gap := enemy.target.position.x - x
				if enemy.target.position.y == 290.0 and gap > 25.0 and (next == null or gap < next.target.position.x - x):
					next = enemy
			if p.is_on_floor():
				if next != null and next.target.position.x < 2350.0 and not next.target.is_frozen:
					move = 0.0
				elif x > 1885.0:
					_goal = next.target.position.x if next != null else INF
					_jump()
			else:
				var over := _goal - x
				move = signf(over) if absf(over) > 14.0 else 0.0
		elif state == KelvinState.FIRE:
			attack = x > 2690.0
		else:
			for enemy in room.combat.enemies:
				var offset := enemy.target.position - p.chest()
				if not enemy.is_gone and not enemy.is_calm and offset.length() < 230.0:
					facing_toward(offset)
					attack = clock % 10 < 3
					if absf(offset.x) < 150.0 and p.is_on_floor() and offset.y < -40.0:
						_jump()
					break
		attack_held = attack
		attack_pressed = attack and not _attacked
		_attacked = attack
		_jump_left -= 1
		jump_held = _jump_left > 0

	func facing_toward(offset: Vector2) -> void:
		move = signf(offset.x) if absf(offset.x) > 6.0 else 1.0

	func _jump() -> void:
		if _jump_left <= 0:
			jump_pressed = true
			_jump_left = 20

const FLOOR := [-2000, 0, 4000, 50]

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_data()
	await _test_flow()
	await _test_ice()
	await _test_fire()
	await _test_hurt()
	await _test_rebound()
	await _test_whole_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func moth(x: float, y: float, element := "flow", calm := true, returns := false) -> Dictionary:
	return {"kind": "moth", "at": [x, y], "element": element, "calm": calm, "returns": returns}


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
	var level := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 9, 9], "enemies": [moth(1, 2, "ice", false), {"kind": "res://x.gd", "at": [0, 0]}, {"kind": "moth"}, 7, {"kind": 5, "at": [1, 1]}, moth(3, 4, "lava")]})
	check(level.enemies.size() == 2 and level.enemies[0].element == KelvinState.ICE and level.enemies[1].element == KelvinState.FLOW, "broken and unknown enemies in a level file are skipped")
	var field := CombatField.new()
	check(LevelData.ENEMIES.all(func(kind: String) -> bool: return field.kinds.has(kind)) and field.kinds.size() == LevelData.ENEMIES.size(), "every enemy a level can name exists")
	field.free()


func _test_flow() -> void:
	var tap := func(s: int) -> String: return "a" if s % 20 == 5 else ""
	var room := _room({"enemies": [moth(200, -20)]}, tap)
	await steps(9)
	check(room.combat.shots.size() == 1, "a tap fires one blast")
	await steps(22)
	check(not room.combat.enemies[0].is_gone and room.combat.enemies[0].health == 1.0, "one blast hurts a moth")
	await steps(24)
	check(room.combat.enemies[0].is_gone, "two blasts destroy it")
	check(room.player.temperature.step == 3, "blasts cost no temperature")
	await steps(300)
	check(room.combat.enemies[0].is_gone, "it stays gone")
	room.restart()
	await steps(2)
	check(not room.combat.enemies[0].is_gone, "starting over brings it back")
	room.free()

	var row := [moth(120, -20), moth(170, -20), moth(220, -20)]
	room = _room({"enemies": row.duplicate()}, func(s: int) -> String: return "a" if s >= 60 and s < 110 else "")
	room.combat.player.tuning.blast_speed = 620.0
	var fired: Array[bool] = []
	room.player.attack.blasted.connect(func(is_charged: bool) -> void: fired.append(is_charged))
	await steps(150)
	check(fired == [false, true], "holding fires once at the press and a charged blast on release")
	check(room.combat.enemies.all(func(e: Enemy) -> bool: return e.is_gone), "a charged blast goes through a whole row")
	room.free()

	room = _room({"enemies": [moth(200, -20)], "ice_walls": [[100, 0]]}, tap)
	await steps(60)
	check(room.combat.enemies[0].health == 2.0 and not room.thermal.walls[0].is_gone, "a wall stops blasts, and blasts do not break ice walls")
	room.free()
	room = _room({"enemies": [moth(200, -90)]}, tap)
	await steps(60)
	check(room.combat.enemies[0].is_gone, "aim help reaches a moth a little above him")
	room.free()
	room = _room({"enemies": [moth(-200, -20)]}, tap)
	await steps(60)
	check(not room.combat.enemies[0].is_gone, "but nothing behind him")
	room.free()

	var running := _room({}, func(s: int) -> String: return "rs" + ("a" if s % 12 < 4 else ""), 3, Vector2(-1500, 0))
	await steps(90)
	check(absf(running.player.velocity.x - running.player.tuning.sprint_speed) < 1.0, "attacking never slows a sprint")
	running.free()


func _test_ice() -> void:
	var room := _room({"enemies": [moth(90, -20)]}, func(s: int) -> String: return "a" if s >= 5 and s < 8 else "", 2)
	await steps(12)
	check(room.combat.enemies[0].target.is_frozen, "an ice attack freezes a moth")
	await steps(20)
	check(room.player.temperature.step == 3, "a tap costs one step, back to Flow State")
	check(room.player.rebound_field.nearest(Vector2(80, -20), 72.0) == null, "a frozen moth cannot be grabbed")
	await steps(240)
	check(not room.combat.enemies[0].target.is_frozen and not room.combat.enemies[0].is_gone, "it thaws unharmed")
	room.free()

	room = _room({}, func(s: int) -> String: return "a" if s >= 5 else "", 2)
	await steps(100)
	check(room.player.temperature.step == 2 and room.player.attack.is_spraying, "holding keeps freezing for almost 2 seconds")
	await steps(40)
	check(room.player.temperature.step == 3 and not room.player.attack.is_spraying, "then he is in Flow State and it stops")
	await steps(200)
	check(room.player.temperature.step == 3, "holding on costs nothing more")
	room.free()

	room = _room({}, func(s: int) -> String: return "rs" + ("a" if s >= 60 and s < 70 else ""), 2, Vector2(-1500, 0))
	await steps(90)
	check(room.player.temperature.step == 2, "attacking during a skate shares its timer")
	await steps(50)
	check(room.player.temperature.step == 3, "and the two together cost one step")
	room.free()

	# Freeze a moth, then land on it.
	room = _room({"enemies": [moth(70, -40)]}, func(s: int) -> String: return "a" if s < 4 else "rj" if s >= 20 and s < 45 else "", 2)
	await steps(75)
	check(room.player.is_on_floor() and room.player.global_position.y < -40.0, "he can stand on a frozen moth (feet at %.0f)" % room.player.global_position.y)
	room.free()
	room = _room({"enemies": [moth(90, -20)]}, func(s: int) -> String: return "a" if s < 4 or s == 40 else "", 2)
	await steps(60)
	check(room.combat.enemies[0].is_gone, "one blast shatters a frozen moth")
	room.free()


func _test_fire() -> void:
	var room := _room({"enemies": [moth(80, -20), moth(100, -30)], "ice_walls": [[-60, 0]]}, func(s: int) -> String: return "a" if s >= 5 and s < 8 else "", 4)
	await steps(30)
	check(room.combat.enemies.all(func(e: Enemy) -> bool: return e.is_gone), "one tap of fire burns every moth in front")
	check(not room.thermal.walls[0].is_gone, "but not the wall behind him")
	check(room.player.temperature.step == 3, "and costs one step")
	room.free()
	room = _room({"ice_walls": [[100, 0], [160, 0]]}, func(s: int) -> String: return "ra" if s >= 5 else "", 4)
	await steps(70)
	check(room.thermal.walls.all(func(w: ThermalField.Wall) -> bool: return w.is_gone), "a held flamethrower burns through ice walls")
	room.free()
	room = _room({"enemies": [moth(70, -20)], "ice_walls": [[40, 0]]}, func(s: int) -> String: return "a" if s >= 5 and s < 60 else "", 2)
	await steps(50)
	check(not room.combat.enemies[0].target.is_frozen and not room.thermal.walls[0].is_gone, "ice breath does not pass or break an ice wall")
	room.free()


func _test_hurt() -> void:
	var idle := func(_s: int) -> String: return ""
	for case: Array in [["ice", 2], ["fire", 4]]:
		var room := _room({"enemies": [moth(120, -80, case[0], false)]}, idle)
		var hits := [0, 0]
		room.player.was_hurt.connect(func(_e: StringName) -> void: hits[0] += 1)
		var warned := 0
		while hits[0] == 0 and hits[1] < 300:
			await physics_frame
			hits[1] += 1
			warned += int(room.combat.enemies[0].warning > 0.0)
		check(hits[0] == 1 and room.player.temperature.step == case[1], "a %s moth's swoop leaves him at step %d" % case)
		check(warned >= 30, "it warned him for %d steps first" % warned)
		check(room.player.velocity.x < 0.0 and room.player.velocity.y < 0.0, "and knocked him away")
		check(not room.player.hurt(Vector2.ZERO, &"ice"), "he cannot be hit again right away")
		await steps(12)
		check(room.player.is_blinking(), "he blinks while safe")
		room.free()
	var stays := _room({"enemies": [moth(60, -40, "ice", false)]}, idle)
	var deaths := [0]
	stays.player.temperature.died.connect(func(_s: int) -> void: deaths[0] += 1)
	await steps(600)
	check(deaths[0] >= 1, "standing still in front of an ice moth freezes him in the end")
	stays.free()
	var dodger := _room({"enemies": [moth(150, -80, "ice", false)]}, func(s: int) -> String: return "ls" if s >= 45 else "")
	var struck := [0]
	dodger.player.was_hurt.connect(func(_e: StringName) -> void: struck[0] += 1)
	await steps(120)
	check(struck[0] == 0, "dashing away after the warning dodges it")
	dodger.free()
	var calm := _room({"enemies": [moth(0, -20)]}, idle)
	await steps(30)
	check(not calm.player.is_blinking(), "a calm moth does no harm")
	calm.free()
	var hidden := _room({"enemies": [moth(100, -20, "ice", false)], "ice_walls": [[50, 0]]}, idle)
	await steps(120)
	check((hidden.combat.enemies[0] as Moth).doing == Moth.Doing.HOVER, "a moth cannot see through a wall")
	hidden.free()
	var burner := _room({"enemies": [moth(150, -20, "ice", false)]}, func(s: int) -> String: return "rs" if s >= 5 else "", 4)
	await steps(50)
	check(burner.combat.enemies[0].is_gone and burner.player.temperature.step == 4, "a Fire dash burns a moth it runs into")
	burner.free()


func _test_rebound() -> void:
	var room := _room({"enemies": [moth(0, -130, "ice", false)]}, func(s: int) -> String: return "uk" if s < 7 else "", 3, Vector2(0, -70))
	await steps(20)
	check(room.combat.enemies[0].is_gone and room.player.temperature.step == 2, "rebounding off a hostile moth destroys it and takes its ice")
	check(not room.player.is_blinking(), "without hurting him")
	await steps(300)
	check(room.combat.enemies[0].is_gone, "and it stays gone")
	room.free()
	room = _room({"enemies": [moth(0, -100, "ice", true, true)]}, func(s: int) -> String: return "uk" if s >= 3 and s < 10 else "", 3, Vector2(0, -80))
	await steps(200)
	check(room.combat.enemies[0].is_gone, "one marked to return is gone for a while")
	await steps(80)
	check(not room.combat.enemies[0].is_gone, "one marked to return comes back")
	room.free()


func _test_whole_room() -> void:
	for setup: String in ["Default", "Blazing"]:
		var room: MovementRoom = load("res://scenes/combat_room.tscn").instantiate()
		room.load_saved_settings = false
		root.add_child(room)
		room.player.tuning.apply_dict(TuningStore.PRESETS[setup])
		var bot := Bot.new()
		bot.room = room
		room.player.controls = bot
		var log: Array[String] = []
		var backs := [0]
		room.player.respawned.connect(func() -> void:
			backs[0] += 1
			log.append("BACK"))
		room.player.was_hurt.connect(func(e: StringName) -> void: log.append("hurt %s %.0f" % [e, room.player.global_position.x]))
		var time := 0
		while time < 60 * 90 and room.player.global_position.x < 4750.0 and backs[0] < 6:
			await physics_frame
			time += 1
		print("      ", ", ".join(log))
		check(room.player.global_position.x >= 4750.0, "%s setup: a bot finishes the room (%.1f s, x %.0f, sent back %d times)" % [setup, time / 60.0, room.player.global_position.x, backs[0]])
		room.free()
