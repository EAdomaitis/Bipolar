class_name WorldBreath
extends RefCounted
## The one slow rhythm everything glowing shares. The world breathes in and out, the breath rolls
## across it from left to right, and music swells on top as wide, soft waves instead of flashes.
## Visual only. Anything that glows asks light_at() how bright it should be.

## Seconds in one breath when there is no beat to follow.
const PERIOD := 5.6
## One breath is this many beats: two bars of most songs.
const BEATS := 8
## Where in a breath it is fullest, from 0 to 1.
const FULLEST := 0.45
## Game pixels from one bright place to the next.
const LENGTH := 1500.0
## Beats close together share a wave, so quick music flows rather than flickers.
const WAVE_GAP := 0.85
const WAVE_SPEED := 300.0
const WAVE_WIDTH := 150.0
const WAVE_LIFE := 2.6

## 0 breathed out, 1 breathed in, for things with no place of their own such as the sky.
var breath := 0.0
## How full the music is compared with the rest of the song, rising and falling over seconds.
var swell := 0.0
## Where waves start: Kelvin, or the middle of a menu.
var center := Vector2.ZERO
var amount := 1.0
var reaction := 1.0
var _phase := 0.0
var _period := PERIOD
var _waves: Array[Dictionary] = []
var _since_wave := 9.0
var _slow := 0.0
var _slow_span := SongEar.Span.new(0.10, 0.10)
var _presence := 0.0


## `fullness` is how much the song is doing now. `beat_length` is 0 when no beat is known.
func update(delta: float, fullness: float, release: float, beat_length := 0.0, to_beat := 0.0) -> void:
	_period = lerpf(_period, beat_length * BEATS if beat_length > 0.0 else PERIOD, 1.0 - exp(-delta * 0.5))
	_phase = fposmod(_phase + TAU * delta / _period, TAU)
	if beat_length > 0.0:
		# Eases the fullest moment of each breath onto a beat.
		var to_full := fposmod(FULLEST - _phase / TAU, 1.0) * _period
		var off := fposmod(to_full - to_beat + beat_length * 0.5, beat_length) - beat_length * 0.5
		_phase += TAU * off / _period * (1.0 - exp(-delta * 0.5))
	breath = _curve(_phase)
	# Even a song that never gets quiet has fuller and thinner moments. Those are stretched to the whole range.
	_slow = lerpf(_slow, fullness, 1.0 - exp(-delta / 0.6))
	_presence = move_toward(_presence, float(fullness > 0.0), delta / 1.2)
	if fullness > 0.0:
		_slow_span.learn(_slow, delta)
	var wanted := _slow_span.place(_slow) * _presence
	swell = lerpf(swell, wanted, 1.0 - exp(-delta / (0.45 if wanted > swell else release)))
	_since_wave += delta
	for wave in _waves:
		wave.age += delta
	_waves = _waves.filter(func(w: Dictionary) -> bool: return w.age < WAVE_LIFE)


func beat(strength: float) -> void:
	if _since_wave < WAVE_GAP:
		return
	_since_wave = 0.0
	_waves.append({"at": center.x, "age": 0.0, "strength": strength})


## How bright things are at a place: about 0.1 breathed out, 0.5 breathed in, up to about 1 with music.
func light_at(x: float) -> float:
	var own := _curve(_phase - TAU * x / LENGTH)
	var music := swell * (0.18 + 0.42 * own)
	for wave in _waves:
		var part: float = wave.age / WAVE_LIFE
		var off: float = (absf(x - wave.at) - wave.age * WAVE_SPEED) / (WAVE_WIDTH * (1.0 + part))
		if absf(off) < 3.0:
			music += wave.strength * 0.36 * exp(-off * off) * pow(sin(PI * pow(part, 0.7)), 2.0)
	# Loud music levels off gently instead of hitting a ceiling.
	return 1.25 * (1.0 - exp(-(0.10 + own * 0.42 * amount + music * reaction)))


## Soft at both ends, and a little longer going out than coming in.
static func _curve(phase: float) -> float:
	var part := fposmod(phase, TAU) / TAU
	return smoothstep(0.0, 0.42, part) * (1.0 - smoothstep(0.48, 1.0, part))
