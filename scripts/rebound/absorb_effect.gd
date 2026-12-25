class_name AbsorbEffect
extends Node2D
## Shows a rebound target's energy being pulled into Kelvin. Visual only.
## While he aims, sparks stream in. On launch the rest bursts out, then chases him
## and lights him up as it arrives.

const MAX_SPARKS := 160
const STREAM_PER_SECOND := 55.0
const BURST := 34
const LINKED_DISTANCE := 7.0

## Color of the absorbed energy, taken from the target.
var color := Color("ffc861")
var flash := 0.0
var sparks: Array[Dictionary] = []
var _player: Player
var _art: Node2D
var _owed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(player: Player, art: Node2D) -> void:
	_player = player
	_art = art
	_rng.seed = 5
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	player.rebounded.connect(_on_rebounded)
	player.rebound_started.connect(func() -> void:
		var element := player.rebound_target.element
		color = Color("ffc861") if element == KelvinState.FLOW else KelvinState.COLORS[element])


func _on_rebounded(_direction: Vector2) -> void:
	var from := _player.shown_chest() # Aiming draws him onto the target, so they share a spot.
	for i in BURST:
		var out := Vector2.from_angle(TAU * i / BURST + _rng.randf_range(-0.1, 0.1))
		_add(from + out * 6.0, out * _rng.randf_range(120.0, 260.0), _rng.randf_range(0.10, 0.20))
	flash = maxf(flash, 0.45)


func _add(at: Vector2, velocity: Vector2, drift: float) -> void:
	if sparks.size() < MAX_SPARKS:
		sparks.append({"at": at, "velocity": velocity, "drift": drift, "age": 0.0,
				"size": _rng.randf_range(1.0, 2.2), "tail": at})


func _process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_aiming_rebound and _player.rebound_target != null:
		_owed += STREAM_PER_SECOND * delta
		while _owed >= 1.0:
			_owed -= 1.0
			var out := Vector2.from_angle(_rng.randf() * TAU)
			_add(_player.rebound_target.position + out * _rng.randf_range(26.0, 44.0), out.orthogonal() * 90.0, 0.0)
	var goal := _player.shown_chest()
	for spark in sparks:
		spark.age += delta
		spark.tail = spark.at
		if spark.age < spark.drift:
			spark.velocity *= exp(-6.0 * delta)
		else:
			# Pull grows with age, so every spark catches even a fast launch.
			var pull: float = 260.0 + (spark.age - spark.drift) * 2600.0
			spark.velocity = spark.velocity.lerp((goal - spark.at).normalized() * pull, 1.0 - exp(-14.0 * delta))
		var offset: Vector2 = goal - spark.at
		var step: Vector2 = spark.velocity * delta
		if spark.age >= spark.drift and offset.length() <= maxf(LINKED_DISTANCE, step.length()):
			spark.age = INF
			flash = minf(flash + 0.05, 1.0)
		else:
			spark.at += step
	sparks = sparks.filter(func(s: Dictionary) -> bool: return s.age < 1.6)
	flash = move_toward(flash, 0.0, delta * 2.4)
	if _art != null:
		_art.modulate = Color(1.0 + flash * 0.38, 1.0 + flash * 0.26, 1.0 + flash * 0.10)
	queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	for spark in sparks:
		var back: Vector2 = (spark.tail - spark.at).limit_length(14.0) * 1.6
		draw_line(spark.at + back, spark.at, Color(color, 0.55), spark.size)
		draw_circle(spark.at, spark.size * 2.4, Color(color, 0.16))
		draw_circle(spark.at, spark.size * 0.8, Color(1, 0.96, 0.85, 0.95))
	if flash > 0.0:
		for i in 4:
			draw_circle(_player.shown_chest(), 10.0 + i * 6.0, Color(color, flash * 0.10))
