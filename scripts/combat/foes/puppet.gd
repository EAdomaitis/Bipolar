class_name Puppet
extends Enemy
## A wooden mask hanging on a living vine. It swings, and drops thorny seeds. Shots break the mask. Fire burns the
## whole vine, and everything with the same link burns too, which is not always what you want.

const SIGHT := 210.0
const EVERY := 2.4
const LONG := 62.0

var _clock := 0.0
var _left := 0.0
var _is_burning := false


func _init() -> void:
	max_health = 4.0
	radius = 17.0
	perch = Vector2(42, 18)


func reset() -> void:
	super()
	_clock = 0.0
	_left = 1.0
	_is_burning = false


func takes(element: StringName, _kind: int) -> float:
	if element == KelvinState.FIRE:
		_is_burning = true
		return 9.0
	return 1.0


func _swing() -> float:
	return sin(_clock * 1.7 + home.x) * 0.42


func update(step: float, player: Player, combat: CombatField) -> void:
	_clock += step
	_left -= step
	position = home + Vector2(sin(_swing()), cos(_swing())) * LONG
	var offset := player.chest() - position
	if absf(offset.x) > SIGHT or offset.y < -10.0 or not combat.can_see(position, player.chest()):
		_left = maxf(_left, 0.6)
		return
	warning = clampf(1.0 - _left / 0.5, 0.0, 1.0)
	if _left <= 0.0:
		_left = EVERY
		warning = 0.0
		for i: int in [-1, 0, 1]:
			var seed := combat.threats.throw(position + Vector2(0, 20), Vector2(clampf(offset.x, -120, 120) * 0.8 + i * 55.0, -90.0), KelvinState.ICE, &"orb", 5.0)
			seed.pull = 520.0


func fall() -> void:
	if _is_burning and link != "" and field.room != null:
		field.room.pieces.burn(link)


func look() -> Dictionary:
	return {"sheet": &"puppet", "turn": -_swing(), "at": home - position + Vector2(sin(_swing()), cos(_swing())) * 26.0, "flips": false}


func draw_under(canvas: CanvasItem, _time: float) -> void:
	var end := home + Vector2(sin(_swing()), cos(_swing())) * 28.0
	canvas.draw_line(home, end, Color("16303c"), 7.0)
	canvas.draw_line(home, end, Color("2f6f7d"), 3.5)


## For the bot: jump shots from where the seeds do not reach.
func bot_plan(player: Player) -> Dictionary:
	var from := 1.0 if player.global_position.x > position.x else -1.0
	return {"x": home.x + from * 200.0, "touch": Vector2(home.x + from * 200.0, position.y + 6.0), "attack": "tap"}
