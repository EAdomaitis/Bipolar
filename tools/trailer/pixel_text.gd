extends Node2D
## Bipolar's trailer lettering: our own 5x7 pixel letters, white fading to violet, with a dark edge.
## Put words in {braces} to make them gold. Pops in, then pulses gently on every beat.

const GLYPHS := {
	"A": [14, 17, 17, 31, 17, 17, 17], "B": [30, 17, 17, 30, 17, 17, 30], "C": [14, 17, 16, 16, 16, 17, 14],
	"D": [30, 17, 17, 17, 17, 17, 30], "E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 14], "H": [17, 17, 17, 31, 17, 17, 17], "I": [14, 4, 4, 4, 4, 4, 14],
	"J": [7, 2, 2, 2, 2, 18, 12], "K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17], "N": [17, 25, 21, 19, 17, 17, 17], "O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16], "Q": [14, 17, 17, 17, 21, 18, 13], "R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30], "T": [31, 4, 4, 4, 4, 4, 4], "U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4], "W": [17, 17, 17, 21, 21, 27, 17], "X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4], "Z": [31, 1, 2, 4, 8, 16, 31],
	"0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 6, 8, 16, 31],
	"3": [30, 1, 1, 14, 1, 1, 30], "4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
	"6": [14, 16, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8], "8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
	".": [0, 0, 0, 0, 0, 0, 4], ",": [0, 0, 0, 0, 0, 4, 8], "'": [4, 4, 8, 0, 0, 0, 0], "\"": [10, 10, 20, 0, 0, 0, 0],
	"!": [4, 4, 4, 4, 4, 0, 4], "?": [14, 17, 1, 6, 4, 0, 4], "-": [0, 0, 0, 14, 0, 0, 0], "/": [1, 1, 2, 4, 8, 16, 16],
	"&": [12, 18, 20, 8, 21, 18, 13], " ": [0, 0, 0, 0, 0, 0, 0],
}
const WHITE := Color("fbf6ff")
const VIOLET := Color("c3a4ff")
const GOLD := Color("ffe9a8")
const AMBER := Color("ffb84d")
const EDGE := Color("150b30")

## Each: {"text": String, "size": game pixels per letter pixel, "y": center height}
var lines: Array[Dictionary] = []
var age := 0.0
var beat := 0.4


func _process(delta: float) -> void:
	age += delta / maxf(Engine.time_scale, 0.01)
	queue_redraw()


func _draw() -> void:
	var pop := 1.0 + 0.22 * exp(-age * 16.0) + 0.02 * exp(-fposmod(age, beat) * 12.0)
	for line in lines:
		var plain: String = line.text.replace("{", "").replace("}", "")
		var width := (plain.length() * 6 - 1) * float(line.size)
		draw_set_transform(Vector2(320, line.y), 0.0, Vector2(pop, pop))
		# The dark edge goes under every letter first, so letters never cut into each other.
		for passes: int in [0, 1]:
			_draw_line(line, Vector2(-width * 0.5, -3.5 * line.size), passes == 0)
	draw_set_transform(Vector2.ZERO)


func _draw_line(line: Dictionary, at: Vector2, edge: bool) -> void:
	var size: float = line.size
	var gold := false
	var grow := maxf(size * 0.6, 1.5)
	for letter: String in line.text:
		if letter in "{}":
			gold = letter == "{"
			continue
		var rows: Array = GLYPHS.get(letter, GLYPHS["?"])
		for y in 7:
			for x in 5:
				if rows[y] & (16 >> x):
					var spot := Rect2(at + Vector2(x, y) * size, Vector2(size, size))
					if edge:
						draw_rect(spot.grow(grow).grow_side(SIDE_BOTTOM, size * 0.5), EDGE)
					else:
						draw_rect(spot, (GOLD if gold else WHITE).lerp(AMBER if gold else VIOLET, clampf((y - 2) / 4.0, 0.0, 1.0)))
		at.x += size * 6.0
