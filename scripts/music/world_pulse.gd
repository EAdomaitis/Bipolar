class_name WorldPulse
extends RefCounted
## What everything glowing shares: a steady light, and the song's hits rolling outward from Kelvin.
## Nothing here moves by a clock, so every change on screen is something in the music.
## Visual only. Anything that glows asks light_at() how bright it should be.

## Each hit starts at Kelvin and rolls outward this fast, in game pixels a second. It must cross the screen
## well inside one beat: when it took a whole beat, near and far lit up in turn and nobody saw a rhythm.
const SPEED := 3200.0
## How much of a hit is left this far away.
const FAR := 640.0
const LEFT := 0.85
## Hits are remembered in steps this long, to know what has reached each place.
const STEP := 1.0 / 60.0
const STEPS := 64
## The steady light, and how much fuller parts of the song and hits add to it.
const REST := 0.34
const SWELL := 0.08
const HIT := 0.85

## How full the music is compared with the rest of the song, rising and falling over seconds.
var swell := 0.0
## Where hits start: Kelvin, or the middle of a menu.
var center := Vector2.ZERO
var reaction := 1.0
## A smaller hit between the beats, the same everywhere.
var off_beat := 0.0
## The latest hits, newest at `_newest`.
var _pulses := PackedFloat32Array()
var _newest := 0
var _owed := 0.0
var _slow := 0.0
var _slow_span := SongEar.Span.new(0.10, 0.10)
var _presence := 0.0


func _init() -> void:
	_pulses.resize(STEPS)


## `fullness` is how much the song is doing now, and `pulse` how hard it is hitting. `release` is in seconds.
func update(delta: float, fullness: float, release: float, pulse := 0.0) -> void:
	# Even a song that never gets quiet has fuller and thinner moments. Those are stretched to the whole range.
	_slow = lerpf(_slow, fullness, 1.0 - exp(-delta / 0.6))
	_presence = move_toward(_presence, float(fullness > 0.0), delta / 1.2)
	if fullness > 0.0:
		_slow_span.learn(_slow, delta)
	var wanted := _slow_span.place(_slow) * _presence
	swell = lerpf(swell, wanted, 1.0 - exp(-delta / (0.45 if wanted > swell else release)))
	_owed += delta
	while _owed >= STEP * 0.999:
		_owed -= STEP
		_newest = (_newest + 1) % STEPS
		_pulses[_newest] = pulse


## How hard the music is hitting at a place, from 0 to 1. Places farther from Kelvin feel it a little later.
func pulse_at(x: float) -> float:
	var far := absf(x - center.x)
	var back := minf(far / SPEED / STEP, STEPS - 2.0)
	var whole := int(back)
	var value := lerpf(_pulses[posmod(_newest - whole, STEPS)], _pulses[posmod(_newest - whole - 1, STEPS)], back - whole)
	return value * lerpf(1.0, LEFT, minf(far / FAR, 1.0)) * reaction


## How bright things are at a place: about 0.35 at rest, up to about 1 on a hard hit.
func light_at(x: float) -> float:
	# Loud music levels off gently instead of hitting a ceiling.
	return 1.25 * (1.0 - exp(-(REST + swell * SWELL * reaction + pulse_at(x) * HIT)))
