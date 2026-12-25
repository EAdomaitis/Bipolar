class_name StateEffect
extends Node2D
## What surrounds Kelvin: a steady aura in each state and a burst when he changes. Visual only.
## Fire whips and flickers, Ice opens into snowflakes, and Flow throws violet streaks.

const MAX_STREAKS := 120
const AURA_PER_SECOND := {KelvinState.FLOW: 0.0, KelvinState.ICE: 9.0, KelvinState.FIRE: 46.0}
const RING_TIME := 0.45
## How long fire keeps pouring out after he ignites.
const FLARE_TIME := 0.4

var state := KelvinState.FLOW
var fire := Flames.new()
var snow := Snowflakes.new()
var _front := Flames.new()
var _player: Player
var _streaks: Array[Dictionary] = []
var _ring := 0.0
var _flare := 0.0
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(player: Player) -> void:
	_player = player
	_rng.seed = 11
	show_behind_parent = true
	add_child(fire)
	add_child(snow)
	# Only a few licks pass in front of him, so he stays easy to see.
	_front.z_index = 1
	add_child(_front)


## The burst when Kelvin changes. `power` above 1 is for something bigger, like overheating.
func burst(new_state: StringName, power := 1.0) -> void:
	state = new_state
	var chest := _player.shown_chest()
	match state:
		KelvinState.FIRE:
			_flare = FLARE_TIME * power
			fire.burst(chest, int(34 * power), 300.0 * power, 34.0)
			_front.burst(chest + Vector2(0, 8), int(7 * power), 150.0 * power, 20.0)
		KelvinState.ICE:
			snow.bloom(chest, 96.0 * sqrt(power))
			snow.burst(chest, int(20 * power), 260.0 * power, 17.0)
		_:
			_ring = RING_TIME
			for i in 34:
				var out := Vector2.from_angle(TAU * i / 34.0 + _rng.randf_range(-0.1, 0.1))
				if _streaks.size() < MAX_STREAKS:
					_streaks.append({"at": chest + out * 8.0, "velocity": out * _rng.randf_range(70.0, 210.0),
							"life": _rng.randf_range(0.35, 0.7), "age": 0.0, "size": _rng.randf_range(1.0, 2.2)})


func _process(delta: float) -> void:
	if _player == null:
		return
	_ring = move_toward(_ring, 0.0, delta)
	_flare = move_toward(_flare, 0.0, delta)
	var speed := _player.velocity.length()
	_owed += AURA_PER_SECOND[state] * delta * (1.0 + speed * 0.003 + _flare * 9.0)
	while _owed >= 1.0:
		_owed -= 1.0
		var spot := _player.shown_at() + Vector2(_rng.randf_range(-9.0, 6.0) * _player.facing, _rng.randf_range(-40.0, -4.0))
		if state == KelvinState.FIRE:
			var kick := Vector2(_rng.randf_range(-70.0, 70.0), _rng.randf_range(-60.0, 20.0)) * (1.0 + _flare * 3.0)
			fire.add(spot, _player.velocity * 0.25 + kick, _rng.randf_range(0.2, 0.45), _rng.randf_range(13.0, 25.0) * (1.0 + _flare))
			if _rng.randf() < 0.12:
				_front.add(spot + Vector2(0, 10), _player.velocity * 0.6 + kick * 0.4, 0.22, _rng.randf_range(8.0, 13.0))
		else:
			snow.add(spot, _player.velocity * 0.1 + Vector2(_rng.randf_range(-26.0, 26.0), _rng.randf_range(-24.0, 4.0)),
					_rng.randf_range(0.5, 1.0), _rng.randf_range(7.0, 13.0), 2.0, 40.0)
	for bit in _streaks:
		bit.age += delta
		bit.velocity *= exp(-2.6 * delta)
		bit.at += bit.velocity * delta
	_streaks = _streaks.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	queue_redraw()


func _draw() -> void:
	var color: Color = KelvinState.COLORS[KelvinState.FLOW]
	var bright: Color = KelvinState.BRIGHT[KelvinState.FLOW]
	for bit in _streaks:
		var part: float = bit.age / bit.life
		draw_line(bit.at, bit.at - bit.velocity * 0.05, Color(color.lerp(bright, 1.0 - part), 1.0 - part * part), bit.size)
	if _ring > 0.0 and _player != null:
		var grown := 1.0 - _ring / RING_TIME
		draw_arc(_player.shown_chest(), 10.0 + 46.0 * sqrt(grown), 0.0, TAU, 48, Color(bright, (1.0 - grown) * 0.9), 3.0 * (1.0 - grown) + 0.5)
