class_name PlayCounts
extends RefCounted
## Counts tries, finishes, falls and seconds, and sends the sums now and then. That is how the makers know what is played.
## Players without a name are only counted together. It can be turned off on the name page.
## Only the finished game counts. Playing from the Godot editor, films and tests do not.

const EVERY_MSEC := 45000

static var is_on := OS.has_feature("template")
static var _waiting := {}
static var _sent_at := -EVERY_MSEC


static func add(info: Dictionary, what: String, much := 1) -> void:
	if not is_on or not Options.switches.count_plays or info.get("is_lab", false) or info.get("is_local", false):
		return
	var board := Online.board_of(info)
	if board == "":
		board = "own"
	var sums: Dictionary = _waiting.get_or_add(board, {"tries": 0, "finishes": 0, "falls": 0, "seconds": 0})
	sums[what] += much


## Called when a try ends, never in the middle of one.
static func send(tree: SceneTree) -> void:
	if _waiting.is_empty() or not Options.switches.count_plays or Time.get_ticks_msec() - _sent_at < EVERY_MSEC:
		return
	_sent_at = Time.get_ticks_msec()
	var plays := []
	for board: String in _waiting.keys().slice(0, 40):
		plays.append({"level": board}.merged(_waiting[board]))
	_waiting = {}
	Online.ask(tree, "play_count", {"p_key": Online.key_text() if Online.has_name() else null, "p_plays": plays}, func(answer: Dictionary) -> void:
		if answer.get("error") == "offline":
			for sums: Dictionary in plays:
				var board: String = sums.level
				var kept: Dictionary = _waiting.get_or_add(board, {"tries": 0, "finishes": 0, "falls": 0, "seconds": 0})
				for what: String in kept:
					kept[what] += sums[what])
