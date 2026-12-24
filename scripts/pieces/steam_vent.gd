class_name SteamVent
extends Piece
## {"at": on the ground, "reach", "every", "lasts", "offset"}. A column of steam that lifts Kelvin. In Fire State he
## rises much faster. With "every" at 0 it never stops.

const HALF := 22.0
const RISE := {KelvinState.ICE: 150.0, KelvinState.FLOW: 280.0, KelvinState.FIRE: 460.0}

var _at := Vector2.ZERO
var _reach := 0.0
var _clock := 0.0


func build() -> void:
	_at = point("at")
	_reach = number("reach", 200.0)


func start_over() -> void:
	_clock = number("offset", 0.0)


func strength() -> float:
	var every := number("every", 0.0)
	if every <= 0.0:
		return 1.0
	var at := fposmod(_clock, every) - (every - number("lasts", 1.4))
	return clampf(at * 6.0, 0.0, 1.0) if at > 0.0 else 0.0


func step(delta: float) -> void:
	_clock += delta
	var feet := player.global_position
	if strength() < 0.4 or absf(feet.x - _at.x) > HALF + 5.0 or feet.y > _at.y + 2.0 or feet.y < _at.y - _reach or player.is_aiming_rebound:
		return
	player.refresh_air()
	var top: float = RISE[player.temperature.state()]
	# It lets go softly near the top, so he bobs there instead of being thrown.
	top *= clampf((feet.y - (_at.y - _reach)) / 50.0, 0.25, 1.0)
	if player.velocity.y > -top:
		player.velocity.y = maxf(player.velocity.y - 6200.0 * delta, -top)


func _draw() -> void:
	draw_steam(self, _at, Vector2.UP, _reach, HALF, strength(), time)
	draw_rect(Rect2(_at.x - HALF, _at.y - 4, HALF * 2.0, 6), Color("241a2e"))
	for i in 4:
		draw_rect(Rect2(_at.x - HALF + 5 + i * 10, _at.y - 3, 5, 3), Color("ffb060") if strength() > 0.0 else Color("7a4a3a"))


## Rolling puffs. Kettle crabs use it too.
static func draw_steam(canvas: CanvasItem, at: Vector2, way: Vector2, reach: float, half: float, strength_: float, now: float) -> void:
	if strength_ <= 0.0:
		return
	var side := way.orthogonal()
	canvas.draw_polygon(PackedVector2Array([at + side * half, at + way * reach + side * half * 1.25, at + way * reach - side * half * 1.25, at - side * half]),
			PackedColorArray([Color(1.0, 0.93, 0.86, 0.34 * strength_), Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1.0, 0.93, 0.86, 0.34 * strength_)]))
	var count := int(reach / 16.0)
	for i in count:
		var part := fposmod(now * 1.5 + float(i) / count + sin(i * 12.9) * 0.04, 1.0)
		var spot := at + way * reach * part + side * sin(i * 7.3 + now * 3.0) * half * 0.7
		canvas.draw_circle(spot, (4.0 + 8.0 * part) * strength_, Color(1.0, 0.96, 0.92, 0.26 * (1.0 - part) * strength_))
