class_name CreatorTimes
extends RefCounted
## Looks up a creator's newest times on the leaderboards, for lists that show many levels at once.
## Only the times: a run is fetched when someone opens that level's leaderboard to race it.

## Boards asked for at the same time, so a long list does not flood the server or a phone.
const AT_ONCE := 4
## Seconds a time counts as new. Opening a list again before that asks for nothing.
const FRESH := 120.0

static var _asked_at := {}
static var _waiting: Array[Dictionary] = []
static var _busy := 0


## Asks for these levels, the first ones first. Records.creator_ticks knows each answer as it comes.
static func refresh(tree: SceneTree, levels: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	# What is on screen now goes before what an earlier list was still waiting for.
	_waiting.assign(levels.filter(func(info: Dictionary) -> bool:
		return Online.board_of(info) != "" and now - _asked_at.get(_id(info), -FRESH) >= FRESH))
	while _busy < AT_ONCE and not _waiting.is_empty():
		_next(tree)


static func _next(tree: SceneTree) -> void:
	if _waiting.is_empty():
		return
	var info: Dictionary = _waiting.pop_front()
	_busy += 1
	_asked_at[_id(info)] = Time.get_ticks_msec() / 1000.0
	Online.get_board(tree, Online.board_of(info), Records.stamp_of(info), _on_board.bind(tree, info))


static func _on_board(board: Dictionary, tree: SceneTree, info: Dictionary) -> void:
	_busy -= 1
	if board.has("error"):
		# No connection. The rest would only fail too, and the next time the list opens it asks again.
		_asked_at.erase(_id(info))
		_waiting.clear()
		return
	for row: Dictionary in board.top:
		if row.name in Records.ONLINE_NAMES.values():
			Records.keep_online_ticks(row.name, info, row.ticks)
	_next(tree)


static func _id(info: Dictionary) -> String:
	return str(info.get("id", "")) + Records.stamp_of(info)
