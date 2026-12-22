extends Node2D
## The trailer's words. Captions are one or two small lines along the bottom, over the action,
## so the picture always stays visible. Words in {braces} take the accent color.

const WHITE := Color("fbf6ff")
const VIOLET := Color("c3a4ff")
const EDGE := Color("0d0720")

## Each: {"text", "size": game pixels per letter pixel, "y": center height}
var lines: Array[Dictionary] = []
var accent := Color("ffd27a")
var age := 0.0


func _process(delta: float) -> void:
	age += delta
	queue_redraw()


func _draw() -> void:
	modulate.a = clampf(age / 0.12, 0.0, 1.0)
	for line in lines:
		var size: float = line.size
		var plain: String = line.text.replace("{", "").replace("}", "")
		var at := Vector2(320.0 - PixelLetters.width(plain, size) * 0.5, line.y - 3.5 * size)
		var big := size >= 5.0
		for passes: int in [0, 1]:
			var spot := at
			var inside := false
			for letter: String in line.text:
				if letter in "{}":
					inside = letter == "{"
					continue
				if passes == 0:
					_edge(letter, spot, size, 2.0 if big else 1.0)
				elif big and not inside:
					_shaded(letter, spot, size)
				else:
					PixelLetters.draw(self, letter, spot, size, accent if inside else WHITE)
				spot.x += size * 6.0


func _edge(letter: String, at: Vector2, size: float, grow: float) -> void:
	var rows: Array = PixelLetters.GLYPHS.get(letter, PixelLetters.GLYPHS["?"])
	for y in 7:
		for x in 5:
			if rows[y] & (16 >> x):
				draw_rect(Rect2(at + Vector2(x, y) * size, Vector2(size, size)).grow(grow).grow_side(SIDE_BOTTOM, grow * 0.5), EDGE)


## Large letters fade from white to violet.
func _shaded(letter: String, at: Vector2, size: float) -> void:
	var rows: Array = PixelLetters.GLYPHS.get(letter, PixelLetters.GLYPHS["?"])
	for y in 7:
		for x in 5:
			if rows[y] & (16 >> x):
				draw_rect(Rect2(at + Vector2(x, y) * size, Vector2(size, size)), WHITE.lerp(VIOLET, clampf((y - 2) / 4.0, 0.0, 1.0)))
