class_name LevelBot
extends PlayerControls
## Plays the tutorial levels like a person would, one simple instruction at a time.
## The tests use it to prove every level can be finished, and it can perform for a video.

## Held actions as letters: l r u d directions, j jump, s dash, k rebound, a attack, t turbo.
var keys := ""
var room: MovementRoom
var has_given_up := false
var _before := ""
var _limit := 0
## Which way he last turned, and how many steps ago. Nobody turns round many times a second, so the bot may not either.
var _way := 0.0
var _since_turn := 99
var turns_refused := 0
const TURN_WAIT := 10
## One quick correction is human. A second one this soon after it is a twitch.
const QUICK_WAIT := 45
var _since_quick := 99


func _init(target: MovementRoom) -> void:
	room = target
	# Its instructions only fit an unbroken run.
	room.player.respawned.connect(func() -> void: has_given_up = true)


func poll() -> void:
	move = _steady(float(keys.contains("r")) - float(keys.contains("l")))
	up = keys.contains("u")
	down = keys.contains("d")
	jump_held = keys.contains("j")
	jump_pressed = jump_held and not _before.contains("j")
	dash_held = keys.contains("s")
	dash_pressed = dash_held and not _before.contains("s")
	rebound_held = keys.contains("k")
	rebound_pressed = rebound_held and not _before.contains("k")
	attack_held = keys.contains("a")
	attack_pressed = attack_held and not _before.contains("a")
	turbo_held = keys.contains("t")
	_before = keys


## Turning is free, and so is one quick change of mind. After that he stands still until he has had time to mean it.
## In a rebound the direction is his aim, not his feet.
func _steady(wanted: float) -> float:
	_since_turn += 1
	_since_quick += 1
	if wanted == 0.0 or room.player.is_aiming_rebound:
		return wanted
	if wanted == -_way:
		if _since_turn < TURN_WAIT:
			if _since_quick < QUICK_WAIT:
				turns_refused += 1
				return 0.0
			_since_quick = 0
		_since_turn = 0
	_way = wanted
	return wanted


func x() -> float:
	return room.player.global_position.x


func _step() -> bool:
	_limit += 1
	if _limit > 60 * 100:
		has_given_up = true
	if has_given_up or room.trial != null and room.trial.phase == TimeTrial.Phase.DONE:
		keys = ""
		return false
	await room.get_tree().physics_frame
	return true


func wait(steps: int, held := "") -> void:
	for i in steps:
		keys = held
		if not await _step():
			return


## Runs until he is past `to`.
func go(to: float, held := "s") -> void:
	var way := "r" if to > x() else "l"
	while (to - x()) * (1.0 if way == "r" else -1.0) > 0.0:
		keys = way + held
		if not await _step():
			return


## Jumps and steers until he lands. Lets go of the direction above `over`, to land there.
func jump(held := "rs", steps := 22, over := INF) -> void:
	var count := 0
	while count < 4 or not room.player.is_on_floor():
		keys = held + ("j" if count < steps else "")
		if absf(over - x()) < 8.0:
			keys = keys.replace("r", "").replace("l", "")
		count += 1
		if not await _step() or count > 240:
			return


## Runs onto a slope, rides it and jumps right at the lip. Ends when he lands.
func slide(way := "r") -> void:
	var player := room.player
	await until(func() -> bool: return player.ride != null, way)
	await until(func() -> bool: return player.ride == null or player.ride.length - player.ride_at < player.ride_speed * 0.08, way)
	await until(func() -> bool: return player.ride == null, way + "j")
	await until(func() -> bool: return player.is_on_floor(), way)


## Wall jumps up between two walls until his feet are above `to`.
func climb(to: float, past := INF) -> void:
	var count := 0
	while room.player.global_position.y > to and x() < past:
		var player := room.player
		var side := player.wall_side if player.wall_side != 0 else player.facing
		var can_jump := player.is_on_floor() or player.wall_side != 0 or player.velocity.y < 0.0
		keys = ("r" if side > 0 else "l") + ("j" if can_jump and count % 12 < 8 else "")
		count += 1
		if not await _step():
			return


## Jumps, rebounds off the next thing in reach, and launches along `aim` (letters).
func grab(aim: String, held := "rs", from_ground := true, reach := 50.0) -> void:
	var count := 0
	var jumped := -1
	while true:
		var player := room.player
		if from_ground and jumped < 0 and player.is_on_floor():
			jumped = count
		var target := player.rebound_field.nearest(player.chest(), reach)
		if target != null and not player.is_on_floor():
			break
		keys = held + ("j" if jumped >= 0 and count - jumped < 22 else "")
		count += 1
		if not await _step() or count > 150:
			return
	# Straight up needs a moment longer, until the last sideways key is forgotten.
	for i in 18 if aim == "u" else 9:
		keys = aim + "k" + ("s" if held.contains("s") else "")
		if not await _step():
			return
	await until(func() -> bool: return not room.player.is_aiming_rebound, aim + ("s" if held.contains("s") else ""))


## Stands still and shoots until an enemy is gone.
func shoot(index: int) -> void:
	var enemy := room.combat.enemies[index]
	var count := 0
	while not enemy.is_gone:
		var way := "r" if enemy.position.x > x() else "l"
		var is_facing := room.player.facing == (1 if way == "r" else -1)
		keys = ("" if is_facing else way) + ("a" if count % 6 < 3 else "")
		count += 1
		if not await _step():
			return


## The nth target of the room.
func target(index: int) -> Piece:
	return room.pieces.targets()[index]


func are_broken(which: Array) -> bool:
	return which.all(func(i: int) -> bool: return target(i).get("is_broken"))


## Stands still and taps at each of these targets until they are all broken.
func pop(which: Array) -> void:
	var count := 0
	while not are_broken(which):
		var left := which.filter(func(i: int) -> bool: return not target(i).get("is_broken"))
		var at: Vector2 = target(left[0]).call("place")
		var way := "r" if at.x > x() else "l"
		var is_level := absf(at.y - room.player.chest().y) < 26.0
		keys = way if room.player.facing != (1 if way == "r" else -1) else "a" if is_level and count % 8 < 3 else ""
		count += 1
		if not await _step():
			return


## Taps the attack toward `way` until the nth switch of the room is on.
func flip(way: String, index: int) -> void:
	var piece: Piece = room.pieces.pieces.filter(func(p: Piece) -> bool: return "is_on" in p)[index]
	var count := 0
	while not piece.get("is_on"):
		keys = way if room.player.facing != (1 if way == "r" else -1) else "a" if count % 40 < 4 else ""
		count += 1
		if not await _step():
			return


## Turns to face `way` ("l" or "r"), then holds the attack until it is charged and lets go.
func charge(way := "r", held := "") -> void:
	while room.player.facing != (1 if way == "r" else -1):
		keys = way
		if not await _step():
			return
	await wait(3)
	await until(func() -> bool: return room.player.attack.charge >= 1.0, "a" + held)
	await wait(2)


## Sets the arena's dials.
func dial(to: Dictionary) -> void:
	for one in room.level.dials:
		if to.has(one.key):
			Dials.change(Game.level.id, one, to[one.key])
	Dials.apply(Game.level.id, room.level.dials, room.player.tuning)


## Bounces in place until one bounce goes high enough, then steers over to a platform and lands on it.
func bounce_to(spot: Vector2) -> void:
	var player := room.player
	var home := x()
	await until(func() -> bool: return player.is_on_floor())
	await wait(16, "j")
	while true:
		var rise := maxf(-player.velocity.y, 0.0)
		var top := player.global_position.y - rise * rise / (2.0 * player.tuning.rise_gravity())
		var aim := spot.x if top < spot.y - 24.0 or absf(player.global_position.y - spot.y) < 90.0 and player.global_position.y < spot.y else home
		keys = "" if absf(aim - x()) < 10.0 else "r" if aim > x() else "l"
		if absf(player.global_position.y - spot.y) < 3.0 and absf(x() - spot.x) < 70.0 and player.velocity.y <= 0.0:
			return
		if not await _step():
			return


## Flies from sill to sill, tapping jump whenever he sinks too low.
func flap(spots: Array) -> void:
	var player := room.player
	var since := 99
	for spot: Vector2 in spots:
		while x() < spot.x:
			since += 1
			var is_low := player.global_position.y > spot.y - 14.0 and player.velocity.y > -40.0
			if player.is_on_floor():
				is_low = true
			if is_low and since > 17:
				since = 0
			keys = "r" + ("j" if since < 15 else "")
			if not await _step():
				return
		# Standing on a sill gives him all his jumps again.
		await until(func() -> bool: return player.is_on_floor())


## Lets a charged shot take his ice or fire, if he has any.
func shed(way := "r") -> void:
	if not in_state(KelvinState.FLOW):
		await charge(way)


## Waits for something to become true.
func until(is_true: Callable, held := "") -> void:
	while not is_true.call():
		keys = held
		if not await _step():
			return


## Walks into an upright frost vent on purpose and waits there for its cold.
func cross_vent(at: float) -> void:
	await go(at, "")
	await until(func() -> bool: return in_state(KelvinState.ICE))


## Waits at `from` until every vent there leaves enough time, then runs past them to `to`.
func pass_vents(from: float, to: float, which: Array) -> void:
	await go(from, "")
	var field := room.vents
	await until(func() -> bool: return which.all(func(i: int) -> bool:
		var vent := field.vents[i]
		var far := absf(vent.at.x - x())
		var wait := field.wait_of(vent)
		return wait > far / 300.0 + 0.15 or (wait <= 0.0 and wait + vent.lasts < maxf(far - 25.0, 0.0) / 500.0)))
	await go(to)


## Drops off a ledge behind him, runs up and jumps a gap, landing at each of `spots` in turn.
## A jump that would fall short gets a dash in the air.
func leap(back: float, edge: float, spots: Array) -> void:
	await go(back, "")
	await until(func() -> bool: return room.player.is_on_floor())
	await go(edge)
	for spot: float in spots:
		await until(func() -> bool: return room.player.is_on_floor())
		await wait(1, "rs")
		await wait(18, "rsj")
		await wait(2, "rj")
		var held := "rs" if spot - x() > 130.0 else "r"
		while not room.player.is_on_floor():
			keys = held if x() < spot - 6.0 else ""
			if not await _step():
				return


## Fights a boss until it falls. `most` is in seconds.
func fight(index: int, most := 150.0) -> void:
	var boss := room.combat.enemies[index]
	var bot := BossBot.new(room, boss)
	_limit = -int(most * 60.0)
	while not boss.is_gone:
		keys = bot.keys()
		if OS.get_environment("TRACE") != "" and _limit % 20 == 0:
			var p := room.player
			print("      %5.1f %-7s t%.1f boss %4d,%4d hp %4.1f | him %4d,%4d %s keys %-4s plan %s" % [most + _limit / 60.0, boss.get("act"), boss.get("t"), boss.position.x, boss.position.y, boss.health, p.global_position.x, p.global_position.y, p.temperature.state(), keys, bot._plan()])
		if not await _step() or _limit > 0:
			print("      gave up: boss health %.1f of %.1f, hits %d, phase %s" % [boss.health, boss.max_health, bot.hits, boss.get("phase")])
			has_given_up = true
			return
	print("      beaten after %d hits" % bot.hits)
	await wait(40)
	await shed()


func in_state(state: StringName) -> bool:
	return room.player.temperature.state() == state


## Rides steam up until his feet are above `to`, staying near `middle`.
func rise(to: float, middle: float) -> void:
	var count := 0
	while room.player.global_position.y > to and count < 900:
		count += 1
		keys = "" if absf(x() - middle) < 7.0 else "r" if x() < middle else "l"
		if not await _step():
			return


## Air dashes across to the next column of steam at `spot`, and rides it above `up`.
func drift(spot: float, up: float) -> void:
	var way := "r" if spot > x() else "l"
	var count := 0
	while absf(spot - x()) > 9.0 and (spot - x()) * (1.0 if way == "r" else -1.0) > 0.0 and count < 120:
		keys = way + ("s" if count < 3 else "")
		count += 1
		if not await _step():
			return
	if is_finite(up):
		await rise(up, spot)


## Sprints over a hot floor until he is fully charged or reaches `edge`, then blasts up past `to`.
func blast(edge: float, to: float) -> void:
	var way := "r" if edge > x() else "l"
	var sign := 1.0 if way == "r" else -1.0
	await until(func() -> bool: return (edge - x()) * sign <= 0.0, way + "s")
	var count := 0
	while room.player.global_position.y > to and count < 90:
		count += 1
		# Straight up through the hole.
		keys = ("" if (x() - edge) * sign > 8.0 else way) + "j"
		if not await _step():
			return


## One jump onto a spot.
func hop(spot: float) -> void:
	await until(func() -> bool: return room.player.is_on_floor())
	var far := absf(spot - x())
	var way := "r" if spot > x() else "l"
	var count := 0
	while count < 4 or not room.player.is_on_floor():
		var left := (spot - x()) * (1.0 if way == "r" else -1.0)
		keys = (way if left > 5.0 else "") + ("s" if far > 125.0 and (count < 20 or left > 60.0) and left > 5.0 else "") + ("j" if count < 20 else "")
		count += 1
		if not await _step() or count > 200:
			return


## Fights everyone in a list inside an area.
func clear(ids: Array, area: Array, most: float) -> void:
	var space := Rect2(area[0], area[1], area[2], area[3])
	_limit = -int(most * 60.0)
	var bot: BossBot
	while true:
		var left := ids.filter(func(i: int) -> bool: return not room.combat.enemies[i].is_gone).map(func(i: int) -> Enemy: return room.combat.enemies[i])
		if left.is_empty():
			break
		# It stays with one until that is beaten. Twins have to fall together, so it takes the healthier one.
		if bot == null or bot.boss.is_gone or bot.boss is LinkedTwin:
			left.sort_custom(func(a: Enemy, b: Enemy) -> bool:
				if a.link != "" and a.link == b.link:
					return a.health > b.health
				return a.position.distance_to(room.player.global_position) < b.position.distance_to(room.player.global_position))
			if bot == null or bot.boss != left[0]:
				bot = BossBot.new(room, left[0], space)
		keys = bot.keys()
		if not await _step() or _limit > 0:
			print("      gave up clearing: ", left.map(func(e: Enemy) -> String: return "%s %.1f at %s" % [e.get_script().get_global_name(), e.health, e.position.round()]))
			has_given_up = true
			return
	_limit = 0


## Follows a list of moves made by tools/level_kit.py.
func follow(steps: Array) -> void:
	for step: Array in steps:
		if has_given_up:
			return
		_limit = 0
		if OS.get_environment("STEPS") != "":
			print("      ", step, "  at ", room.player.global_position.round(), " ", room.player.temperature.state())
		match step[0]:
			"go": await go(step[1], step[2])
			"jump": await jump(step[1], int(step[2]), step[3] if step.size() > 3 else INF)
			"hop": await hop(step[1])
			"climb": await climb(step[1])
			"rise": await rise(step[1], step[2])
			"calm":
				# A charged shot brings him back to Flow.
				await shed(step[1])
			"freeze":
				# Ice shots until the water stands still.
				var fall := room.pieces.pieces[step[1]]
				var count := 0
				while not fall.call("is_frozen") and not has_given_up:
					count += 1
					keys = step[2] if room.player.facing != (1 if step[2] == "r" else -1) else "a" if count % 16 < 4 else ""
					if not await _step():
						return
			"douse":
				# Ice shots until a fuse is out.
				var fuse := room.pieces.pieces[step[1]]
				var count := 0
				while not fuse.get("is_out") and not has_given_up:
					count += 1
					keys = step[2] if room.player.facing != (1 if step[2] == "r" else -1) else "a" if count % 12 < 4 else ""
					if not await _step():
						return
			"through":
				# Until a portal has carried him off.
				var last := room.player.global_position
				while not has_given_up and room.player.global_position.distance_to(last) < 60.0:
					last = room.player.global_position
					keys = step[1]
					if not await _step():
						return
			"fly":
				# A dash jump into a portal, timed so that he is still rising when he goes in.
				var way: String = step[1]
				var last := room.player.global_position
				while not has_given_up and room.player.global_position.distance_to(last) < 60.0:
					last = room.player.global_position
					var left := absf(float(step[2]) - x())
					keys = way + ("s" if left < 130.0 else "") + ("j" if left < 40.0 else "")
					if not await _step():
						return
				await until(func() -> bool: return room.player.is_on_floor(), way + "j")
			"over":
				# A jump over something low, holding on until he is past it.
				await wait(2, step[2])
				var count := 0
				while not has_given_up and (step[1] - x()) * (1.0 if step[2] == "r" else -1.0) > 0.0 and count < 200:
					count += 1
					keys = step[2] + ("j" if count % 40 < 24 else "")
					if not await _step():
						return
				await until(func() -> bool: return room.player.is_on_floor())
			"jump_to":
				await wait(3, "j" + ("r" if step[1] > x() else "l"))
				var towards := "r" if step[1] > x() else "l"
				while absf(step[1] - x()) > 12.0 and not has_given_up:
					keys = towards + "j"
					if not await _step():
						return
				await rise(step[2], step[1])
			"drift": await drift(step[1], step[2] if step.size() > 2 else INF)
			"blast": await blast(step[1], step[2])
			"land": await until(func() -> bool: return room.player.is_on_floor(), step[1])
			"wait": await wait(int(step[1]), step[2] if step.size() > 2 else "")
			"grab": await grab(step[1], step[2], step[3], step[4])
			"shoot": await shoot(int(step[1]))
			"charge": await charge(step[1])
			"slide": await slide(step[1])
			"state":
				var wanted := StringName(step[1])
				await until(func() -> bool: return in_state(wanted), step[2])
			"frozen": await until(func() -> bool: return room.combat.enemies[step[1]].frozen > 0.0)
			"switch":
				var piece := room.pieces.pieces[step[1]]
				var way: String = step[2]
				var count := 0
				while not piece.get("is_on") and not has_given_up:
					count += 1
					keys = way if room.player.facing != (1 if way == "r" else -1) else "a" if count % 20 < 4 else ""
					if not await _step():
						return
			"tap":
				await until(func() -> bool: return room.player.facing == (1 if step[1] == "r" else -1), step[1])
				for i in int(step[2]):
					await wait(3, "a")
					await wait(int(step[3]) if step.size() > 3 else 12)
			"open":
				var gate := room.pieces.pieces[step[1]]
				await until(func() -> bool: return gate.get("is_open"))
			"piece":
				# Waits until something about a piece is true, like a frozen waterfall.
				var piece := room.pieces.pieces[step[1]]
				await until(func() -> bool: return piece.call(step[2]) if piece.has_method(step[2]) else piece.get(step[2]), step[3] if step.size() > 3 else "")
			"fight": await fight(int(step[1]), step[2])
			"clear": await clear(step[1], step[2], step[3])
			"vents": await pass_vents(step[1], step[2], step[3])


## Levels that go fastest without ever stopping: dash, hop and keep firing, and every switch is hit on the way.
const ON_THE_RUN := ["astral_corner"]


func run_and_gun() -> void:
	for t in 60 * 40:
		if room.trial.phase == TimeTrial.Phase.DONE:
			break
		await wait(1, "rt" + ("j" if (t + 1) % 34 < 20 else "") + ("s" if (t + 1) % 30 < 14 else ""))
	keys = ""


func play(id: String) -> void:
	if id in ON_THE_RUN:
		await run_and_gun()
		return
	var route := "res://tools/routes/%s.json" % id
	if FileAccess.file_exists(route):
		await follow(JSON.parse_string(FileAccess.get_file_as_string(route)))
		keys = ""
		return
	if id.begins_with("targets_"):
		_limit = 60 * 65 # These are short, so it gives up sooner.
	match id:
		"targets_line":
			await charge("r")
			await go(500)
			await jump("r", 22, 600)
			await go(555, "")
			await jump("l", 22, 440)
			await charge("r")
			await wait(4)
			await charge("l")
			await until(func() -> bool: return are_broken([3, 4, 5, 6, 7]))
			await go(340, "")
			await jump("l", 22, 250)
			await charge("r")
			await until(func() -> bool: return are_broken([8, 9]))
		"targets_ice":
			await go(120, "")
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor())
			await charge("r")
			await until(func() -> bool: return are_broken([0, 1, 2, 3]))
			await go(550, "")
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor())
			await go(680, "")
			await jump("r", 22, 760)
			await charge("r")
			await until(func() -> bool: return are_broken([4, 5, 6, 7, 8, 9]))
		"targets_fire":
			await go(270, "")
			await wait(3, "rs")
			await go(385, "")
			await pop([0, 1])
			await go(560, "")
			await charge("r")
			await jump("r", 22, 600)
			await pop([2])
			await wait(50)
			await go(740, "")
			await wait(3, "rs")
			await until(func() -> bool: return room.thermal.walls[0].is_gone, "r")
			await go(850, "")
			await pop([6, 7])
			await go(940, "")
			await jump("r", 22, 1010)
			await pop([8, 9])
		"targets_moving":
			await pop([0, 1])
			await go(530, "")
			await jump("r", 22, 630)
			await pop([2, 3])
			await go(580, "")
			await jump("l", 22, 450)
			await pop([4, 5, 6])
			await go(492, "")
			await jump("r", 22, 590)
			await pop([7, 8, 9])
		"arena_moonwalk":
			dial({"rise_time": 0.8, "fall_multiplier": 0.3})
			await go(134, "")
			await jump("r", 60)
			await go(724, "")
			await jump("r", 60)
			await go(1360, "s")
			await jump("rs", 60)
			await go(9999)
		"arena_low":
			dial({"jump_height": 24, "rise_time": 0.8})
			for hole: Array in [[170, 620], [760, 1210], [1350, 9999]]:
				await go(hole[0] - 14)
				await jump("rs", 60, hole[1])
			await go(9999)
		"arena_rubber":
			dial({"bounce": 1.5})
			for spot: Vector2 in [Vector2(495, -220), Vector2(245, -450), Vector2(495, -690)]:
				await bounce_to(spot)
			await go(495, "")
		"arena_flap":
			dial({"extra_jumps": 9, "jump_height": 60})
			await flap([Vector2(632, 0), Vector2(1156, -95), Vector2(1680, -25), Vector2(2204, -130), Vector2(2800, 0)])
			await go(9999)
		"arena_race":
			dial({"sprint_speed": 600, "jump_height": 60})
			var edge := 760.0
			for hole: Array in [[170, 420], [210, 380], [150, 300], [230, 460], [190, 360], [250, 680]]:
				await go(edge - 16)
				await jump("rs", 22)
				edge += hole[0] + hole[1]
			await go(9999)
		"arena_sling":
			dial({"rebound_speed": 900, "rebound_glide": 0.4})
			await grab("ru", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1200, "")
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1874, "")
			await wait(10)
			await grab("u", "")
			await go(1990, "")
			await until(func() -> bool: return room.player.is_on_floor())
			await go(9999)
		"arena_mind":
			dial({"jump_height": 200, "rise_time": 0.8})
			await go(146)
			await jump("rs", 60)
			dial({"jump_height": 24, "rise_time": 0.8})
			await go(826)
			await jump("rs", 60)
			dial({"jump_height": 80, "rise_time": 0.32, "bounce": 1.5})
			await go(1610)
			await bounce_to(Vector2(1685, -380))
			await go(1685, "")
		"targets_mirror":
			await charge("l")
			await until(func() -> bool: return are_broken([10, 11]))
			await go(385, "")
			await charge("r")
			await until(func() -> bool: return are_broken([0, 1, 2, 3, 4, 5, 8, 9]))
			await go(690)
			await jump("r", 22, 780)
			await charge("l")
			await until(func() -> bool: return are_broken([6, 7]))
		"targets_all":
			await charge("r")
			await until(func() -> bool: return are_broken([0, 1, 2]))
			await go(490, "")
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor())
			await charge("r")
			await until(func() -> bool: return are_broken([3, 4, 5, 6]))
			await go(1165, "")
			await wait(3, "rs")
			await wait(30)
			await pop([7, 8, 9])
			await go(1450, "")
			await wait(6)
			while not are_broken([10]):
				await wait(14, "j")
				await wait(3, "a")
				await until(func() -> bool: return room.player.is_on_floor())
				await wait(4)
		"targets_tipping":
			# From the ledge in the middle, both ways, while he is still purple.
			await go(585, "")
			await jump("r", 22, 640)
			await charge("l")
			await charge("r")
			await until(func() -> bool: return are_broken([0, 1, 2, 3]))
			await go(490, "")
			await until(func() -> bool: return room.player.is_on_floor())
			await go(440, "")
			await jump("l", 22, 375)
			await until(func() -> bool: return in_state(KelvinState.ICE))
			await charge("l")
			await until(func() -> bool: return are_broken([4, 5, 6, 7]))
			await go(925, "")
			await until(func() -> bool: return in_state(KelvinState.FIRE))
			await charge("r", "")
			await jump("", 22)
			await until(func() -> bool: return are_broken([8, 9, 10, 11]))
			await go(1140, "")
			await until(func() -> bool: return in_state(KelvinState.FIRE))
			await pop([12])
		"puzzle_last_light":
			await go(55, "")
			await until(func() -> bool: return in_state(KelvinState.FIRE), "l")
			await flip("r", 0)
			await go(150, "")
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor())
			await flip("r", 1)
			await go(320, "")
			await grab("u", "r")
			await until(func() -> bool: return room.player.is_on_floor())
			await flip("r", 2)
			await go(620)
		"puzzle_both_ways":
			await go(170, "")
			await jump("r", 22, 240)
			await flip("r", 0)
			await jump("r", 22, 395)
			await flip("l", 1)
			await go(620)
		"puzzle_in_a_line":
			await go(130, "")
			await charge("r")
			await until(func() -> bool: return room.pieces.pieces[2].get("is_on"))
			await jump("r", 22, 185)
			await jump("r", 22, 260)
			await go(620)
		"puzzle_friendly_fire":
			await until(func() -> bool: return in_state(KelvinState.FIRE) and room.player.is_on_floor(), "r")
			await go(620)
		"puzzle_outrun_it":
			await wait(3, "l")
			await wait(2, "a")
			await go(620)
		"puzzle_hold_still":
			await go(70, "")
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor())
			await go(85, "")
			await wait(4, "r")
			var drone := room.combat.enemies[0]
			await until(func() -> bool: return room.player.attack.charge >= 1.0 and drone.position.x > 372.0 and drone.side == 1, "a")
			await until(func() -> bool: return drone.frozen > 0.0)
			await go(room.combat.enemies[0].position.x - 60.0, "")
			await jump("r", 22, room.combat.enemies[0].position.x)
			await jump("r", 22)
			await go(620)
		"puzzle_burning_bridges":
			await until(func() -> bool: return in_state(KelvinState.FIRE), "r")
			await go(455, "")
			await jump("r", 22, 505)
			await flip("r", 0)
			await go(625, "")
		"puzzle_hot_and_cold":
			await go(130, "")
			await grab("ru", "r")
			await grab("r", "r", false)
			await grab("r", "r", false)
			await grab("rd", "r", false)
			await grab("r", "r", false)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(522, "")
			await wait(4, "r")
			await go(630)
		"puzzle_one_shot":
			await go(345, "")
			await jump("r", 22, 455)
			await charge("l")
			await go(625)
		"first_steps":
			await go(622)
			await jump()
			await go(1150, "")
			await climb(44.0)
			await go(1392)
			await go(1520)
			await jump("r", 22, 1630)
			await jump("r", 22, 1690)
			await go(2000)
		"rebound":
			await go(470)
			await grab("ru")
			await grab("r", "rs", false)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1125, "")
			await grab("u", "r")
			await grab("u", "", false)
			await grab("ru", "", false)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1485)
			await grab("ru", "rs", true, 70.0)
			await grab("r", "rs", false, 70.0)
			await grab("ru", "rs", false, 70.0)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(2205, "")
			await until(func() -> bool: return room.player.rebound_field.nearest(Vector2(2290, -130), 60.0) != null)
			await grab("ru", "r", true, 60.0)
			while x() < 2520.0 and not has_given_up:
				await grab("ru", "r", false, 70.0)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(2900)
		"temperature":
			await go(465)
			await grab("r")
			await go(1395)
			await grab("r")
			for ledge: float in [2380.0, 2905.0, 3425.0]:
				await go(ledge)
				await grab("r")
			await go(5130)
			await grab("ru")
			for aim: String in ["ru", "r", "ru", "ru", "r", "ru"]:
				await grab(aim, "rs", false)
			await grab("ru", "rs", false)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(6620)
		"drones":
			await go(330, "")
			await shoot(0)
			await go(720)
			await until(func() -> bool: return room.combat.enemies[2].position.x > 1000.0)
			await shoot(2)
			await go(1370, "")
			await until(func() -> bool: return room.thermal.thorns[0].is_lit, "r")
			await go(1420, "")
			await until(func() -> bool: return room.combat.enemies[3].is_gone or in_state(KelvinState.FIRE), "ra")
			await wait(3, "a")
			await shoot(3)
			await go(2030, "")
			var here := x()
			await until(func() -> bool: return in_state(KelvinState.FIRE) or room.thermal.thorns.any(func(t: ThermalField.Thorn) -> bool: return t.is_lit and t.box.position.x > 2050.0 and t.box.position.x < 2200.0))
			await go(maxf(here, 2250.0))
			await go(2640, "")
			await shed()
			await jump("r", 22, 2690)
			await jump("l", 22, 2610)
			await jump("r", 22, 2690)
			await until(func() -> bool: return room.thermal.thorns.any(func(t: ThermalField.Thorn) -> bool: return t.is_lit and t.box.position.x > 2700.0))
			await wait(120)
			await go(2730, "")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(3110)
			await grab("ru")
			await grab("r", "rs", false)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			for index: int in [6, 7]:
				await shoot(index)
			await go(room.combat.enemies[9].position.x - 110.0)
			await shoot(9)
			await go(4500)
		"magma":
			await go(850)
			await grab("r")
			await go(1360)
			await shoot(0)
			await go(1885)
			await grab("r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(2140)
			await shoot(1)
			await go(2565)
			await jump()
			await go(2760, "")
			await until(func() -> bool: return room.combat.enemies[2].position.x > 3040.0)
			await go(2825)
			await jump()
			await go(3065)
			await jump()
			await go(3270)
			await grab("r")
			await go(4250)
		"whiteout":
			await go(745)
			await grab("r")
			await go(1580)
			await shoot(0)
			await go(2070)
			await jump("r")
			await go(2215)
			await grab("ru")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(2660, "")
			await shoot(1)
			await go(2860)
			await grab("r")
			for ledge: float in [3315.0, 3795.0]:
				await go(ledge)
				await grab("r")
			await grab("ru", "rs", true, 60.0)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(4480)
		"charged":
			await go(380, "")
			while not room.combat.enemies[0].is_gone or not room.combat.enemies[1].is_gone or not room.combat.enemies[2].is_gone:
				await charge()
				if has_given_up:
					return
			await go(1010)
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1200, "")
			await charge()
			await wait(50, "r")
			await shoot(3)
			await go(1700)
			await grab("r", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "")
			await go(1900, "")
			await charge()
			await until(func() -> bool: return room.combat.enemies[4].frozen > 0.0)
			await go(2075, "")
			await jump("r", 22, 2180)
			await jump("r", 22)
			await go(2640, "")
			for index: int in [5, 6, 7]:
				await until(func() -> bool: return room.player.is_on_floor())
				await shoot(index)
			await go(3200)
		"angles":
			await cross_vent(225.0)
			await until(func() -> bool: return room.player.is_on_floor())
			await go(250, "")
			await jump("r", 22, 350)
			await jump("r", 22, 445)
			await go(565, "")
			await charge()
			await until(func() -> bool: return room.combat.enemies[0].frozen > 0.0)
			await leap(280.0, 590.0, [768.0, 1030.0])
			await cross_vent(1355.0)
			await until(func() -> bool: return room.player.is_on_floor())
			await go(1420, "")
			await go(2380)
		"frost_gate":
			await pass_vents(330.0, 560.0, [0, 1])
			await go(645)
			await grab("r")
			await go(1560)
			await pass_vents(1630.0, 1860.0, [2, 3])
			await go(2085, "")
			await until(func() -> bool: return room.vents.wait_of(room.vents.vents[4]) > 1.9)
			await climb(30.0, 2136.0)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await pass_vents(2370.0, 2480.0, [5])
			await go(2670)
			await grab("ru")
			await grab("ru", "rs", false)
			await grab("r", "rs", false)
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(3410)
			await grab("r")
			await go(3820)
			await shoot(0)
			await go(4220)
		"frost_gap":
			await go(340, "")
			await grab("ur", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(590, "")
			await charge()
			await until(func() -> bool: return room.combat.enemies[0].frozen > 0.0)
			await leap(400.0, 640.0, [834.0, 1100.0])
			await pass_vents(1240.0, 1350.0, [0])
			await go(1480, "")
			await grab("ur", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1730, "")
			await charge()
			await until(func() -> bool: return room.combat.enemies[2].frozen > 0.0)
			await go(1600, "")
			await until(func() -> bool: return room.player.is_on_floor())
			await go(1785, "")
			await jump("r", 22, 1868)
			await leap(1852.0, 1880.0, [2152.0, 2400.0])
			await go(2860)
		"frost_bridge":
			await go(640)
			await grab("r", "r")
			await slide()
			await go(2230, "")
			await shed()
			await shoot(0)
			await go(2560)
			await grab("r", "r")
			await slide()
			await go(5080)
			await grab("l", "r", false)
			await slide("l")
			await slide("l")
			await shoot(2)
			await go(230)
	keys = ""
