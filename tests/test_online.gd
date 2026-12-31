extends SceneTree
## Names, leaderboards, other players' ghosts and short level codes, against a small stand-in for the server.
##   Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_online.gd
## The database itself has its own tests, next to it in the website's repository.

var _checks := 0
var _failures := 0
var _names := {}
var _runs := {}
var _levels := {}
var _calls: Array[String] = []
var _is_down := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	_failures += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what)


func frames(count: int) -> void:
	for i in count:
		await process_frame


## Answers like the database. Everything goes through JSON, as it does on the way.
func _server(what: String, with: Dictionary) -> Dictionary:
	_calls.append(what)
	return {"error": "offline"} if _is_down else JSON.parse_string(JSON.stringify(_reply(what, JSON.parse_string(JSON.stringify(with)))))


func _reply(what: String, with: Dictionary) -> Dictionary:
	var me: String = _names.get(with.get("p_key"), "") if with.get("p_key") != null else ""
	match what:
		"game_name":
			if with.p_name in _names.values():
				return {"error": "taken"}
			_names[with.p_key] = with.p_name
			return {"name": with.p_name}
		"game_me":
			return {"name": me} if me != "" else {"error": "nobody"}
		"game_submit", "game_board":
			var id: String = with.p_level + with.p_stamp
			var board: Dictionary = _runs.get_or_add(id, {})
			if what == "game_submit" and (not board.has(me) or board[me].ticks > with.p_ticks):
				board[me] = {"ticks": with.p_ticks, "run": with.p_run}
			var order := board.keys()
			order.sort_custom(func(a: String, b: String) -> bool: return board[a].ticks < board[b].ticks)
			var top := order.map(func(n: String) -> Dictionary: return {"rank": order.find(n) + 1, "name": n, "ticks": board[n].ticks, "has_run": board[n].run != null})
			var mine := top.filter(func(r: Dictionary) -> bool: return r.name == me)
			return {"total": top.size(), "top": top, "me": mine[0] if not mine.is_empty() else null}
		"game_find":
			return {"names": _names.values().filter(func(n: String) -> bool: return with.p_text in n)}
		"game_times":
			var times := {}
			for id: String in _runs:
				if _runs[id].has(with.p_name):
					times[id.left(-12) + ":" + id.right(12)] = _runs[id][with.p_name].ticks
			return {"name": with.p_name, "times": times} if with.p_name in _names.values() else {"error": "gone"}
		"game_run":
			var found: Dictionary = _runs.get(with.p_level + with.p_stamp, {}).get(with.p_name, {})
			return {"error": "gone"} if found.is_empty() else {"ticks": found.ticks, "run": found.run}
		"game_share":
			_levels["ABCDEFGH2"] = {"stamp": with.p_stamp, "name": with.p_name, "body": with.p_body, "author": me}
			return {"code": "ABCDEFGH2"}
		"game_level":
			return _levels.get(with.p_code, {"error": "gone"})
		"game_forget":
			_names.erase(with.p_key)
			return {"ok": true}
	return {"ok": true}


func _run_of(ticks: int) -> GhostRun:
	var run := GhostRun.new()
	for i in 40:
		run.add(Vector2(80 + i * 7, 300 - i), GhostRun.pack_look(&"run", KelvinState.ICE, 1, false, false))
	run.add_event(12, "rebound", -45)
	run.ticks = ticks
	return run


func _run() -> void:
	Records.folder = "user://test_online_%d" % OS.get_process_id()
	Options.save_path = Records.folder + "_options.json"
	MusicSettings.save_path = Records.folder + "_music.json"
	TuningStore.save_path = Records.folder + "_tuning.json"
	Online.save_path = Records.folder + "_online.json"
	MyLevels.folder = Records.folder + "_levels"
	Online.is_on = true
	Online.stand_in = _server
	_test_packing()
	await _test_names()
	await _test_resending()
	await _test_boards()
	await _test_levels()
	await _test_screens()
	await _test_leaving()
	Records.erase_best()
	for info in MyLevels.all():
		MyLevels.remove(info.id)
	for path: String in [Records.folder, MyLevels.folder, Options.save_path, MusicSettings.save_path, TuningStore.save_path, Online.save_path, Progress.path(), Achievements.path()]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_packing() -> void:
	var run := _run_of(80)
	var back := GhostRun.unpack(run.pack())
	check(back != null and back.places == run.places and back.looks == run.looks and back.events == run.events and back.ticks == 80, "a run is the same after being packed")
	back = GhostRun.unpack(run.plain())
	check(back != null and back.places == run.places and back.looks == run.looks and back.events == run.events and back.ticks == 80, "and after being sent to a leaderboard")
	check(Marshalls.base64_to_raw(run.plain()).get_string_from_utf8().begins_with("{"), "which can read it, to check it")
	for bad: String in ["", "nonsense!", "AAAA", "BIPOLAR1:AAAA", Marshalls.utf8_to_base64("{"), Marshalls.utf8_to_base64("{\"path\":3}")]:
		check(GhostRun.unpack(bad) == null, "a broken packed run is refused: %s" % bad)
	for who: String in ["spankymccracken", "claude"]:
		var longest := 0
		for file in DirAccess.get_files_at("res://data/records/" + who):
			longest = maxi(longest, GhostRun.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/records/%s/%s" % [who, file]))).plain().length())
		check(longest < 400000, "the longest run fits the server (%d letters)" % longest)
	check(Online.code_in("abc-def-gh2") == "ABCDEFGH2" and Online.code_in("https://spankylabs.com/play/?level=ABC-DEF-GH2&x=1") == "ABCDEFGH2" and Online.code_in(" ABC DEF GH2\n") == "ABCDEFGH2", "a code is found with dashes, in a link and with spaces")
	check(Online.code_in("ABCDEFGH") == "" and Online.code_in("ABCDEFGHI") == "" and Online.code_in(MyLevels.CODE + "AAAA") == "", "and nothing else is taken for one")
	check(Online.pretty("ABCDEFGH2") == "ABC-DEF-GH2", "codes are shown in threes")
	check(ShareLinks.address("https://x.test/?t={text}&u={link}", "A & B?", "https://a.test/?b=1") == "https://x.test/?t=A%20%26%20B%3F&u=https%3A%2F%2Fa.test%2F%3Fb%3D1", "shared words are made safe for a link")
	var board := Online.clean_board({"total": 3.0, "me": null, "top": [{"rank": 1.0, "name": "<b>BOB", "ticks": 50.0}, 5, {"rank": 2.0, "name": "X"}, {"rank": 3.0, "name": "EVE", "ticks": -4.0}]})
	check(board.top.size() == 1 and board.top[0].name == "BBOB", "a broken leaderboard keeps only sound lines")
	check(not board.is_held and Online.clean_board({"total": 0.0, "held": true, "top": []}).is_held, "it says when a time is waiting to be checked")


func _test_names() -> void:
	var info: Dictionary = Game.world("tutorial").levels[0]
	Records.offer(info, _run_of(500))
	Online.send(self, "first_steps", Records.stamp_of(info), 500, _run_of(500))
	await frames(3)
	check(not _calls.has("game_submit"), "nothing is sent before there is a name")
	_names["other"] = "BOB"
	var got := {}
	Online.take_name(self, "bob", func(a: Dictionary) -> void: got.merge(a, true))
	await frames(3)
	check(got.get("error") == "taken" and not Online.has_name(), "a taken name is refused")
	Online.take_name(self, "  Ana_Bee ", func(a: Dictionary) -> void: got.merge(a, true))
	await frames(5)
	check(Online.name_or_blank() == "ANABEE" and Options.maker == "ANABEE", "a free one is kept, and goes on levels too")
	check(_runs.get("first_steps" + Records.stamp_of(info), {}).has("ANABEE"), "times from before the name are sent in")
	Online._loaded_from = ""
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Online.save_path))
	kept.sent = kept.sent_plain
	kept.erase("sent_plain")
	var file := FileAccess.open(Online.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(kept))
	file.close()
	Online._load()
	check(Online._sent.is_empty(), "times sent before recordings were checked go once more")
	check(Online.has_name() and Online.is_key(Online.key_text()), "the name is there next time")


## Runs the game until a number of times were sent in, and says how many frames that took.
func _frames_until_sent(times: int, most: int) -> int:
	for i in most:
		if _calls.count("game_submit") >= times:
			return i
		await process_frame
	return most


func _test_resending() -> void:
	var levels: Array = Game.world("wilds").levels
	var first := Records.stamp_of(levels[0])
	var second := Records.stamp_of(levels[1])
	_is_down = true
	_calls.clear()
	Online.send(self, levels[0].id, first, 700, _run_of(700))
	Online.send(self, levels[0].id, first, 650, _run_of(650))
	Online.send(self, levels[1].id, second, 900, _run_of(900))
	await frames(3)
	check(_calls.count("game_submit") == 3 and Online._late.size() == 2, "times that did not get through are kept, the fastest of each level")
	var waited := await _frames_until_sent(4, 2400)
	check(waited > 500 and waited < 1300, "one is sent again after a while (%d frames)" % waited)
	waited = await _frames_until_sent(5, 4000)
	check(waited > 1100 and waited < 2500, "the wait grows while the server is down (%d frames)" % waited)
	_is_down = false
	await _frames_until_sent(7, 9000)
	await frames(5)
	check(_runs.get(levels[0].id + first, {}).get("ANABEE", {}).get("ticks") == 650.0 and _runs.get(levels[1].id + second, {}).get("ANABEE", {}).get("ticks") == 900.0, "both arrive once it is back")
	check(_runs[levels[0].id + first].ANABEE.run != null, "with the run to race")
	_calls.clear()
	await frames(600)
	check(Online._late.is_empty() and _calls.is_empty(), "and then it stops asking")
	_is_down = true
	Online.send(self, levels[2].id, Records.stamp_of(levels[2]), 800, _run_of(800))
	await frames(3)
	var key := Online.key_text()
	Online.adopt("0123456789abcdef0123456789abcdef", "SOMEONE")
	check(Online._late.is_empty(), "waiting times never go in under another name")
	Online.adopt(key, "ANABEE")
	# The game was closed before the time got through.
	Records.offer(levels[2], _run_of(800))
	_is_down = false
	_calls.clear()
	Online._has_caught_up = false
	Online.catch_up(self)
	Online.catch_up(self)
	await frames(400)
	check(_runs.get(levels[2].id + Records.stamp_of(levels[2]), {}).has("ANABEE"), "a time missed last time goes in when the game opens")
	check(_calls.count("game_submit") == 2, "only what is missing is sent, and only once (%d)" % _calls.count("game_submit"))
	for info: Dictionary in levels:
		_runs.erase(info.id + Records.stamp_of(info))
	Records.erase_best()
	Records.offer(Game.world("tutorial").levels[0], _run_of(500))


## A creator's newest time on the leaderboard is their time in the game, without a new version of it.
func _test_creator_online(info: Dictionary, stamp: String) -> void:
	var shipped := Records.run_of("spankymccracken", info)
	_runs["first_steps" + stamp]["ERIC"] = {"ticks": 190, "run": _run_of(190).pack()}
	_runs["first_steps" + stamp]["SPANKYMCCRACKEN"] = {"ticks": 200, "run": _run_of(200).pack()}
	var page := BoardPage.new()
	page.info = info
	page.wants = "race"
	root.add_child(page)
	await frames(8)
	check(page._list.items[0].label == "SpankyMcCracken" and page._list.items[0].value == GhostRun.time_text(200), "a creator's faster time online becomes the time to beat (%s)" % page._list.items[0].value)
	check(Records.run_of("spankymccracken", info).ticks == 200 and Records.run_of("spankymccracken", info).ticks < shipped.ticks, "everywhere, and only under the name kept for them")
	page.free()
	for name: String in ["ERIC", "SPANKYMCCRACKEN"]:
		_runs["first_steps" + stamp].erase(name)
	Records._online.clear()
	check(Records.run_of("spankymccracken", info) == shipped, "without it, the shipped time stands")
	var other: Dictionary = Game.world("wilds").levels[1]
	var before := Records.run_of("spankymccracken", other).ticks
	Records.offer(other, _run_of(150))
	check(Records.run_of("spankymccracken", other).ticks == before, "a player's own time is not taken for a creator's")
	var name := Online.player_name
	Online.player_name = "SPANKYMCCRACKEN"
	check(Records.run_of("spankymccracken", other).ticks == 150, "but on the creator's own computer their new best counts at once")
	Online.player_name = name
	Records.put_run(other.id, null)
	# The makers rename him while he plays, as on the admin page.
	var mine: Dictionary = _runs["first_steps" + stamp].ANABEE
	_names[Online.key_text()] = "ANA2"
	_runs["first_steps" + stamp].erase("ANABEE")
	_runs["first_steps" + stamp].ANA2 = mine
	Online.get_board(self, "first_steps", stamp, func(_b: Dictionary) -> void: pass)
	await frames(3)
	check(Online.name_or_blank() == "ANA2", "a player who was renamed has the new name after opening any leaderboard")
	_names[Online.key_text()] = "ANABEE"
	_runs["first_steps" + stamp].erase("ANA2")
	_runs["first_steps" + stamp].ANABEE = mine
	Online.get_board(self, "first_steps", stamp, func(_b: Dictionary) -> void: pass)
	await frames(3)


func _test_boards() -> void:
	var info: Dictionary = Game.world("tutorial").levels[0]
	var stamp := Records.stamp_of(info)
	_runs["first_steps" + stamp]["BOB"] = {"ticks": 250, "run": _run_of(250).pack()}
	for i in 20:
		_runs["first_steps" + stamp]["P%d" % i] = {"ticks": 600 + i, "run": null}
	_calls.clear()
	Online.send(self, "first_steps", stamp, 520, _run_of(520), func(_b: Dictionary) -> void: pass)
	await frames(3)
	check(not _calls.has("game_submit") and _calls.has("game_board"), "a slower time is not sent again")
	var page := BoardPage.new()
	page.info = info
	page.wants = "race"
	root.add_child(page)
	await frames(4)
	var labels: Array = page._list.items.map(func(i: Dictionary) -> String: return str(i.label))
	check(labels[0] == "SpankyMcCracken" and labels[1] == "Claude (a bot)" and labels[2] == "ANABEE" and page._list.items[2].tag == "You" and page._list.items[2].rank == "2", "the times to beat and your own come first (%s)" % [labels])
	check(labels[3] == "BOB" and page._list.items[3].tag == "World record" and page._list.items[3].rank == "1" and labels[4] == "ANABEE", "then the world record, and everyone else")
	check(page._note == "YOU ARE NUMBER 2 OF 22", "it says where you stand (%s)" % page._note)
	page._list.items[labels.find("Page")].adjust.call(1)
	check(page._list.items[3].label == "P6" and page._list.items[3].rank == "9" and page._list.items[page._list.picked].label == "Page", "more pages can be turned (%s)" % page._list.items[3].label)
	page._list.items[3].act.call()
	check(page._note.contains("KEEP THEIR RUN"), "someone without a run cannot be raced")
	page._list.items[page._list.items.size() - 2].adjust.call(-1)
	page._list.items[3].act.call()
	await frames(5)
	check(current_scene is MovementRoom and Game.rival == "online:BOB" and not Game.is_watching, "picking the record holder races their ghost")
	check(current_scene.trial.rival != null and current_scene.trial.rival.ticks == 250 and Records.name_of(Game.rival) == "BOB", "and it is their run")
	page.free()
	Game.play(self, info, "hot_streak")
	await frames(5)
	check(current_scene.trial.rival != null and current_scene.trial.rival.ticks == Records.ticks_of("hot_streak", info), "a rival can be raced")
	Game.play(self, info, "hot_streak", true)
	await frames(5)
	check(Game.is_watching and current_scene.trial.rival != null, "and watched")
	Game.is_watching = false
	Game.rival = ""
	var unbeaten := BoardPage.new()
	unbeaten.info = Game.world("arena").levels.filter(func(i: Dictionary) -> bool: return i.id == "arena_moonwalk")[0]
	root.add_child(unbeaten)
	await frames(4)
	check(unbeaten._list.items[0].value == "Unbeaten", "a level without SpankyMcCracken's time says so")
	unbeaten._list.items[0].act.call()
	check(unbeaten._note.begins_with("UNBEATEN BY SPANKYMCCRACKEN"), "in full when picked")
	unbeaten.free()
	await _test_creator_online(info, stamp)
	await _test_finding(info)
	_is_down = true
	var down := BoardPage.new()
	down.info = info
	root.add_child(down)
	await frames(4)
	check(down._note.begins_with("NO CONNECTION") and down._list.items.size() >= 4, "without a connection your own times still show")
	down.free()
	_is_down = false


## Anyone can be compared with, however many players there are.
func _test_finding(info: Dictionary) -> void:
	for i in 60:
		_names["key%d" % i] = "CROWD %d" % i
		_runs[info.id + Records.stamp_of(info)]["CROWD %d" % i] = {"ticks": 900 + i, "run": null}
	var page := TimesPage.new()
	root.add_child(page)
	await frames(4)
	page._open_choice()
	check(page._choice.items.size() <= 11, "the list stays short with a crowd (%d)" % page._choice.items.size())
	page._choice.items[-2].act.call()
	check(page._prompt.visible, "and anyone else is found by name")
	page._prompt.visible = false
	page._on_typed("crowd 59")
	await frames(6)
	check(page._choice.items.map(func(i: Dictionary) -> String: return i.label) == ["CROWD 59", "Find another player", "Back"], "typing a name finds them")
	page._choice.items[0].act.call()
	await frames(4)
	check(Options.pinned == "online:CROWD 59" and Records.ticks_of("online:CROWD 59", info) == 959 and page._person() == "online:CROWD 59", "and their times come in, far outside the first fifty")
	page._open_choice()
	page._on_typed("zzz")
	await frames(6)
	check(page._choice_note.begins_with("NOBODY CALLED ZZZ") and page._choice.items.size() > 3, "it says when there is nobody")
	page._on_typed("near")
	await frames(6)
	check(page._choice.items[0].label == "Near Miss (a bot)", "bots are found too, and called bots")
	Records.pin("")
	page.free()
	for i in 60:
		_names.erase("key%d" % i)
		_runs[info.id + Records.stamp_of(info)].erase("CROWD %d" % i)


func _test_levels() -> void:
	var id := MyLevels.add(LevelDraft.blank("SHORT", "luminous_wilds"))
	Records.offer(MyLevels.info_of(id), _run_of(200))
	check(Online.board_of(MyLevels.info_of(id)) == "", "a level nobody else has gets no leaderboard")
	var got := {}
	Online.share_level(self, id, func(a: Dictionary) -> void: got.merge(a, true))
	await frames(4)
	var info := MyLevels.info_of(id)
	check(got.get("code") == "ABCDEFGH2" and Online.board_of(info) == "ABCDEFGH2", "sharing gives it a short code")
	check(_runs["ABCDEFGH2" + Records.stamp_of(info)].has("ANABEE"), "and its own leaderboard, with the maker on it")
	Online.get_level(self, "ABCDEFGH2", func(a: Dictionary) -> void: got.merge(a, true))
	await frames(3)
	check(got.id == id, "your own code opens the level you have")
	MyLevels.remove(id)
	Online.get_level(self, "ABCDEFGH2", func(a: Dictionary) -> void: got.merge(a, true))
	await frames(3)
	var given := MyLevels.info_of(got.id)
	check(given.get("is_shared") == true and given.author == "ANABEE" and given.name == "SHORT", "someone else gets the level by its code")
	check(Online.board_of(given) == "ABCDEFGH2" and Records.run_of("maker", given) != null and Records.run_of("maker", given).ticks == 200, "with its leaderboard and its maker's run")
	var data := MyLevels.read(got.id)
	data.goal[0] += 40.0
	MyLevels.write(got.id, data)
	check(Online.board_of(MyLevels.info_of(got.id)) == "", "a changed level does not use the old leaderboard")
	var written := MyLevels.from_code('{"name":"By an AI","author":"X","spawn":[80,304],"goal":[600,304],"solids":[[0,304,700,96]]}')
	check(not written.is_empty() and not written.has("is_shared") and not written.has("author"), "a level written as plain text belongs to whoever adds it")


func _test_screens() -> void:
	Options.switches.open_all = true
	Game.open_title(self)
	await frames(4)
	var title := current_scene as TitleScreen
	title._show_records()
	check(title._list.items.map(func(i: Dictionary) -> String: return i.label) == ["Leaderboards", "Speedrun", "Your name", "Achievements", "Back"], "Records has all four pages")
	title._show_speedruns()
	check(title._list.items[0].label == "Whole game" and title._list.position.y + title._list.items.size() * title._list.row < 356.0, "every speedrun fits")
	title._list.items[0].act.call()
	await frames(4)
	check(title._board._list.items[0].label == "Start the run" and title._board._list.items[1].value == "Unbeaten", "a speedrun has a leaderboard and a start")
	title._board.closed.emit()
	title._open_name()
	check(title._name_page._list.items.size() == 6, "a name can be changed, moved and deleted")
	title._name_page.closed.emit()
	title._open_build()
	var page: MyLevelsPage = title._build
	page.take_in("abc-def-gh2")
	await frames(4)
	check(page._title == "SHORT", "typing a code opens the level (%s)" % page._title)
	var id: String = MyLevels.all().filter(func(i: Dictionary) -> bool: return Online.board_of(i) != "")[0].id
	page._share(id)
	check(page._big == "ABC-DEF-GH2" and page._list.items[0].label == "Copy the code" and page._list.position.y + page._list.items.size() * page._list.row < 332.0, "the share page shows the code large")
	page.take_in("ZZZZZZZZZ")
	await frames(4)
	check(page._note == "NO LEVEL HAS THAT CODE", "a wrong code says so")
	Options.switches.open_all = false


func _test_leaving() -> void:
	Online.forget(self, func(_a: Dictionary) -> void: pass)
	await frames(3)
	check(not Online.has_name() and Online.key_text() == "" and not _names.values().has("ANABEE"), "a player can be forgotten")
