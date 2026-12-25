extends SceneTree
## Writes the guide an AI reads to build a level, with every part the editor has. Run it after adding a part:
##   Godot --headless --path . -s tools/level_guide.gd -- <folder>
## It fills in docs/level-guide.md, and the copy goes on the website in play/make/.

const TEMPLATE := "res://docs/level-guide.md"


func _initialize() -> void:
	var text := FileAccess.get_file_as_string(TEMPLATE)
	var parts := ""
	for group: String in LevelParts.GROUPS:
		if group == "Bosses":
			continue
		parts += "\n### %s\n\n" % group
		for entry in LevelParts.in_group(group):
			if entry.key != "":
				parts += _line(entry)
	var folder: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "res://builds"
	var file := FileAccess.open(folder + "/level-guide.md", FileAccess.WRITE)
	file.store_string(text.replace("<!-- PARTS -->\n", parts.strip_edges() + "\n"))
	print("%d parts written" % parts.count("\n- "))
	quit()


func _line(entry: Dictionary) -> String:
	# The editor's words about dragging mean nothing here.
	var about := ". ".join(Array(LevelParts.about(entry).split(". ")).filter(func(part: String) -> bool: return not part.contains("rag") and not part.contains("digs its own")))
	var out := "- **%s**, in `%s`: `%s`. %s." % [entry.name, entry.key, JSON.stringify(entry.item), about]
	if entry.has("above") and entry.above > 0.0:
		out += " Sits %d above its floor." % int(entry.above)
	var choices: Array[String] = []
	for field: Dictionary in entry.get("fields", []):
		choices.append("`%s` (%s): %s" % [field.key if field.key is String else "the last number", field.name.to_lower(), ", ".join(field.pick.map(func(v: Variant) -> String: return JSON.stringify(v)))])
	if not choices.is_empty():
		out += " Options: %s." % "; ".join(choices)
	return out + "\n"
