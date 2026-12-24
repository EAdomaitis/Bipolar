class_name SongEar
extends RefCounted
## Learns a song while it plays, so quiet, busy and heavy songs all move the world.
## It splits the sound into layers from kick to cymbals. For each one it learns the usual range from
## low to high, what counts as a real spike, and how steady those spikes are. The steadiest layer
## leads the rhythm. Everything is relative to the song itself, never to a fixed loudness.

## A spike in the leading layer, from 0 to 1.
signal beat(strength: float)

## Low and high pitch of each layer.
const LAYERS := {
	"kick": Vector2(30, 90), "bass": Vector2(90, 250), "middle": Vector2(250, 2000),
	"bright": Vector2(2000, 5000), "high": Vector2(5000, 12000),
}
## Quieter than this is silence, and teaches it nothing.
const SILENCE := 0.00002
const REST := 0.13
## A spike must also be this much louder than just before, in decibels.
const LEAST_RISE := 2.0
## The beat is looked for between these lengths. Faster and slower songs are followed at half or double time.
const QUICKEST := 0.5
const LENGTHS := 100
const LENGTH_STEP := 0.005
## Seconds before old spikes stop counting. Long enough that one odd bar changes nothing.
const MEMORY := 16.0
## Spikes on half and quarter beats are evidence too. How much each part counts.
const PARTS := {1: 1.0, 2: 1.0, 4: 1.0}
## Something else has to be this much better before it changes its mind.
const CONVINCING := 1.15
const THINK_EVERY := 0.25
## How quickly a punch lands, in seconds. Fast enough to look like it is on the hit.
const LAND := 0.022

## The usual low and high of something, learned as it goes. Quick at first, then slowly.
class Span:
	var low := 0.0
	var high := 0.0
	var least := 1.0
	var age := 0.0
	var pace := 1.0

	func _init(least_width: float, learning: float) -> void:
		least = least_width
		pace = learning

	func learn(value: float, delta: float) -> void:
		if age == 0.0:
			low = value - least
			high = value + least * 0.5
		age += delta
		var step := pace * delta * (1.0 + 7.0 * exp(-age / 1.5))
		# Settles where one moment in eight is lower than `low`, and one in eight is higher than `high`.
		low += step * (0.12 - float(value < low))
		high += step * (0.88 - float(value < high))

	## Where a value sits in the usual range, from 0 to 1.
	func place(value: float) -> float:
		return clampf((value - low) / maxf(high - low, least), 0.0, 1.0) if age > 0.0 else 0.0


class Layer:
	var level := 0.0
	## Jumps up with every hit, by how hard it is, then settles softly. From 0 to 1.
	var punch := 0.0
	var range_db := Span.new(5.0, 7.0)
	## How strongly this layer usually jumps. Only jumps near the biggest ones count as spikes.
	var edge := 4.0
	## How many spikes it remembers, counted by strength. They fade with time.
	var weight := 0.0
	var last_spike := -99.0
	## For each part of a beat, and each length a beat might have, where the spikes point together.
	var _marks := {}
	var _faded_at := 0.0
	var _slow := -100.0
	var _rest := 0.0

	func _init() -> void:
		for part: int in PARTS:
			var row := PackedVector2Array()
			row.resize(LENGTHS)
			_marks[part] = row

	## Returns how strong a spike is happening right now, or 0.
	func hear(raw: float, now: float, delta: float, settle := 0.22) -> float:
		_rest -= delta
		punch *= exp(-delta / settle)
		if raw < SILENCE:
			level = 0.0
			_slow = -100.0
			return 0.0
		var db := linear_to_db(raw)
		range_db.learn(db, delta)
		level = range_db.place(db)
		if _slow < -99.0:
			_slow = db - edge * 2.0 # Sound after silence counts as a spike.
		var rise := db - _slow
		_slow = lerpf(_slow, db, 1.0 - exp(-delta / 0.09))
		if rise > 0.0:
			edge = maxf(edge + 9.0 * delta * (0.94 - float(rise < edge)), LEAST_RISE)
		var hit := clampf((rise - LEAST_RISE * 0.5) / (edge * 0.9), 0.0, 1.0) * smoothstep(0.1, 0.5, level)
		if hit > punch:
			punch = lerpf(punch, hit, 1.0 - exp(-delta / LAND))
		if rise < maxf(edge * 0.75, LEAST_RISE) or level < 0.35 or _rest > 0.0:
			return 0.0
		_rest = REST
		var strength := clampf(rise / (edge * 1.4), 0.4, 1.0)
		_remember(now, strength)
		return strength

	func _remember(now: float, strength: float) -> void:
		var fade := exp(-(now - _faded_at) / MEMORY)
		_faded_at = now
		last_spike = now
		weight = weight * fade + strength
		for part: int in PARTS:
			var row: PackedVector2Array = _marks[part]
			for i in LENGTHS:
				var length := (QUICKEST + i * LENGTH_STEP) / part
				row[i] = row[i] * fade + Vector2.from_angle(TAU * fposmod(now, length) / length) * strength
			_marks[part] = row

	## How well a beat of this length explains the spikes. Grows with both their number and their steadiness.
	func agrees(index: int) -> float:
		var sum := 0.0
		for part: int in PARTS:
			sum += _marks[part][index].length() * PARTS[part]
		return sum

	## 0 for random spikes, 1 for a perfect beat.
	func steadiness(index: int) -> float:
		return _marks[1][index].length() / weight if weight > 2.0 else 0.0

	## When a beat landed, by this layer's spikes.
	func beat_at(index: int) -> float:
		return _marks[1][index].angle() / TAU * (QUICKEST + index * LENGTH_STEP)


var layers := {}
## The layer that carries the rhythm.
var leader := "kick"
## How much is going on, from 0 to 1, compared with the rest of the song.
var fullness := 0.0
## The brightest layers, for small twinkling things.
var sparkle := 0.0
## Seconds a punch takes to settle.
var settle := 0.22
## The hits that drive the rhythm: the kick, or whatever leads when there is none.
var pulse := 0.0
var _time := 0.0
var _thought_at := 0.0
## Which length of beat it believes in, or -1.
var _beat := -1


func _init() -> void:
	for name: String in LAYERS:
		layers[name] = Layer.new()


## `raw` is the loudness of each layer right now.
func hear(raw: Dictionary, delta: float) -> void:
	_time += delta
	var sum := 0.0
	var total := 0.0
	for name: String in layers:
		var layer: Layer = layers[name]
		var spike := layer.hear(raw.get(name, 0.0), _time, delta, settle)
		if spike > 0.0 and name == leader:
			beat.emit(spike)
		# Layers that move a lot say more than ones that drone on.
		var lively := clampf(layer.range_db.high - layer.range_db.low, 1.0, 24.0)
		sum += layer.level * lively
		total += lively
	fullness = sum / total
	pulse = maxf(layers.kick.punch, layers[leader].punch)
	sparkle = maxf(layers.bright.level, layers.high.level)
	if _time - _thought_at >= THINK_EVERY:
		_thought_at = _time
		_think()


## All layers vote on the length of a beat. Then the steadiest one leads.
func _think() -> void:
	var current: Array[Layer] = []
	for name: String in layers:
		if _is_current(layers[name]) and layers[name].weight > 2.5:
			current.append(layers[name])
	if current.is_empty():
		return
	var best := -1
	var best_score := 0.0
	for i in LENGTHS:
		var score := 0.0
		for layer in current:
			score += layer.agrees(i)
		# Lengths next to the one it believes in are only fine tuning.
		if _beat >= 0 and absi(i - _beat) <= 4:
			score *= CONVINCING
		if score > best_score:
			best_score = score
			best = i
	_beat = best
	var lead: Layer = layers[leader]
	var to_beat := lead.steadiness(_beat) * CONVINCING if lead in current else 0.0
	for name: String in layers:
		if layers[name] in current and name != leader and layers[name].steadiness(_beat) > to_beat:
			leader = name
			to_beat = layers[name].steadiness(_beat) * CONVINCING


## A layer that has gone quiet cannot lead.
func _is_current(layer: Layer) -> bool:
	return _time - layer.last_spike < 4.0


## Seconds in one beat, or 0 while it does not know.
func beat_length() -> float:
	return QUICKEST + _beat * LENGTH_STEP if _beat >= 0 and _is_current(layers[leader]) else 0.0


## Seconds until the next beat should land.
func to_next_beat() -> float:
	var length := beat_length()
	return fposmod(layers[leader].beat_at(_beat) - _time, length) if length > 0.0 else 0.0
