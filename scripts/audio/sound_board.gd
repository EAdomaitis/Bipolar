class_name SoundBoard
extends Node
## Plays the sound effects. It only listens to what happens in the game, and never changes it.
## Made by tools/build_sounds.py. To add one, build it there, list it in NAMES and call play().

const NAMES: Array[StringName] = [
	&"jump", &"wall_jump", &"land", &"dash", &"dash_ice", &"dash_fire", &"shot", &"hit", &"aim", &"rebound",
	&"to_ice", &"to_fire", &"to_flow", &"hurt", &"overheat", &"freeze", &"splash", &"ice_break", &"thorn",
	&"drone_charge", &"drone_flame", &"drone_break", &"finish", &"menu_move", &"menu_pick",
	&"charge_ready", &"bolt", &"flamethrower", &"shard", &"shard_burst", &"enemy_freeze", &"blocked", &"vent",
	&"boss_warn", &"boss_wake", &"boss_fall", &"slam", &"switch", &"gate", &"portal", &"award",
	&"crack", &"seal", &"shatter",
]
const CHANGES := {KelvinState.ICE: &"to_ice", KelvinState.FIRE: &"to_fire", KelvinState.FLOW: &"to_flow"}
const CHARGES := {KelvinState.ICE: &"shard", KelvinState.FIRE: &"flamethrower", KelvinState.FLOW: &"bolt"}
const BUS := &"Sounds"
const VOICES := 14
## Farther than this from Kelvin, a sound cannot be heard.
const HEARING := 620.0
## The same sound never restarts sooner than this, so many at once do not add up to a roar.
const GAP := 0.045
const LAND_AIR := 0.12
## In the browser, effects go straight to the browser's own player. They come at once, and a slow picture cannot break
## them up. The song is mixed by the game, with a long buffer (output_latency.web in the project settings).
static var how := AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_DEFAULT

## Every sound, loaded once and kept until the game closes. The browser makes its own copy of a sound the first time it
## plays, and never lets go of it. Loading them again for each level filled its memory until the game stopped.
static var _sounds := {}

## Counts what was asked for, for tests.
var played := {}
var _voices: Array[AudioStreamPlayer] = []
var _last := {}
var _time := 0.0
var _player: Player
var _combat: CombatField
## Each enemy's voice while it charges or fires, so it can be cut short.
var _enemy_voices := {}
var _was_ready := false
var _rng := RandomNumberGenerator.new()


static func apply_volume() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_volume_db(bus, linear_to_db(Options.sounds / 100.0))


static func sound_of(sound: StringName) -> AudioStream:
	if not _sounds.has(sound):
		_sounds[sound] = load("res://audio/sfx/%s.wav" % sound)
	return _sounds[sound]


## For menus. The sound outlives the screen it came from.
static func menu(from: Node, sound: StringName) -> void:
	if not from.is_inside_tree():
		return
	apply_volume()
	var voice := AudioStreamPlayer.new()
	voice.stream = sound_of(sound)
	voice.bus = BUS
	voice.playback_type = how
	voice.process_mode = Node.PROCESS_MODE_ALWAYS
	voice.finished.connect(voice.queue_free)
	from.get_tree().root.add_child(voice)
	voice.play()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 5
	apply_volume()
	for sound in NAMES:
		sound_of(sound)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = BUS
		voice.playback_type = how
		add_child(voice)
		_voices.append(voice)


func _process(delta: float) -> void:
	_time += delta
	if _player != null:
		var is_ready := _player.attack.charge >= 1.0
		if is_ready and not _was_ready:
			play(&"charge_ready", Vector2.INF, 0.0)
		_was_ready = is_ready
	if _combat != null:
		_follow_enemies()


## Plays a sound. `at` makes it quieter with distance. `vary` shifts its pitch a little each time.
func play(sound: StringName, at := Vector2.INF, vary := 0.05) -> AudioStreamPlayer:
	if _time - _last.get(sound, -9.0) < GAP:
		return null
	var near := 1.0
	if at != Vector2.INF and _player != null:
		near = 1.0 - at.distance_to(_player.global_position) / HEARING
	if near <= 0.0:
		return null
	_last[sound] = _time
	played[sound] = played.get(sound, 0) + 1
	var voice := _free_voice()
	voice.stream = _sounds[sound]
	voice.volume_db = linear_to_db(near)
	voice.pitch_scale = 1.0 + _rng.randf_range(-vary, vary)
	voice.play()
	return voice


## A silent voice, or the one that has played longest.
func _free_voice() -> AudioStreamPlayer:
	var oldest := _voices[0]
	for voice in _voices:
		if not voice.playing:
			return voice
		if voice.get_playback_position() > oldest.get_playback_position():
			oldest = voice
	return oldest


## Listens to a room.
func follow(room: MovementRoom) -> void:
	_player = room.player
	_combat = room.combat
	_player.jumped.connect(func() -> void: play(&"jump"))
	_player.slide_started.connect(func() -> void: play(&"dash_ice"))
	_player.slid_off.connect(func(is_perfect: bool) -> void: play(&"rebound" if is_perfect else &"jump"))
	_player.wall_jumped.connect(func(_side: int) -> void: play(&"wall_jump"))
	_player.landed.connect(func(air: float) -> void:
		if air > LAND_AIR:
			play(&"land"))
	_player.dashed.connect(func(_side: int) -> void:
		play({KelvinState.ICE: &"dash_ice", KelvinState.FIRE: &"dash_fire"}.get(_player.temperature.state(), &"dash")))
	_player.rebound_started.connect(func() -> void: play(&"aim"))
	_player.rebounded.connect(func(_way: Vector2) -> void: play(&"rebound"))
	_player.was_hurt.connect(func(_element: StringName) -> void: play(&"hurt"))
	_player.cracked.connect(func(_from: Vector2) -> void: play(&"crack"))
	_player.sealed.connect(func() -> void: play(&"seal", Vector2.INF, 0.0))
	_player.shattered.connect(func(_from: Vector2) -> void: play(&"shatter", Vector2.INF, 0.02))
	_player.attack.fired.connect(func() -> void: play(&"shot"))
	_player.attack.charged.connect(func(element: StringName) -> void: play(CHARGES[element]))
	_combat.burst.connect(func(at: Vector2) -> void: play(&"shard_burst", at))
	_combat.froze.connect(func(enemy: Enemy) -> void: play(&"enemy_freeze", enemy.position))
	_combat.blocked.connect(func(at: Vector2) -> void: play(&"blocked", at))
	var was := [_player.temperature.state()]
	_player.temperature.changed.connect(func(step: int, cause: StringName) -> void:
		var state := KelvinState.at_step(step)
		if state != was[0] and cause != &"set" and not _player.temperature.is_dead():
			play(CHANGES[state], Vector2.INF, 0.0)
		was[0] = state)
	_player.temperature.died.connect(func(step: int) -> void: play(&"overheat" if step >= KelvinState.OVERHEATED else &"freeze", Vector2.INF, 0.0))
	var art: KelvinSprites = room.get_node_or_null("KelvinArt")
	if art != null:
		art.ice_death.broke.connect(func(at: Vector2) -> void: play(&"ice_break", at))
	room.thermal.fell_in.connect(func() -> void: play(&"splash"))
	room.thermal.burned.connect(func(kind: StringName, index: int) -> void:
		if kind == &"wall":
			play(&"ice_break", room.thermal.walls[index].box.get_center())
		else:
			play(&"thorn", room.thermal.thorns[index].box.get_center(), 0.15))
	room.vents.blew.connect(func(at: Vector2) -> void: play(&"vent", at))
	_combat.hit.connect(func(at: Vector2) -> void: play(&"hit", at))
	_combat.killed.connect(func(enemy: Enemy) -> void: play(&"drone_break", enemy.position))
	_combat.warned.connect(func(at: Vector2) -> void: play(&"boss_warn", at))
	_combat.slammed.connect(func(at: Vector2) -> void: play(&"slam", at))
	_combat.boss_woke.connect(func(_boss: Enemy) -> void: play(&"boss_wake", Vector2.INF, 0.0))
	_combat.killed.connect(func(enemy: Enemy) -> void:
		if enemy.is_boss:
			play(&"boss_fall", Vector2.INF, 0.0))
	room.spinners.passed.connect(func(at: Vector2) -> void:
		play(&"dash", at)
		var voice := play(&"switch", at, 0.0)
		if voice != null:
			voice.pitch_scale = 0.75)
	var pieces := room.pieces
	pieces.switched.connect(func(at: Vector2) -> void: play(&"switch", at))
	pieces.opened.connect(func(at: Vector2) -> void: play(&"gate", at))
	pieces.lit.connect(func(at: Vector2) -> void: play(&"thorn", at))
	pieces.froze.connect(func(at: Vector2) -> void: play(&"enemy_freeze", at))
	pieces.went_through.connect(func(at: Vector2) -> void: play(&"portal", at))
	pieces.broke.connect(func(at: Vector2) -> void: play(&"ice_break", at))
	# Each one rings a little higher, up to the last.
	pieces.target_broken.connect(func(target: Piece) -> void:
		var voice := play(&"switch", target.place(), 0.0)
		if voice != null:
			voice.pitch_scale = 1.6 - 0.8 * pieces.targets_left() / maxf(pieces.targets().size(), 1.0))
	if room.trial != null:
		room.trial.finished.connect(func(_ticks: int, _best: bool) -> void: play(&"finish", Vector2.INF, 0.0))
	if room.way_out != null:
		room.way_out.reached.connect(func() -> void: play(&"finish", Vector2.INF, 0.0))


## A drone's charge rises for exactly as long as its core fills, then its flame roars.
func _follow_enemies() -> void:
	for enemy in _combat.enemies:
		var doing := &""
		if not enemy.is_gone and enemy.flame.size.x > 0.0:
			doing = &"drone_flame"
		elif enemy is Drone and not enemy.is_gone and enemy.warning > 0.0:
			doing = &"drone_charge"
		var now: Dictionary = _enemy_voices.get(enemy, {"doing": &"", "voice": null})
		if doing == now.doing:
			continue
		var voice: AudioStreamPlayer = now.voice
		if voice != null and voice.playing and voice.stream == _sounds[now.doing]:
			voice.stop()
		_enemy_voices[enemy] = {"doing": doing, "voice": play(doing, enemy.position, 0.0) if doing != &"" else null}
