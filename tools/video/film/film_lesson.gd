extends SceneTree
## Films a lesson for the How to Play shorts: the real game, played from a tape (tools/claudebot2/tape.gd), upright, with the
## buttons of that very tape on a controller and on a strip that shows when each press comes. Slow motion slows both.
## SPEC is a JSON file: "level" or "room" (a level written out), "keys" (a packed tape), "state" (his state at the start),
## "slow" [[from step, to step, speed], ...], "size", "zoom", "lift", "sky", "pad", "meter", "wait", "tail".
## OUT gets the moments of the film: which frame each step was on, and what he did.

const JUMP := Color("7fd8ff")
const DASH := Color("ff8a3c")
const REBOUND := Color("c08bff")
const SHOOT := Color("ffffff")
const DARK := Color(0.05, 0.03, 0.12)
const EDGE := Color(0.62, 0.58, 0.82)

var room: MovementRoom
var spec := {}
var tape := Tape.new()
var out := {"steps": [], "log": []}


## The controller, lit by the tape.
class Pad:
	extends Node2D
	var tape: Tape
	var beats := {}
	const SPOTS := {"A": Vector2(37, 9), "B": Vector2(48, -2), "X": Vector2(26, -2), "Y": Vector2(37, -13)}
	var _rings: Array[Dictionary] = []
	var _before := 0

	func now() -> int:
		return tape.keys[tape.at - 1] if tape.at > 0 and tape.at - 1 < tape.keys.size() else 0

	func _process(delta: float) -> void:
		var keys := now()
		var fresh := keys & ~_before
		for one: Array in [[Tape.JUMP, "A", JUMP], [Tape.REBOUND, "B", REBOUND], [Tape.ATTACK, "X", SHOOT], [Tape.DASH, "RT", DASH]]:
			if fresh & one[0]:
				_rings.append({"at": SPOTS.get(one[1], Vector2(38, -34)), "color": one[2], "age": 0.0})
		_before = keys
		for ring in _rings:
			ring.age += delta / maxf(Engine.time_scale, 0.4) * 2.6
		_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
		queue_redraw()

	func _box(rect: Rect2, fill: Color, edge: Color) -> void:
		draw_rect(rect.grow_individual(-2, 0, -2, 0), edge)
		draw_rect(rect.grow_individual(0, -2, 0, -2), edge)
		draw_rect(rect.grow_individual(-2, -1, -2, -1), fill)
		draw_rect(rect.grow_individual(-1, -2, -1, -2), fill)

	func _draw() -> void:
		var keys := now()
		for side: float in [-1.0, 1.0]:
			var is_down := side > 0 and keys & Tape.DASH != 0
			_box(Rect2(Vector2(side * 38 - 16, -42 + (4.0 if is_down else 0.0)), Vector2(32, 17)), DASH if is_down else DARK, EDGE)
			draw_circle(Vector2(side * 47, 16), 21, EDGE)
		_box(Rect2(Vector2(-64, -27), Vector2(128, 47)), DARK, EDGE)
		for side: float in [-1.0, 1.0]:
			draw_circle(Vector2(side * 47, 16), 19.5, DARK)
		draw_rect(Rect2(Vector2(-62, -25), Vector2(124, 30)), DARK)
		PixelLetters.draw_centered(self, "RT", Vector2(38, -39 + (4.0 if keys & Tape.DASH else 0.0)), 1.0, DARK if keys & Tape.DASH else EDGE)
		var stick := Vector2(-37, -2)
		var lean := Vector2(int(keys & Tape.R != 0) - int(keys & Tape.L != 0), int(keys & Tape.D != 0) - int(keys & Tape.U != 0))
		draw_circle(stick, 13, Color(EDGE, 0.35))
		draw_circle(stick + lean.normalized() * 6.0, 9, Color.WHITE if lean != Vector2.ZERO else EDGE)
		if lean != Vector2.ZERO:
			var tip := stick + lean.normalized() * 20.0
			var side := lean.normalized().orthogonal() * 4.0
			draw_colored_polygon([tip + lean.normalized() * 5.0, tip + side, tip - side], Color.WHITE)
		for one: Array in [["A", Tape.JUMP, JUMP], ["B", Tape.REBOUND, REBOUND], ["X", Tape.ATTACK, SHOOT], ["Y", 0, EDGE]]:
			var is_on: bool = one[1] != 0 and keys & one[1] != 0
			draw_circle(SPOTS[one[0]], 7.5 if is_on else 7.0, one[2] if is_on else Color(EDGE, 0.35))
			PixelLetters.draw_centered(self, one[0], SPOTS[one[0]] + Vector2(0, -3), 1.0, DARK if is_on else Color.WHITE)
		for ring in _rings:
			draw_arc(ring.at, 8.0 + ring.age * 16.0, 0, TAU, 28, Color(ring.color, 0.9 * (1.0 - ring.age)), 2.0)


## Presses coming toward a line, like notes in a music game.
class Lane:
	extends Node2D
	const WIDE := 440.0
	const NOW := 100.0
	const PACE := 5.0
	const TALL := 21.0
	var tape: Tape
	var rows: Array = []
	var _part := 0.0

	func _ready() -> void:
		var used := 0
		for keys in tape.keys:
			used |= keys
		for one: Array in [["JUMP", Tape.JUMP, JUMP], ["DASH", Tape.DASH, DASH], ["REBOUND", Tape.REBOUND, REBOUND], ["SHOOT", Tape.ATTACK, SHOOT]]:
			if used & one[1]:
				rows.append(one)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var tall := rows.size() * TALL
		draw_rect(Rect2(-WIDE * 0.5, -3, WIDE, tall + 5), Color(DARK, 0.88))
		var at := maxf(tape.at, 0) + Engine.get_physics_interpolation_fraction()
		for r in rows.size():
			var y := r * TALL
			var bit: int = rows[r][1]
			var color: Color = rows[r][2]
			draw_rect(Rect2(-WIDE * 0.5, y + TALL - 2, WIDE, 1), Color(EDGE, 0.25))
			var i := maxi(int(at - NOW / PACE) - 1, 0)
			while i < tape.keys.size() and (i - at) * PACE < WIDE - NOW:
				if tape.keys[i] & bit == 0:
					i += 1
					continue
				var j := i
				while j < tape.keys.size() and tape.keys[j] & bit:
					j += 1
				# A tap is still wide enough to see.
				var a := clampf((i - at) * PACE + NOW, 0.0, WIDE)
				var b := clampf(maxf((j - at) * PACE, (i - at) * PACE + 13.0) + NOW, 0.0, WIDE)
				var is_on := i <= at and at < maxf(j, i + 2.6)
				if b > a:
					draw_rect(Rect2(-WIDE * 0.5 + a, y + 2, b - a, TALL - 7), color if is_on or i > at else Color(color, 0.4))
					if is_on:
						draw_rect(Rect2(-WIDE * 0.5 + a, y + 2, b - a, TALL - 7).grow(2.0), Color.WHITE, false, 2.0)
				i = maxi(j, i + 1)
			draw_rect(Rect2(-WIDE * 0.5, y, 82, TALL - 2), Color(DARK, 0.96))
			PixelLetters.draw(self, rows[r][0], Vector2(-WIDE * 0.5 + 6, y + 5), 1.55, color)
		draw_rect(Rect2(-WIDE * 0.5 + NOW - 1, -3, 3, tall + 5), Color.WHITE)


class Eye:
	extends Node
	var film: SceneTree
	var room: MovementRoom
	var zoom := 1.7
	var lift := 30.0
	var fixed := Vector2.INF
	var at := Vector2.INF
	func _process(delta: float) -> void:
		var p := room.player
		var want := p.shown_at() + Vector2(p.velocity.x * 0.16, -lift) if fixed == Vector2.INF else fixed
		at = want if at == Vector2.INF else at.lerp(want, 1.0 - exp(-9.0 * delta))
		room._camera.offset = Vector2.ZERO
		room._camera.zoom = Vector2.ONE * zoom
		room._camera.global_position = at
		room._backdrop.scroll = at
		if room.scenery != null: room.scenery.scroll = at
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw.call_deferred(false)


func note(what: String, more: Variant = 0) -> void:
	out.log.append([Engine.get_process_frames(), tape.at - 1, what, more])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	spec = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SPEC")))
	var tag := "user://test_lesson_%d" % OS.get_process_id()
	Records.folder = tag; TuningStore.save_path = tag + "_t.json"; MusicSettings.save_path = tag + "_m.json"; Options.save_path = tag + "_o.json"
	Online.is_on = false; Online.save_path = tag + "_n.json"; MyLevels.folder = tag + "_l"
	var size: Array = spec.get("size", [540, 960])
	root.content_scale_size = Vector2i(size[0], size[1])
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if spec.has("room"):
		var path := tag + "_room.json"
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(spec.room))
		file.close()
		Game.level = {"id": "lesson", "name": "Lesson", "path": path}
	else:
		Game.level = RunRoom.find(spec.level)
	Options.switches.show_hitboxes = spec.get("hitboxes", false)
	Game.rival = ""
	Game.is_watching = false
	room = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	tape.keys = Tape.unpack(spec.keys)
	root.add_child(room)
	# Only the sounds of the game. The song is added when the short is put together, and two at once is noise.
	room.music.settings.volume = 0.0; room.music.apply_volume()
	room.player.controls = tape
	for c in room.get_children():
		if c is CanvasLayer and c.get_script() != null and c.get_script().get_global_name() in [&"TrialHud", &"BossBar"]: c.visible = false
	if room.meter != null:
		room.meter.visible = spec.get("meter", false)
		if room.meter.visible:
			room.meter.position.y = spec.get("meter_y", 78.0); room.meter.scale = Vector2.ONE * float(spec.get("meter_size", 1.5))
	room.trial._ghost.modulate.a = 0.0
	if not spec.get("goal", true): room.trial.goal.visible = false
	var eye := Eye.new(); eye.film = self; eye.room = room; eye.process_priority = 100
	eye.zoom = float(spec.get("zoom", 1.7)); eye.lift = float(spec.get("lift", 30.0))
	if spec.has("fixed"): eye.fixed = Vector2(spec.fixed[0], spec.fixed[1])
	root.add_child(eye)
	if spec.get("pad", true):
		var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
		var lane := Lane.new(); lane.tape = tape; lane.position = Vector2(size[0] * 0.5, float(spec.get("lane_y", 632))); layer.add_child(lane)
		var pad := Pad.new(); pad.tape = tape; pad.position = Vector2(size[0] * 0.5, float(spec.get("lane_y", 632)) + 142); pad.scale = Vector2.ONE * 1.55; layer.add_child(pad)
	var p := room.player
	p.jumped.connect(func() -> void: note("jump"))
	p.wall_jumped.connect(func(_s: int) -> void: note("wall_jump"))
	p.dashed.connect(func(_d: int) -> void: note("dash"))
	p.landed.connect(func(_a: float) -> void: note("land"))
	p.rebound_started.connect(func() -> void: note("coil"))
	p.rebounded.connect(func(_d: Vector2) -> void: note("rebound"))
	p.was_hurt.connect(func(e: StringName) -> void: note("hurt", str(e)))
	p.temperature.changed.connect(func(s: int, c: StringName) -> void: note("temp", [s, str(c)]))
	p.temperature.died.connect(func(_s: int) -> void: note("died"))
	p.attack.fired.connect(func() -> void: note("shot"))
	p.attack.charged.connect(func(e: StringName) -> void: note("charged", str(e)))
	p.slid_off.connect(func(is_perfect: bool) -> void: note("slid", is_perfect))
	p.respawned.connect(func() -> void: note("respawn"))
	room.combat.killed.connect(func(e: Enemy) -> void: note("kill", e.is_boss))
	room.combat.froze.connect(func(_e: Enemy) -> void: note("froze"))
	room.pieces.froze.connect(func(_at: Vector2) -> void: note("froze_water"))
	room.pieces.target_broken.connect(func(_p: Piece) -> void: note("target"))
	room.pieces.lit.connect(func(_at: Vector2) -> void: note("blast"))
	room.trial.finished.connect(func(t: int, _b: bool) -> void: note("finish", t))
	for a in InputMap.get_actions(): InputMap.action_erase_events(a)
	for i in int(spec.get("wait", 20)): await physics_frame
	if spec.has("state"): p.temperature.set_step(KelvinState.step_of(StringName(spec.state)))
	if spec.has("step"): p.temperature.set_step(int(spec.step))
	for i in 20: await physics_frame
	out.go = Engine.get_process_frames()
	tape.at = 0
	var tail := int(spec.get("tail", 40))
	while tape.at < tape.keys.size() + tail:
		await physics_frame
		out.steps.append([Engine.get_process_frames(), roundi(p.global_position.x), roundi(p.global_position.y), roundi(p.velocity.x), p.temperature.step, snappedf(p.temperature.lean(), 0.01)])
		var speed := 1.0
		for part: Array in spec.get("slow", []):
			if tape.at >= part[0] and tape.at < part[1]:
				speed = part[2]
		# Fewer steps a second, each as long as ever: the run stays exactly the same.
		Engine.time_scale = speed
		Engine.physics_ticks_per_second = roundi(60.0 * speed)
		if room.trial.phase == TimeTrial.Phase.DONE and not out.has("done"):
			out.done = tape.at
			tail = mini(tail, 90) if tape.at > tape.keys.size() - 5 else tail
		if tape.at >= tape.keys.size(): # The clock stops with the last button.
			tape.at += 1 if tape.at < tape.keys.size() + tail else 0
	out.frames = Engine.get_process_frames()
	FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
