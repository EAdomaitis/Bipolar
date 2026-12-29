class_name MovementRoom
extends Node2D
## A test room: loads a level file, places Kelvin and connects camera and panel.

@export_file("*.json") var level_path := "res://data/levels/movement_room.json"
@export var load_saved_settings := true

const FALL_MARGIN := 60.0
const CHECKPOINT_REACH := 190.0
## How close to a checkpoint's post he has to stand for it to seal his cracks.
const SEAL_REACH := 28.0
const DEATH_TIME := 0.9
const SPLASH_TIME := 0.35
## Shots fly on until they are this far off screen. The camera trails a little behind Kelvin.
const SHOT_MARGIN := 80.0
const ROOMS := ["movement_room", "rebound_room", "temperature_room", "combat_room"]

## The world picked with T, kept while changing rooms. NO_PICK uses the level's own.
const NO_PICK := "-"
static var picked_world := NO_PICK
## Where Kelvin and the song were when the world changed: {"room", "at", "velocity", "song"}.
static var _carried := {}

var level: LevelData
var _respawn_at := Vector2.ZERO
var spinners: CheckpointSpinners
var scenery: SceneryBackdrop
var meter: TemperatureMeter
var thermal: ThermalField
var combat: CombatField
var climate: ClimateField
var vents: VentField
var slides: SlideField
var pieces: PieceField
var sounds: SoundBoard
## Only in levels opened from the map: the clock, the ghost and the menus.
var trial: TimeTrial
var pause_menu: PauseMenu
## Only in the arena's challenges.
var dials: DialPanel
## The gate of a free-play room. Null everywhere else.
var way_out: WayOut
var _out_left := 0.0

## Set both before adding the room to see it without playing it, as the level editor does.
var given: LevelData
var guest_music: MusicReactor

@onready var player: Player = $Player
@onready var lab: MovementLab = $MovementLab
@onready var music: MusicReactor = $Music
@onready var _camera: Camera2D = $Camera
@onready var _backdrop: Backdrop = $Sky/Backdrop


func _ready() -> void:
	Options.load_saved()
	Smooth.check_screen()
	if given == null:
		TouchControls.join(get_tree())
	# Comes before anything moves in a step, and also while Kelvin is down.
	get_tree().physics_frame.connect(_remember)
	if not Game.level.is_empty():
		level_path = Game.level_path(Game.level)
	level = given if given != null else LevelData.load_file(level_path)
	if level == null:
		set_physics_process(false)
		set_process(false)
		return
	if guest_music != null:
		$Music.queue_free()
		music = guest_music
	if picked_world != NO_PICK and given == null and not Game.is_custom():
		level.theme = picked_world
	$Level.build(level)
	# A level someone built may have a checkpoint over a drop. While it is being built, it shows as placed.
	if given == null:
		for i in level.checkpoints.size():
			level.checkpoints[i] = level.footing(level.checkpoints[i])
	spinners = CheckpointSpinners.new()
	spinners.build(level.checkpoints, level.theme, player)
	spinners.passed.connect(func(at: Vector2) -> void:
		_respawn_at = at
		player.seal())
	$ReboundField.build(level, player)
	$KelvinArt.setup(player)
	$AbsorbEffect.setup(player, $KelvinArt)
	thermal = ThermalField.new()
	thermal.build(level, player)
	add_child(thermal)
	move_child(thermal, $KelvinArt.get_index())
	combat = CombatField.new()
	combat.room = self
	combat.palm = $KelvinArt.palm
	combat.build(level, player, thermal)
	combat.view = func() -> Rect2: return Rect2(_camera_target() - get_viewport_rect().size * 0.5, get_viewport_rect().size).grow(SHOT_MARGIN)
	add_child(combat)
	move_child(combat, $KelvinArt.get_index())
	var foes := EnemyArt.new()
	foes.setup(combat)
	add_child(foes)
	move_child(foes, $KelvinArt.get_index())
	# In front of the enemies. Behind a big boss, nobody could see where its shots come from.
	combat.threats.reparent(self)
	move_child(combat.threats, $KelvinArt.get_index())
	var effects := CombatEffects.new()
	effects.setup(combat, thermal)
	add_child(effects)
	move_child(effects, $Camera.get_index())
	slides = SlideField.new()
	slides.build(level, player)
	add_child(slides)
	move_child(slides, thermal.get_index())
	add_child(spinners)
	move_child(spinners, thermal.get_index())
	vents = VentField.new()
	vents.build(level, player)
	add_child(vents)
	move_child(vents, $KelvinArt.get_index())
	pieces = PieceField.new()
	pieces.build(level, self)
	add_child(pieces)
	move_child(pieces, thermal.get_index())
	_load_enemies()
	climate = ClimateField.new()
	climate.build(level, player)
	add_child(climate)
	move_child(climate, $Camera.get_index())
	thermal.fell_in.connect(func() -> void: _take_out(SPLASH_TIME))
	player.temperature.changed.connect(_on_temperature_changed)
	player.temperature.died.connect(_on_died)
	player.shattered.connect(_on_shattered)
	player.cracked.connect(func(_from: Vector2) -> void: _show_crack(true))
	player.respawned.connect(func() -> void: _show_crack(false))
	player.sealed.connect(func() -> void:
		_show_crack(false)
		# The sign over his head has done its work.
		if load_saved_settings and not Options.switches.knows_cracks:
			Options.switches.knows_cracks = true
			Options.save()
		$KelvinArt.cracks.hint = false)
	$KelvinArt.cracks.hint = given == null and not Options.switches.knows_cracks
	# The arena's challenges are about other numbers, and the bar would cover the line of his jump.
	if level.dials.is_empty() and (not level.water.is_empty() or not level.ice_walls.is_empty() or not level.enemies.is_empty() or not level.climates.is_empty() or not level.vents.is_empty() or not level.slides.is_empty() or not level.pieces.is_empty() or level.targets.any(func(t: Dictionary) -> bool: return t.element != KelvinState.FLOW)):
		_show_meter()
	$PathPreview.setup(player)
	if load_saved_settings:
		music.settings.load_saved()
		music.apply_volume()
	$Crystals.setup(level)
	$StageLights.setup(level, music)
	$KelvinArt.reactor = music
	_backdrop.reactor = music
	scenery = SceneryTheme.dress(self, level, music)
	if given != null:
		_hold_still()
		return
	music.play_saved()
	if level.enemies.any(func(e: Dictionary) -> bool: return e.arena.size.x > 0.0):
		var bar := BossBar.new()
		add_child(bar)
		bar.setup(combat)
	lab.setup(player, music, load_saved_settings)
	get_window().files_dropped.connect(_on_files_dropped)
	if not Game.level.is_empty():
		_set_up_level()
	sounds = SoundBoard.new()
	add_child(sounds)
	sounds.follow(self)
	var hitboxes := HitboxView.new()
	add_child(hitboxes)
	hitboxes.setup(self)
	restart()
	if _carried.get("room", "") == level_path:
		player.respawn(_carried.at)
		player.velocity = _carried.velocity
		player.temperature.set_step(_carried.step)
		_camera.global_position = _camera_target()
		music.seek(_carried.song)
	_carried = {}


## Every enemy picture this level can show, before it starts.
func _load_enemies() -> void:
	var pictures: Array[StringName] = []
	for enemy in combat.enemies:
		pictures.append_array(enemy.pictures())
	for piece in pieces.pieces:
		pictures.append_array(piece.pictures())
	EnemySheets.use(pictures)


## Only for looking at: nothing moves, listens to keys or makes a sound. Lights still follow the music.
func _hold_still() -> void:
	if meter != null:
		meter.get_parent().hide()
	$PathPreview.hide()
	lab.hide()
	lab.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_process_unhandled_input(false)
	for node in find_children("*", "", true, false) + [self]:
		node.set_physics_process(false)
	player.global_position = level.spawn
	player.facing = 1
	$KelvinArt.forced_pose = &"idle"


## The editor moves the camera itself.
func look_from(at: Vector2) -> void:
	_backdrop.scroll = at
	if scenery != null:
		scenery.scroll = at


func _set_up_level() -> void:
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	var hold := HoldRestart.new()
	hold.held.connect(restart)
	hold.hands_changed.connect(func() -> void: $Level.queue_redraw())
	var over := CanvasLayer.new()
	over.layer = 6
	over.add_child(hold)
	add_child(over)
	if Game.is_lab():
		if level.goal.is_finite():
			way_out = WayOut.new()
			way_out.setup(self)
			add_child(way_out)
			move_child(way_out, $KelvinArt.get_index())
		return
	# Everyone plays timed levels at the same speed, with no sliders.
	player.tuning.apply_dict(Records.official_tuning())
	lab.visible = false
	lab.process_mode = Node.PROCESS_MODE_DISABLED
	if lab.is_open():
		lab.toggle()
	$PathPreview.hide()
	var ghost := GhostView.new()
	add_child(ghost)
	move_child(ghost, $KelvinArt.get_index())
	trial = TimeTrial.new()
	add_child(trial)
	trial.setup(self, Game.level, ghost)
	hold_until_release()
	if not level.dials.is_empty():
		dials = DialPanel.new()
		add_child(dials)
		dials.setup(self, Game.level.get("id", ""))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_room"):
		restart()
	elif event.is_action_pressed("toggle_music"):
		music.toggle_pause()
	elif event.is_action_pressed("pause") and pause_menu != null:
		get_viewport().set_input_as_handled()
		pause_menu.open()
	elif Game.is_building and Game.is_custom() and event.is_action_pressed("toggle_lab"):
		get_viewport().set_input_as_handled()
		Game.leave_level(get_tree())
	elif trial != null:
		return # The rest is for practice only.
	elif event.is_action_pressed("next_world"):
		next_world()
	elif event.is_action_pressed("next_state"):
		next_state()
	elif Game.level.is_empty() and _room_key(event) != "":
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % _room_key(event))
	elif event.is_action_pressed("toggle_lab"):
		lab.toggle()
		$PathPreview.show_prediction = lab.is_open()
		$PathPreview.queue_redraw()


## While building: number keys jump between the practice rooms when one is run on its own.
func _room_key(event: InputEvent) -> String:
	for i in ROOMS.size():
		if event.is_action_pressed("room_%d" % (i + 1)):
			return ROOMS[i]
	return ""


## Same room, same place, next look. Skips worlds whose art is not made yet.
func next_world() -> void:
	var worlds := LevelData.THEMES.filter(func(world: String) -> bool: return world == "" or SceneryTheme.has_art(world))
	picked_world = worlds[(worlds.find(level.theme) + 1) % worlds.size()]
	_carried = {"room": level_path, "at": player.global_position, "velocity": player.velocity, "step": player.temperature.step if not player.temperature.is_dead() else Temperature.START, "song": music.position()}
	get_tree().reload_current_scene()


## For practice: V puts Kelvin in the next state, powers included.
func next_state() -> void:
	if player.is_out:
		return
	_show_meter()
	var states := KelvinState.ALL
	var next := states[(states.find(player.temperature.state()) + 1) % states.size()]
	player.temperature.set_step(KelvinState.step_of(next))
	sounds.play(SoundBoard.CHANGES[next], Vector2.INF, 0.0)


func _show_crack(is_cracked: bool) -> void:
	if is_cracked:
		_show_meter() # Even where nothing else changes his temperature.
	if meter != null:
		meter.is_cracked = is_cracked


func _show_meter() -> void:
	if meter != null:
		return
	var layer := CanvasLayer.new()
	meter = TemperatureMeter.new()
	meter.position = Vector2(get_viewport_rect().size.x * 0.5, 4.0)
	if level.fits_screen():
		# A one-screen room needs its top, so the bar sits on the floor instead.
		meter.scale = Vector2.ONE * 0.6
		meter.position.y = get_viewport_rect().size.y - 55.0
	layer.add_child(meter)
	add_child(layer)
	get_viewport().size_changed.connect(func() -> void: meter.position.x = get_viewport_rect().size.x * 0.5)


func _on_files_dropped(files: PackedStringArray) -> void:
	lab.use_song(files[0])


## True while Kelvin goes back because the player chose to, not because he fell.
var is_restarting := false


func restart() -> void:
	_respawn_at = _start()
	spinners.start_over()
	$ReboundField.start_over()
	vents.start_over()
	pieces.mend()
	if combat != null:
		combat.forget()
	is_restarting = true
	_send_back()
	is_restarting = false
	if trial != null:
		trial.reset()
	if way_out != null:
		way_out.start_over()


func touch_mode() -> TouchControls.Mode:
	if get_tree().paused or (trial != null and trial.phase == TimeTrial.Phase.DONE):
		return TouchControls.Mode.NONE
	return TouchControls.Mode.WATCH if trial != null and trial.is_watching else TouchControls.Mode.PLAY


## After a menu, the key that closed it should not also make him jump or rebound.
func hold_until_release() -> void:
	player.set_physics_process(false)


func _start() -> Vector2:
	return Game.start_at if Game.start_at.is_finite() and Game.is_custom() else level.spawn


## After a fall or a death. Before the first checkpoint nothing is lost by starting over, so the clock does too.
func _come_back() -> void:
	if trial != null and _respawn_at == _start():
		trial.count_fall()
		restart()
	else:
		_send_back()


func _send_back() -> void:
	_out_left = 0.0
	player.respawn(_respawn_at)
	_camera.global_position = _camera_target()


func _take_out(time: float) -> void:
	player.stop()
	_out_left = time


func _on_shattered(from: Vector2) -> void:
	$KelvinArt.shatter(from)
	if meter != null:
		meter.shatter()
	thermal.shake = 1.2
	_take_out(DEATH_TIME)


func _on_died(step: int) -> void:
	$KelvinArt.die(step)
	thermal.shake = 1.0
	_take_out(DEATH_TIME)


## Notes where everything is, so it can be drawn gliding from there.
func _remember() -> void:
	player.was_at = player.global_position
	if player.rebound_field != null:
		for target in player.rebound_field.targets:
			target.was_at = target.position
	if combat != null:
		for enemy in combat.enemies:
			enemy.was_at = enemy.position
		for shot in combat.shots:
			shot.was_at = shot.position
		for threat in combat.threats.all:
			threat.was_at = threat.position
	if pieces != null:
		for piece in pieces.pieces:
			piece.remember()


func _on_temperature_changed(step: int, _cause: StringName) -> void:
	$KelvinArt.change_state(KelvinState.at_step(step))
	if meter != null:
		meter.set_step(step)


func _physics_process(delta: float) -> void:
	if not player.is_physics_processing():
		player.set_physics_process(not (Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_cancel")))
		return
	if trial != null and trial.is_holding() or way_out != null and way_out.is_reached:
		return
	if player.is_out:
		_out_left -= delta
		if _out_left <= 0.0:
			_come_back()
		return
	if player.global_position.y > level.bounds.end.y + FALL_MARGIN:
		_come_back()
	elif player.is_on_floor():
		var reached := _respawn_at
		for point in level.checkpoints:
			var offset := player.global_position - point
			if absf(offset.x) < CHECKPOINT_REACH and absf(offset.y) < 4.0:
				reached = point
				if absf(offset.x) < SEAL_REACH:
					player.seal()
		_respawn_at = reached


func _process(delta: float) -> void:
	if meter != null:
		meter.lean = player.temperature.shown_lean()
	# His body is a box, so on a slant its corner touches first. The picture stands lower, with its feet on the ramp.
	$KelvinArt.position.y = lerpf($KelvinArt.position.y, 7.0 if player.is_on_ramp() else 0.0, 1.0 - exp(-28.0 * delta))
	# He blinks while nothing can hit him.
	$KelvinArt.self_modulate.a = 0.35 if player.is_blinking() and Engine.get_process_frames() % 10 < 5 else 1.0
	_camera.offset = Vector2(sin(thermal.shake * 71.0), cos(thermal.shake * 57.0)) * thermal.shake * 5.0 * Options.shake / 100.0
	_camera.global_position = _camera.global_position.lerp(_camera_target(), 1.0 - exp(-7.0 * delta))
	_backdrop.scroll = _camera.global_position
	music.flow.center = player.shown_at()
	if scenery != null:
		scenery.scroll = _camera.global_position


func _camera_target() -> Vector2:
	var half := get_viewport_rect().size * 0.5
	var panel := MovementLab.WIDTH if lab.is_open() else 0.0
	var target := player.shown_at() + Vector2(player.velocity.x * 0.18 + panel * 0.5, -50.0)
	var bounds := level.bounds
	var boss := combat.boss() if combat != null else null
	if boss != null and boss.arena.has_point(player.global_position + Vector2(0, -4)):
		# The whole fight stays in view.
		bounds = boss.arena.grow_individual(0, 0, 0, 40)
		if boss.arena.size.x > half.x * 2.0:
			target.x = lerpf(target.x, boss.position.x, 0.25)
	# Look where a slide is taking him.
	if player.ride != null or player.is_flying():
		target.y += player.velocity.y * 0.15
	target.x = clampf(target.x, bounds.position.x + half.x,
			maxf(bounds.end.x - half.x + panel, bounds.position.x + half.x))
	target.y = clampf(target.y, bounds.position.y + half.y,
			maxf(bounds.end.y - half.y, bounds.position.y + half.y))
	return target
