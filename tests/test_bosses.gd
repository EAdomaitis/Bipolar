extends SceneTree
## A bot fights every boss in a bare arena, and has to win within three tries. BOSSES=gatekeeper,minotaur fights only those.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_bosses.gd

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


func _run() -> void:
	Records.folder = "user://test_bosses_%d" % OS.get_process_id()
	var wanted := OS.get_environment("BOSSES")
	for boss: String in ["gatekeeper", "minotaur", "lockjaw", "rootmother", "bellows", "wyrm", "mirror_knight", "astronomer", "imbalance"]:
		if wanted == "" or boss in wanted.split(","):
			await _fight(boss)
	_test_astronomer()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_astronomer() -> void:
	var boss := Astronomer.new()
	check(boss.takes(KelvinState.ICE, 0) == 0.0 and boss.takes(KelvinState.FIRE, 0) == 2.0 and boss.takes(KelvinState.FLOW, 0) == 1.0, "while he is cold, fire hurts the Astronomer twice as much and ice does nothing")
	boss.mode = KelvinState.FIRE
	check(boss.takes(KelvinState.FIRE, 0) == 0.0 and boss.takes(KelvinState.ICE, 0) == 2.0, "and the other way round while he is hot")


func _fight(kind: String) -> void:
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
	var calm: float = boss.get("pause")
	var log: Array[String] = []
	var deaths := [0]
	room.player.respawned.connect(func() -> void: deaths[0] += 1)
	room.player.was_hurt.connect(func(e: StringName) -> void: log.append("%s %s %.1f" % [boss.get("act"), e, boss.get("t")]))
	var bot := LevelBot.new(room)
	room.player.controls = bot
	var start := 0
	var tries := 0
	while tries < 3 and not boss.is_gone:
		# Each try is a slightly different careful player, or it would only make the same mistake again.
		OS.set_environment("TURN_COST", ["45", "60", "90"][tries])
		tries += 1
		bot.has_given_up = false
		await bot.go(140.0, "")
		start = Engine.get_physics_frames()
		await bot.fight(0)
	print("      ", ", ".join(log))
	check(boss.is_gone and deaths[0] == tries - 1, "%s is beaten on try %d in %.0f s (health left %.1f)" % [kind, tries, (Engine.get_physics_frames() - start) / 60.0, boss.health])
	boss.reset()
	check(boss.get("pause") == calm, "and the next try starts as calmly as the first")
	room.free()
