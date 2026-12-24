extends SceneTree
## A bot fights every boss in a bare arena. BOSSES=gatekeeper,minotaur fights only those.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_bosses.gd

const ARENA := [0, 0, 760, 304]
const LEVELS := {
	"minotaur": {"pieces": [{"kind": "lantern", "at": [420, 104], "every": 7, "full": true}]},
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
	for boss: String in ["gatekeeper", "minotaur"]:
		if wanted == "" or boss in wanted.split(","):
			await _fight(boss)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _fight(kind: String) -> void:
	var data := {"name": kind, "theme": "", "spawn": [90, 304], "bounds": [0, -80, 760, 400],
			"solids": [[0, 304, 760, 96], [-16, -400, 16, 704], [760, -400, 16, 704]],
			"enemies": [{"kind": kind, "at": [620, 304], "arena": ARENA}]}
	data.merge(LEVELS.get(kind, {}))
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
	var bot := LevelBot.new(room)
	room.player.controls = bot
	await bot.go(140.0, "")
	var start := Engine.get_physics_frames()
	await bot.fight(0)
	print("      ", ", ".join(log))
	check(boss.is_gone and deaths[0] == 0, "%s is beaten in %.0f s (health left %.1f)" % [kind, (Engine.get_physics_frames() - start) / 60.0, boss.health])
	room.free()
