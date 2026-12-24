class_name LevelBot
extends PlayerControls
## Plays the tutorial levels like a person would, one simple instruction at a time.
## The tests use it to prove every level can be finished, and it can perform for a video.

## Held actions as letters: l r u d directions, j jump, s dash, k rebound, a attack.
var keys := ""
var room: MovementRoom
var has_given_up := false
var _before := ""
var _limit := 0


func _init(target: MovementRoom) -> void:
	room = target
	# Its instructions only fit an unbroken run.
	room.player.respawned.connect(func() -> void: has_given_up = true)


func poll() -> void:
	move = float(keys.contains("r")) - float(keys.contains("l"))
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
	_before = keys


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


## Turns to face `way` ("l" or "r"), then holds the attack until it is charged and lets go.
func charge(way := "r", held := "") -> void:
	while room.player.facing != (1 if way == "r" else -1):
		keys = way
		if not await _step():
			return
	await wait(3)
	await until(func() -> bool: return room.player.attack.charge >= 1.0, "a" + held)
	await wait(2)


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


func in_state(state: StringName) -> bool:
	return room.player.temperature.state() == state


func play(id: String) -> void:
	match id:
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
			await wait(50)
			await go(1310, "")
			await charge()
			await wait(50)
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
			await leap(280.0, 565.0, [760.0, 1030.0])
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
			await go(350, "")
			await grab("u", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(605, "")
			await charge()
			await until(func() -> bool: return room.combat.enemies[0].frozen > 0.0)
			await leap(400.0, 620.0, [790.0, 1100.0])
			await pass_vents(1240.0, 1350.0, [0])
			await go(1490, "")
			await grab("u", "r")
			await until(func() -> bool: return room.player.is_on_floor(), "r")
			await go(1785, "")
			await charge()
			await until(func() -> bool: return room.combat.enemies[2].frozen > 0.0)
			await leap(1540.0, 1760.0, [1937.0, 2203.0, 2400.0])
			await go(2860)
		"frost_bridge":
			await go(640)
			await grab("r", "r")
			await slide()
			await go(2230, "")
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
