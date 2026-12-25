extends SceneTree
## Checks Kelvin's Ice, Fire and Flow State looks, the temperature bar and the rebound somersault.
## Changing state must never change how he runs. Dashes are in test_temperature.gd.
## Run: Godot --headless --fixed-fps 60 --path . --audio-driver Dummy -s tests/test_states.gd

var _checks := 0
var _failures := 0


class Keys extends PlayerControls:
	func poll() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for sheet: Texture2D in KelvinSprites.SHEETS[KelvinState.FLOW]:
		for state in KelvinState.ALL:
			var other: Texture2D = KelvinSprites.SHEETS[state][sheet]
			_check(_same_shape(sheet.get_image(), other.get_image()), "%s keeps Kelvin's exact shape" % other.resource_path.get_file())
	await _run_right(false) # The very first room starts partway through a frame.
	var flow := await _run_right(false)
	var changing := await _run_right(true)
	_check(flow == changing, "changing state does not change movement (%s, %s)" % [flow, changing])
	await _test_room()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _same_shape(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			if (a.get_pixel(x, y).a > 0.5) != (b.get_pixel(x, y).a > 0.5):
				return false
	return true


func _open() -> MovementRoom:
	var room: MovementRoom = load("res://scenes/rebound_room.tscn").instantiate()
	room.load_saved_settings = false
	root.add_child(room)
	room.player.controls = Keys.new()
	return room


func _run_right(change: bool) -> Vector2:
	var room := _open()
	room.player.controls.move = 1.0
	for i in 60:
		if change and i % 12 == 0:
			room.next_state()
		await physics_frame
	var at := room.player.global_position
	room.free()
	return at


func _test_room() -> void:
	var room := _open()
	var art: KelvinSprites = room.get_node("KelvinArt")
	room.next_state()
	_check(art.state == KelvinState.ICE and room.meter.step == 2, "C shows Ice State at step 2")
	room.next_state()
	_check(art.state == KelvinState.FIRE and room.meter.step == 4, "then Fire State at step 4")
	room.next_state()
	_check(art.state == KelvinState.FLOW and room.meter.step == 3, "then Flow State at step 3")
	# Launch straight up, then watch for one somersault on the way down.
	var player := room.player
	player.respawn(Vector2(200, 300))
	await physics_frame
	player.velocity = Vector2(0, -440)
	player.rebounded.emit(Vector2.UP)
	var early := false
	var flips := 0
	var was := false
	for i in 120:
		await process_frame
		if art.is_flipping() and player.velocity.y < 0.0:
			early = true
		if art.is_flipping() and not was:
			flips += 1
		was = art.is_flipping()
	_check(not early, "no somersault while still rising")
	_check(flips == 1, "one somersault after the top (%d)" % flips)
	_check(not art.is_flipping() and player.is_on_floor(), "it ends by the time he lands")
	for how: Array in [["a sideways rebound", Vector2(440, -60), Vector2.RIGHT, false], ["a rebound with a dash on the way up", Vector2(200, -440), Vector2(0.4, -0.9), true]]:
		player.respawn(Vector2(200, 100))
		await physics_frame
		player.velocity = how[1]
		player.rebounded.emit(how[2])
		if how[3]:
			await process_frame
			player.dashed.emit(1)
		var turned := false
		for i in 90:
			await process_frame
			turned = turned or art.is_flipping()
		_check(turned, "a somersault after " + how[0])
	room.free()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print(("ok    " if ok else "FAIL  ") + what)
