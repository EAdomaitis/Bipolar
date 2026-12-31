class_name Records
extends RefCounted
## Best runs: the player's own, saved on this computer, and the creators', shipped with the game.
## A run only counts for the exact level and speed rules it was made with.

const CREATORS := {"spankymccracken": "SpankyMcCracken"}
## The names creators play under online. The server keeps these for them, so nobody else can take one.
const ONLINE_NAMES := {"spankymccracken": "SPANKYMCCRACKEN"}
## Runs made by bots. Not people, so never counted as creators. "claude" plays like an average player, and proves every
## level can be finished. "claude_optimized" is as fast as we know how to be: tools/claudebot2 makes its runs.
const BOTS := {"claude": "Claude (a bot)", "claude_optimized": "Claude Optimized (a bot)"}
## Bots to chase on the way up, at the speed of people who have not played for many hours, each with real runs to race and
## watch. Always marked as bots, never given a place, and gone from a leaderboard once enough players are on it.
const RIVALS := {"cold_feet": "Cold Feet", "slow_thaw": "Slow Thaw", "lukewarm": "Lukewarm", "second_wind": "Second Wind",
	"snap_freeze": "Snap Freeze", "hot_streak": "Hot Streak", "flow_chaser": "Flow Chaser", "near_miss": "Near Miss"}
## Their times on every level: {level: {"stamp", "ticks": {rival: ticks}}}. The runs are in one file for each level.
const RIVAL_TIMES := "res://data/records/rivals/times.json"
const RIVAL_RUNS := "res://data/records/rivals/%s.json"
## Players and rivals on a leaderboard's first page. Every real player takes a rival's row.
const BOARD_ROWS := 8
const CREATOR_FOLDER := "res://data/records/%s/%s.json"

## Tests point this somewhere else, so they never touch real times.
static var folder := "user://best_runs"
static var _loaded := {}
static var _stamps := {}
## The player's latest finished run that was not their best, until the next one.
static var last: GhostRun
## Other players' runs that were fetched, by name and version.
static var _online := {}
## Creators' times seen on the leaderboards, by name and version. Their runs may not be fetched yet.
static var _online_ticks := {}
## Everyone seen on a leaderboard, by name.
static var _players := {}
static var _rival_times: Variant


## Everyone races at the same speed, whatever the arena's sliders say.
static func official_tuning() -> Dictionary:
	return TuningStore.preset(TuningStore.OFFICIAL)


static func stamp_of(info: Dictionary) -> String:
	var path := Game.level_path(info)
	if not _stamps.has(path):
		var text := MyLevels.stamp_text(path) if Game.is_custom(info) else FileAccess.get_file_as_string(path)
		_stamps[path] = (text + JSON.stringify(official_tuning())).md5_text().left(12)
	return _stamps[path]


## Call after saving a level a player built.
static func level_changed(path: String) -> void:
	_stamps.erase(path)
	_loaded.erase(path)
	_loaded.erase("%s/%s" % [folder, path.get_file()])


## A creator's fastest known run: the one shipped with the game, or a newer one from the leaderboard or from this computer.
static func run_of(who: String, info: Dictionary) -> GhostRun:
	var found := _run_of(who, info)
	if not CREATORS.has(who) or Game.is_custom(info):
		return found
	var name: String = ONLINE_NAMES.get(who, "")
	for other: String in ["online:" + name] + (["best"] if name != "" and Online.name_or_blank() == name else []):
		var run := _run_of(other, info)
		if run != null and (found == null or run.ticks < found.ticks):
			found = run
	return found


## `who` is "best", "maker" for whoever built a shared level, or a creator. Returns null when there is no run for the level as it is now.
static func _run_of(who: String, info: Dictionary) -> GhostRun:
	if who == "maker":
		return _maker_run(info)
	if who == "last":
		return last if last != null and last.stamp == stamp_of(info) else null
	if who.begins_with("online:"):
		return _online.get(who + stamp_of(info))
	if RIVALS.has(who):
		return _rival_run(who, info)
	var is_shipped := (CREATORS.has(who) or BOTS.has(who)) and not Game.is_custom(info)
	if not is_shipped and who != "best":
		return null
	var path := CREATOR_FOLDER % [who, info.id] if is_shipped else "%s/%s.json" % [folder, info.id]
	if not _loaded.has(path):
		var run: GhostRun = null
		if FileAccess.file_exists(path):
			run = GhostRun.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
		_loaded[path] = run
	var found: GhostRun = _loaded[path]
	return found if found != null and found.stamp == stamp_of(info) else null


static func is_bot(who: String) -> bool:
	return BOTS.has(who) or RIVALS.has(who)


static func _rival_ticks(who: String, info: Dictionary) -> int:
	if _rival_times == null:
		_rival_times = JSON.parse_string(FileAccess.get_file_as_string(RIVAL_TIMES)) if FileAccess.file_exists(RIVAL_TIMES) else {}
	var level: Dictionary = _rival_times.get(info.get("id", ""), {}) if not Game.is_custom(info) else {}
	return int(level.ticks.get(who, 0)) if level.get("stamp", "") == stamp_of(info) else 0


static func _rival_run(who: String, info: Dictionary) -> GhostRun:
	if _rival_ticks(who, info) == 0:
		return null
	var path := RIVAL_RUNS % info.id
	if not _loaded.has(path):
		_loaded[path] = JSON.parse_string(FileAccess.get_file_as_string(path))
	var key := path + who
	if not _loaded.has(key):
		_loaded[key] = GhostRun.unpack(_loaded[path].get(who, ""))
	return _loaded[key]


## The rivals that fill a leaderboard's open rows, fastest first: [{"who", "ticks"}]. Those nearest to the player stay the longest.
static func rivals_on(levels: Array, players: int, mine := 0) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for who: String in RIVALS:
		var sum := total(who, levels)
		if sum.count == levels.size() and sum.count > 0:
			found.append({"who": who, "ticks": sum.ticks})
	# Without a time of their own, the player meets the slowest ones first.
	found.sort_custom(func(one: Dictionary, two: Dictionary) -> bool:
		return absi(one.ticks - mine) < absi(two.ticks - mine) if mine > 0 else one.ticks > two.ticks)
	found = found.slice(0, maxi(BOARD_ROWS - players, 0))
	found.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return one.ticks < two.ticks)
	return found


static func keep_online(name: String, info: Dictionary, run: GhostRun) -> void:
	_online["online:" + name + stamp_of(info)] = run


static func keep_online_ticks(name: String, info: Dictionary, ticks: int) -> void:
	_online_ticks[name + stamp_of(info)] = ticks


## Remembers everyone's time on a leaderboard that was just read, so any of them can be compared with.
static func keep_board(stamp: String, board: Dictionary) -> void:
	for row: Dictionary in board.get("top", []):
		_online_ticks[row.name + stamp] = row.ticks
		_players[row.name] = true


## Anyone's fastest known time on a level, or 0. `who` "creator" takes the fastest of the creators.
static func ticks_of(who: String, info: Dictionary) -> int:
	if who == "creator":
		return fastest_creator_ticks(info)
	if CREATORS.has(who):
		return creator_ticks(who, info)
	if who.begins_with("online:"):
		return _online_ticks.get(who.trim_prefix("online:") + stamp_of(info), 0)
	if RIVALS.has(who):
		return _rival_ticks(who, info)
	var run := run_of(who, info)
	return run.ticks if run != null else 0


## All of one player's times at once, by "level:version".
static func keep_times(name: String, times: Dictionary) -> void:
	_players[name] = true
	for key: String in times:
		var at := key.rfind(":")
		if at > 0 and times[key] is float and times[key] >= 1.0:
			_online_ticks[name + key.substr(at + 1)] = int(times[key])


# Pinning: one person or bot whose times stand next to the player's own everywhere.

## Whose times are compared with. Until someone is pinned, that is the creators, or a bot for a creator, who would only meet themselves.
static func pinned() -> String:
	if Options.pinned != "":
		return Options.pinned
	return shown_bot() if Online.name_or_blank() in ONLINE_NAMES.values() else "creator"


## Pins someone, or lets go of them with "".
static func pin(who: String) -> void:
	Options.pinned = clean_pin(who)
	if BOTS.has(Options.pinned):
		Options.switches.fast_bot = Options.pinned == "claude_optimized"
	Options.save()


## Who to compare with: the creators, the bots, then the players nearest to the player, those just ahead first, and then rivals.
## Anyone else is found by name. Never the player themselves.
static func pin_choices(levels: Array, most := 6) -> Array[Dictionary]:
	var own := Online.name_or_blank()
	var found: Array[Dictionary] = []
	for who: String in CREATORS.keys() + BOTS.keys():
		if own == "" or ONLINE_NAMES.get(who, "") != own:
			found.append({"who": who, "total": total(who, levels)})
	var others: Array[Dictionary] = []
	for name: String in _players:
		var who := clean_pin("online:" + name)
		if who.begins_with("online:") and name != own:
			others.append({"who": who, "total": total(who, levels)})
	others.append_array(RIVALS.keys().map(func(who: String) -> Dictionary: return {"who": who, "total": total(who, levels)}))
	others = others.filter(func(p: Dictionary) -> bool: return p.total.count > 0 or p.who == Options.pinned)
	var mine := total("best", levels)
	for one in others:
		one.far = _how_far(one.total, mine, levels.size())
		# Every real player takes a bot's row.
		one.order = 0 if one.who == Options.pinned else 2 if RIVALS.has(one.who) else 1
	others.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return one.order < two.order or one.order == two.order and one.far < two.far)
	found.append_array(others.slice(0, most))
	return found


## Smaller is a better match: just ahead, then just behind, then further away. Someone with half the levels says less than someone with all of them.
static func _how_far(theirs: Dictionary, mine: Dictionary, levels: int) -> float:
	var missing := float(levels - theirs.count) * 100000.0
	if mine.count == 0:
		return missing - theirs.ticks
	var gap: float = theirs.ticks / float(maxi(theirs.count, 1)) - mine.ticks / float(mine.count)
	return missing + (absf(gap) if gap <= 0.0 else gap * 3.0)


## A list of who to beat, with the pinned one first.
static func goals(usual: Array) -> Array:
	return usual if Options.pinned == "" else [Options.pinned] + usual.filter(func(who: String) -> bool: return who != Options.pinned)


## A saved pin that still means someone, or "". A creator is the same person under their online name.
static func clean_pin(who: String) -> String:
	if CREATORS.has(who) or is_bot(who):
		return who
	var name := Online.clean_name(who.trim_prefix("online:")) if who.begins_with("online:") else ""
	var creator: Variant = ONLINE_NAMES.find_key(name)
	return creator if creator != null else "online:" + name if name != "" else ""


## A creator's fastest known time, or 0. Newer than their run when the leaderboard has a time whose run is not here yet.
static func creator_ticks(who: String, info: Dictionary) -> int:
	var run := run_of(who, info)
	var known := run.ticks if run != null else 0
	var online: int = _online_ticks.get(ONLINE_NAMES.get(who, "") + stamp_of(info), 0)
	return online if online > 0 and (known == 0 or online < known) else known


## The fastest time by any creator, or 0.
static func fastest_creator_ticks(info: Dictionary) -> int:
	var fastest := 0
	for who: String in CREATORS:
		var ticks := creator_ticks(who, info)
		if ticks > 0 and (fastest == 0 or ticks < fastest):
			fastest = ticks
	return fastest


## The run that came with a level someone else built.
static func _maker_run(info: Dictionary) -> GhostRun:
	if not info.get("has_run", false):
		return null
	if not _loaded.has(info.path):
		_loaded[info.path] = GhostRun.from_dict(MyLevels.read(info.id).get("maker_run"))
	var found: GhostRun = _loaded[info.path]
	return found if found != null and found.stamp == stamp_of(info) else null


## Keeps a run if it is the player's fastest. Returns whether it was.
static func offer(info: Dictionary, run: GhostRun) -> bool:
	run.stamp = stamp_of(info)
	var best := run_of("best", info)
	if best != null and best.ticks <= run.ticks:
		return false
	DirAccess.make_dir_recursive_absolute(folder)
	var path := "%s/%s.json" % [folder, info.id]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the best run")
	else:
		file.store_string(JSON.stringify(run.to_dict()))
	_loaded[path] = run
	CloudSave.touch()
	return true


## The run in the player's own file, whatever version of the level it was for.
static func saved_run(id: String) -> GhostRun:
	var path := "%s/%s.json" % [folder, id]
	if not _loaded.has(path):
		_loaded[path] = GhostRun.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path))) if FileAccess.file_exists(path) else null
	return _loaded[path]


## Puts in a run from another device, or takes one away with null.
static func put_run(id: String, run: GhostRun) -> void:
	var path := "%s/%s.json" % [folder, id]
	if run == null:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	else:
		DirAccess.make_dir_recursive_absolute(folder)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_warning("Could not save the run")
			return
		file.store_string(JSON.stringify(run.to_dict()))
	_loaded[path] = run


static func erase_best() -> void:
	_loaded.clear()
	Speedrun.erase()
	CloudSave.touch()
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			DirAccess.remove_absolute(folder.path_join(file))


## The creator with the best time on a level, or "".
static func fastest_creator(info: Dictionary) -> String:
	var found := ""
	for who: String in CREATORS:
		var run := run_of(who, info)
		if run != null and (found == "" or run.ticks < run_of(found, info).ticks):
			found = who
	return found


## Adds up times over some levels: {"ticks", "count": how many had a time}. `who` "creator" takes the fastest of them.
static func total(who: String, levels: Array) -> Dictionary:
	var sum := {"ticks": 0, "count": 0}
	for info: Dictionary in levels:
		var ticks := ticks_of(who, info)
		if ticks > 0:
			sum.ticks += ticks
			sum.count += 1
	return sum


static func name_of(who: String) -> String:
	if who.begins_with("online:"):
		return who.trim_prefix("online:")
	if who == "last":
		return "Your last run"
	if who == "maker":
		return Game.level.get("author", "") if Game.level.get("author", "") != "" else "The maker"
	if who == "creator":
		return CREATORS.values()[0]
	if RIVALS.has(who):
		return RIVALS[who] + " (a bot)"
	return "Nobody" if who == "" else CREATORS.get(who, BOTS.get(who, "Your best"))


## The bot whose times are shown everywhere. The leaderboards switch between the two, and it is remembered.
static func shown_bot() -> String:
	return "claude_optimized" if Options.switches.fast_bot else "claude"


static func switch_bot() -> void:
	Options.switches.fast_bot = not Options.switches.fast_bot
	if BOTS.has(Options.pinned):
		Options.pinned = shown_bot()
	Options.save()


## The shown bot, or the other one on a level only that one has played. Empty when neither has.
static func bot_on(info: Dictionary) -> Array:
	return ([shown_bot()] + BOTS.keys()).filter(func(who: String) -> bool: return run_of(who, info) != null).slice(0, 1)


## Everyone who has a run on this level, the player first.
static func rivals(info: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for who: String in ["best"] + CREATORS.keys() + BOTS.keys():
		if run_of(who, info) != null:
			found.append(who)
	return found
