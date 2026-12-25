class_name PieceField
extends Node2D
## Holds a level's pieces and moves them. They slow down with everything else while Kelvin aims a rebound.

signal switched(at: Vector2)
signal opened(at: Vector2)
signal lit(at: Vector2)
signal froze(at: Vector2)
signal went_through(at: Vector2)
signal broke(at: Vector2)
signal target_broken(target: Piece)

const KINDS := {
	"icicle": "res://scripts/pieces/icicle.gd", "crack": "res://scripts/pieces/crack_floor.gd", "mirror": "res://scripts/pieces/mirror_block.gd",
	"lantern": "res://scripts/pieces/fire_lantern.gd", "avalanche": "res://scripts/pieces/avalanche.gd", "switch": "res://scripts/pieces/shot_switch.gd",
	"gate": "res://scripts/pieces/gate.gd", "portal": "res://scripts/pieces/portal.gd", "vine": "res://scripts/pieces/vine_bridge.gd",
	"fuse": "res://scripts/pieces/fuse.gd", "waterfall": "res://scripts/pieces/waterfall.gd", "lava": "res://scripts/pieces/lava.gd",
	"void": "res://scripts/pieces/void_pit.gd", "hot": "res://scripts/pieces/hot_floor.gd", "steam": "res://scripts/pieces/steam_vent.gd",
	"bullseye": "res://scripts/pieces/bullseye.gd",
}

const BULLSEYE := preload("res://scripts/pieces/bullseye.gd")

var pieces: Array[Piece] = []
var _room: MovementRoom


## The world's stone, for pieces that are part of its walls. Null in a level with the plain look.
var stone: Texture2D
var stone_tint := Color.WHITE
## Every piece of ice that breaks, breaks in here.
var ice := IceShards.new()


## The numbers of the enemies that hold a gate shut, from its data.
static func guard_numbers(from: Dictionary) -> Array[int]:
	var found: Array[int] = []
	if from.has("boss"):
		found.append(maxi(int(from.boss), 0))
	var listed: Variant = from.get("guards")
	if listed is PackedFloat64Array and not from.has("boss"):
		for n: float in listed:
			found.append(int(n))
	return found


func build(level: LevelData, room: MovementRoom) -> void:
	_room = room
	ice.water = level.water
	if level.theme == "ember_sanctum":
		# Slabs here are lava that has just crusted over, and they fall into lava.
		ice.palette = IceShards.CRUST
		ice.water = level.water.duplicate()
		for piece in level.pieces:
			if piece.kind == "lava" and piece.get("box") is PackedFloat64Array and not piece.has("rise"):
				ice.water.append(Rect2(piece.box[0], piece.box[1], piece.box[2], piece.box[3]))
	ice.z_index = 2 # In front of the water.
	add_child(ice)
	room.player.respawned.connect(ice.clear)
	for data in level.pieces:
		var piece: Piece = load(KINDS[data.kind]).new()
		piece.data = data
		piece.room = room
		piece.player = room.player
		piece.field = self
		piece.link = data.get("link", "")
		add_child(piece)
		pieces.append(piece)
		piece.build()
		piece.start_over()
	room.player.respawned.connect(start_over)


func start_over() -> void:
	for piece in pieces:
		piece.start_over()


## Puts every broken target back, for a new try.
func mend() -> void:
	for target in targets():
		target.mend()


## The targets that have to be broken here.
func targets() -> Array[Piece]:
	return pieces.filter(func(p: Piece) -> bool: return p.has_method("shatter") and p.breaks())


func targets_left() -> int:
	return targets().filter(func(p: Piece) -> bool: return not p.is_broken).size()


func trigger(link: String) -> void:
	for piece in pieces:
		if link != "" and piece.link == link:
			piece.trigger()


func burn(link: String) -> void:
	for piece in pieces:
		if link != "" and piece.link == link:
			piece.burn()


func _physics_process(delta: float) -> void:
	if _room == null or _room.player.is_out:
		return
	var step := delta * (ReboundField.AIM_SPEED if _room.player.is_aiming_rebound else 1.0)
	for piece in pieces:
		piece.step(step)
		if _room.player.is_out:
			return
