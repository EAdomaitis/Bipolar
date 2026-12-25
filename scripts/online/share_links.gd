class_name ShareLinks
extends RefCounted
## Ways to tell people about a level or a time. Each opens a page with the words filled in. Nothing is posted until the player does it there.

const PLACES := [
	["Post on X", "https://twitter.com/intent/tweet?text={text}&url={link}"],
	["Post on Reddit", "https://www.reddit.com/submit?title={text}&url={link}"],
	["Post on Facebook", "https://www.facebook.com/sharer/sharer.php?u={link}"],
	["Send on WhatsApp", "https://api.whatsapp.com/send?text={text}%20{link}"],
]


static func address(form: String, text: String, link: String) -> String:
	return form.replace("{text}", text.uri_encode()).replace("{link}", link.uri_encode())


## Lines for a menu. `say` shows a short note.
static func items(text: String, link: String, say: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	# Phones have a list of their own, with every app on them.
	if has_phone_list():
		found.append({"label": "Share", "act": func() -> void:
			JavaScriptBridge.eval("navigator.share(%s).catch(() => {})" % JSON.stringify({"title": "Bipolar", "text": text, "url": link}), true)})
	found.append({"label": "Copy the link", "act": func() -> void:
		DisplayServer.clipboard_set(text + " " + link)
		say.call("Copied. Paste it anywhere")})
	for place: Array in PLACES:
		found.append({"label": place[0], "act": func() -> void: OS.shell_open(address(place[1], text, link))})
	return found


static func has_phone_list() -> bool:
	return OS.has_feature("web") and TouchControls.is_on and JavaScriptBridge.eval("typeof navigator.share === 'function'", true) == true
