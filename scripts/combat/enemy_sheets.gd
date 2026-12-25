class_name EnemySheets
extends RefCounted
## Every enemy picture: its sheet, the sheet of only its neon parts, the size of a cell, and the point in the cell
## that sits on the enemy's position. Made by tools/build_enemies.py. "faces" is the way it looks: -1 left, 1 right.

static var ALL := {
	&"hopper": _sheet("hopper", Vector2(104, 120), Vector2(52, 112)),
	&"lancer": _sheet("lancer", Vector2(128, 112), Vector2(80, 56)),
	&"gatekeeper": _sheet("gatekeeper", Vector2(256, 256), Vector2(128, 128)),
	&"hand": _sheet("hand", Vector2(80, 64), Vector2(40, 32)),
	&"snail": _sheet("snail", Vector2(152, 116), Vector2(76, 112), 1),
	&"puppet": _sheet("puppet", Vector2(104, 124), Vector2(52, 0)),
	&"lockjaw": _sheet("lockjaw", Vector2(576, 336), Vector2(288, 326)),
	&"lockjaw_blue": _sheet("lockjaw_blue", Vector2(576, 336), Vector2(288, 326)),
	&"lockjaw_orange": _sheet("lockjaw_orange", Vector2(576, 336), Vector2(288, 326)),
	&"rootmother": _sheet("rootmother", Vector2(640, 404), Vector2(320, 394)),
	&"rootmother_between": _sheet("rootmother_between", Vector2(640, 404), Vector2(320, 394)),
	&"bat": _sheet("bat", Vector2(120, 104), Vector2(60, 52)),
	&"crab": _sheet("crab", Vector2(136, 116), Vector2(68, 112)),
	&"bellows": _sheet("bellows", Vector2(420, 300), Vector2(210, 294)),
	&"wyrm": _sheet("wyrm", Vector2(380, 380), Vector2(190, 374)),
	&"star_turret": _sheet("star_turret", Vector2(120, 112), Vector2(60, 56)),
	&"twin": _sheet("twin", Vector2(88, 112), Vector2(44, 56), 1),
	&"mirror_knight": _sheet("mirror_knight", Vector2(340, 280), Vector2(170, 274)),
	&"astronomer": _sheet("astronomer", Vector2(420, 340), Vector2(210, 332)),
	&"imbalance": _sheet("imbalance", Vector2(560, 620), Vector2(280, 612)),
	&"ice_half": _sheet("ice_half", Vector2(240, 440), Vector2(120, 430), 1),
	&"fire_half": _sheet("fire_half", Vector2(280, 440), Vector2(140, 430), 1),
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
	if not ResourceLoader.exists(path):
		return {}
	return {"art": load(path), "glow": load(path.replace(".png", "_glow.png")), "cell": cell, "foot": foot, "faces": faces}


static func has(picture: StringName) -> bool:
	return not ALL.get(picture, {}).is_empty()
