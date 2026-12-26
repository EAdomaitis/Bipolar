class_name LinkedTwin
extends Enemy
## One of a pair with the same link. A beaten twin comes back unless the other falls soon after.

const GRACE := 3.0
const EVERY := 2.2
const SIGHT := 400.0

var _clock := 0.0
var _left := 0.0
## The side Kelvin is on. Only for drawing: it turns from its twin to throw at him.
var _aim := 1


func _init() -> void:
	max_health = 4.0
	radius = 16.0
	perch = Vector2(40, 22)


func reset() -> void:
	super()
	_clock = home.x * 0.01
	_left = 1.0 + fmod(home.x, 100.0) * 0.01


## One twin throws ice and the other fire.
func _element() -> StringName:
	var other := partner()
	return KelvinState.ICE if other == null or home.x < other.home.x else KelvinState.FIRE


func partner() -> LinkedTwin:
	for enemy in field.enemies:
		if enemy is LinkedTwin and enemy != self and enemy.link == link:
			return enemy
	return null


func update(step: float, player: Player, combat: CombatField) -> void:
	_clock += step
	_left -= step
	position = home + Vector2(cos(_clock * 0.9) * minf(roam, 60.0), sin(_clock * 1.8) * 10.0)
	var other := partner()
	var offset := player.chest() - position
	side = (1 if other.position.x > position.x else -1) if other != null and not other.is_gone else (1 if offset.x > 0.0 else -1)
	_aim = 1 if offset.x > 0.0 else -1
	if offset.length() > SIGHT or not combat.can_see(position, player.chest()):
		_left = maxf(_left, 0.7)
		return
	warning = clampf(1.0 - _left / 0.45, 0.0, 1.0)
	if _left <= 0.0:
		_left = EVERY
		combat.threats.throw(position, offset.normalized() * 165.0, _element(), &"star", 5.0)


func fall() -> void:
	var other := partner()
	if other == null:
		return
	if other.is_gone:
		other.rest = INF
		rest = INF
	else:
		rest = GRACE


func draw_under(canvas: CanvasItem, time: float) -> void:
	var other := partner()
	if other == null:
		return
	if other.is_gone:
		# The light creeps back while its twin is away.
		if is_finite(other.rest):
			var part := 1.0 - other.rest / GRACE
			canvas.draw_line(position, position.lerp(other.position, part), Color(1.0, 0.9, 0.55, 0.8), 2.0)
			canvas.draw_arc(other.position, 18.0, -PI * 0.5, -PI * 0.5 + TAU * part, 28, Color(1.0, 0.9, 0.55, 0.9), 2.0)
	elif position.x < other.position.x:
		canvas.draw_line(position, other.position, Color(1.0, 0.85, 0.45, 0.25), 4.0)
		canvas.draw_line(position, other.position, Color(1.0, 0.95, 0.7, 0.75), 1.2)
		canvas.draw_circle(position.lerp(other.position, 0.5 + 0.5 * sin(time * 2.0)), 3.5, Color(1.0, 0.97, 0.8))


func pictures() -> Array[StringName]:
	return [&"twin"]


func look() -> Dictionary:
	# Wings up, level, down, level.
	var frame: int = [0, 1, 2, 1][int(_clock * 9.0) % 4]
	var other := partner() if field != null else null
	var since := EVERY - _left
	if _left < 0.45:
		frame = 3
	elif since < 0.16:
		frame = 4
	elif since < 0.4:
		frame = 5
	elif other != null and other.is_gone:
		frame = 7
	if is_hurt():
		frame = 6
	var turned := _aim * side if frame in [3, 4, 5] else 1
	return {"sheet": &"twin", "frame": frame, "size": Vector2(turned, 1) * (1.0 + 0.05 * warning)}
