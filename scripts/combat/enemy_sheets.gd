class_name EnemySheets
extends RefCounted
## Every enemy picture: its sheet, the sheet of only its neon parts, the size of a cell, and the point in the cell
## that sits on the enemy's position. Made by tools/build_enemies.py. "faces" is the way it looks: -1 left, 1 right.

## Pictures a level drew without asking for them first. For tests.
static var late: Array[StringName] = []
static var _is_ready := false
static var ALL := {
	&"hopper": _sheet("hopper", Vector2(104, 120), Vector2(52, 112)),
	&"lancer": _sheet("lancer", Vector2(128, 112), Vector2(80, 56)),
	&"gatekeeper": _sheet("gatekeeper", Vector2(256, 256), Vector2(128, 128)),
	&"hand": _sheet("hand", Vector2(80, 64), Vector2(40, 32)),
	&"snail": _sheet("snail", Vector2(152, 124), Vector2(76, 120), 1),
	&"puppet": _sheet("puppet", Vector2(128, 140), Vector2(64, 0)),
	&"lockjaw": _sheet("lockjaw", Vector2(576, 336), Vector2(288, 326)),
	&"lockjaw_blue": _sheet("lockjaw_blue", Vector2(576, 336), Vector2(288, 326)),
	&"lockjaw_orange": _sheet("lockjaw_orange", Vector2(576, 336), Vector2(288, 326)),
	&"rootmother": _sheet("rootmother", Vector2(640, 404), Vector2(320, 394)),
	&"rootmother_between": _sheet("rootmother_between", Vector2(640, 404), Vector2(320, 394)),
	&"bat": _sheet("bat", Vector2(132, 132), Vector2(66, 68)),
	&"crab": _sheet("crab", Vector2(136, 124), Vector2(68, 120)),
	&"bellows": _sheet("bellows", Vector2(500, 350), Vector2(250, 342)),
	&"bellows_more": _sheet("bellows_more", Vector2(500, 350), Vector2(250, 342)),
	&"wyrm": _sheet("wyrm", Vector2(600, 460), Vector2(390, 450)),
	&"wyrm_more": _sheet("wyrm_more", Vector2(600, 460), Vector2(390, 450)),
	&"star_turret": _sheet("star_turret", Vector2(128, 128), Vector2(64, 64)),
	&"twin": _sheet("twin", Vector2(108, 124), Vector2(54, 58), 1),
	&"mirror_knight": _sheet("mirror_knight", Vector2(560, 330), Vector2(290, 322)),
	&"mirror_knight_more": _sheet("mirror_knight_more", Vector2(560, 330), Vector2(290, 322)),
	&"astronomer": _sheet("astronomer", Vector2(560, 370), Vector2(280, 362), 1),
	&"astronomer_more": _sheet("astronomer_more", Vector2(560, 370), Vector2(280, 362)),
	&"imbalance": _sheet("imbalance", Vector2(680, 500), Vector2(340, 490)),
	&"ice_half": _sheet("ice_half", Vector2(540, 450), Vector2(260, 440), 1),
	&"fire_half": _sheet("fire_half", Vector2(600, 440), Vector2(255, 430), 1),
	&"icicle": _sheet("icicle", Vector2(72, 96), Vector2(36, 4)),
	&"icicle_stuck": _sheet("icicle_stuck", Vector2(72, 96), Vector2(36, 92)),
	&"mirror": _sheet("mirror", Vector2(72, 72), Vector2(36, 36)),
	&"crack": _sheet("crack", Vector2(72, 72), Vector2(36, 36)),
	&"lantern": _sheet("lantern", Vector2(72, 112), Vector2(36, 56)),
	&"minotaur_attack": _sheet("minotaur_attack", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_body": _sheet("minotaur_body", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_damage": _sheet("minotaur_damage", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_rage_attack": _sheet("minotaur_rage_attack", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_rage_body": _sheet("minotaur_rage_body", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_walk": _sheet("minotaur_walk", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_blizzard_between": _sheet("minotaur_blizzard_between", Vector2(512, 512), Vector2(256, 500)),
	&"minotaur_body_between": _sheet("minotaur_body_between", Vector2(512, 512), Vector2(256, 500)),
}


## Pictures that are not made yet are left out.
static func _sheet(picture: String, cell: Vector2, foot: Vector2, faces := -1) -> Dictionary:
	var path := "res://art/sprites/%s.png" % picture
	return {"path": path, "cell": cell, "foot": foot, "faces": faces} if ResourceLoader.exists(path) else {}


static func has(picture: StringName) -> bool:
	return not ALL.get(picture, {}).is_empty()


## A sheet with its pictures. All of them together are over 200 MB, too much for a phone, so each level asks for its
## own with use() while it opens. One that was not asked for is loaded here, which can hold up the game for a moment.
static func of(picture: StringName) -> Dictionary:
	var sheet: Dictionary = ALL[picture]
	if not sheet.has("art"):
		if _is_ready:
			late.append(picture)
		_load(sheet)
	return sheet


## Loads what a level needs and lets go of the rest.
static func use(pictures: Array) -> void:
	for picture: StringName in ALL:
		if picture not in pictures:
			ALL[picture].erase("art")
			ALL[picture].erase("glow")
	for picture: StringName in pictures:
		if has(picture) and not ALL[picture].has("art"):
			_load(ALL[picture])
	_is_ready = true
	late.clear()


static func _load(sheet: Dictionary) -> void:
	sheet.art = load(sheet.path)
	sheet.glow = load(sheet.path.replace(".png", "_glow.png"))


static func is_sheet(path: String) -> bool:
	return ALL.values().any(func(sheet: Dictionary) -> bool: return not sheet.is_empty() and path.trim_suffix(".png").trim_suffix("_glow") == sheet.path.trim_suffix(".png"))
