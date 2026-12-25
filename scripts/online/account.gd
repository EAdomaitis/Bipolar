class_name Account
extends RefCounted
## Signing in with Google, for players who want their name and progress on every device. Only in the browser, where the
## website's own page script (window.bipolarAccount) does the signing in. The game never sees a password.
## Each account has its own files here, next to the ones used without an account, so two people can share a computer.

## Tests answer like the page does: {"user", "token", "mail"}.
static var stand_in := Callable()
## The account whose files are in use, or "".
static var user := ""
## Where everything is kept without an account.
static var _home := {}


static func _ask(what: String) -> Variant:
	if stand_in.is_valid():
		return stand_in.call(what)
	return JavaScriptBridge.eval("window.bipolarAccount ? window.bipolarAccount.%s() : ''" % what, true) if OS.has_feature("web") else ""


## {"user": who chose to sign in, "token": what lets the game save for them, or "" while there is none, "mail": a hint of which account}
static func state() -> Dictionary:
	var answer: Variant = _ask("state")
	var reader := JSON.new()
	if not answer is String or answer == "" or reader.parse(answer) != OK or not reader.data is Dictionary:
		return {}
	var found: Dictionary = reader.data
	var id := str(found.get("user", ""))
	if RegEx.create_from_string("^([0-9a-f-]{36})?$").search(id) == null:
		return {}
	return {"user": id, "token": str(found.get("token", "")), "mail": str(found.get("mail", "")).left(40)}


## False where nobody can sign in, such as the game on a computer.
static func is_offered() -> bool:
	return not state().is_empty()


## Leaves for Google's page and comes back, or signs in at once when the website already knows who it is.
static func sign_in() -> void:
	_ask("signIn")


static func sign_out() -> void:
	_ask("signOut")


## Uses the files of this account, or the usual ones for "".
static func use_files(id: String) -> void:
	if _home.is_empty():
		_home = {"records": Records.folder, "levels": MyLevels.folder, "online": Online.save_path}
	user = id
	var tail := "" if id == "" else "_a_" + id.replace("-", "")
	Records.folder = _home.records + tail
	MyLevels.folder = _home.levels + tail
	Online.save_path = _home.online.get_basename() + tail + ".json"
	if Online.has_name():
		Options.maker = Online.name_or_blank()


## A small file next to an account's own, for what was last saved online and what was brought in.
static func notes_path() -> String:
	return Records.folder + "_sync.json"
