class_name CombatField
extends Node2D
## Enemies, everything Kelvin fires, and enemy flames: who hits whom. CombatEffects draws it.

signal hit(at: Vector2)
signal killed(enemy: Enemy)
signal shot_ended(shot: Shot)
signal burst(at: Vector2)
signal froze(enemy: Enemy)
## Something bounced off an armored side.
signal blocked(at: Vector2)
signal threat_ended(threat: Threats.Threat)
signal boss_woke(boss: Enemy)
## A boss is about to do something. SoundBoard plays the warning.
signal warned(at: Vector2)
signal slammed(at: Vector2)

## PELLET is a tap. BOLT is the Flow charge: it goes through every enemy. SHARD is the Ice charge: it
## bursts on whatever it meets and throws four CHIPs on the slant. Every ice shot freezes, a charged one for longer.
enum Kind { PELLET, BOLT, SHARD, CHIP }

## How far a shot flies before the way it is drawn meets the way it really goes.
const JOIN := 150.0

class Shot:
	var kind := Kind.PELLET
	var element := KelvinState.FLOW
	var position := Vector2.ZERO
	var was_at := Vector2.INF
	var way := Vector2.RIGHT
	var flown := 0.0
	## Portals it has gone through.
	var passes := 0
	var is_over := false
	## Enemies it has met already and will not hit again.
	var met: Array[Enemy] = []
	## What was on screen when it was fired. A charged shot is not lost when he runs the other way.
	var seen := Rect2()

	## From where it really starts to his palm. It is only drawn that far off, and soon joins its true path.
	var from_palm := Vector2.ZERO

	## Where to draw it.
	func shown_at() -> Vector2:
		return drawn(Smooth.between(was_at, position))

	func drawn(at: Vector2) -> Vector2:
		var part := clampf(flown / JOIN, 0.0, 1.0)
		return at + from_palm * (1.0 - part * part * (3.0 - 2.0 * part))

const HAND := 14.0
## A charge is held a little further out, so it never hides him.
const CHARGE_AHEAD := 13.0
const RADIUS := {Kind.PELLET: 5.0, Kind.BOLT: 11.0, Kind.SHARD: 9.0, Kind.CHIP: 6.0}
const SPEED := {Kind.BOLT: 640.0, Kind.SHARD: 430.0, Kind.CHIP: 430.0}
const DAMAGE := {Kind.PELLET: 1.0, Kind.BOLT: 3.0, Kind.SHARD: 1.0, Kind.CHIP: 0.0}
const CHIP_REACH := 230.0
const SLANTS: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
const FREEZE_TIME := 6.0
## How long a small ice shot freezes.
const CHILL_TIME := 3.0
## The Fire charge: how long it pours, how far, how fast it gets there, and what it does each beat.
const FLAME_TIME := 0.8
const FLAME_REACH := 165.0
const FLAME_GROW := 560.0
const FLAME_HALF := 17.0
const FLAME_BEAT := 0.1
## He has to stand close, so all of it hurts four times as much as a Flow charge.
const FLAME_DAMAGE := 1.5
const RETURN_TIME := 3.0
const BODY := Vector2(16, 40)
## The top of a frozen enemy.
const PERCH_DEPTH := 10.0
## Feet this little below the top of the ice still make it: he is lifted onto it.
const ICE_LIFT := 9.0

## Every kind of enemy, by the name level files use.
var kinds := {
	"drone": Drone, "warden": Warden, "hopper": Hopper, "lancer": Lancer, "snail": Snail, "puppet": Puppet, "bat": CinderBat,
	"crab": KettleCrab, "turret": StarTurret, "twin": LinkedTwin,
	"gatekeeper": Gatekeeper, "minotaur": Minotaur, "lockjaw": Lockjaw, "rootmother": Rootmother, "bellows": Bellows, "wyrm": MagmaWyrm,
	"mirror_knight": MirrorKnight, "astronomer": Astronomer, "imbalance": Imbalance, "half": ImbalanceHalf,
}
var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
var player: Player
## What the player can see, from the room. Shots fly until they leave it.
var view := Callable()
## The fire he is pouring out, or an empty area.
var flame := Rect2()
var _flame_left := 0.0
var _flame_length := 0.0
var _flame_beat := 0.0
## What enemies throw, and ground that only lasts a while.
var threats := Threats.new()
var blocks := BriefBlocks.new()
## The room it belongs to. Bosses change its weather.
var room: MovementRoom
## Boss hits by fire dashes wait this long between them.
const RAM_REST := 0.7
const RAM_DAMAGE := 5.0
var _ram_left := 0.0
## The enemies that hold a gate shut. Once beaten they stay beaten, even if Kelvin falls, until the level restarts.
var _guards: Array[Enemy] = []
var _perches: Array[StaticBody2D] = []
var _ice_walls: Array[StaticBody2D] = []
var _thermal: ThermalField


func build(level: LevelData, target_player: Player, thermal: ThermalField) -> void:
	player = target_player
	_thermal = thermal
	for data in level.enemies:
		var enemy: Enemy = kinds[data.kind].new()
		enemy.field = self
		enemy.home = data.at
		enemy.arena = data.arena
		enemy.link = data.link
		enemy.roam = data.roam
		enemy.return_time = RETURN_TIME if data.returns else INF
		enemy.reset()
		enemies.append(enemy)
		_perches.append(_perch(enemy.perch.x))
		_ice_walls.append(_ice_wall(enemy.perch))
	for piece in level.pieces:
		if piece.kind == "gate":
			for n: int in PieceField.guard_numbers(piece):
				if n < enemies.size() and enemies[n] not in _guards:
					_guards.append(enemies[n])
	threats.setup(self)
	add_child(blocks)
	add_child(threats)
	player.attack.fired.connect(func() -> void: _fire(Kind.PELLET, player.temperature.state()))
	player.attack.charged.connect(_release)
	player.respawned.connect(start_over)


## Solid only from above, so it can never trap him, and only while its enemy is frozen.
func _perch(wide: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.add_child(_one_way(wide))
	add_child(body)
	return body


## All of the ice as one block, so there is no gap at its corners to fall through.
func _ice_wall(size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(size.x, size.y * 2.0)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	return body


func _one_way(wide: float) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(wide, PERCH_DEPTH)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = true
	return collider


func start_over() -> void:
	shots.clear()
	threats.clear()
	blocks.clear()
	_ram_left = 0.0
	_stop_flame()
	for enemy in enemies:
		var is_beaten := is_beaten_guard(enemy)
		enemy.reset()
		if is_beaten:
			enemy.is_gone = true
			enemy.rest = INF
	_set_perches()


## A twin that is about to come back does not count yet.
func is_beaten_guard(enemy: Enemy) -> bool:
	return enemy.is_gone and enemy.rest == INF and enemy in _guards


## For a new try at the level: every guard is back.
func forget() -> void:
	for enemy in _guards:
		enemy.is_gone = false


## Thorns do not block an enemy's view, only solid ground and ice do.
func can_see(from: Vector2, to: Vector2) -> bool:
	return _ray(from, to, Player.SOLID_BIT).is_empty()


## How far something can go before ground or thorns, up to `reach`.
func open_distance(from: Vector2, way: Vector2, reach: float) -> float:
	var found := _ray(from, from + way * reach, Player.SOLID_BIT | Player.THORN_BIT)
	return reach if found.is_empty() else from.distance_to(found.position)


func _ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, mask))


## Where to draw his hand.
## Asks his picture where his palm is. Only for drawing: what a shot hits never depends on it.
var palm := Callable()


## Just in front of his palm.
func shown_hand(ahead := 4.0) -> Vector2:
	if palm.is_valid():
		return palm.call() + Vector2(player.attack_side() * ahead, 0.0)
	return player.shown_chest() + Vector2(player.attack_side() * HAND, 0.0)


func hand() -> Vector2:
	return player.chest() + Vector2(player.attack_side() * HAND, 0.0)


## A recorded run shoots through these too. A shot starts inside him, so nothing right in front is ever skipped.
func _fire(kind: Kind, element: StringName) -> void:
	_add(kind, element, player.chest(), Vector2(player.attack_side(), 0))
	shots[-1].from_palm = shown_hand(4.0 if kind == Kind.PELLET else CHARGE_AHEAD) - player.shown_chest()
	_count_shots()


func _release(element: StringName) -> void:
	match element:
		KelvinState.FIRE:
			_flame_left = FLAME_TIME
			_flame_length = 0.0
			_flame_beat = 0.0
			player.attack.is_busy = true
		KelvinState.ICE:
			_fire(Kind.SHARD, element)
		_:
			_fire(Kind.BOLT, element)


func _add(kind: Kind, element: StringName, at: Vector2, way: Vector2, met: Array[Enemy] = []) -> void:
	var shot := Shot.new()
	shot.kind = kind
	shot.element = element
	shot.position = at
	shot.way = way
	shot.met = met
	if view.is_valid():
		shot.seen = view.call()
	shots.append(shot)


## Only taps count toward the limit.
func _count_shots() -> void:
	player.attack.shots_out = shots.filter(func(s: Shot) -> bool: return s.kind == Kind.PELLET).size()


func _physics_process(delta: float) -> void:
	if player == null or player.is_out:
		return
	var step := delta * (ReboundField.AIM_SPEED if player.is_aiming_rebound else 1.0)
	for enemy in enemies:
		_update_enemy(enemy, step)
		if player.is_out:
			return
	_ram_left -= step
	threats.step(step)
	blocks.step(step)
	if player.is_out:
		return
	_pour(step)
	# A burst adds chips to the list, and they start flying in the next step.
	for shot: Shot in shots.duplicate():
		_move_shot(shot, step)
	shots = shots.filter(func(s: Shot) -> bool: return not s.is_over)
	_count_shots()
	_help_onto_ice(step)
	_set_perches()


func _set_perches() -> void:
	for i in enemies.size():
		var is_solid := enemies[i].is_perch() and not enemies[i].is_gone
		_perches[i].position = enemies[i].position + Vector2(0, PERCH_DEPTH * 0.5 - enemies[i].perch.y)
		_perches[i].set_collision_layer_value(Player.ONE_WAY_LAYER, is_solid)
		_ice_walls[i].position = enemies[i].position
		_ice_walls[i].set_collision_layer_value(Player.ONE_WAY_LAYER, is_solid and enemies[i].frozen > 0.0 and _meets_ice(enemies[i]))


## True while ice should stop him. On the ground he walks past it, so a frozen enemy never shuts a corridor.
## From underneath he passes up through it, and it never closes on him while he is inside.
func _meets_ice(enemy: Enemy) -> bool:
	if player.is_on_floor():
		return false
	var body := Rect2(player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)
	var ice := _ice_box(enemy)
	return body.position.y < ice.end.y and not body.grow(-1.0).intersects(ice)


func _ice_box(enemy: Enemy) -> Rect2:
	return Rect2(enemy.position - Vector2(enemy.perch.x * 0.5, enemy.perch.y), Vector2(enemy.perch.x, enemy.perch.y * 2.0))


## Lifts him over the edge when his feet only just miss the top.
func _help_onto_ice(step: float) -> void:
	if player.is_on_floor() or player.velocity.y < 0.0 or player.is_aiming_rebound:
		return
	for enemy in enemies:
		if enemy.frozen <= 0.0 or enemy.is_gone or not enemy.is_perch():
			continue
		var ice := _ice_box(enemy)
		var feet := player.global_position
		var low := feet.y - ice.position.y
		var way := signf(enemy.position.x - feet.x)
		var gap := absf(enemy.position.x - feet.x) - (ice.size.x + BODY.x) * 0.5
		var is_coming := player.velocity.x * way > 0.0 or player.controls.move * way > 0.0
		if low > 0.0 and low <= ICE_LIFT and is_coming and gap > -2.0 and gap <= absf(player.velocity.x) * step + 1.0 \
				and not player.test_move(player.global_transform, Vector2(0, -low)):
			player.global_position.y = ice.position.y - 0.05
			player.velocity.y = 0.0


func _update_enemy(enemy: Enemy, step: float) -> void:
	enemy.flash = move_toward(enemy.flash, 0.0, step * 7.0)
	enemy.guard = move_toward(enemy.guard, 0.0, step * 5.0)
	if enemy.frozen <= 0.0:
		enemy.sore = move_toward(enemy.sore, 0.0, step * 3.5)
	if enemy.is_gone:
		enemy.rest -= step
		if enemy.rest <= 0.0:
			enemy.reset()
		return
	if enemy.frozen > 0.0:
		enemy.frozen -= step
		if enemy.frozen <= 0.0:
			enemy.frozen = 0.0
			enemy.wake()
	else:
		enemy.update(step, player, self)
		if player.is_out:
			return
	if enemy.follow_grab():
		remove(enemy)
		return
	var body := Rect2(player.global_position - Vector2(BODY.x * 0.5, BODY.y), BODY)
	if enemy.flame.size.x > 0.0:
		_thermal.burn(enemy.flame.grow_individual(4, -6, 4, -6), enemy.side)
		if enemy.flame.intersects(body):
			player.hurt(enemy.position, KelvinState.FIRE)
			return
	if not enemy.is_harmful or not enemy.is_awake or not enemy.meets(body, 0.8):
		return
	if enemy.is_boss:
		if player.is_burning() and _ram_left <= 0.0 and not enemy.blocks(Vector2(player.facing, 0)):
			_ram_left = RAM_REST
			enemy.hit_at = player.chest()
			damage(enemy, RAM_DAMAGE * enemy.takes(KelvinState.FIRE, -1))
		if not enemy.is_gone:
			player.hurt(enemy.position, enemy.touch)
	elif player.is_burning() and not enemy.blocks(Vector2(player.facing, 0)):
		damage(enemy, enemy.health)
	elif enemy.frozen <= 0.0:
		player.hurt(enemy.position, enemy.touch)


## Fire keeps coming out of his hand for a moment, wherever he goes.
func _pour(step: float) -> void:
	if _flame_left <= 0.0:
		return
	_flame_left -= step
	if _flame_left <= 0.0 or player.is_aiming_rebound:
		_stop_flame()
		return
	var way := player.attack_side()
	var from := hand()
	_flame_length = minf(_flame_length + FLAME_GROW * step, open_distance(player.chest(), Vector2(way, 0), FLAME_REACH + HAND) - HAND)
	flame = Rect2(from, Vector2.ZERO).expand(from + Vector2(way * maxf(_flame_length, 1.0), 0)).grow_individual(0, FLAME_HALF, 0, FLAME_HALF)
	_thermal.burn(flame.grow_individual(4, -4, 4, -4), way)
	_flame_beat -= step
	if _flame_beat > 0.0:
		return
	_flame_beat += FLAME_BEAT
	for enemy in enemies:
		if enemy.is_gone or not enemy.is_awake or not enemy.meets(flame):
			continue
		enemy.hit_at = player.chest()
		var share := enemy.takes(KelvinState.FIRE, -1)
		if enemy.blocks(Vector2(way, 0)) or share <= 0.0:
			enemy.guard = 1.0
			blocked.emit(_edge(enemy, player.chest()))
		else:
			damage(enemy, FLAME_DAMAGE * share)


func _stop_flame() -> void:
	_flame_left = 0.0
	flame = Rect2()
	player.attack.is_busy = false


func _move_shot(shot: Shot, step: float) -> void:
	var from := shot.position
	var far: float = SPEED.get(shot.kind, player.tuning.blast_speed) * step
	var to := from + shot.way * far
	var wall := _ray(from, to, Player.SOLID_BIT | Player.THORN_BIT)
	if not wall.is_empty():
		to = wall.position
	shot.position = to
	shot.flown += far
	for enemy in _in_path(shot, from, to):
		shot.met.append(enemy)
		var at := enemy.position - shot.way * enemy.radius * 0.7 if enemy.box.size.x <= 0.0 else _edge(enemy, from)
		enemy.hit_at = to if enemy.box.size.x <= 0.0 else _edge(enemy, from)
		var share := enemy.takes(shot.element, shot.kind)
		if enemy.blocks(shot.way) or share <= 0.0:
			enemy.guard = 1.0
			blocked.emit(at)
			end_shot(shot, at)
			return
		if enemy.can_freeze and shot.kind in [Kind.SHARD, Kind.CHIP]:
			freeze(enemy)
		elif enemy.can_freeze and shot.element == KelvinState.ICE and enemy.frozen <= 0.0:
			freeze(enemy, CHILL_TIME)
		var harm: float = DAMAGE[shot.kind] * share + (enemy.chip_damage if shot.kind == Kind.CHIP else 0.0)
		if harm > 0.0:
			damage(enemy, harm, at)
		if shot.kind != Kind.BOLT:
			end_shot(shot, at)
			return
	if not wall.is_empty():
		end_shot(shot, to - shot.way * 3.0)
	elif shot.kind == Kind.CHIP:
		shot.is_over = shot.flown > CHIP_REACH
	elif view.is_valid() and not view.call().has_point(to) and not _is_in_fight(to):
		shot.is_over = shot.kind == Kind.PELLET or not shot.seen.has_point(to)


## True anywhere in the room of the boss he is fighting. Shots fly all of it, on a wide screen or a narrow one.
func _is_in_fight(at: Vector2) -> bool:
	var foe := boss()
	return foe != null and foe.arena.has_point(at) and foe.arena.has_point(player.global_position + Vector2(0, -4))


## Enemies touched on the way from one point to another, nearest first.
func _in_path(shot: Shot, from: Vector2, to: Vector2) -> Array[Enemy]:
	var found := enemies.filter(func(e: Enemy) -> bool:
		return not e.is_gone and e.is_awake and e not in shot.met \
				and e.is_near(Geometry2D.get_closest_point_to_segment(e.body().get_center(), from, to), RADIUS[shot.kind]))
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool: return from.distance_squared_to(a.position) < from.distance_squared_to(b.position))
	return found


func end_shot(shot: Shot, at: Vector2) -> void:
	shot.is_over = true
	shot.position = at
	if shot.kind != Kind.SHARD:
		shot_ended.emit(shot)
		return
	burst.emit(at)
	for slant in SLANTS:
		_add(Kind.CHIP, shot.element, at, slant.normalized(), shot.met.duplicate())


func freeze(enemy: Enemy, how_long := FREEZE_TIME) -> void:
	enemy.frozen = how_long
	enemy.froze_for = how_long
	enemy.warning = 0.0
	enemy.cooling = 0.0
	enemy.flame = Rect2()
	froze.emit(enemy)


## The point of a big body closest to `from`.
func _edge(enemy: Enemy, from: Vector2) -> Vector2:
	var area := enemy.body()
	return from.clamp(area.position, area.end)


func damage(enemy: Enemy, amount: float, at := Vector2.INF) -> void:
	if enemy.is_gone or amount <= 0.0:
		return
	enemy.flash = 1.0
	enemy.sore = 1.0
	enemy.health -= amount
	if enemy.health > 0.0:
		hit.emit(enemy.position if at == Vector2.INF else at)
	else:
		remove(enemy)


func remove(enemy: Enemy) -> void:
	enemy.is_gone = true
	enemy.drop_grab()
	enemy.warning = 0.0
	enemy.frozen = 0.0
	enemy.flame = Rect2()
	enemy.rest = enemy.return_time
	enemy.fall()
	killed.emit(enemy)


## The boss Kelvin is fighting now, or null.
func boss() -> Enemy:
	for enemy in enemies:
		if enemy.is_boss and enemy.is_awake and not enemy.is_gone:
			return enemy
	return null


## Bosses, and enemies a level marks with "guards", keep its end closed.
func is_goal_open() -> bool:
	return enemies.all(func(e: Enemy) -> bool: return e.is_gone or not e.is_boss)
