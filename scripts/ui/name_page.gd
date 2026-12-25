class_name NamePage
extends Node2D
## The name on the leaderboards and on shared levels: picking it, taking it to another device, and deleting it.

signal closed

var _list := MenuList.new()
var _prompt := TextPrompt.new()
var _note := ""
var _is_asking := false


## Asks for a name with a prompt that is already on the page. `then` gets what came of it.
static func ask_name(tree: SceneTree, prompt: TextPrompt, then: Callable) -> void:
	for link in prompt.answered.get_connections():
		prompt.answered.disconnect(link.callable)
	prompt.answered.connect(func(text: String) -> void:
		if Online.clean_name(text) != "":
			Online.take_name(tree, text, then), CONNECT_ONE_SHOT)
	prompt.ask("Pick a nickname. Everyone can see it", Online.name_or_blank() if Online.has_name() else Online.clean_name(Options.maker), Online.LONGEST_NAME)


func _ready() -> void:
	_list.wide = 380.0
	_list.letter = 1.5
	_list.row = 16.0
	_list.position = Vector2(0, 142)
	add_child(_list)
	_list.backed.connect(func() -> void: closed.emit())
	_prompt.position = Vector2(0, 180)
	_prompt.visible = false
	add_child(_prompt)
	show_main()
	if is_instance_valid(CloudSave.here):
		CloudSave.here.changed.connect(_on_save)


func _on_save() -> void:
	if not _prompt.visible and not _is_asking:
		show_main(_list.picked)


func show_main(first := 0) -> void:
	_is_asking = false
	var items: Array[Dictionary] = [{"label": "Change my name" if Online.has_name() else "Pick a name", "act": func() -> void: ask_name(get_tree(), _prompt, _done)}]
	if Online.has_name():
		items.append({"label": "Copy my secret key", "act": func() -> void:
			DisplayServer.clipboard_set(Online.key_text())
			_note = "COPIED. KEEP IT PRIVATE: IT IS HOW ANOTHER DEVICE USES YOUR NAME"})
	items.append({"label": "Use my name from another device", "act": _ask_key})
	if Account.user != "":
		if CloudSave.is_stopped():
			items.append({"label": "Save my progress online again", "act": func() -> void: CloudSave.here.start_again()})
		elif CloudSave.status == "SIGN IN AGAIN TO KEEP SAVING":
			items.append({"label": "Sign in with Google again", "act": _sign_in})
		else:
			items.append({"label": "Delete my online save", "act": _ask_delete})
		items.append({"label": "Sign out", "act": func() -> void:
			_note = "SAVING..."
			CloudSave.here.leave()})
	elif Account.is_offered():
		items.insert(1, {"label": "Sign in with Google", "act": _sign_in})
	items.append({"label": "Count my plays: %s" % ("On" if Options.switches.count_plays else "Off"), "act": func() -> void:
		Options.switches.count_plays = not Options.switches.count_plays
		Options.save()
		_note = "THE MAKERS SEE HOW MUCH YOU PLAY EACH LEVEL" if Options.switches.count_plays else "YOUR PLAYS ARE NOT COUNTED"
		show_main(_list.picked)})
	if Online.has_name():
		items.append({"label": "Delete my name and online times", "act": _ask_forget})
	items.append({"label": "Back", "act": func() -> void: closed.emit()})
	_list.show_items(items, first)


func _sign_in() -> void:
	_note = "OPENING GOOGLE..."
	Account.sign_in()


func _ask_delete() -> void:
	_is_asking = true
	_note = "THIS DEVICE KEEPS YOUR PROGRESS. OTHER DEVICES STOP GETTING IT"
	_list.show_items([
		{"label": "Keep it", "act": func() -> void:
			_note = ""
			show_main()},
		{"label": "Delete my online save", "act": func() -> void:
			_note = ""
			_is_asking = false
			CloudSave.here.delete_online()},
	] as Array[Dictionary])


func _done(answer: Dictionary) -> void:
	_note = Online.why(answer).to_upper() if answer.has("error") else "YOUR TIMES NOW GO ON THE LEADERBOARDS"
	show_main()


func _ask_key() -> void:
	if OS.has_feature("web"):
		var pasted: Variant = JavaScriptBridge.eval("window.prompt('Paste the secret key from your other device')", true)
		if pasted is String:
			Online.use_key(get_tree(), pasted, _on_key)
		return
	if Online.is_key(DisplayServer.clipboard_get().strip_edges().to_lower()):
		Online.use_key(get_tree(), DisplayServer.clipboard_get(), _on_key)
	else:
		_note = "COPY THE SECRET KEY ON YOUR OTHER DEVICE FIRST, THEN PICK THIS"


func _on_key(answer: Dictionary) -> void:
	_note = "NO NAME BELONGS TO THAT KEY" if answer.get("error") in ["bad", "nobody"] else Online.why(answer).to_upper() if answer.has("error") else "WELCOME BACK"
	show_main()


func _ask_forget() -> void:
	_is_asking = true
	_note = "THIS TAKES YOUR TIMES AND SHARED LEVELS OFFLINE FOR GOOD"
	_list.show_items([
		{"label": "Keep them", "act": func() -> void:
			_note = ""
			show_main()},
		{"label": "Delete them for good", "act": func() -> void:
			Online.forget(get_tree(), func(answer: Dictionary) -> void:
				_note = Online.why(answer).to_upper() if answer.has("error") else "DELETED. TIMES ON THIS DEVICE ARE STILL HERE"
				show_main())},
	] as Array[Dictionary])


## Where the progress is kept, and with which account.
func _about_saving() -> String:
	if Account.user != "":
		return "%s   %s" % [CloudSave.status, Account.state().get("mail", "").to_upper()]
	if Account.is_offered():
		return "SIGN IN TO KEEP YOUR NAME AND PROGRESS ON EVERY DEVICE"
	return "WITHOUT A NAME, YOUR TIMES STAY ON THIS DEVICE"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-232, 40, 464, 262), Color(0.05, 0.03, 0.12, 0.84))
	PixelLetters.draw_centered(self, "YOUR NAME", Vector2(0, 54), 2.0, Color.WHITE)
	PixelLetters.draw_centered(self, Online.name_or_blank() if Online.has_name() else "NONE YET", Vector2(0, 84), 3.0, BoardPage.GOAL if Online.has_name() else MenuList.QUIET)
	PixelLetters.draw_centered(self, _about_saving(), Vector2(0, 118), 1.0, MenuList.QUIET)
	PixelLetters.draw_centered(self, _note, Vector2(0, 282), 1.0, EditorMarks.PICKED)
