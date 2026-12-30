extends SceneTree
## For bosses. Follows a recorded run as far as it can, and from some moment in the fight lets the usual bot finish the boss
## and leave. A fight never repeats exactly, so following alone ends beside a boss with a little health left.
## It tries many moments and small changes, and keeps the quickest run that finishes. Then improve.gd polishes it.
##   LEVELS=frost_minotaur SECONDS=50 SEED=1 godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/finish.gd
## FROM=best starts from the best tape so far in place of the recording by WHO.

const LOST := 90.0
const FOLDER := "res://builds/claudebot2/finished"

var rooms: RunRoom
var controls: Handoff
var run: GhostRun


## The follower first, then the bot.
class Handoff:
	extends PlayerControls
	var tracer: Tracer
	var bot: LevelBot
	var tail: Array
	var at := 0
	var step := 0
	var turbo := false

	func poll() -> void:
		if step == at:
			bot.follow(tail)
		var from: PlayerControls = tracer if step < at else bot
		from.poll()
		for what in ["move", "up", "down", "jump_held", "dash_held", "rebound_held", "attack_held", "turbo_held"]:
			set(what, from.get(what))
		if turbo and step < at and not attack_held:
			turbo_held = true
		step += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	rooms = RunRoom.new(self)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var who := OS.get_environment("WHO") if OS.has_environment("WHO") else "spankymccracken"
	var most := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 50.0
	seed(hash(OS.get_environment("SEED")) + OS.get_process_id())
	for id in OS.get_environment("LEVELS").split(",", false):
		rooms.open(RunRoom.find(id))
		var guide := PackedInt32Array()
		if OS.get_environment("FROM") != "":
			guide = Tape.unpack(FileAccess.get_file_as_string("res://builds/claudebot2/%s/%s.txt" % [OS.get_environment("FROM"), id]))
			await rooms.play(guide)
			run = rooms.room.trial.run
		else:
			run = GhostRun.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/records/%s/%s.json" % [who, id])))
		var steps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/routes/%s.json" % id))
		var fights := range(steps.size()).filter(func(i: int) -> bool: return steps[i][0] in ["fight", "clear"])
		var tail: Array = steps.slice(fights[-1])
		var kills: Array = run.events.filter(func(e: Array) -> bool: return e[1] == "kill").map(func(e: Array) -> int: return e[0])
		var killed: int = kills[-1]
		# The fight starts with the first shot of the last long stretch of them, or at least a while before it ends.
		var began := Time.get_ticks_msec()
		var base := {"keys": PackedInt32Array(), "good": 0}
		var best := 0
		var tries := 0
		var ends := 0
		while (Time.get_ticks_msec() - began) / 1000.0 < most:
			tries += 1
			var settled := PackedInt32Array()
			var extra := {}
			var at := 99999
			var good: int = base.good
			if good > 0:
				var from := maxi(good - randi_range(1, 14 + mini(tries / 3, 120)), 0) if randf() < 0.6 else randi_range(0, good)
				settled = base.keys.slice(0, from + 1)
				var odd: int = _odd(base.keys[mini(from, base.keys.size() - 1)])
				for i in randi_range(0, 9):
					extra[from + i] = odd
				# Handing over early only makes the bot's own slow fight.
				if good > killed * 0.45 and randf() < 0.65:
					at = randi_range(mini(killed * 2 / 5, good), good)
			var now := await _try(settled, extra, at, tail, best if best > 0 else run.ticks * 4, guide)
			if now.done and (best == 0 or now.ticks < best):
				best = now.ticks
				ends = at
				_save(id, now.keys.slice(0, now.ticks))
			if at == 99999 and (now.good > base.good or now.done):
				base = now
		print("%s recorded %d, best %d (bot from %d), followed to %d, boss fell at %d, %d tries" % [id, run.ticks, best, ends, base.good, killed, tries])
	RunRoom.clean_scratch()
	quit()


func _save(id: String, keys: PackedInt32Array) -> void:
	var file := "%s/%s.txt" % [FOLDER, id]
	if FileAccess.file_exists(file) and Tape.unpack(FileAccess.get_file_as_string(file)).size() <= keys.size():
		return
	var part := "%s.%d" % [file, OS.get_process_id()]
	var out := FileAccess.open(part, FileAccess.WRITE)
	out.store_string(Tape.pack(keys))
	out.close()
	DirAccess.rename_absolute(part, file)


func _odd(keys: int) -> int:
	match randi_range(0, 6):
		0: return keys ^ Tape.JUMP
		1: return keys ^ Tape.DASH
		2: return keys & ~3 | Tape.L
		3: return keys & ~3 | Tape.R
		4: return keys & ~3
		5: return keys ^ Tape.REBOUND
		_: return [Tape.D | Tape.JUMP, keys ^ Tape.ATTACK, keys | Tape.U].pick_random()


func _try(settled: PackedInt32Array, extra: Dictionary, at: int, tail: Array, most: int, guide: PackedInt32Array) -> Dictionary:
	var state := {"good": 0}
	var turbo := randf() < 0.5
	var result := await rooms.play(PackedInt32Array(), most, func(step: int) -> bool:
		if step >= at:
			return controls.bot.has_given_up
		var tracer := controls.tracer
		if tracer.off < 12.0:
			state.good = step
		return tracer.off > LOST or step - state.good > 90,
		func(room: MovementRoom) -> PlayerControls:
			controls = Handoff.new()
			controls.tracer = Tracer.new(run, room.player, settled, extra)
			controls.tracer.guide = guide
			controls.bot = LevelBot.new(room)
			controls.tail = tail
			controls.at = at
			controls.turbo = turbo
			return controls)
	# Otherwise the old bot goes on thinking behind the next try.
	controls.bot.has_given_up = true
	return {"done": result.done, "ticks": result.ticks, "good": state.good, "keys": rooms.tape.keys.duplicate()}
