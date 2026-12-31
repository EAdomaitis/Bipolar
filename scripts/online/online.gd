class_name Online
extends Node
## Leaderboards, other players' runs and levels shared by a short code. They live in the database of spankylabs.com.
## Nobody has to sign in. The game makes up a secret key, and the first player to take a name keeps it with that key.
## Nothing is ever sent until the player picks a name. Everything that comes back is checked like any other file.

const BASE := "https://auth.spankylabs.com/rest/v1/rpc/"
## Made to be public. All it opens are the few functions the game uses.
const PUBLIC_KEY := "sb_publishable_24rWjZfrFlM3upbJS6GR3A_EjwPWVGf"
const SITE := "https://spankylabs.com/play/"
const LONGEST_NAME := 16
const HELD := "YOUR NEW TIME IS WAITING FOR THE MAKERS TO CHECK IT"
const CODE_LETTERS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH := 9
## Seconds until a time that failed is sent again. The wait doubles each time it fails.
const RESEND_FIRST := 15.0
const RESEND_LONGEST := 300.0
## Seconds between late times once they get through again, and before the check when the game opens.
const RESEND_NEXT := 1.0
const CATCH_UP := 4.0
const WHY := {
	"offline": "No connection right now. Try again later", "taken": "Someone already has that name", "reserved": "That name is kept for the game's makers",
	"bad": "That did not work", "gone": "It is not there anymore", "nobody": "Pick a name first", "full": "You have shared a lot today. Try again tomorrow",
	"old": "Reload the page to get the newest version of the game first",
	"busy": "Too many new players right now. Try again soon",
}

## Tests turn this on with a server of their own, and point the file somewhere else.
static var is_on := DisplayServer.get_name() != "headless"
static var stand_in := Callable()
static var save_path := "user://online.json"
static var player_name := ""
static var _key := ""
## What the leaderboards already have from this player: board and version to ticks.
static var _sent := {}
static var _loaded_from := ""
static var _made: Online
## Times that did not get through, by board and version. They go up one at a time, with longer waits while the server is down.
static var _late := {}
static var _resend_wait := 0.0
static var _is_resending := false
static var _has_caught_up := false


static func _load() -> void:
	if _loaded_from == save_path:
		return
	_loaded_from = save_path
	_key = ""
	player_name = ""
	_sent = {}
	_late = {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path)) if FileAccess.file_exists(save_path) else null
	if data is Dictionary:
		if is_key(str(data.get("key", ""))):
			_key = data.key
			player_name = str(data.get("name", "")).left(LONGEST_NAME)
		# Times sent before the leaderboards checked recordings go once more, in the form they can read.
		if data.get("sent_plain") is Dictionary:
			_sent = data.sent_plain


static func _save() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"key": _key, "name": player_name, "sent_plain": _sent}))
	CloudSave.touch()


static func is_key(text: String) -> bool:
	return RegEx.create_from_string("^[0-9a-f]{32}$").search(text) != null


static func has_name() -> bool:
	_load()
	return player_name != ""


static func name_or_blank() -> String:
	_load()
	return player_name


static func why(answer: Dictionary) -> String:
	return WHY.get(answer.get("error", ""), WHY.offline)


# Asking.

## Calls one function of the database. `then` gets a dictionary, with "error" in it if anything went wrong.
static func ask(tree: SceneTree, what: String, with: Dictionary, then: Callable) -> void:
	if not is_on:
		_answer.call_deferred(then, {"error": "offline"})
		return
	if stand_in.is_valid():
		_answer.call_deferred(then, stand_in.call(what, with))
		return
	if not is_instance_valid(_made):
		_made = Online.new()
		_made.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_made)
	_made._send.call_deferred(what, with, then)


static func _answer(then: Callable, answer: Dictionary) -> void:
	# The page that asked may be gone by now.
	if then.is_valid():
		then.call(answer)


func _send(what: String, with: Dictionary, then: Callable) -> void:
	var request := HTTPRequest.new()
	var is_save := what.begins_with("player_save_")
	request.timeout = 60.0 if is_save else 20.0
	# The browser already unpacks what the server packed.
	request.accept_gzip = not OS.has_feature("web")
	request.body_size_limit = 4 * 1024 * 1024
	add_child(request)
	request.request_completed.connect(func(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		var reader := JSON.new()
		var is_good := result == HTTPRequest.RESULT_SUCCESS and status == 200 and reader.parse(body.get_string_from_utf8()) == OK and reader.data is Dictionary
		_answer(then, reader.data if is_good else {"error": "offline"}))
	var headers := PackedStringArray(["apikey: " + PUBLIC_KEY, "Content-Type: application/json"])
	if is_save:
		# Tells the database whose save it is.
		headers.append("Authorization: Bearer " + Account.state().get("token", ""))
	if request.request(BASE + what, headers, HTTPClient.METHOD_POST, JSON.stringify(with)) != OK:
		request.queue_free()
		_answer(then, {"error": "offline"})


# Names.

static func clean_name(text: String) -> String:
	return RegEx.create_from_string("[^A-Z0-9 .-]").sub(text.to_upper(), "", true).strip_edges().left(LONGEST_NAME).strip_edges()


## Takes a name, or changes it. Times made before that are sent in too.
static func take_name(tree: SceneTree, text: String, then: Callable) -> void:
	_load()
	if _key == "":
		_key = Crypto.new().generate_random_bytes(16).hex_encode()
	ask(tree, "game_name", {"p_key": _key, "p_name": clean_name(text)}, func(answer: Dictionary) -> void:
		if answer.get("name") is String:
			_named(answer.name)
			send_all(tree)
		_answer(then, answer))


static func _named(name: String) -> void:
	player_name = name.left(LONGEST_NAME)
	Options.maker = player_name
	Options.save()
	_save()


## The secret that lets another device use the same name.
static func key_text() -> String:
	_load()
	return _key


static func use_key(tree: SceneTree, text: String, then: Callable) -> void:
	var wanted := text.strip_edges().to_lower()
	if not is_key(wanted):
		_answer(then, {"error": "bad"})
		return
	ask(tree, "game_me", {"p_key": wanted}, func(answer: Dictionary) -> void:
		if answer.get("name") is String:
			_load()
			_key = wanted
			_sent = {}
			_late = {}
			_named(answer.name)
			send_all(tree)
		_answer(then, answer))


## The name and key from another device. Times made here are then sent in under that name by send_all.
static func adopt(key: String, name: String) -> void:
	_load()
	if key != _key:
		_sent = {}
		_late = {}
	_key = key
	player_name = name.left(LONGEST_NAME)
	if player_name != "":
		Options.maker = player_name
	_save()


## The makers can change a name, so ask what it is now.
static func refresh_name(tree: SceneTree) -> void:
	var key := key_text()
	ask(tree, "game_me", {"p_key": key}, func(answer: Dictionary) -> void:
		if answer.get("name") is String and key == _key and clean_name(answer.name) != player_name:
			_named(clean_name(answer.name)))


## Takes the player off every leaderboard, with their shared levels.
static func forget(tree: SceneTree, then: Callable) -> void:
	_load()
	ask(tree, "game_forget", {"p_key": _key}, func(answer: Dictionary) -> void:
		if answer.get("ok") == true:
			_key = ""
			player_name = ""
			_sent = {}
			_late = {}
			_save()
		_answer(then, answer))


static func report(tree: SceneTree, kind: String, target: String, then: Callable) -> void:
	_load()
	ask(tree, "game_report", {"p_key": _key, "p_kind": kind, "p_target": target}, then)


# Times.

## What a level's leaderboard is called, or "" if it has none: a player's own level gets one once it is shared.
static func board_of(info: Dictionary) -> String:
	if info.get("is_local", false):
		return "" # Its times stay on this device, next to Claude's.
	if not Game.is_custom(info):
		return info.get("id", "")
	return info.get("code", "") if info.get("code_stamp", "") == Records.stamp_of(info) else ""


static func speedrun_board(world: String) -> String:
	return "game" if world == "" else "world:" + world


## `is_held`: a time of the asker's looked impossible, and waits for the makers to look at it.
## {"total", "is_held", "me": null or {"rank", "name", "ticks"}, "top": [{"rank", "name", "ticks", "has_run"}]}, or an error.
static func get_board(tree: SceneTree, board: String, stamp: String, then: Callable) -> void:
	_load()
	if board == "":
		_answer.call_deferred(then, {"error": "gone"})
		return
	var key := _key
	ask(tree, "game_board", {"p_level": board, "p_stamp": stamp, "p_key": _key if player_name != "" else null}, func(answer: Dictionary) -> void:
		var clean := clean_board(answer)
		_heed_name(clean, key)
		Records.keep_board(stamp, clean)
		_answer(then, clean))


## Players whose names fit what was typed. `then` gets {"names"}.
static func find_players(tree: SceneTree, text: String, then: Callable) -> void:
	ask(tree, "game_find", {"p_text": clean_name(text)}, func(answer: Dictionary) -> void:
		if not answer.get("names") is Array:
			_answer(then, {"error": answer.get("error", "offline")})
			return
		var names: Array = answer.names.slice(0, 8).map(func(name: Variant) -> String: return clean_name(str(name)))
		_answer(then, {"names": names.filter(func(name: String) -> bool: return name != "")}))


## Everything one player has a time on, so they can be compared with on every level.
static func get_times(tree: SceneTree, name: String, then := Callable()) -> void:
	ask(tree, "game_times", {"p_name": name}, func(answer: Dictionary) -> void:
		var is_good: bool = answer.get("times") is Dictionary
		if is_good:
			Records.keep_times(name, answer.times)
		_answer(then, {"ok": true} if is_good else {"error": answer.get("error", "offline")}))


## The makers can change a player's name, and every leaderboard says what it is now.
static func _heed_name(board: Dictionary, key: String) -> void:
	var name: String = board.get("me", {}).get("name", "")
	if name != "" and name != player_name and player_name != "" and key == _key:
		_named(name)


## Keeps only what a board can hold.
static func clean_board(answer: Dictionary) -> Dictionary:
	if answer.has("error") or not answer.get("top") is Array:
		return {"error": answer.get("error", "offline")}
	var board := {"total": int(answer.total) if answer.get("total") is float else 0, "me": _clean_row(answer.get("me")), "is_held": answer.get("held") == true, "top": []}
	for row: Variant in answer.top.slice(0, 50):
		var kept := _clean_row(row)
		if not kept.is_empty():
			board.top.append(kept)
	return board


static func _clean_row(row: Variant) -> Dictionary:
	if not row is Dictionary or not row.get("name") is String or not row.get("ticks") is float or not row.get("rank") is float or row.ticks < 1.0:
		return {}
	return {"rank": int(row.rank), "name": clean_name(row.name), "ticks": int(row.ticks), "has_run": row.get("has_run") == true}


## Sends in a time if it is better than what the leaderboard has. `then` gets the board.
static func send(tree: SceneTree, board: String, stamp: String, ticks: int, run: GhostRun = null, then := Callable()) -> void:
	_load()
	var id := board + ":" + stamp
	if player_name == "" or board == "" or (_sent.has(id) and _sent[id] <= ticks):
		if then.is_valid():
			get_board(tree, board, stamp, then)
		return
	_submit(tree, {"board": board, "stamp": stamp, "ticks": ticks, "run": run.plain() if run != null else null}, then)


static func _submit(tree: SceneTree, time: Dictionary, then := Callable()) -> void:
	var id: String = time.board + ":" + time.stamp
	var key := _key
	ask(tree, "game_submit", {"p_key": key, "p_level": time.board, "p_stamp": time.stamp, "p_ticks": time.ticks, "p_run": time.run}, func(answer: Dictionary) -> void:
		var clean := clean_board(answer)
		# The player may have changed to another name while it was on its way.
		if key == _key:
			if not clean.has("error"):
				_heed_name(clean, key)
				_sent[id] = mini(time.ticks, int(_sent.get(id, time.ticks)))
				_save()
				_resend_wait = 0.0
				_plan_resend(tree, RESEND_NEXT)
			elif clean.error == "offline" and is_on:
				if not _late.has(id) or _late[id].ticks > time.ticks:
					_late[id] = time
				_plan_resend(tree, RESEND_FIRST)
		_answer(then, clean))


static func _plan_resend(tree: SceneTree, soonest: float) -> void:
	if _is_resending or _late.is_empty():
		return
	_is_resending = true
	_resend_wait = clampf(_resend_wait * 2.0, soonest, RESEND_LONGEST)
	# Not everyone at the same moment, or a busy server would never catch up.
	var chance := RandomNumberGenerator.new()
	chance.randomize()
	tree.create_timer(_resend_wait * chance.randf_range(0.7, 1.3), true, false, true).timeout.connect(_resend.bind(tree))


static func _resend(tree: SceneTree) -> void:
	_is_resending = false
	for id: String in _late.keys():
		var time: Dictionary = _late[id]
		_late.erase(id)
		if player_name != "" and not (_sent.has(id) and _sent[id] <= time.ticks):
			_submit(tree, time)
			return


## Once each time the game opens: sends in anything the leaderboards missed last time.
static func catch_up(tree: SceneTree) -> void:
	if _has_caught_up or not is_on:
		return
	_has_caught_up = true
	tree.create_timer(CATCH_UP, true, false, true).timeout.connect(send_all.bind(tree))


## Everything played before there was a name, or without a connection.
static func send_all(tree: SceneTree) -> void:
	if not has_name():
		return
	var levels: Array = MyLevels.all()
	for world: Dictionary in Game.catalog().worlds:
		levels.append_array(TimesPage.timed_levels(world))
	for info: Dictionary in levels:
		var run := Records.run_of("best", info)
		if run != null:
			send(tree, board_of(info), Records.stamp_of(info), run.ticks, run)
	for world: String in [""] + Game.catalog().worlds.map(func(w: Dictionary) -> String: return w.id):
		var best := Speedrun.best(world)
		if not best.is_empty():
			send(tree, speedrun_board(world), Speedrun.stamp_of(world), int(best.ticks))


## Fetches another player's run, so it can be raced or watched as "online:NAME".
static func get_run(tree: SceneTree, info: Dictionary, name: String, then: Callable) -> void:
	if Records.run_of("online:" + name, info) != null:
		_answer.call_deferred(then, {"ok": true})
		return
	var stamp := Records.stamp_of(info)
	ask(tree, "game_run", {"p_level": board_of(info), "p_stamp": stamp, "p_name": name}, func(answer: Dictionary) -> void:
		var run := GhostRun.unpack(answer.run) if answer.get("run") is String else null
		if run != null:
			run.stamp = stamp
			Records.keep_online(name, info, run)
		_answer(then, {"ok": true} if run != null else {"error": answer.get("error", "gone")}))


# Levels.

## The code in a text, without its dashes, or "".
static func code_in(text: String) -> String:
	var link := RegEx.create_from_string("(?i)[?&]level=([0-9A-Z-]+)").search(text)
	var plain := (link.get_string(1) if link != null else text).to_upper().replace("-", "").replace(" ", "").strip_edges()
	return plain if RegEx.create_from_string("^[%s]{%d}$" % [CODE_LETTERS, CODE_LENGTH]).search(plain) != null else ""


## "ABC-DEF-GHJ" is easier to read out.
static func pretty(code: String) -> String:
	return "%s-%s-%s" % [code.substr(0, 3), code.substr(3, 3), code.substr(6, 3)]


static func level_link(code: String) -> String:
	return SITE + "?level=" + code


## Gives a level its code. `then` gets {"code"}.
static func share_level(tree: SceneTree, id: String, then: Callable) -> void:
	_load()
	var info := MyLevels.info_of(id)
	var stamp := Records.stamp_of(info)
	ask(tree, "game_share", {"p_key": _key, "p_stamp": stamp, "p_name": info.name, "p_body": MyLevels.to_code(id)}, func(answer: Dictionary) -> void:
		if answer.get("code") is String and code_in(answer.code) != "":
			var data := MyLevels.read(id)
			data.code = answer.code
			data.code_stamp = stamp
			MyLevels.write(id, data)
			var best := Records.run_of("best", MyLevels.info_of(id))
			if best != null:
				send(tree, answer.code, stamp, best.ticks, best)
		_answer(then, answer))


## `then` gets {"id"} of the level, now among the player's own.
static func get_level(tree: SceneTree, code: String, then: Callable) -> void:
	for info in MyLevels.all():
		if info.get("code", "") == code and board_of(info) == code:
			_answer.call_deferred(then, {"id": info.id})
			return
	ask(tree, "game_level", {"p_code": code}, func(answer: Dictionary) -> void:
		var data := MyLevels.from_code(answer.body) if answer.get("body") is String else {}
		if data.is_empty():
			_answer(then, {"error": answer.get("error", "gone")})
			return
		data.name = MyLevels.clean_name(str(answer.get("name", data.name)))
		data.author = clean_name(str(answer.get("author", "")))
		data.is_shared = true
		data.code = code
		data.code_stamp = str(answer.get("stamp", ""))
		_answer(then, {"id": MyLevels.add(data)}))
