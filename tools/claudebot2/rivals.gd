extends SceneTree
## Makes the runs of the bot rivals: times that new players can beat, so there is always someone just ahead.
## It starts from Claude's runs and adds the stops a less practiced player makes, steers back onto the path, and keeps
## every run that still finishes. Each rival gets the one nearest to the time that fits their skill.
##   LEVELS=magma SECONDS=45 godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/rivals.gd
## Runs go to builds/claudebot2/rivals/<rival>/<level>.json. tools/pack_rivals.gd puts them in the game.

const FOLDER := "res://builds/claudebot2/rivals"
## How many times Claude's own time, which is an average player's without a mistake. The whole game comes to 20 to 40 minutes,
## like people who have not put many hours in.
const SKILL := {"near_miss": 1.18, "flow_chaser": 1.27, "hot_streak": 1.38, "snap_freeze": 1.5, "second_wind": 1.66, "lukewarm": 1.85, "slow_thaw": 2.05, "cold_feet": 2.3}
const CLOSE := 0.03
## Where the bot never stops thinking when it pauses.
const STUCK := ["targets_all"]
const TAPES := ["best", "best_own", "best_before_1229", "finished", "tapes", "tapes_own", "try_25", "try_45", "try_90", "try_120"]

var rooms: RunRoom
var tracer: Tracer
var pool: Array[Dictionary] = []
## True on a level that a restart does not put back exactly, so a run only repeats when it is opened again.
var is_fresh := false


## The usual bot, stopping now and then to think.
class Unsure:
	extends PlayerControls
	var bot: LevelBot
	var chance := 0.0
	var longest := 30
	var _left := 0

	func poll() -> void:
		if not is_instance_valid(bot.room):
			return
		var body := bot.room.player
		if _left <= 0 and body.is_on_floor() and body.ride == null and randf() < chance and not (bot.keys.contains("j") or bot.keys.contains("k")):
			_left = randi_range(8, longest)
		_left -= 1
		if _left > 0 and body.is_on_floor():
			for what in ["up", "down", "jump_held", "dash_held", "rebound_held", "attack_held", "turbo_held"]:
				set(what, false)
			move = 0.0
			return
		bot.poll()
		for what in ["move", "up", "down", "jump_held", "dash_held", "rebound_held", "attack_held", "turbo_held"]:
			set(what, bot.get(what))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	rooms = RunRoom.new(self)
	var most := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 45.0
	for id in OS.get_environment("LEVELS").split(",", false):
		seed(hash(id))
		var info := RunRoom.find(id)
		rooms.info = info
		pool = []
		var usual := Records.run_of("claude", info).ticks
		var least := roundi(usual * 1.02)
		var goals := {}
		for who: String in SKILL:
			var skill: float = SKILL[who]
			# Everyone has levels they are good at, and levels they are not.
			var goal := usual * (1.0 + (skill - 1.0) * randf_range(0.6, 1.4))
			goals[who] = maxi(roundi(goal), least + 9 * goals.size())
		# Every finished run there is, to add stops to. Nobody is given one faster than `least`.
		is_fresh = true
		for folder in TAPES:
			var file := "res://builds/claudebot2/%s/%s.txt" % [folder, id]
			if FileAccess.file_exists(file):
				_keep(await rooms.play(Tape.unpack(FileAccess.get_file_as_string(file)), 0, Callable(), Callable(), true))
		if pool.is_empty():
			rooms.open(info)
		else:
			# Opening a level each time is slower, so only where a restart does not put everything back.
			var again := await rooms.play(pool[0].keys)
			is_fresh = not again.done or again.ticks != pool[0].ticks
		await _ask_bot(id, 0.0, 30)
		var began := Time.get_ticks_msec()
		var tries := 0
		while not pool.is_empty() and (Time.get_ticks_msec() - began) / 1000.0 < most:
			var open := goals.keys().filter(func(who: String) -> bool: return absf(_nearest(goals[who], least).ticks - goals[who]) > goals[who] * CLOSE)
			if open.is_empty():
				break
			tries += 1
			var goal: int = goals[open.pick_random()]
			var under := pool.filter(func(run: Dictionary) -> bool: return run.ticks <= goal)
			if under.is_empty():
				under = pool.duplicate()
			if id not in STUCK and (goal > usual and randf() < 0.3 or info.get("focus") == "boss" and randf() < 0.5):
				await _ask_bot(id, randf_range(0.004, 0.05), randi_range(20, 110))
				continue
			under.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ticks > b.ticks)
			await _stop(under[mini(int(absf(randfn(0.0, 4.0))), under.size() - 1)], goal)
		var given := _give(goals, least)
		var line: Array[String] = []
		for i in given.size():
			var who: String = SKILL.keys()[i]
			DirAccess.make_dir_recursive_absolute("%s/%s" % [FOLDER, who])
			FileAccess.open("%s/%s/%s.json" % [FOLDER, who, id], FileAccess.WRITE).store_string(JSON.stringify(given[i].run.to_dict()))
			line.append("%.1f/%.1f" % [given[i].ticks / 60.0, goals[who] / 60.0])
		print("%s: least %.2f, claude %.2f | %s | %d tries, %d runs, %.0f s" % [id, least / 60.0, usual / 60.0, " ".join(line), tries, pool.size(), (Time.get_ticks_msec() - began) / 1000.0])
	RunRoom.clean_scratch()
	quit()


## One run for each rival, the better rival always with the faster one. Nobody is faster than Claude, and
## nobody shares a run unless there are too few.
func _give(goals: Dictionary, least: int) -> Array:
	var left := pool.filter(func(run: Dictionary) -> bool: return run.ticks >= least)
	var spare := left.duplicate()
	var given := []
	for who: String in SKILL:
		if spare.is_empty():
			break
		if left.is_empty():
			left = spare.duplicate()
		var nearest: Dictionary = left[0]
		for run: Dictionary in left:
			if absi(run.ticks - goals[who]) < absi(nearest.ticks - goals[who]):
				nearest = run
		left.erase(nearest)
		given.append(nearest)
	given.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return one.ticks < two.ticks)
	return given


func _nearest(goal: int, least: int) -> Dictionary:
	var found: Dictionary = pool[0]
	for run in pool:
		if (run.ticks >= least) == (found.ticks >= least) and absi(run.ticks - goal) < absi(found.ticks - goal) or run.ticks >= least and found.ticks < least:
			found = run
	return found


func _keep(result: Dictionary) -> void:
	if not result.done:
		return
	var run: GhostRun = rooms.room.trial.run
	run.ticks = result.ticks
	run.stamp = Records.stamp_of(rooms.info)
	if pool.any(func(one: Dictionary) -> bool: return one.ticks == run.ticks):
		return
	pool.append({"ticks": result.ticks, "run": run, "keys": rooms.tape.keys.slice(0, result.ticks)})


func _ask_bot(id: String, chance: float, longest: int) -> void:
	var made: Array[LevelBot] = []
	_keep(await rooms.play(PackedInt32Array(), 6000, func(step: int) -> bool: return made[0].has_given_up or step > 5 * Records.run_of("claude", rooms.info).ticks, func(room: MovementRoom) -> PlayerControls:
		var unsure := Unsure.new()
		unsure.bot = LevelBot.new(room)
		unsure.chance = chance
		unsure.longest = longest
		made.append(unsure.bot)
		unsure.bot.play(id)
		return unsure, is_fresh))
	# Otherwise it goes on thinking behind the next try.
	made[0].has_given_up = true


## Plays a run again with one more stop, somewhere he stands on the ground.
func _stop(base: Dictionary, goal: int) -> void:
	var run: GhostRun = base.run
	var spots := range(4, base.ticks - 20).filter(func(at: int) -> bool: return GhostRun.pose_of(run.look_at(at)) in [&"idle", &"run"])
	if spots.is_empty():
		return
	# Now and then he takes a good look at the level before he goes.
	var is_looking := randf() < 0.2
	var from: int = spots[randi_range(0, mini(5, spots.size() - 1))] if is_looking else spots.pick_random()
	var many := mini(randi_range(6, 200 if is_looking else 130), maxi(goal - base.ticks, 6))
	var forced := {}
	for i in many:
		forced[from + i] = 0
	var guide: PackedInt32Array = base.keys
	_keep(await rooms.play(PackedInt32Array(), base.ticks + many + 240, func(step: int) -> bool:
		if step == from + many:
			tracer.skip_to(-many)
		return step > from + many and tracer.off > 110.0,
		func(room: MovementRoom) -> PlayerControls:
			tracer = Tracer.new(run, room.player, guide.slice(0, from), forced)
			tracer.guide = guide
			return tracer, is_fresh))
