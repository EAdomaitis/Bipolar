extends SceneTree
## One small check for each trap, puzzle piece and enemy a level can use.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_pieces.gd

class Plan extends PlayerControls:
	## Held actions as letters: l r directions, j jump, s dash, a attack.
	var held := ""
	var _before := ""

	func poll() -> void:
		move = float(held.contains("r")) - float(held.contains("l"))
		jump_held = held.contains("j")
		jump_pressed = jump_held and not _before.contains("j")
		dash_held = held.contains("s")
		dash_pressed = dash_held and not _before.contains("s")
		attack_held = held.contains("a")
		attack_pressed = attack_held and not _before.contains("a")
		_before = held

const FLOOR := [-1000, 0, 2000, 60]
const COLD := 2
const FLOW := 3
const HOT := 4

var _checks := 0
var _failures := 0
var room: MovementRoom
var player: Player
var keys: Plan


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func hold(what: String, count: int) -> void:
	keys.held = what
	await steps(count)
	keys.held = ""


## Waits for something, and says whether it came.
func soon(what: Callable, most := 240) -> bool:
	for i in most:
		if what.call():
			return true
		await physics_frame
	return false


func tap_fire(count := 1) -> void:
	for i in count:
		await hold("a", 3)
		await steps(12)


func open(data: Dictionary, step := FLOW, at := Vector2.ZERO) -> void:
	if room != null:
		room.free()
	data.merge({"spawn": [at.x, at.y], "bounds": [-1000, -900, 2000, 1200], "solids": [FLOOR]})
	var path := "user://test_pieces_%d.json" % OS.get_process_id()
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data))
	Game.level = {}
	room = load(Game.LEVEL_SCENE).instantiate()
	room.level_path = path
	room.load_saved_settings = false
	root.add_child(room)
	DirAccess.remove_absolute(path)
	player = room.player
	keys = Plan.new()
	player.controls = keys
	await steps(3)
	player.temperature.set_step(step)


func piece(i := 0) -> Piece:
	return room.pieces.pieces[i]


func enemy(i := 0) -> Enemy:
	return room.combat.enemies[i]


func _run() -> void:
	Records.folder = "user://test_pieces_runs_%d" % OS.get_process_id()
	var level := LevelData.from_dict({"spawn": [0, 0], "bounds": [0, 0, 9, 9], "pieces": [{"kind": "lava", "box": [0, 0, 9, 9]}, {"kind": "res://x.gd"}, 7]})
	check(level.pieces.size() == 1, "unknown pieces in a level file are skipped")
	await _test_jungle()
	await _test_switches()
	await _test_bullseye()
	await _test_breaking()
	await _test_smooth()
	await _test_ramps()
	await _test_checkpoints()
	await _test_doors()
	await _test_portals()
	await _test_fire()
	await _test_ice()
	await _test_foes()
	room.free()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_jungle() -> void:
	var gap := {"solids": [[-400, 0, 500, 60], [300, 0, 500, 60]], "pieces": [{"kind": "vine", "box": [98, 0, 204], "link": "a"}]}
	await open(gap.duplicate(true))
	await hold("r", 60)
	check(player.is_on_floor() and player.global_position.x > 110.0 and not piece().is_gone, "a vine bridge holds him in Flow State")
	await open(gap.duplicate(true), HOT)
	await hold("rs", 60)
	check(await soon(func() -> bool: return piece().is_gone), "sprinting over it in Fire State burns it")
	room.restart()
	await steps(2)
	check(not piece().is_gone, "and starting again brings it back")

	var fuse := {"pieces": [{"kind": "fuse", "path": [60, -20, 460, -20], "time": 1.5, "link": "b", "starts": -50}, {"kind": "vine", "box": [600, 0, 80], "link": "b"}]}
	await open(fuse.duplicate(true))
	check(await soon(func() -> bool: return piece(1).is_gone, 200), "a fuse burns down and takes its bridge")
	await open(fuse.duplicate(true), COLD)
	for i in 5:
		await tap_fire()
	await steps(120)
	check(piece().is_out and not piece(1).is_gone, "ice puts it out, and the bridge stays")

	var fall := {"pieces": [{"kind": "waterfall", "box": [150, -200, 24, 200], "stays": 2}]}
	await open(fall.duplicate(true))
	await tap_fire(3)
	check(not piece().is_frozen(), "Flow shots do not freeze a waterfall")
	await open(fall.duplicate(true), COLD)
	await tap_fire(3)
	check(await soon(piece().is_frozen), "ice shots do")
	await hold("r", 60)
	check(player.global_position.x < 150.0, "and then it is a wall")
	check(await soon(func() -> bool: return not piece().is_frozen()), "until it thaws")


func _test_switches() -> void:
	var gate := {"pieces": [{"kind": "switch", "at": [200, -20], "link": "g", "stays": 1.0, "needs": "ice"}, {"kind": "gate", "box": [-60, -100, 16, 100], "link": "g"}]}
	await open(gate.duplicate(true))
	await tap_fire(2)
	await steps(40)
	check(not piece().is_on and not piece(1).is_open, "a star that wants ice ignores Flow shots")
	player.temperature.set_step(COLD)
	await tap_fire()
	check(await soon(func() -> bool: return piece(1).is_open, 60), "an ice shot opens its gate")
	check(await soon(func() -> bool: return not piece(1).is_open, 120), "and it shuts again when the time is up")
	await open({"pieces": [{"kind": "mirror", "at": [150, -20], "lean": "/"}, {"kind": "switch", "at": [150, -200], "link": "m"}]})
	await tap_fire(2)
	check(await soon(func() -> bool: return piece(1).is_on, 60), "a mirror turns a shot up into a star")
	await open({"enemies": [{"kind": "drone", "at": [200, -32], "roam": 1}], "pieces": [{"kind": "gate", "box": [-60, -100, 16, 100], "guards": [0]}]})
	await steps(5)
	check(not piece().is_open, "a guarded gate is shut")
	room.combat.remove(enemy())
	check(await soon(func() -> bool: return piece().is_open, 10), "until its guards are gone")
	await _test_guards_stay_beaten()


## Falling never undoes a gate he has opened. Restarting the level does.
func _test_guards_stay_beaten() -> void:
	var gate := {"kind": "gate", "box": [-60, -100, 16, 100], "guards": [0, 1]}
	await open({"enemies": [{"kind": "drone", "at": [400, -32], "roam": 1}, {"kind": "drone", "at": [500, -32], "roam": 1}, {"kind": "drone", "at": [600, -32], "roam": 1},
			{"kind": "drone", "at": [700, -32], "roam": 1, "returns": true}], "pieces": [gate]})
	room.combat.remove(enemy(0))
	room.combat.remove(enemy(2))
	room._send_back()
	await steps(5)
	check(enemy(0).is_gone and not enemy(1).is_gone and not piece().is_open, "after a fall, a beaten guard stays beaten and the gate waits for the other")
	check(not enemy(2).is_gone, "an enemy that guards nothing is back")
	room.combat.remove(enemy(1))
	await steps(5)
	room._send_back()
	check(piece().is_open, "an opened gate stays open after a fall")
	await steps(240)
	check(piece().is_open and enemy(0).is_gone and enemy(1).is_gone, "and stays open")
	room.restart()
	await steps(5)
	check(not piece().is_open and not enemy(0).is_gone and not enemy(1).is_gone, "restarting the level brings the guards and the gate back")
	room.combat.remove(enemy(3))
	await steps(170)
	check(enemy(3).is_gone, "an enemy needed for a crossing is away for a moment")
	check(await soon(func() -> bool: return not enemy(3).is_gone, 20), "and back after three seconds")
	await open({"enemies": [{"kind": "twin", "at": [400, -60], "link": "t"}, {"kind": "twin", "at": [500, -60], "link": "t"}], "pieces": [gate]})
	room.combat.remove(enemy(0))
	room._send_back()
	await steps(2)
	check(not enemy(0).is_gone, "falling does not beat a twin that was about to come back")
	await open({"enemies": [{"kind": "minotaur", "at": [500, 0], "arena": [200, -300, 600, 300]}], "pieces": [{"kind": "gate", "box": [900, -100, 16, 100], "boss": 0, "exit": true}]})
	check(not piece().is_open, "a boss keeps the way out shut")
	room.combat.remove(enemy())
	room._send_back()
	await steps(5)
	check(enemy().is_gone and piece().is_open, "a beaten boss stays beaten after a fall")


func _test_bullseye() -> void:
	await open({"enemies": [{"kind": "warden", "at": [348, -66]}, {"kind": "warden", "at": [480, -200]}], "pieces": [{"kind": "bullseye", "at": [228, -200]}]})
	room.combat._add(CombatField.Kind.SHARD, KelvinState.ICE, Vector2(100, -200), Vector2.RIGHT)
	check(await soon(func() -> bool: return enemy().frozen > 0.0, 90), "an ice charge bursts on a target, and a piece flies down to the right")
	check(room.combat.enemies[1].frozen == 0.0, "nothing goes straight through it")


func _test_smooth() -> void:
	await open({})
	var bot := LevelBot.new(room)
	room.player.controls = bot
	bot.keys = "rs"
	Smooth.is_on = true
	var is_between := true
	for i in 40:
		var was := room.player.global_position
		await steps(1)
		var now := room.player.global_position
		var shown := room.player.shown_at()
		is_between = is_between and shown.x >= was.x - 0.01 and shown.x <= now.x + 0.01
	check(is_between, "on a fast screen he is drawn between his last step and this one")
	room.player.global_position += Vector2(300, 0)
	check(room.player.shown_at() == room.player.global_position, "a jump to somewhere else is not drawn as movement")
	Smooth.is_on = false
	check(room.player.shown_at() == room.player.global_position, "on a 60 Hz screen he is drawn where he is")


func _test_ramps() -> void:
	for way: Array in [["r", "/", 100.0, 200.0], ["l", "\\", 300.0, 200.0], ["rs", "/", 60.0, 200.0]]:
		await open({"pieces": [{"kind": "mirror", "at": [way[3], -20], "lean": way[1]}]})
		var bot := LevelBot.new(room)
		room.player.controls = bot
		room.player.respawn(Vector2(way[2], 0))
		bot.keys = way[0]
		var top := 0.0
		var sign := 1.0 if way[0].begins_with("r") else -1.0
		var count := 0
		var walls := 0
		while (room.player.global_position.x - way[3]) * sign < 60.0 and count < 200:
			count += 1
			await steps(1)
			top = minf(top, room.player.global_position.y)
			walls += int(room.player.is_wall_sliding)
		check(top < -36.0 and top > -46.0 and count < 200 and walls == 0, "he runs up a mirror and off its back ('%s', top %.0f, %d steps)" % [way[0], top, count])


func _test_checkpoints() -> void:
	await open({"checkpoints": [[200, 0], [340, 0]]})
	var spinners := room.spinners
	check(spinners.posts.size() == 2 and not spinners.posts[0].is_lit, "a checkpoint waits dark")
	var rang := [0]
	spinners.passed.connect(func(_at: Vector2) -> void: rang[0] += 1)
	var spins := []
	for speed: float in [2.0, 8.0]:
		spinners.start_over()
		room.player.is_puppet = true
		room.player.global_position = Vector2(170, -60)
		await steps(3)
		while room.player.global_position.x < 215.0:
			room.player.global_position.x += speed
			await steps(1)
		await steps(1)
		spins.append(absf(spinners.posts[0].spin))
	check(rang[0] == 2 and spinners.posts[0].is_lit and spinners.current == 0, "flying past above it sets it off")
	check(spins[1] > spins[0] * 1.5, "and the faster he is, the faster it spins (%s)" % [spins])
	check(room._respawn_at == Vector2(200, 0), "and he comes back there")
	await steps(420)
	check(absf(wrapf(spinners.posts[0].angle, -PI * 0.5, PI * 0.5)) < 0.05, "it settles level")
	var odd: Array[String] = []
	for file in DirAccess.get_files_at("res://data/levels"):
		var level := LevelData.load_file("res://data/levels/" + file)
		for at in level.checkpoints:
			if not level.can_stand(at):
				odd.append("%s %s" % [file, at])
	check(odd.is_empty(), "every checkpoint in the game has ground under it %s" % [odd])
	var drop := LevelData.from_dict({"spawn": [0, 0], "bounds": [-500, -500, 900, 500], "solids": [[-400, 0, 500, 60]], "checkpoints": [[140, 0]]})
	check(drop.can_stand(drop.footing(drop.checkpoints[0])), "one a player put over a drop moves to the ground beside it")


func _test_doors() -> void:
	await open({"enemies": [{"kind": "drone", "at": [200, -32], "roam": 1}, {"kind": "hopper", "at": [260, -16], "roam": 1}], "pieces": [
		{"kind": "switch", "at": [150, -200], "link": "d"}, {"kind": "switch", "at": [250, -200], "link": "d", "needs": "ice"},
		{"kind": "gate", "box": [-60, -100, 16, 100], "link": "d"}, {"kind": "gate", "box": [-100, -100, 16, 100], "guards": [0, 1]}]})
	await steps(3)
	check(piece(2)._keys.size() == 2 and piece(2)._slots(2, 11.0).size() == 2, "a yellow door has a slot for each switch")
	check(piece(3)._guarding().size() == 2, "a red door has one for each enemy")
	room.combat._add(CombatField.Kind.PELLET, KelvinState.FLOW, Vector2(110, -200), Vector2.RIGHT)
	await steps(40)
	check(piece(2)._filled[0] == 1.0 and piece(2)._filled[1] == 0.0 and not piece(2).is_open, "hitting one switch fills one slot")


func _test_breaking() -> void:
	var line := [100, 160, 220].map(func(x: int) -> Dictionary: return {"kind": "bullseye", "at": [x, -200], "breaks": true})
	await open({"pieces": line})
	room.combat._add(CombatField.Kind.PELLET, KelvinState.FLOW, Vector2(40, -200), Vector2.RIGHT)
	await steps(40)
	check(room.pieces.targets_left() == 2, "a small shot breaks one target")
	room.combat._add(CombatField.Kind.BOLT, KelvinState.FLOW, Vector2(40, -200), Vector2.RIGHT)
	await steps(40)
	check(room.pieces.targets_left() == 0, "a Flow charge goes through all of them")
	await open({"pieces": [{"kind": "bullseye", "at": [160, -200]}, {"kind": "bullseye", "at": [220, -140], "breaks": true, "needs": "ice"}, {"kind": "bullseye", "at": [260, -100], "breaks": true}]})
	room.combat._add(CombatField.Kind.PELLET, KelvinState.FLOW, Vector2(180, -140), Vector2.RIGHT)
	await steps(20)
	check(room.pieces.targets_left() == 2, "a blue one shrugs off Flow")
	room.combat._add(CombatField.Kind.SHARD, KelvinState.ICE, Vector2(60, -200), Vector2.RIGHT)
	await steps(50)
	check(room.pieces.targets_left() == 0 and piece(0).is_broken == false, "a piece of ice breaks every one on its slant, and the plain target stays")
	await open({"pieces": [{"kind": "bullseye", "at": [90, -20], "breaks": true, "needs": "fire"}]}, HOT)
	room.combat._release(KelvinState.FIRE)
	await steps(40)
	check(room.pieces.targets_left() == 0, "his flame breaks an orange one")


func _test_portals() -> void:
	var pair := {"kind": "portal", "a": [200, -31], "a_way": "left", "b": [600, -31], "b_way": "right"}
	await open({"pieces": [pair]})
	await hold("r", 90)
	check(player.global_position.x > 600.0, "a portal carries him to its other end")
	# Shots end where the screen does, so this pair is close together.
	await open({"pieces": [{"kind": "portal", "a": [120, -31], "a_way": "left", "b": [200, -31], "b_way": "right"}, {"kind": "switch", "at": [260, -20], "link": "p"}]})
	await tap_fire(2)
	check(await soon(func() -> bool: return piece(1).is_on, 90), "and his shots")
	await open({"pieces": [pair]})
	var threat := room.combat.threats.throw(Vector2(150, -30), Vector2(200, 0))
	check(await soon(func() -> bool: return threat.position.x > 600.0, 60), "and theirs")
	# Two that face each other: a shot goes round once and is gone, so it never uses up the shots he may have out.
	await open({"pieces": [{"kind": "portal", "a": [-100, -31], "a_way": "right", "b": [100, -31], "b_way": "left"}]})
	await tap_fire(3)
	threat = room.combat.threats.throw(Vector2(50, -54), Vector2(200, 0))
	check(await soon(func() -> bool: return room.combat.shots.is_empty() and threat.is_over, 150), "two facing portals never keep shots flying")
	var fired := [0]
	player.attack.fired.connect(func() -> void: fired[0] += 1)
	await tap_fire(1)
	check(fired[0] == 1, "so he can always fire again")
	await open({"theme": "astral_ruins", "pieces": [{"kind": "void", "box": [-100, -20, 200, 60]}]})
	check(await soon(func() -> bool: return room.meter != null and room.meter.word == "LOST IN THE STARS"), "star mist does not say he overheated")
	pair = pair.duplicate()
	pair.small = true
	await open({"pieces": [pair]})
	await hold("r", 90)
	check(player.global_position.x < 600.0, "a small one only lets shots through")
	await open({"solids": [[-1000, 0, 1150, 60], [150, 200, 100, 60], [250, 0, 750, 60]], "pieces": [{"kind": "portal", "a": [200, 193], "a_way": "up", "b": [400, -31], "b_way": "right"}]}, FLOW, Vector2(200, -100))
	check(await soon(func() -> bool: return player.global_position.x > 400.0), "falling into the floor")
	check(player.velocity.x > 400.0, "throws him out of the wall as fast as he fell (%.0f)" % player.velocity.x)


func _test_fire() -> void:
	var hot := {"pieces": [{"kind": "hot", "box": [0, 0, 600], "height": 300}]}
	var heights := {}
	for step: int in [FLOW, HOT]:
		await open(hot.duplicate(true), step)
		await hold("rs", 50)
		keys.held = "rsj"
		var top := 0.0
		for i in 60:
			await physics_frame
			top = minf(top, player.global_position.y)
		heights[step] = -top
	check(heights[FLOW] < 120.0 and heights[HOT] > 270.0, "a hot floor blasts him up in Fire State only (%.0f and %.0f)" % [heights[FLOW], heights[HOT]])
	check(player.temperature.state() == KelvinState.FLOW, "and brings him back to Flow State")

	var tops := {}
	for step: int in [COLD, FLOW, HOT]:
		await open({"pieces": [{"kind": "steam", "at": [0, 0], "reach": 250}]}, step)
		await steps(25)
		tops[step] = -player.global_position.y
	check(tops[COLD] > 20.0 and tops[COLD] < tops[FLOW] and tops[FLOW] < tops[HOT], "steam lifts him, faster the hotter he is (%.0f, %.0f, %.0f)" % [tops[COLD], tops[FLOW], tops[HOT]])
	await steps(200)
	check(player.global_position.y > -270.0, "and lets go at its top")

	await open({"solids": [[-400, 0, 500, 60]], "pieces": [{"kind": "lava", "box": [100, 10, 400, 100]}]})
	await hold("r", 60)
	check(await soon(func() -> bool: return player.is_out, 60), "lava ends it")
	await open({"solids": [[-400, 0, 800, 60], [-60, -300, 120, 20]], "pieces": [{"kind": "lava", "box": [-400, 100, 800, 400], "rise": 100, "starts": -200, "top": -150}]})
	await steps(60)
	check(piece().surface() == 100.0, "rising lava waits for him to climb")
	player.global_position = Vector2(0, -300)
	await steps(200)
	check(piece().surface() == -150.0, "then rises, and stops at its top (%.0f)" % piece().surface())


func _test_ice() -> void:
	await open({"solids": [[-400, 0, 400, 60], [100, 0, 400, 60]], "pieces": [{"kind": "crack", "box": [0, 0, 100, 16], "hold": 0.3}]}, FLOW, Vector2(50, 0))
	check(player.is_on_floor(), "cracked ice holds for a moment")
	check(await soon(func() -> bool: return player.global_position.y > 30.0, 60), "then lets him fall")
	await open({"pieces": [{"kind": "icicle", "at": [0, -200]}]})
	check(await soon(func() -> bool: return player.temperature.step == COLD, 90), "an icicle falls on whoever stands under it")
	await open({"pieces": [{"kind": "lantern", "at": [60, -34], "every": 1}]}, COLD)
	await hold("r", 20)
	check(player.temperature.step > COLD, "a lantern warms him")
	await open({"pieces": [{"kind": "lantern", "at": [0, -300], "every": 1, "full": true}]}, COLD, Vector2(-54, -284))
	player.temperature.set_step(COLD)
	player.global_position = Vector2(-54, -284)
	piece().start_over()
	check(await soon(func() -> bool: return player.temperature.state() == KelvinState.FIRE, 4), "a chandelier's outer bowls light him too")
	await open({"solids": [[-400, 0, 400, 60], [100, 0, 400, 60]], "pieces": [{"kind": "crack", "box": [0, 0, 100, 16], "hold": 0.3}]}, FLOW, Vector2(50, 0))
	var broken := [0]
	room.pieces.broke.connect(func(_at: Vector2) -> void: broken[0] = room.pieces.ice._pieces.size())
	await steps(40)
	check(broken[0] >= 10, "cracked ice breaks into real pieces (%d)" % broken[0])
	await open({"solids": [[-400, 0, 400, 60], [100, 0, 400, 60]], "pieces": [{"kind": "crack", "box": [0, 0, 100, 16], "hold": 3}]}, HOT, Vector2(50, 0))
	player.temperature.element = KelvinState.FIRE
	check(await soon(func() -> bool: return player.global_position.y > 30.0, 30), "fire melts thin ice at once")


func _test_foes() -> void:
	var heights := {"hopper": -16, "lancer": -34, "puppet": -150, "bat": -132, "crab": -20, "turret": -34}
	for kind: String in heights:
		await open({"enemies": [{"kind": kind, "at": [230, heights[kind]], "roam": 60}]})
		var start := player.temperature.step
		var was_hurt := [false]
		player.was_hurt.connect(func(_e: StringName) -> void: was_hurt[0] = true)
		# Those two never leave their own stretch of ground.
		player.global_position.x = 190.0 if kind in ["hopper", "crab"] else 130.0
		check(await soon(func() -> bool: return was_hurt[0], 720), "a %s hurts someone who stands still" % kind)
		check(absi(player.temperature.step - start) <= 1, "by one step at most")

	var pair := {"enemies": [{"kind": "twin", "at": [300, -34], "roam": 1, "link": "t"}, {"kind": "twin", "at": [420, -34], "roam": 1, "link": "t"}]}
	await open(pair.duplicate(true))
	room.combat.remove(enemy())
	check(await soon(func() -> bool: return not enemy().is_gone, 600), "a twin comes back while the other lives")
	room.combat.remove(enemy())
	room.combat.remove(enemy(1))
	await steps(600)
	check(enemy().is_gone and enemy(1).is_gone, "and both stay gone together")

	await open({"enemies": [{"kind": "snail", "at": [150, -24], "roam": 1}]})
	await tap_fire(3)
	check(enemy().open <= 0.0, "Flow shots leave a pod shut")
	player.temperature.set_step(HOT)
	await tap_fire(2)
	check(await soon(func() -> bool: return enemy().open > 0.0, 60), "fire opens it")
	player.global_position = enemy().position + Vector2(0, -30)
	player.velocity = Vector2.ZERO
	await steps(12)
	check(player.velocity.y < -300.0 and not enemy().is_gone, "and it throws him up")
	room.combat.freeze(enemy())
	player.global_position = Vector2(0, 0)
	player.velocity = Vector2.ZERO
	player.temperature.set_step(HOT)
	await steps(4)
	await tap_fire(2)
	check(await soon(func() -> bool: return enemy().open > 0.0 and enemy().frozen <= 0.0, 60), "fire thaws a frozen pod")

	await open({"enemies": [{"kind": "puppet", "at": [200, -60], "roam": 1, "link": "v"}], "pieces": [{"kind": "vine", "box": [500, 0, 80], "link": "v"}]}, HOT)
	for i in 8:
		await tap_fire()
	check(await soon(func() -> bool: return piece().is_gone, 120) and enemy().is_gone, "burning a puppet burns what hangs on its string")
