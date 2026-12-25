class_name CloudSave
extends Node
## Keeps a signed-in player's progress online. It waits a moment after something changes, merges with what is there,
## and saves. Without a connection nothing is lost: it is all on this device too, and goes up later.

signal changed
## Finished levels came from another device, so more of the map may be open.
signal arrived

const WAIT := 2.0
const GAP := 8.0
## Looks for news from other devices this often, and when the game comes back into view.
const LOOK := 300.0

static var here: CloudSave
static var status := ""
static var _touched := -1.0

var _version := 0
var _last := {}
## False until this session has seen the online save.
var _has_looked := false
var _is_stopped := false
var _is_busy := false
var _clock := 0.0
var _next := 0.0
var _look_at := 0.0
var _no_token := 0.0


## Called by the title screen before anything reads the player's files.
static func begin(tree: SceneTree) -> void:
	if is_instance_valid(here) or not Account.is_offered():
		return
	here = CloudSave.new()
	here.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(here)
	here._switch(Account.state().user)


## Something the player did was just saved on this device.
static func touch() -> void:
	if Account.user != "":
		_touched = WAIT


static func is_stopped() -> bool:
	return is_instance_valid(here) and here._is_stopped


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_look_at = minf(_look_at, _clock + 1.0) if _clock > _next + 30.0 else _look_at


func _process(delta: float) -> void:
	_clock += delta
	if _touched > 0.0:
		_touched -= delta
	if _is_busy or _clock < _next:
		return
	_next = _clock + 0.5
	var state := Account.state()
	if state.is_empty():
		return
	if state.user != Account.user:
		_switch(state.user)
	if Account.user == "" or _is_stopped:
		return
	if state.token == "":
		_no_token += 0.5
		if _no_token > 12.0:
			_say("SIGN IN AGAIN TO KEEP SAVING")
		return
	_no_token = 0.0
	if not _has_looked or _clock > _look_at:
		sync(true)
	elif _touched != -1.0 and _touched <= 0.0:
		sync(false)


func _say(text: String) -> void:
	if status != text:
		status = text
		changed.emit()


## Moves to another account's files, bringing along what was played here without one.
func _switch(id: String) -> void:
	_keep_counts()
	Account.use_files("")
	var claim_path := Account.notes_path()
	var claim := _read(claim_path)
	var before: Dictionary = claim.get("last", {}) if claim.get("last") is Dictionary else {}
	var guest := {}
	var prints := {}
	# It belongs to the first account that signs in here, and to no other.
	if id != "" and claim.get("user", id) == id:
		guest = SaveData.collect()
		prints = SaveData.fingerprints(guest)
		if prints == before:
			guest = {}
		for key: String in guest:
			if key.begins_with("run:"):
				guest[key].run = SaveData._run_text(key.trim_prefix("run:"), guest[key])
	Account.use_files(id)
	_version = 0
	_last = {}
	_has_looked = false
	_no_token = 0.0
	_look_at = 0.0
	_touched = -1.0
	_is_stopped = false
	if id != "":
		var notes := _read(Account.notes_path())
		_last = notes.last if notes.get("last") is Dictionary else {}
		_is_stopped = notes.get("stopped") == true
		if not guest.is_empty():
			SaveData.bring_in(guest, before)
			_write(claim_path, {"user": id, "last": prints})
	_say("" if id == "" else "ONLY ON THIS DEVICE" if _is_stopped else "GETTING YOUR PROGRESS...")
	changed.emit()


## Award counts wait in memory until a level ends. They must not wait past a change of account.
static func _keep_counts() -> void:
	if Achievements._from == Achievements.path() and not Achievements._load().counts.is_empty():
		Achievements.save()


static func _read(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}


static func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))


func _keep_notes() -> void:
	_write(Account.notes_path(), {"last": _last, "stopped": _is_stopped})


func _ask(what: String, with: Dictionary) -> Dictionary:
	var got := []
	Online.ask(get_tree(), what, with, func(answer: Dictionary) -> void: got.append(answer))
	while got.is_empty():
		await get_tree().process_frame
	return got[0]


## Looks at the online save if asked to, or if another device was first. Then saves what is new here.
func sync(looks: bool) -> bool:
	if _is_busy:
		return false
	_is_busy = true
	var who := Account.user
	var is_done := await _sync(looks, who)
	_is_busy = false
	_next = _clock + GAP
	if who == Account.user and not _is_stopped:
		_say("SAVED ONLINE" if is_done else "NO CONNECTION. IT WILL SAVE LATER")
		if not is_done:
			_touched = maxf(_touched, 20.0)
	return is_done


func _sync(looks: bool, who: String) -> bool:
	for attempt in 4:
		if looks:
			var found: Dictionary = await _ask("player_save_get", {"p_have": _version})
			if who != Account.user or found.has("error"):
				return false
			if found.is_empty():
				if not _last.is_empty():
					# It was deleted from another device. This one keeps what it has, and stops sending it.
					_stop()
					return true
				_version = 0
			elif found.get("body") is String:
				var theirs := SaveData.unpack(found.body)
				if theirs.is_empty():
					return false # Cannot be read, perhaps made by a newer game. Never save over that.
				_take(theirs)
				_version = int(found.version)
				_keep_notes()
			_has_looked = true
			_look_at = _clock + LOOK
		_touched = -1.0
		var ours := SaveData.collect()
		var prints := SaveData.fingerprints(ours)
		if ours.is_empty() or (prints == _last and _version != 0):
			return true
		var answer: Dictionary = await _ask("player_save_put", {"p_body": SaveData.pack(ours), "p_version": _version})
		if who != Account.user:
			return false
		if answer.has("version"):
			_version = int(answer.version)
			_last = prints
			_keep_notes()
			return true
		if answer.get("error") != "changed":
			return false
		looks = true
	return false


func _take(theirs: Dictionary) -> void:
	var news := SaveData.take_in(theirs, _last)
	_last = SaveData.fingerprints(theirs)
	if ("me" in news or not _has_looked) and Online.has_name():
		Online.send_all(get_tree())
	if Online.has_name() and not _has_looked:
		Online.refresh_name(get_tree())
	if not news.is_empty():
		changed.emit()
	if "done" in news:
		arrived.emit()


func _stop() -> void:
	_is_stopped = true
	_last = {}
	_version = 0
	_keep_notes()
	_say("ONLY ON THIS DEVICE")


## Takes the online copy away. This device keeps everything.
func delete_online() -> void:
	while _is_busy:
		await get_tree().process_frame
	_is_busy = true
	var answer: Dictionary = await _ask("player_save_delete", {})
	_is_busy = false
	if answer.has("error"):
		_say("NO CONNECTION RIGHT NOW. TRY AGAIN LATER")
	else:
		_stop()


func start_again() -> void:
	_is_stopped = false
	_has_looked = false
	_keep_notes()
	_say("SAVING...")


## Saves what is new, then goes back to playing without an account.
func leave() -> void:
	_keep_counts()
	if not _is_stopped and Account.state().get("token", "") != "":
		while _is_busy:
			await get_tree().process_frame
		await sync(false)
	Account.sign_out()
	_switch("")
