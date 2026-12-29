extends SceneTree
## Turns recorded runs into tapes: the buttons that make the same run in the real game.
##   LEVELS=magma,ember_steam godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/rebuild.gd
## Tapes go to builds/claudebot2/tapes/<level>.txt. SECONDS is how long to try for each level (60).

const LOST := 90.0
const FOLDER := "res://builds/claudebot2/tapes"

var rooms: RunRoom
var tracer: Tracer
var run: GhostRun


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	rooms = RunRoom.new(self)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var who := OS.get_environment("WHO") if OS.has_environment("WHO") else "spankymccracken"
	var most := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 60.0
	for id in OS.get_environment("LEVELS").split(",", false):
		var info := RunRoom.find(id)
		run = GhostRun.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/records/%s/%s.json" % [who, id])))
		if info.is_empty() or run == null:
			print(id, " no level or run")
			continue
		seed(hash(id + OS.get_environment("SEED")))
		rooms.open(info)
		var began := Time.get_ticks_msec()
		var best := await _try(PackedInt32Array(), {})
		var first := best
		var tries := 1
		while not best.done and (Time.get_ticks_msec() - began) / 1000.0 < most:
			# Back a little from where it went wrong, one odd idea, and follow again.
			var back := randi_range(1, 14 + mini(tries / 3, 90))
			var from := maxi(best.good - back, 0)
			var extra := {}
			var odd: int = _odd(best.keys[mini(from, best.keys.size() - 1)])
			for i in randi_range(1, 9):
				extra[from + i] = odd
			var now := await _try(best.keys.slice(0, from + 1), extra)
			tries += 1
			if now.done or now.good > best.good or now.good == best.good and now.sum < best.sum:
				best = now
		if best.done:
			FileAccess.open("%s/%s.txt" % [FOLDER, id], FileAccess.WRITE).store_string(Tape.pack(best.keys))
		print("%s %s recorded %d, tape %d, first try reached %d, %d tries, farthest off %.1f, %.0f s" % [id, "DONE" if best.done else "lost at %d %s" % [best.good, best.why],
				run.ticks, best.ticks, first.good, tries, best.worst, (Time.get_ticks_msec() - began) / 1000.0])
	RunRoom.clean_scratch()
	quit()


func _odd(keys: int) -> int:
	match randi_range(0, 6):
		0: return keys ^ Tape.JUMP
		1: return keys ^ Tape.DASH
		2: return keys & ~3 | Tape.L
		3: return keys & ~3 | Tape.R
		4: return keys & ~3
		5: return keys ^ Tape.REBOUND
		_: return [Tape.D | Tape.JUMP, keys ^ Tape.ATTACK, keys | Tape.U].pick_random()


func _try(settled: PackedInt32Array, extra: Dictionary) -> Dictionary:
	var state := {"good": 0, "sum": 0.0}
	var result := await rooms.play(PackedInt32Array(), run.ticks + 120, func(step: int) -> bool:
		if tracer.off < 12.0:
			state.good = step
		state.sum += tracer.off
		return tracer.off > LOST or step - state.good > 90,
		func(room: MovementRoom) -> PlayerControls:
			tracer = Tracer.new(run, room.player, settled, extra)
			return tracer)
	return {"done": result.done, "ticks": result.ticks, "good": state.good, "sum": state.sum, "worst": tracer.worst,
			"keys": rooms.tape.keys.duplicate(), "why": "fell" if result.fell else "off"}
