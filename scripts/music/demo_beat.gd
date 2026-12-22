class_name DemoBeat
extends RefCounted
## A short original loop made from simple waves, used until a real song is chosen.

const RATE := 22050
const BPM := 120.0
const BASS := [45, 45, 48, 45, 41, 41, 43, 43]
const LEAD := [69, 72, 76, 72, 81, 76, 72, 76, 65, 69, 72, 69, 67, 71, 74, 79]


static func create() -> AudioStreamWAV:
	var eighth := 30.0 / BPM
	var total := int(16 * eighth * RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 3
	for i in total:
		var t := float(i) / RATE
		var beat_t := fmod(t, eighth * 2.0)
		var note := int(t / eighth)
		var note_t := fmod(t, eighth)
		var kick := sin(TAU * (48.0 * beat_t + 5.0 * (1.0 - exp(-beat_t * 28.0)))) * exp(-beat_t * 9.0) * 0.55
		var bass_phase := fmod(t * _hertz(BASS[note / 2]), 1.0)
		var bass := (absf(bass_phase * 4.0 - 2.0) - 1.0) * exp(-note_t * 4.0) * 0.22
		var lead := (0.1 if fmod(t * _hertz(LEAD[note]), 1.0) < 0.25 else -0.1) * exp(-note_t * 9.0)
		var hat := noise.randf_range(-0.09, 0.09) * exp(-note_t * 60.0) * float(note % 2)
		var fade := minf(1.0, minf(note_t, eighth - note_t) * 300.0)
		data.encode_s16(i * 2, int(clampf(kick + (bass + lead) * fade + hat, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = total
	return stream


static func _hertz(midi_note: int) -> float:
	return 440.0 * pow(2.0, (midi_note - 69) / 12.0)
