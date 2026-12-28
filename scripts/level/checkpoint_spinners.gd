class_name CheckpointSpinners
extends Node2D
## The checkpoints of a level: a post with a bar on top. Flying past whips the bar around, faster the faster Kelvin
## is, and it settles level and lit. The build is the same everywhere; colors and the ends of the bar suit the world.

signal passed(at: Vector2)

const HUB := 50.0
const ARM := 18.0
const EDGE := Color("17122b")
const GREY := Color("6d6788")
## How far above a post he still sets it off.
const ABOVE := 150.0
## A jump longer than this in one step is a respawn or a portal, not a pass.
const MOST_STEP := 60.0
const SLOWEST := 13.0
const FASTEST := 46.0
const FULL_SPEED := 620.0

const LOOKS := {
	"": {"main": Color("9a5cff"), "light": Color("d9c2ff"), "pole": Color("8a82b4"), "ends": "orb"},
	"luminous_wilds": {"main": Color("b04dff"), "light": Color("6ff0e0"), "pole": Color("7f6a9a"), "ends": "leaf"},
	"ember_sanctum": {"main": Color("ff5a1e"), "light": Color("ffd27a"), "pole": Color("b0703c"), "ends": "flame"},
	"frost_citadel": {"main": Color("2f9fff"), "light": Color("d8f6ff"), "pole": Color("8fb4dc"), "ends": "crystal"},
	"astral_ruins": {"main": Color("ff5a92"), "light": Color("ffe6a8"), "pole": Color("c09a68"), "ends": "star"},
	"the_equinox": {"main": Color("9a5cff"), "light": Color("f3e2ff"), "pole": Color("a89ab8"), "ends": "crystal"},
}

class Post:
	var at := Vector2.ZERO
	var is_lit := false
	## Grows from 0 to 1 as it lights up.
	var glow := 0.0
	var angle := PI * 0.5
	var spin := 0.0
	var pop := 0.0
	## How hard he went by, from -1 to 1. Its sign is his direction.
	var push := 0.0
	var since := 9.0

var posts: Array[Post] = []
## The one he returns to, or -1.
var current := -1
var _look: Dictionary = LOOKS[""]
var _player: Player
var _before := Vector2.INF
var _time := 0.0


func build(places: Array[Vector2], theme: String, player: Player) -> void:
	_look = LOOKS.get(theme, LOOKS[""])
	_player = player
	posts.clear()
	for place in places:
		var post := Post.new()
		post.at = place
		posts.append(post)


func start_over() -> void:
	current = -1
	_before = Vector2.INF
	for post in posts:
		post.is_lit = false
		post.glow = 0.0
		post.angle = PI * 0.5
		post.spin = 0.0
		post.pop = 0.0
		post.since = 9.0


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var now := _player.global_position
	var last := _before
	_before = now
	if not last.is_finite() or last.distance_to(now) > MOST_STEP or now.x == last.x:
		return
	for i in posts.size():
		var at := posts[i].at
		if (last.x < at.x) != (now.x < at.x) and now.y < at.y + 10.0 and now.y > at.y - ABOVE:
			_pass(i, (now.x - last.x) / delta)


func _pass(index: int, speed: float) -> void:
	var post := posts[index]
	var power := clampf(absf(speed) / FULL_SPEED, 0.0, 1.0)
	post.push = signf(speed) * maxf(power, 0.25)
	post.spin = signf(speed) * lerpf(SLOWEST, FASTEST, power)
	post.since = 0.0
	current = index
	if not post.is_lit:
		post.is_lit = true
		post.pop = 1.0
		passed.emit(post.at)


func _process(delta: float) -> void:
	_time += delta
	for i in posts.size():
		var post := posts[i]
		post.since += delta
		post.pop = move_toward(post.pop, 0.0, delta * 1.5)
		post.glow = move_toward(post.glow, 0.0 if not post.is_lit else (1.0 if i == current else 0.55), delta * 6.0)
		post.spin *= exp(-1.7 * delta)
		if absf(post.spin) > 5.0:
			post.angle += post.spin * delta
		elif post.is_lit:
			# It swings into place, level.
			var off := wrapf(post.angle, -PI * 0.5, PI * 0.5)
			post.spin += (-off * 90.0 - post.spin * 7.0) * delta
			post.angle += post.spin * delta
	queue_redraw()


func _draw() -> void:
	for i in posts.size():
		_draw_post(posts[i], i == current)


func _draw_post(post: Post, is_current: bool) -> void:
	var main: Color = GREY.lerp(_look.main, post.glow)
	var light: Color = GREY.lightened(0.35).lerp(_look.light, post.glow)
	var pole: Color = (_look.pole as Color).darkened(0.25 * (1.0 - post.glow))
	# The wind of him going by rocks the whole post.
	var sway := post.push * 0.2 * exp(-post.since * 4.0) * cos(post.since * 17.0)
	_draw_wind(post, light)
	draw_set_transform(post.at, sway)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-8, -8), Vector2(8, -8), Vector2(12, 0)]), EDGE)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -1), Vector2(-7, -7), Vector2(7, -7), Vector2(10, -1)]), pole.darkened(0.3))
	draw_line(Vector2(-7, -7), Vector2(7, -7), pole.lightened(0.35), 1.4)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -6), Vector2(-3.4, -HUB), Vector2(3.4, -HUB), Vector2(5, -6)]), EDGE)
	draw_colored_polygon(PackedVector2Array([Vector2(-3.6, -7), Vector2(-2.2, -HUB), Vector2(2.2, -HUB), Vector2(3.6, -7)]), pole)
	draw_line(Vector2(-2.6, -8), Vector2(-1.5, -HUB), pole.lightened(0.45), 1.2)
	# Light climbs the post once it is on.
	draw_line(Vector2(0.6, -9), Vector2(0.4, lerpf(-9.0, -HUB, post.glow)), Color(light, post.glow), 1.6)
	var hub := Vector2(0, -HUB)
	if is_current or post.pop > 0.0:
		for ring in 4:
			draw_circle(hub, 12.0 + ring * 7.0 + post.pop * 10.0, Color(main, (0.05 + 0.015 * sin(_time * 3.0)) * post.glow + 0.05 * post.pop))
	_draw_blur(hub, post, main, light)
	var way := Vector2.from_angle(post.angle)
	draw_line(hub - way * ARM, hub + way * ARM, EDGE, 8.0)
	draw_line(hub - way * ARM, hub + way * ARM, main, 5.0)
	var side := way.orthogonal() * 1.3
	draw_line(hub - way * ARM + side, hub + way * ARM + side, light, 1.4)
	for end: float in [-1.0, 1.0]:
		_draw_end(hub + way * ARM * end, way * end, main, light, post.glow)
	draw_circle(hub, 7.2, EDGE)
	draw_circle(hub, 5.8, pole.lightened(0.15))
	draw_arc(hub, 3.4, PI * 0.5, PI * 1.5, 10, GREY.lerp(KelvinState.COLORS[KelvinState.ICE], post.glow), 2.6)
	draw_arc(hub, 3.4, -PI * 0.5, PI * 0.5, 10, GREY.lerp(KelvinState.COLORS[KelvinState.FIRE], post.glow), 2.6)
	if post.pop > 0.0:
		draw_arc(hub, 16.0 + (1.0 - post.pop) * 50.0, 0, TAU, 44, Color(light, post.pop), 3.0 * post.pop)
	draw_set_transform(Vector2.ZERO)
	if _look.ends == "flame" and post.glow > 0.0:
		for end: float in [-1.0, 1.0]:
			_draw_fire(post.at + (hub + way * ARM * end).rotated(sway), post, way.orthogonal() * end)


## Real fire in a bowl. It stands up when the bar is level, and streams behind when it whirls.
func _draw_fire(at: Vector2, post: Post, ahead: Vector2) -> void:
	var fast := clampf(absf(post.spin) / 30.0, 0.0, 1.0)
	var size := post.glow * (1.0 + 0.5 * post.pop)
	FlowBlast.light(self, at + Vector2(0, -8), (34.0 + 3.0 * sin(_time * 9.0 + at.x)) * size, Color(1.0, 0.5, 0.15, 0.7 * post.glow))
	var lift := (Vector2(0, -25.0) - ahead * signf(post.spin) * 26.0 * fast) * size
	for i in 9:
		var part := fposmod(_time * 1.9 + i / 9.0, 1.0)
		var spot := at + Vector2(sin(i * 2.4 + _time * 6.0) * 3.6 * (1.0 - part), -3.0) + lift * part
		SteamVent.puff(self, i, spot, (9.5 - 6.5 * part) * size, i * 1.3 + _time * 2.0, Color(1.0, lerpf(0.86, 0.22, part), lerpf(0.42, 0.05, part), (1.0 - part * part) * 0.95))
	for i in 4:
		var part := fposmod(_time * 0.8 + i * 0.27, 1.0)
		draw_rect(Rect2(at + Vector2(sin(i * 3.1 + _time * 2.0) * 9.0, -10.0 - 34.0 * part) * size, Vector2.ONE * 1.8), Color(1.0, 0.8, 0.4, 1.0 - part))


## Both ends leave a trail of light. At full speed the trails close into a disc.
func _draw_blur(hub: Vector2, post: Post, main: Color, light: Color) -> void:
	var fast := clampf((absf(post.spin) - 4.0) / 30.0, 0.0, 1.0)
	if fast <= 0.0:
		return
	draw_circle(hub, ARM + 6.0, Color(main, 0.22 * fast))
	var length := lerpf(0.5, PI * 0.95, fast) * -signf(post.spin)
	for end in 2:
		var from := post.angle + PI * end
		for i in 10:
			var left := 1.0 - i / 10.0
			var begin := from + length * i / 10.0
			draw_arc(hub, ARM + 2.0, begin, begin + length / 10.0, 5, Color(main.lerp(light, left), left * (0.35 + 0.65 * fast)), 1.5 + 6.5 * left)


## Streaks that rush after him, longer the faster he was.
func _draw_wind(post: Post, light: Color) -> void:
	if post.since > 0.45:
		return
	var age := post.since / 0.45
	var power := absf(post.push)
	var way := signf(post.push)
	for i in 9:
		var high := 6.0 + i * 7.0
		var late := fposmod(i * 0.37, 1.0) * 0.35
		var part := clampf((age - late) / (1.0 - late), 0.0, 1.0)
		var from := post.at + Vector2(way * (part * 150.0 * power + 4.0), -high)
		draw_line(from, from + Vector2(way * (14.0 + 52.0 * power) * (1.0 - part), 0), Color(light, (1.0 - part) * 0.85), 2.2 * (1.0 - part) + 0.4)
	if post.pop > 0.0:
		for i in 14:
			var out := Vector2(way * (0.7 + fposmod(i * 0.31, 1.0) * 1.5), sin(i * 2.7) * 0.9)
			var spot := post.at + Vector2(0, -HUB) + out * 70.0 * age * (0.5 + power) + Vector2(0, 34.0 * age * age)
			draw_circle(spot, 2.4 * (1.0 - age), Color(light, 1.0 - age))


func _draw_end(at: Vector2, way: Vector2, main: Color, light: Color, glow: float) -> void:
	var out := way.orthogonal()
	match _look.ends:
		"crystal":
			for grow: float in [1.6, 0.0]:
				draw_colored_polygon(PackedVector2Array([at + way * (11.0 + grow), at + out * (4.6 + grow), at - way * (5.0 + grow), at - out * (4.6 + grow)]), EDGE if grow > 0.0 else light)
			draw_colored_polygon(PackedVector2Array([at + way * 11.0, at + out * 4.6, at - way * 5.0]), Color.WHITE)
		"star":
			for grow: float in [1.8, 0.0]:
				var star := PackedVector2Array()
				for i in 10:
					star.append(at + way.rotated(TAU * i / 10.0) * ((8.4 if i % 2 == 0 else 3.8) + grow))
				draw_colored_polygon(star, EDGE if grow > 0.0 else light)
		"flame":
			# A bronze fire bowl with coals in it. The fire itself is drawn later, over everything.
			for grow: float in [1.7, 0.0]:
				var bowl := PackedVector2Array()
				for i in 9:
					bowl.append(at + Vector2.from_angle(PI * i / 8.0) * (7.6 + grow))
				draw_colored_polygon(bowl, EDGE if grow > 0.0 else Color("7c4322").lerp(Color("c97a35"), glow))
			draw_line(at + Vector2(-9.0, 0), at + Vector2(9.0, 0), EDGE, 4.4)
			draw_line(at + Vector2(-8.2, -0.4), at + Vector2(8.2, -0.4), Color("a3602f").lerp(Color("ffc06a"), glow), 2.2)
			for i in 3:
				draw_circle(at + Vector2(-4.0 + 4.0 * i, -2.0), 2.3, Color("3a1418").lerp(Color(1.0, 0.62 + 0.2 * sin(_time * 7.0 + i * 2.0), 0.22), maxf(glow, 0.32 + 0.12 * sin(_time * 2.0 + i))))
		"leaf":
			for grow: float in [1.6, 0.0]:
				draw_colored_polygon(PackedVector2Array([at + way * (12.0 + grow), at + way * 3.0 + out * (5.6 + grow), at - way * (4.0 + grow), at + way * 3.0 - out * (5.6 + grow)]), EDGE if grow > 0.0 else light)
			draw_line(at - way * 3.0, at + way * 10.0, main, 1.6)
		_:
			draw_circle(at, 6.4, EDGE)
			draw_circle(at, 5.0, light)
			draw_circle(at - Vector2(1.4, 1.4), 1.8, Color.WHITE)
