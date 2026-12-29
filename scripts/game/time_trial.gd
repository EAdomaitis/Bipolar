class_name TimeTrial
extends Node
## The clock, the finish, recording, and showing someone else's run. The world waits until Kelvin
## first moves, so every run starts the same way. Time is counted in physics steps, never in frames.

signal finished(ticks: int, is_best: bool)

enum Phase { READY, RUNNING, DONE }

const GOAL_REACH := Vector2(22, 44)

var phase := Phase.READY
var ticks := 0
var run := GhostRun.new()
## The run shown alongside, or the one being watched. Null for none.
var rival: GhostRun
var is_watching := false
## Playback speed while watching.
var pace := 1.0
var info := {}
var hud: TrialHud
var goal: GoalGate
## True once this finish was the last one its world needed.
var has_beaten_world := false
var _room: MovementRoom
var _ghost: GhostView
var _watched := 0.0
var _next_event := 0
## What he has kept up since the start, for achievements.
var _is_clean := true
var _is_unhurt := true
var _is_all_flow := true


func setup(room: MovementRoom, level_info: Dictionary, ghost: GhostView) -> void:
	_room = room
	info = level_info
	_ghost = ghost
	rival = Records.run_of(Game.rival, info) if Game.rival != "" else null
	is_watching = Game.is_watching and rival != null
	ghost.setup(rival, is_watching)
	goal = GoalGate.new()
	# A room full of targets ends with the last of them, and needs no gate.
	goal.visible = room.level.goal.is_finite()
	goal.position = room.level.goal if goal.visible else Vector2.ZERO
	room.add_child(goal)
	room.move_child(goal, ghost.get_index())
	hud = TrialHud.new()
	room.add_child(hud)
	hud.setup(self)
	var player := room.player
	player.is_puppet = is_watching
	if is_watching:
		return
	player.jumped.connect(func() -> void: _note("jump"))
	player.wall_jumped.connect(func(_side: int) -> void: _note("jump"))
	player.dashed.connect(func(_way: int) -> void: _note("dash"))
	player.rebounded.connect(func(way: Vector2) -> void: _note("rebound", roundi(rad_to_deg(way.angle()))))
	player.attack.fired.connect(func() -> void: _note("shot"))
	player.attack.charged.connect(func(element: StringName) -> void: _note("charge", KelvinState.ALL.find(element)))
	room.thermal.burned.connect(func(kind: StringName, index: int) -> void: _note(kind, index))
	room.combat.killed.connect(func(enemy: Enemy) -> void: _note("kill", room.combat.enemies.find(enemy)))
	room.pieces.target_broken.connect(func(target: Piece) -> void: _note("target", room.pieces.pieces.find(target)))
	player.respawned.connect(func() -> void:
		if not _room.is_restarting:
			count_fall())
	_count_feats()


func count_fall() -> void:
	if phase == Phase.RUNNING:
		PlayCounts.add(info, "falls")


func _count_feats() -> void:
	var player := _room.player
	player.respawned.connect(func() -> void: _is_clean = false)
	player.was_hurt.connect(func(_element: StringName) -> void: _is_unhurt = false)
	player.temperature.changed.connect(func(step: int, _cause: StringName) -> void: _is_all_flow = _is_all_flow and step == Temperature.START)
	player.rebounded.connect(func(_way: Vector2) -> void: Achievements.add("rebound"))
	player.blasted.connect(func() -> void: Achievements.add("blast"))
	player.slid_off.connect(func(is_perfect: bool) -> void:
		if is_perfect:
			Achievements.add("perfect_slide"))
	player.attack.charged.connect(func(_element: StringName) -> void: Achievements.add("charge"))
	_room.combat.killed.connect(func(_enemy: Enemy) -> void: Achievements.add("kill"))
	_room.pieces.froze.connect(func(_at: Vector2) -> void: Achievements.add("freeze"))
	_room.pieces.went_through.connect(func(_at: Vector2) -> void: Achievements.add("portal"))


func _exit_tree() -> void:
	if not is_watching:
		_count_time()
		Achievements.save()


## Adds this try to the play counts, once.
func _count_time() -> void:
	if phase != Phase.RUNNING or is_watching:
		return
	PlayCounts.add(info, "seconds", int(ticks / GhostRun.TICKS))
	PlayCounts.send(get_tree())


func reset() -> void:
	_count_time()
	phase = Phase.READY
	ticks = 0
	run = GhostRun.new()
	_is_clean = true
	_is_unhurt = true
	_is_all_flow = true
	_watched = 0.0
	_next_event = 0
	goal.is_reached = false
	has_beaten_world = false
	hud.reset()
	_hold_world(true)
	_race_newest()
	_ghost.show_at(0.0)
	if is_watching:
		_begin()


## Racing his own best and beating it makes the new run the one to race from the next try on.
func _race_newest() -> void:
	if is_watching or rival == null:
		return
	var newest := Records.run_of(Game.rival, info)
	if newest != null and newest.ticks < rival.ticks:
		rival = newest
		_ghost.setup(rival, false)


## True while the room should not send Kelvin anywhere: he is done, or this is a recording.
func is_holding() -> bool:
	return is_watching or phase == Phase.DONE


func _hold_world(is_held: bool) -> void:
	for node: Node in [_room.get_node("ReboundField"), _room.combat, _room.climate, _room.vents, _room.pieces]:
		node.set_physics_process(not is_held)


func _begin() -> void:
	phase = Phase.RUNNING
	if not is_watching:
		PlayCounts.add(info, "tries")
	_hold_world(false)


func _note(kind: String, number := 0) -> void:
	# The very first step counts, so its events do too.
	if phase != Phase.DONE:
		run.add_event(ticks, kind, number)


func _physics_process(_delta: float) -> void:
	if phase == Phase.DONE:
		return
	if is_watching:
		_play_back()
		return
	var player := _room.player
	if not player.is_physics_processing():
		return # Waiting for a key from a menu to come up.
	if phase == Phase.READY:
		if not player.controls.is_any():
			return
		_begin()
	if ticks % GhostRun.EVERY == 0:
		var art: KelvinSprites = _room.get_node("KelvinArt")
		run.add(player.global_position, GhostRun.pack_look(art.pose(), player.temperature.state(), player.facing, player.controls.dash_held, player.is_out))
	ticks += 1
	if Speedrun.is_on():
		Speedrun.ticks += 1
	_ghost.show_at(ticks)
	var offset := player.global_position - goal.position
	goal.is_open = _room.combat.is_goal_open() and _room.pieces.targets_left() == 0
	if not goal.visible:
		if goal.is_open and not _room.pieces.targets().is_empty():
			_finish()
		return
	if not player.is_out and goal.is_open and absf(offset.x) < GOAL_REACH.x and absf(offset.y) < GOAL_REACH.y:
		_finish()


func _finish() -> void:
	PlayCounts.add(info, "finishes")
	_count_time()
	phase = Phase.DONE
	goal.is_reached = true
	run.add(_room.player.global_position, run.looks[-1])
	run.ticks = ticks
	_room.player.stop()
	_hold_world(true)
	var world := Game.world(Game.place)
	var was_beaten := Progress.is_beaten(world)
	Progress.finish(info)
	has_beaten_world = not was_beaten and Progress.is_beaten(world)
	# A run that began partway through is only for trying things out.
	var is_best := false if Game.start_at.is_finite() else Records.offer(info, run)
	if Speedrun.is_on():
		is_best = Speedrun.finish_level()
		if Speedrun.is_over():
			Achievements.add("speedrun")
			if Speedrun.world == "":
				Achievements.add("speedrun_game")
	if Game.is_custom(info):
		_is_clean = false
		_is_all_flow = false
		_is_unhurt = false
	# Target rooms are extra, so feats that ask for every level leave them out.
	if world.get("is_extra", false):
		_is_clean = false
		_is_all_flow = false
	if _is_clean:
		Achievements.add_level("clean", info.id)
	if _is_all_flow:
		Achievements.add_level("flow", info.id)
	if _is_unhurt and info.get("focus") == "boss":
		Achievements.add_level("boss_untouched", info.id)
	Achievements.check()
	finished.emit(ticks, is_best)


## Moves Kelvin along the recorded run. The drones and moths see him there and act as they did.
func _play_back() -> void:
	var player := _room.player
	var before := _watched
	_watched = minf(_watched + pace, rival.ticks)
	ticks = int(_watched)
	var at := rival.place_at(_watched)
	var look := rival.look_at(_watched)
	var state := GhostRun.state_of(look)
	player.velocity = (at - rival.place_at(before)) / maxf(_watched - before, 0.001) * GhostRun.TICKS
	player.global_position = at
	player.facing = GhostRun.facing_of(look)
	var art: KelvinSprites = _room.get_node("KelvinArt")
	art.forced_pose = GhostRun.pose_of(look)
	player.is_dashing = art.forced_pose == &"dash"
	player.is_sprinting = GhostRun.is_held(look) and art.forced_pose == &"run"
	if player.temperature.state() != state:
		player.temperature.set_step(KelvinState.step_of(state))
	player.temperature.element = state if GhostRun.is_held(look) else KelvinState.FLOW
	while _next_event < rival.events.size() and rival.events[_next_event][0] <= _watched:
		_replay(rival.events[_next_event])
		_next_event += 1
	_ghost.show_at(_watched)
	if _watched >= rival.ticks:
		phase = Phase.DONE
		player.velocity = Vector2.ZERO
		art.forced_pose = &"idle"
		goal.is_reached = true
		finished.emit(rival.ticks, false)


func _replay(event: Array) -> void:
	var player := _room.player
	var number: int = event[2]
	match event[1]:
		"jump":
			player.jumped.emit()
		"dash":
			player.dashed.emit(player.facing)
		"shot":
			player.attack.fired.emit()
		"charge":
			player.attack.charged.emit(KelvinState.ALL[clampi(number, 0, KelvinState.ALL.size() - 1)])
		"rebound":
			var way := Vector2.from_angle(deg_to_rad(number))
			var target := player.rebound_field.nearest(player.chest(), 120.0)
			if target != null:
				player.rebound_field.launch_from(target, way)
			player.rebounded.emit(way)
		"wall":
			if number >= 0 and number < _room.thermal.walls.size() and not _room.thermal.walls[number].is_gone:
				_room.thermal.burn_wall(number, player.facing)
		"thorn":
			if number >= 0 and number < _room.thermal.thorns.size() and not _room.thermal.thorns[number].is_lit:
				_room.thermal.light(number)
		"target":
			if number >= 0 and number < _room.pieces.pieces.size() and _room.pieces.pieces[number].has_method("shatter"):
				_room.pieces.pieces[number].call("shatter")
		"kill":
			if number >= 0 and number < _room.combat.enemies.size() and not _room.combat.enemies[number].is_gone:
				_room.combat.remove(_room.combat.enemies[number])
