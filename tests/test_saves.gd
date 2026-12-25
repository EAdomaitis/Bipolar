extends SceneTree
## Signing in and online saves: two devices, two accounts, no connection, and everything that can clash.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_saves.gd
## The database functions have their own tests, next to them in the website's repository.

const ANA := "00000000-0000-0000-0000-00000000000a"
const BEN := "00000000-0000-0000-0000-00000000000b"
const LEVEL := '{"name":"%s","spawn":[80,304],"goal":[%d,304],"solids":[[0,304,900,96]]}'

var _checks := 0
var _failures := 0
var _saves := {}
var _state := {"user": "", "token": "", "mail": ""}
var _is_down := false
var _calls: Array[String] = []
var _names := {}
var _homes: Array[String] = []
var _plays := []


func _initialize() -> void:
	_run.call_deferred()
	# A script error stops the test without ending it.
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL  took too long")
		quit(1))


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func _server(what: String, with: Dictionary) -> Dictionary:
	_calls.append(what)
	if _is_down:
		return {"error": "offline"}
	var row: Dictionary = _saves.get(_state.user, {})
	match what:
		"player_save_get":
			return {} if row.is_empty() else {"version": row.version} if row.version == with.p_have else row.duplicate()
		"player_save_put":
			if row.get("version", 0) != with.p_version:
				return {"error": "changed"}
			_saves[_state.user] = {"body": with.p_body, "version": with.p_version + 1 if with.p_version > 0 else 1000 + _calls.size()}
			return {"version": _saves[_state.user].version}
		"player_save_delete":
			_saves.erase(_state.user)
			return {"ok": true}
		"game_name":
			_names[with.p_key] = with.p_name
			return {"name": with.p_name}
		"game_me":
			return {"name": _names[with.p_key]} if _names.has(with.p_key) else {"error": "nobody"}
		"play_count":
			_plays.append(with)
	return {"ok": true}


func _page(what: String) -> Variant:
	if what == "signOut":
		_state = {"user": "", "token": "", "mail": ""}
	return JSON.stringify(_state)


## Closes the game and opens it on another device, or the same one again.
func _open(device: String, user: String) -> void:
	if is_instance_valid(CloudSave.here):
		CloudSave.here.free()
	Account.use_files("")
	Account._home = {}
	Account.user = ""
	var home := "user://test_saves_%d_%s" % [OS.get_process_id(), device]
	if home not in _homes:
		_homes.append(home)
	Records.folder = home
	MyLevels.folder = home + "_levels"
	Online.save_path = home + "_online.json"
	Records._loaded.clear()
	Progress._from = ""
	Achievements._from = ""
	Speedrun._from = ""
	Online._loaded_from = ""
	_state = {"user": user, "token": "t" if user != "" else "", "mail": "an... (gmail)"}
	CloudSave.begin(self)
	await _settle()


## Long enough for a save to go through.
func _settle(count := 800) -> void:
	for i in count:
		await process_frame


func _run_of(ticks: int) -> GhostRun:
	var run := GhostRun.new()
	for i in 40:
		run.add(Vector2(80 + i * 7, 300 - i), GhostRun.pack_look(&"run", KelvinState.ICE, 1, false, false))
	run.ticks = ticks
	return run


func _info(id: String) -> Dictionary:
	for world: Dictionary in Game.catalog().worlds:
		for info: Dictionary in world.levels:
			if info.id == id:
				return info
	return {}


func _best(id: String) -> int:
	var run := Records.run_of("best", _info(id))
	return run.ticks if run != null else 0


func _run() -> void:
	Options.save_path = "user://test_saves_%d_options.json" % OS.get_process_id()
	MusicSettings.save_path = Options.save_path + "m"
	TuningStore.save_path = Options.save_path + "t"
	Online.is_on = true
	Online.stand_in = _server
	Account.stand_in = _page
	var ids: Array = Game.world("wilds").levels.map(func(l: Dictionary) -> String: return l.id)
	var one: String = ids[0]
	var two: String = ids[1]

	await _open("mac", "")
	check(Account.is_offered() and Account.user == "" and _saves.is_empty() and _calls.is_empty(), "nothing is sent before signing in")
	Records.offer(_info(one), _run_of(900))
	Progress.finish(_info(one))
	Achievements.add("rebound", 5)
	Achievements.save()
	var built := MyLevels.add(JSON.parse_string(LEVEL % ["MINE", 600]))
	Online.take_name(self, "ana bee", func(_a: Dictionary) -> void: pass)
	await _settle(5)
	await _open("mac", ANA)
	check(Records.folder.contains("_a_") and _best(one) == 900 and Progress.has_finished(_info(one)) and Online.name_or_blank() == "ANA BEE", "signing in brings along what was played before")
	check(_saves.has(ANA) and CloudSave.status == "SAVED ONLINE", "and saves it online (%s)" % CloudSave.status)
	var body := SaveData.unpack(_saves[ANA].body)
	check(body.keys().size() == 5 and body["run:" + one].run.length() > 20, "the save holds each part (%s)" % [body.keys()])
	var quiet := _calls.size()
	await _settle()
	check(_calls.size() == quiet, "nothing is sent while nothing changes")

	await _open("phone", ANA)
	check(_best(one) == 900 and Online.name_or_blank() == "ANA BEE" and Online.key_text() == body.me.key, "another device gets the name and the times")
	check(MyLevels.info_of(built).get("name") == "MINE" and Achievements._load().counts.rebound == 5, "and levels and awards")
	Records.offer(_info(one), _run_of(800))
	Records.offer(_info(two), _run_of(500))
	Progress.finish(_info(two))
	Achievements.add("rebound", 2)
	Achievements.save()
	await _settle()

	await _open("mac", ANA)
	check(_best(one) == 800 and _best(two) == 500 and Progress.has_finished(_info(two)) and Achievements._load().counts.rebound == 7, "going back brings the news")
	_is_down = true
	Records.offer(_info(one), _run_of(700))
	MyLevels.write(built, JSON.parse_string(LEVEL % ["MINE", 700]))
	await _settle()
	check(CloudSave.status.begins_with("NO CONNECTION"), "without a connection it says so (%s)" % CloudSave.status)
	_is_down = false

	await _open("phone", ANA)
	Records.offer(_info(one), _run_of(650))
	Records.offer(_info(two), _run_of(490))
	MyLevels.write(built, JSON.parse_string(LEVEL % ["MINE", 800]))
	await _settle()
	await _open("mac", ANA)
	check(_best(one) == 650 and _best(two) == 490, "the best times win when both changed")
	var names := MyLevels.all().map(func(i: Dictionary) -> String: return i.name)
	names.sort()
	check(names == ["MINE", "MINE (COPY)"] and MyLevels.read(built).goal[0] == 800.0, "a level changed on both devices is kept twice (%s)" % [names])
	for info in MyLevels.all():
		MyLevels.remove(info.id)
	await _settle()
	await _open("phone", ANA)
	check(MyLevels.all().is_empty(), "a deleted level is deleted everywhere")
	Records.erase_best()
	await _settle()
	await _open("mac", ANA)
	check(_best(one) == 0 and _best(two) == 0 and Progress.has_finished(_info(two)), "erased times are erased everywhere, and the map stays open")

	# Two people, one computer.
	Records.offer(_info(one), _run_of(640))
	Achievements.add("rebound", 1)
	await _settle()
	await CloudSave.here.leave()
	check(Account.user == "" and _best(one) == 900 and SaveData.unpack(_saves[ANA].body)["run:" + one].ticks == 640.0 and SaveData.unpack(_saves[ANA].body).awards.counts.rebound == 8.0, "signing out saves first, then goes back to what was here before")
	_state = {"user": BEN, "token": "t", "mail": ""}
	await _settle()
	check(Account.user == BEN and _best(one) == 0 and not Online.has_name() and not _saves.has(BEN), "someone else gets nothing of it")
	Records.offer(_info(two), _run_of(300))
	await _settle()
	check(SaveData.unpack(_saves[BEN].body).keys() == ["run:" + two], "and has a save of their own")
	await _open("mac", "")
	Records.offer(_info(one), _run_of(630))
	await _open("mac", ANA)
	check(_best(one) == 630 and _best(two) == 0, "playing signed out counts for the first account later")

	# Names.
	_names[Online.key_text()] = "SPANKY"
	await _open("mac", ANA)
	check(Online.name_or_blank() == "SPANKY", "a name the makers changed is picked up")
	Online.forget(self, func(_a: Dictionary) -> void: pass)
	await _settle()
	await _open("phone", ANA)
	check(not Online.has_name() and _best(one) == 630, "a deleted name is gone on every device, and nothing else is")

	# Deleting the save.
	await CloudSave.here.delete_online()
	Records.offer(_info(one), _run_of(620))
	await _settle()
	check(not _saves.has(ANA) and _best(one) == 620 and CloudSave.is_stopped(), "deleting the online save keeps this device's progress")
	await _open("mac", ANA)
	check(not _saves.has(ANA) and _best(one) == 630 and CloudSave.is_stopped(), "and never empties another device, or sends it again")
	CloudSave.here.start_again()
	await _settle()
	check(_saves.has(ANA) and CloudSave.status == "SAVED ONLINE", "until asked to")

	# Things that are not a save.
	var kept: Dictionary = _saves[ANA].duplicate()
	_saves[ANA] = {"body": "BIPOLARSAVE1:AAAA", "version": 77}
	await _open("mac", ANA)
	Records.offer(_info(one), _run_of(610))
	await _settle()
	check(_best(one) == 610 and _saves[ANA].version == 77, "a save it cannot read changes nothing, and is not saved over")
	_saves[ANA] = kept
	var odd := {"run:../../x": {"stamp": "a", "ticks": 5.0, "run": "AAAA"}, "level:my_x": {"name": 5}, "me": {"key": "zz", "name": "X"}, "done": {"finished": [one, 7], "seen": "x"}, "script": {}, "level:options": JSON.parse_string(LEVEL % ["X", 5])}
	var clean := SaveData.unpack(SaveData.CODE + Marshalls.raw_to_base64(JSON.stringify(odd).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)))
	check(clean.keys() == ["done"] and clean.done.seen.is_empty(), "only sound parts are taken from a save (%s)" % [clean.keys()])
	_state.token = ""
	await _open("mac", ANA)
	_state.token = ""
	await _settle(900)
	check(CloudSave.status == "SIGN IN AGAIN TO KEEP SAVING", "an old sign-in says so (%s)" % CloudSave.status)

	await _test_counts(one)
	_clean_up()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_counts(id: String) -> void:
	PlayCounts.add(_info(id), "tries")
	check(PlayCounts._waiting.is_empty(), "plays in tests and in the editor are not counted")
	PlayCounts.is_on = true
	PlayCounts.add(_info(id), "tries")
	PlayCounts.add(_info(id), "seconds", 30)
	PlayCounts.add({"id": "my_1", "path": MyLevels.path_of("my_1")}, "tries")
	_is_down = true
	PlayCounts.send(self)
	await _settle(5)
	_is_down = false
	PlayCounts._sent_at = -PlayCounts.EVERY_MSEC * 2
	PlayCounts.send(self)
	await _settle(5)
	check(_plays.size() == 1 and _plays[0].p_key == null and _plays[0].p_plays.size() == 2 and _plays[0].p_plays[0].tries == 1 and _plays[0].p_plays[0].seconds == 30 and _plays[0].p_plays[1].level == "own", "plays are added up, and survive a lost connection (%s)" % [_plays])
	Options.switches.count_plays = false
	PlayCounts.add(_info(id), "tries")
	check(PlayCounts._waiting.is_empty(), "and can be turned off")
	Options.switches.count_plays = true


func _clean_up() -> void:
	var mark := "test_saves_%d_" % OS.get_process_id()
	for folder in DirAccess.get_directories_at("user://"):
		if folder.begins_with(mark):
			for file in DirAccess.get_files_at("user://" + folder):
				DirAccess.remove_absolute("user://%s/%s" % [folder, file])
			DirAccess.remove_absolute("user://" + folder)
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(mark):
			DirAccess.remove_absolute("user://" + file)
