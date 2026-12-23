class_name PixelLetters
extends RefCounted
## Bipolar's own 5x7 pixel letters. Capitals, numbers and basic punctuation only.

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
	":": [0, 4, 0, 0, 0, 4, 0], "<": [2, 4, 8, 16, 8, 4, 2], ">": [8, 4, 2, 1, 2, 4, 8], "+": [0, 4, 4, 31, 4, 4, 0],
	"%": [24, 25, 2, 4, 8, 19, 3], "(": [2, 4, 8, 8, 8, 4, 2], ")": [8, 4, 2, 2, 2, 4, 8],
}


static func width(text: String, size: float) -> float:
	return maxf(text.length() * 6 - 1, 0) * size


## Draws text with its top left corner at `at`. `size` is the width of one letter pixel.
static func draw(canvas: CanvasItem, text: String, at: Vector2, size: float, color: Color) -> void:
	for letter in text:
		var rows: Array = GLYPHS.get(letter, GLYPHS["?"])
		for y in 7:
			for x in 5:
				if rows[y] & (16 >> x):
					canvas.draw_rect(Rect2(at + Vector2(x, y) * size, Vector2(size, size)), color)
		at.x += size * 6.0


## Text centered on `at.x`, with a dark edge so it reads over anything.
static func draw_centered(canvas: CanvasItem, text: String, at: Vector2, size: float, color: Color) -> void:
	draw_shaded(canvas, text, at - Vector2(width(text, size) * 0.5, 0), size, color)


static func draw_shaded(canvas: CanvasItem, text: String, at: Vector2, size: float, color: Color) -> void:
	draw(canvas, text, at + Vector2(size, size), size, Color(0.05, 0.03, 0.12, color.a * 0.85))
	draw(canvas, text, at, size, color)
