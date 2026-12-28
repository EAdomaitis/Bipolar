extends SceneTree
## Players with no plan must not win: they hug the boss and hold turbo, hop, dash back and forth, hide in a corner, or
## stand still and charge. (Charging does beat the Gatekeeper, the first boss, in about 40 seconds.)
## BOSSES=gatekeeper,wyrm tries only those. HOWS=dash,corner tries other habits, and only prints what happens.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_cheese.gd

const SECONDS := 60
const ALL := ["gatekeeper", "minotaur", "lockjaw", "rootmother", "bellows", "wyrm", "mirror_knight", "astronomer", "imbalance"]
const ARENA := [0, 0, 760, 304]
const LEVELS := {
	"lockjaw": {"targets": [{"type": "float", "at": [185, 204], "element": "ice", "look": "moth"}, {"type": "float", "at": [65, 204], "element": "fire", "look": "moth"}, {"type": "float", "at": [275, 114], "element": "flow", "look": "moth"}, {"type": "float", "at": [485, 114], "element": "flow", "look": "moth"}, {"type": "float", "at": [575, 204], "element": "fire", "look": "moth"}, {"type": "float", "at": [695, 204], "element": "ice", "look": "moth"}]},
	"rootmother": {"targets": [{"type": "float", "at": [130, 205], "element": "fire", "look": "moth"}, {"type": "float", "at": [630, 205], "element": "fire", "look": "moth"}, {"type": "float", "at": [45, 124], "element": "flow", "look": "moth"}, {"type": "float", "at": [225, 124], "element": "flow", "look": "moth"}, {"type": "float", "at": [380, 92], "element": "flow", "look": "moth"}, {"type": "float", "at": [535, 124], "element": "flow", "look": "moth"}, {"type": "float", "at": [715, 124], "element": "flow", "look": "moth"}]},
	"bellows": {"pieces": [{"kind": "steam", "at": [60, 304], "reach": 122}, {"kind": "steam", "at": [380, 304], "reach": 122}, {"kind": "steam", "at": [700, 304], "reach": 122}]},
	"wyrm": {"targets": [{"type": "float", "at": [245, 205], "element": "ice", "look": "moth"}, {"type": "float", "at": [515, 205], "element": "ice", "look": "moth"}]},
	"mirror_knight": {"pieces": [{"kind": "portal", "a": [6, 270], "a_way": "right", "b": [754, 270], "b_way": "left"}]},
	"astronomer": {"targets": [{"type": "float", "at": [110, 204], "element": "fire", "look": "moth"}, {"type": "float", "at": [235, 204], "element": "ice", "look": "moth"}, {"type": "float", "at": [525, 204], "element": "fire", "look": "moth"}, {"type": "float", "at": [650, 204], "element": "ice", "look": "moth"}], "pieces": [{"kind": "portal", "a": [6, 270], "a_way": "right", "b": [754, 270], "b_way": "left"}]},
	"imbalance": {"extra": [{"kind": "half", "at": [660, 304]}]},
	"minotaur": {"pieces": [{"kind": "lantern", "at": [420, 149], "every": 7, "full": true}]},
}

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)



class Dumb:
	extends PlayerControls
	var how := ""
	var player: Player
	var boss: Enemy
	var t := 0
	func poll() -> void:
		t += 1
		move = 0.0; jump_pressed = false; jump_held = false; dash_pressed = false; dash_held = false; attack_pressed = false; attack_held = false; turbo_held = false; rebound_pressed = false; rebound_held = false; up = false; down = false
		if not is_instance_valid(boss): return
		var off := boss.position.x - player.global_position.x
		var to := signf(off) if off != 0.0 else 1.0
		var face := func() -> void:
			if player.facing != int(to): move = to
		turbo_held = true
		match how:
			"stand": face.call()
			"hug":
				if absf(off) > 12.0: move = to
				else: face.call()
			"dash":
				var phase := (t / 45) % 2
				move = 1.0 if phase == 0 else -1.0
				dash_held = t % 24 < 14; dash_pressed = t % 24 == 0
			"corner":
				if player.global_position.x > 24.0 and t < 200: move = -1.0
				else: face.call()
			"hop":
				face.call()
				jump_held = t % 40 < 20; jump_pressed = t % 40 == 0
			"hughop":
				if absf(off) > 60.0: move = to
				else: face.call()
				jump_held = t % 40 < 20; jump_pressed = t % 40 == 0
			"charge":
				turbo_held = false
				face.call()
				attack_held = t % 52 < 48; attack_pressed = t % 52 == 0
			"idle": turbo_held = false


func _run() -> void:
	Records.folder = "user://test_cheese_%d" % OS.get_process_id()
	_test_sky()
	var wanted := OS.get_environment("BOSSES")
	var habits := OS.get_environment("HOWS")
	for kind: String in ALL:
		if wanted != "" and kind not in wanted.split(","):
			continue
		if habits != "":
			for how in habits.split(","):
				await _fight(kind, how)
			continue
		for how: String in ["hug", "hughop", "dash", "corner", "stand", "hop"] + ([] if kind == "gatekeeper" else ["charge"]):
			check(not await _fight(kind, how), "%s is not beaten by a player who only does this: %s" % [kind, how])
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## Walls that reach the top of a level cannot be climbed over.
func _test_sky() -> void:
	var bounds := Rect2(-1000, -580, 3000, 1300)
	check(LevelView.up_to_the_sky(Rect2(-16, -520, 16, 616), bounds).position.y < -4000.0, "a wall at the top of a level goes on above it")
	check(LevelView.up_to_the_sky(Rect2(100, -300, 16, 300), bounds) == Rect2(100, -300, 16, 300), "a lower wall keeps its height")
	check(LevelView.up_to_the_sky(Rect2(0, -580, 760, 40), bounds) == Rect2(0, -580, 760, 40), "and so does a ceiling")


func _fight(kind: String, how: String) -> bool:
	var data := {"name": kind, "theme": "", "spawn": [90, 304], "bounds": [0, -80, 760, 400],
			"solids": [[0, 304, 760, 96], [-16, -400, 16, 704], [760, -400, 16, 704]],
			"enemies": [{"kind": kind, "at": [620, 304], "arena": ARENA}]}
	data.merge(LEVELS.get(kind, {}))
	data.enemies.append_array(data.get("extra", []))
	if kind in ["lockjaw", "rootmother"]:
		data.enemies[0].at = [380, 304]
	var path := "user://test_boss_%s_%d.json" % [kind, OS.get_process_id()]
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data))
	Game.level = {}
	var room: MovementRoom = load(Game.LEVEL_SCENE).instantiate()
	room.load_saved_settings = false
	room.level_path = path
	root.add_child(room)
	DirAccess.remove_absolute(path)
	room.player.tuning.apply_dict(Records.official_tuning())
	var boss: Enemy = room.combat.enemies[0]
	var log: Array[String] = []
	var deaths := [0]
	room.player.respawned.connect(func() -> void: deaths[0] += 1)
	room.player.was_hurt.connect(func(e: StringName) -> void: log.append("%s %s %.1f" % [boss.get("act"), e, boss.get("t")]))
	var hands := Dumb.new(); hands.how = how; hands.player = room.player; hands.boss = boss
	room.player.controls = hands
	var start := Engine.get_physics_frames()
	var limit := SECONDS * 60
	var full := boss.health
	while Engine.get_physics_frames() - start < limit and not boss.is_gone and deaths[0] == 0:
		await physics_frame
	print("      %-13s %-7s %-5s %5.1f s  boss %3.0f%%  hits %d" % [kind, how, "WIN" if boss.is_gone else "dead" if deaths[0] > 0 else "safe", (Engine.get_physics_frames() - start) / 60.0, 100.0 * boss.health / full, log.size()])
	var is_won := boss.is_gone
	room.free()
	return is_won
