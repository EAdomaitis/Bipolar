class_name WorldBreath
extends RefCounted
## The one slow rhythm everything glowing shares. The world breathes in and out, the breath rolls
## across it from left to right, and music swells on top as wide, soft waves instead of flashes.
## Visual only. Anything that glows asks light_at() how bright it should be.

## Seconds in one breath when there is no beat to follow.
const PERIOD := 5.6
const SHORTEST := 4.0
## Game pixels from one bright place to the next.
const LENGTH := 1500.0
## Beats close together share a wave, so quick music flows rather than flickers.
const WAVE_GAP := 0.85
const WAVE_SPEED := 300.0
const WAVE_WIDTH := 150.0
const WAVE_LIFE := 2.6

## 0 breathed out, 1 breathed in, for things with no place of their own such as the sky.
var breath := 0.0
## How full the music is right now, rising and falling over seconds.
var swell := 0.0
## Where waves start: Kelvin, or the middle of a menu.
var center := Vector2.ZERO
var amount := 1.0
var reaction := 1.0
var _phase := 0.0
var _period := PERIOD
var _wanted := PERIOD
var _waves: Array[Dictionary] = []
var _since_wave := 9.0
var _since_beat := 9.0


func update(delta: float, loudness: float, release: float) -> void:
	_period = lerpf(_period, PERIOD if _since_beat > 3.0 else _wanted, 1.0 - exp(-delta * 0.4))
	_phase = fposmod(_phase + TAU * delta / _period, TAU)
	breath = _curve(_phase)
	var time := 0.45 if loudness > swell else release
	swell = lerpf(swell, loudness, 1.0 - exp(-delta / time))
	_since_wave += delta
	_since_beat += delta
	for wave in _waves:
		wave.age += delta
	_waves = _waves.filter(func(w: Dictionary) -> bool: return w.age < WAVE_LIFE)


## Each breath lasts a whole number of beats, so it stays in time without hitting every one.
func beat(strength: float) -> void:
	if _since_beat > 0.25 and _since_beat < 1.5:
		var length := _since_beat
		while length < SHORTEST:
			length *= 2.0
		_wanted = lerpf(_wanted, length, 0.25)
	_since_beat = 0.0
	if _since_wave < WAVE_GAP:
		return
	_since_wave = 0.0
	_waves.append({"at": center.x, "age": 0.0, "strength": strength})


## How bright things are at a place: about 0.1 breathed out, 0.5 breathed in, up to about 1 with music.
func light_at(x: float) -> float:
	var own := _curve(_phase - TAU * x / LENGTH)
	var music := swell * (0.25 + 0.35 * own)
	for wave in _waves:
		var part: float = wave.age / WAVE_LIFE
		var off: float = (absf(x - wave.at) - wave.age * WAVE_SPEED) / (WAVE_WIDTH * (1.0 + part))
		if absf(off) < 3.0:
			music += wave.strength * 0.42 * exp(-off * off) * sin(PI * pow(part, 0.7))
	# Loud music levels off gently instead of hitting a ceiling.
	return 1.25 * (1.0 - exp(-(0.10 + own * 0.42 * amount + music * reaction)))


## Soft at both ends, and a little longer going out than coming in.
static func _curve(phase: float) -> float:
	var part := fposmod(phase, TAU) / TAU
	return smoothstep(0.0, 0.42, part) * (1.0 - smoothstep(0.48, 1.0, part))
