extends SceneTree
## Makes a tape faster. It changes a few buttons at a random moment, steers back onto the path of the best run, and keeps
## the change when he gets there sooner and still finishes. Several copies can work on one level: they share the best tape.
##   LEVELS=magma SECONDS=50 SEED=1 godot --headless --fixed-fps 1 --path . --audio-driver Dummy -s tools/claudebot2/improve.gd

## FROM and TO name other folders in builds/claudebot2, for example to see how far it gets from the basic bot alone.
var FROM := "res://builds/claudebot2/" + (OS.get_environment("FROM") if OS.has_environment("FROM") else "tapes")
var TO := "res://builds/claudebot2/" + (OS.get_environment("TO") if OS.has_environment("TO") else "best")

var rooms: RunRoom
var tracer: Tracer
var id := ""
var best := {}
var is_fight := false
var is_fresh := false
var counts := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RunRoom.use_scratch()
	rooms = RunRoom.new(self)
	DirAccess.make_dir_recursive_absolute(TO)
	seed(hash(OS.get_environment("SEED")) + OS.get_process_id())
	var most := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 50.0
	for level in OS.get_environment("LEVELS").split(",", false):
		id = level
		var info := RunRoom.find(id)
		is_fight = info.get("focus") == "boss"
		var file := "%s/%s.txt" % [TO, id]
		if not FileAccess.file_exists(file):
			file = "%s/%s.txt" % [FROM, id]
		if not FileAccess.file_exists(file):
			print(id, " has no tape")
			continue
		rooms.open(info)
		best = {}
		is_fresh = false
		if not await _take(Tape.unpack(FileAccess.get_file_as_string(file))):
			is_fresh = true # Something in this level is not put back by a restart.
			if not await _take(Tape.unpack(FileAccess.get_file_as_string(file))):
				print(id, " tape does not finish")
				continue
		var first: int = best.ticks
		var began := Time.get_ticks_msec()
		var tries := 0
		while (Time.get_ticks_msec() - began) / 1000.0 < most:
			tries += 1
			if tries % 60 == 0:
				await _look_up()
			await _change()
		print("%s %d -> %d (%.2f s faster), %d tries%s %s" % [id, first, best.ticks, (first - best.ticks) / 60.0, tries, ", fresh each time" if is_fresh else "", counts])
	RunRoom.clean_scratch()
	quit()


## Takes in a tape after playing it once, and keeps the run it makes.
func _take(keys: PackedInt32Array) -> bool:
	var result := await rooms.play(keys, 0, Callable(), Callable(), is_fresh)
	if not result.done or not best.is_empty() and result.ticks > best.ticks:
		return false
	best = {"keys": keys.slice(0, result.ticks), "ticks": result.ticks, "run": rooms.room.trial.run}
	return true


## Another copy may have found something faster.
func _look_up() -> void:
	var file := "%s/%s.txt" % [TO, id]
	if FileAccess.file_exists(file):
		var keys := Tape.unpack(FileAccess.get_file_as_string(file))
		if keys.size() < best.ticks:
			await _take(keys)


func _save() -> void:
	var file := "%s/%s.txt" % [TO, id]
	if FileAccess.file_exists(file) and Tape.unpack(FileAccess.get_file_as_string(file)).size() <= best.ticks:
		return
	# Written beside it first, so that another copy never reads half a file.
	var part := "%s.%d" % [file, OS.get_process_id()]
	var out := FileAccess.open(part, FileAccess.WRITE)
	out.store_string(Tape.pack(best.keys))
	out.close()
	DirAccess.rename_absolute(part, file)


func _change() -> void:
	var guide: PackedInt32Array = best.keys
	var from := randi_range(0, maxi(guide.size() - 4, 1))
	var keys := guide.slice(from, from + randi_range(12, 70))
	var skip := 0
	var kinds: Array[String] = []
	while true:
		var kind: String = ["shift", "shift", "length", "flip", "skate", "cut", "cut", "dash", "jump", "way"].pick_random()
		kinds.append(kind)
		if kind == "cut":
			var many := mini(randi_range(1, 12), guide.size() - from - 1)
			var spot := randi_range(0, maxi(keys.size() - many, 0))
			keys = keys.slice(0, spot) + keys.slice(spot + many)
			skip += many
		else:
			keys = _edit(keys, kind)
		if randf() < 0.6:
			break
	var forced := {}
	for i in keys.size():
		forced[from + i] = keys[i]
	var ends := from + keys.size()
	var run: GhostRun = best.run
	var is_neutral := randf() < 0.04
	var state := {"met": false, "why": ""}
	var result := await rooms.play(PackedInt32Array(), guide.size() + 2, func(step: int) -> bool:
		if step < ends:
			return false
		var at := rooms.room.player.global_position
		# Where on the old path is he, and is he there sooner?
		var near := _nearest(run, at, step + tracer.lead, 45 if not state.met else 4)
		if near.y < 12.0 or state.met:
			if int(near.x) - step != tracer.lead and (near.y < tracer.off - 1.0 or not state.met):
				tracer.skip_to(int(near.x) - step)
			state.met = true
		if state.met and not is_fight and tracer.lead < (0 if is_neutral else 1):
			state.why = "slower"
			return true
		if state.met and tracer.off > 90.0:
			state.why = "lost"
			return true
		if not state.met and step > ends + 75:
			state.why = "far"
			return true
		return false,
		func(room: MovementRoom) -> PlayerControls:
			tracer = Tracer.new(run, room.player, guide.slice(0, from), forced)
			tracer.guide = guide
			tracer.lead = 0
			return tracer, is_fresh)
	if not result.done:
		return
	if result.ticks < best.ticks or result.ticks == best.ticks and is_neutral:
		if result.ticks < best.ticks:
			for kind in kinds:
				counts[kind] = counts.get(kind, 0) + 1
		var is_better: bool = result.ticks < best.ticks
		best = {"keys": rooms.tape.keys.slice(0, result.ticks), "ticks": result.ticks, "run": rooms.room.trial.run}
		if is_better:
			_save()


## The step of the run nearest to where he is, and how far off that is.
func _nearest(run: GhostRun, at: Vector2, step: int, reach: int) -> Vector2:
	var found := Vector2(step, INF)
	var speed := rooms.room.player.velocity
	for sample in range(maxi((step - reach / 4) / 2, 0), mini((step + reach) / 2 + 1, run.places.size() - 1)):
		var way := (run.places[sample + 1] - run.places[sample]) * 30.0
		var gap := run.places[sample].distance_to(at) + way.distance_to(speed) * 0.02
		if gap < found.y:
			found = Vector2(sample * 2, gap)
	return found


func _edit(keys: PackedInt32Array, kind: String) -> PackedInt32Array:
	var size := keys.size()
	if size < 4:
		return keys
	var at := randi_range(0, size - 2)
	match kind:
		"shift", "length":
			# One press of one button, moved or made longer or shorter.
			var bit: int = [Tape.JUMP, Tape.JUMP, Tape.DASH, Tape.DASH, Tape.REBOUND, Tape.ATTACK, 3].pick_random()
			var starts: Array[int] = []
			for i in range(1, size):
				if keys[i] & bit and keys[i] & bit != keys[i - 1] & bit:
					starts.append(i)
			if starts.is_empty():
				return keys
			var a: int = starts.pick_random()
			var held := keys[a] & bit
			var b := a
			while b < size and keys[b] & bit == held:
				b += 1
			var to := a
			var till := b
			var by := randi_range(1, 7) * (1 if randf() < 0.4 else -1)
			if kind == "shift":
				to = clampi(a + by, 0, size - 1)
				till = clampi(b + by, 1, size)
			else:
				till = clampi(b + by, a + 1, size)
			for i in range(a, b):
				keys[i] &= ~bit
			for i in range(to, till):
				keys[i] = keys[i] & ~bit | held
		"flip":
			var bit: int = [Tape.JUMP, Tape.DASH, Tape.DASH, Tape.U, Tape.D, Tape.ATTACK].pick_random()
			for i in range(at, mini(at + randi_range(1, 24), size)):
				keys[i] ^= bit
		"way":
			var way: int = [Tape.L, Tape.R, 0].pick_random()
			for i in range(at, mini(at + randi_range(1, 24), size)):
				keys[i] = keys[i] & ~3 | way
		"dash", "jump":
			var bit := Tape.DASH if kind == "dash" else Tape.JUMP
			if at > 0:
				keys[at - 1] &= ~bit
			for i in range(at, mini(at + randi_range(1, 16), size)):
				keys[i] |= bit
		"skate":
			var gap := randi_range(2, 6)
			var every := randi_range(17, 28)
			var held := randi_range(1, 12)
			var tap := randi_range(2, every - 2)
			for i in range(at, size):
				keys[i] &= ~(Tape.JUMP | Tape.DASH)
			for start in range(at, size, every):
				for i in range(start, mini(start + held, size)):
					keys[i] |= Tape.JUMP
				for i in range(start + gap, mini(start + gap + tap, size)):
					keys[i] |= Tape.DASH
	return keys
