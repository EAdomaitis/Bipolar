class_name BeatClock
extends RefCounted
## Counts a song's beats from its BPM, so the world always moves in time. The numbers come from
## data/music.json: `bpm`, `first_beat` (seconds into the song), and `accents` (how hard each beat of
## a repeating group lands, from 0 to 1). It follows the playing song, so it can never drift.

## Further off than this is a jump to another place in the song, not an uneven report.
const JUMP := 0.12

var beat_length := 0.0
var first_beat := 0.0
var accents: Array = [1.0]
## Seconds into the song, moving smoothly between the player's uneven reports.
var now := 0.0


## Returns false when the song has no known BPM.
func setup(song: Dictionary) -> bool:
	var bpm := float(song.get("bpm", 0.0))
	beat_length = 60.0 / bpm if bpm > 20.0 else 0.0
	first_beat = float(song.get("first_beat", 0.0))
	accents = song.get("accents", [1.0])
	if accents.is_empty():
		accents = [1.0]
	return is_known()


func is_known() -> bool:
	return beat_length > 0.0


func advance(delta: float, song_time: float) -> void:
	now += delta
	var off := song_time - now
	now = song_time if absf(off) > JUMP else now + off * minf(delta * 8.0, 1.0)


## Which beat this is, counted from the first one. The part after the point is how far to the next.
func beat() -> float:
	return (now - first_beat) / beat_length if is_known() else 0.0


## Jumps up on every beat, by its accent, then settles over `settle` seconds. From 0 to 1.
func pulse(settle: float) -> float:
	if not is_known() or beat() < 0.0:
		return 0.0
	var count := int(beat())
	return float(accents[count % accents.size()]) * exp(-(beat() - count) * beat_length / settle)


## The same, halfway between the beats, for small twinkling things.
func off_beat(settle: float) -> float:
	if not is_known() or beat() < 0.5:
		return 0.0
	return exp(-fposmod(beat() - 0.5, 1.0) * beat_length / settle)
