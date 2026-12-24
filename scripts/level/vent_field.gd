class_name VentField
extends Node2D
## Frost vents: grates that blow a blast of cold on a steady beat. They hiss before each one. A blast
## cools Kelvin one step, so it is a trap when he is cold and a handy way into Ice State when he is not.

## A blast is starting.
signal blew(at: Vector2)

const WARN_TIME := 0.55
const HALF := 11.0
const GROW_TIME := 0.10
const WAYS := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const BODY := Vector2(16, 40)
const METAL := Color("2a3560")
const METAL_LIGHT := Color("8fb4e8")

var vents: Array[Dictionary] = []
var _player: Player
var _snow := Snowflakes.new()
var _clock := 0.0
var _time := 0.0
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


func build(level: LevelData, player: Player) -> void:
	vents = level.vents
	_player = player
	_rng.seed = 6
	add_child(_snow)


func start_over() -> void:
	_clock = 0.0


## Seconds until a vent blows. Zero or less while it is blowing.
func wait_of(vent: Dictionary) -> float:
	var at := fposmod(_clock + vent.offset, vent.every)
	return vent.every - vent.lasts - at


## How much of its reach the blast fills, 0 to 1.
func strength_of(vent: Dictionary) -> float:
	var wait := wait_of(vent)
	return 0.0 if wait > 0.0 else minf(minf(-wait / GROW_TIME, 1.0), (vent.lasts + wait) / GROW_TIME)


func area_of(vent: Dictionary) -> Rect2:
	var way: Vector2 = WAYS[vent.way]
	return Rect2(vent.at, Vector2.ZERO).expand(vent.at + way * vent.reach * clampf(strength_of(vent), 0.0, 1.0)).grow_individual(
			absf(way.y) * HALF, absf(way.x) * HALF, absf(way.y) * HALF, absf(way.x) * HALF)


func _physics_process(delta: float) -> void:
	if _player == null or _player.is_out or vents.is_empty():
		return
	var before := vents.map(wait_of)
	_clock += delta * (ReboundField.AIM_SPEED if _player.is_aiming_rebound else 1.0)
	var body := Rect2(_player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)
	for i in vents.size():
		if before[i] > 0.0 and wait_of(vents[i]) <= 0.0:
			blew.emit(vents[i].at)
		if strength_of(vents[i]) > 0.3 and area_of(vents[i]).intersects(body):
			_player.hurt(_push_from(vents[i]), KelvinState.ICE)
			if _player.is_out:
				return


## A sideways blast blows him along. An upright one throws him back the way he came.
func _push_from(vent: Dictionary) -> Vector2:
	var way: Vector2 = WAYS[vent.way]
	return _player.global_position - way if way.x != 0.0 else _player.global_position + Vector2(_player.facing, 0)


func _process(delta: float) -> void:
	if vents.is_empty():
		return
	_time += delta
	_owed += delta * 70.0
	var count := int(_owed)
	_owed -= count
	for vent in vents:
		var way: Vector2 = WAYS[vent.way]
		var wait := wait_of(vent)
		if wait > WARN_TIME:
			continue
		for i in count if wait <= 0.0 else mini(count, _rng.randi() % 2):
			var out := way.orthogonal() * _rng.randf_range(-HALF, HALF) * 0.8
			var speed: float = vent.reach / 0.32 if wait <= 0.0 else 60.0
			_snow.add(vent.at + out, way * speed * _rng.randf_range(0.7, 1.1) + out * 2.0, 0.42, _rng.randf_range(6.0, 13.0), 0.6, 0.0)
	queue_redraw()


func _draw() -> void:
	for vent in vents:
		var way: Vector2 = WAYS[vent.way]
		var side := way.orthogonal()
		var strength := strength_of(vent)
		if strength > 0.0:
			var far: Vector2 = vent.at + way * vent.reach * strength
			for layer: Array in [[1.25, 0.16], [0.85, 0.24], [0.4, 0.42]]:
				var wide: float = HALF * layer[0] * (1.0 + 0.07 * sin(_time * 50.0))
				draw_polygon(PackedVector2Array([vent.at + side * wide * 0.8, far + side * wide * 1.2, far - side * wide * 1.2, vent.at - side * wide * 0.8]),
						PackedColorArray([Color(0.85, 0.97, 1.0, layer[1] * 1.6), Color(0.6, 0.86, 1.0, 0.0), Color(0.6, 0.86, 1.0, 0.0), Color(0.85, 0.97, 1.0, layer[1] * 1.6)]))
		var warm := clampf(1.0 - wait_of(vent) / WARN_TIME, 0.0, 1.0) if strength <= 0.0 else 1.0
		draw_circle(vent.at, 14.0 + 8.0 * warm, Color(0.4, 0.75, 1.0, 0.14 + 0.24 * warm))
		draw_set_transform(vent.at, way.angle() + PI * 0.5)
		draw_rect(Rect2(-HALF - 6, -4, HALF * 2 + 12, 12), Color("0a0f28"))
		draw_rect(Rect2(-HALF - 5, -3, HALF * 2 + 10, 10), METAL)
		draw_rect(Rect2(-HALF - 5, -3, HALF * 2 + 10, 2), METAL_LIGHT)
		for x: float in [-HALF - 5, HALF + 1]:
			draw_rect(Rect2(x, -3, 4, 10), METAL_LIGHT)
		for i in 5:
			draw_rect(Rect2(-HALF + 1 + i * 4.6, 0, 2.6, 6), Color("2f7fd0").lerp(Color.WHITE, warm))
		draw_set_transform(Vector2.ZERO)
