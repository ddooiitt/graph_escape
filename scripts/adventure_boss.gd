extends RefCounted
## 3-3 boss fight (B6b): the shared timetable and geometry both peers compute
## from Host ticks. Only Host decisions (aimed arrows, cannon shots, HP, the
## phase-2 tick, downed players, the death choice) travel in the adv_boss
## state; everything else follows the tick.

const HP: int = 6
const PHASE2_HP: int = 3 # At 3 HP or less the boss enters phase 2.
const RADIUS: float = 40.0 # Near size; far (toward the castle) it shrinks.
const FAR_SCALE: float = 0.5
const GRACE: int = 150 # 2.5 s before the first attack.
const TRANSITION: int = 90 # Phase 2 starts attacking 1.5 s after the switch.
# Attacks come in a shuffled order (same on both peers, seeded by the fight's
# start tick): one in three is a laser. Per phase: gap after an arrow, laser
# warning (the faint wave follows the boss), rest after a laser.
const PHASES: Dictionary = {1: {"arrow": 105, "warn": 90, "rest": 30}, 2: {"arrow": 75, "warn": 70, "rest": 15}}
const LASER_CHANCE: int = 3
const ARROW_WARN: int = 30 # The eye glows red for 0.5 s before an arrow.
const ARROW_SPEED: float = 420.0
const ARROW_LIFETIME: int = 300
const FAN_DEGREES: float = 18.0 # Phase 2: three arrows in a fan.
const LASER_FIRE: int = 30
const LASER_HALF_WIDTH: float = 8.0
const WAVE_AMPLITUDE: float = 22.0
const WAVE_LENGTH: float = 28.0
const RELOAD: int = 240 # 4 s per cannon, shared by both players.
const SHOT_TICKS: int = 12 # A cannon laser runs its whole path in 0.2 s.
const SHOT_FADE: int = 14
const SHOT_WIDTH: float = 24.0 # Near (bottom) width; far (top) is thinner.
const PLAYER_REACH: float = 10.0
# Where the boss drifts: the castle side (top) is far, the yard (bottom) near.
const AREA: Rect2 = Rect2(160, 110, 920, 340)
const FLOOR_Y: float = 640.0
# Cannon paths live in this screen box (3-2 and 3-3 are the same fixed screen).
const PATH_BOUNDS: Rect2 = Rect2(0, 0, 1240, 640)
const ARROW_ID_BASE: int = 900000000


## Smooth wandering on every axis (several slow sines), the same on both peers.
static func position(t: int) -> Vector2:
	var s: float = maxi(t, 0) / 60.0
	var u: float = 0.5 + 0.32 * sin(s * 0.53) + 0.14 * sin(s * 1.37 + 1.1) + 0.04 * sin(s * 2.9)
	var v: float = 0.5 + 0.30 * sin(s * 0.71 + 0.4) + 0.15 * sin(s * 1.91 + 2.0) + 0.05 * sin(s * 3.3)
	return AREA.position + AREA.size * Vector2(u, v)


## Drawing and hit size together: smaller toward the castle (U34).
static func scale_at(at: Vector2) -> float:
	return lerpf(FAR_SCALE, 1.0, clampf((at.y - AREA.position.y) / AREA.size.y, 0.0, 1.0))


static func radius_at(at: Vector2) -> float:
	return RADIUS * scale_at(at)


## Deterministic shuffle: is attack `index` of a sequence a laser?
static func is_laser(seed: int, index: int) -> bool:
	var h: int = (seed * 73856093) ^ (index * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return posmod(h >> 7, LASER_CHANCE) == 0


## The attack running `t` ticks after the sequence start (phase 1: the fight
## start, phase 2: the switch tick): {} while waiting, else
## {kind: arrow/laser, begin, index, warn} — an arrow flies at begin+warn, a
## laser fires at begin+warn for LASER_FIRE ticks.
static func attack_at(t: int, phase: int, seed: int) -> Dictionary:
	var cursor: int = GRACE if phase == 1 else TRANSITION
	if t < cursor:
		return {}
	var timing: Dictionary = PHASES[phase]
	for index: int in range(1000000):
		var laser: bool = is_laser(seed, index)
		var length: int = int(timing["warn"]) + LASER_FIRE + int(timing["rest"]) if laser else int(timing["arrow"])
		if t < cursor + length:
			return {"kind": "laser" if laser else "arrow", "begin": cursor, "index": index, "warn": int(timing["warn"]) if laser else ARROW_WARN}
		cursor += length
	return {}


static func wave_x(anchor: Vector2, y: float) -> float:
	return anchor.x + WAVE_AMPLITUDE * sin((y - anchor.y) / WAVE_LENGTH)


static func wave_points(anchor: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var y: float = anchor.y
	while y <= FLOOR_Y:
		points.append(Vector2(wave_x(anchor, y), y))
		y += 6.0
	return points


## The wave from the boss to the floor touching a 30×30 body (shields never help).
static func wave_hits(anchor: Vector2, body: Vector2, body_half: float) -> bool:
	for dy: float in [-body_half, 0.0, body_half]:
		var y: float = body.y + dy
		if y >= anchor.y and y <= FLOOR_Y and absf(body.x - wave_x(anchor, y)) < body_half + LASER_HALF_WIDTH:
			return true
	return false


## Index of the path point the laser head has reached: it leaves the castle
## muzzle (index 0, top) and runs down the path to its end.
static func head_index(count: int, age: int) -> int:
	if count < 2:
		return 0
	return roundi((count - 1) * clampf(float(age) / SHOT_TICKS, 0.0, 1.0))


## First point from `from` up to `to` (inclusive) inside a circle, or -1.
static func first_hit(path: PackedVector2Array, from: int, to: int, center: Vector2, radius: float) -> int:
	for index: int in range(maxi(from, 0), mini(to, path.size() - 1) + 1):
		if path[index].distance_to(center) <= radius:
			return index
	return -1


## Perspective: thin and faint high up (far, by the castle), thick and sharp low.
static func near_factor(y: float) -> float:
	return clampf((y - 280.0) / (FLOOR_Y - 280.0), 0.0, 1.0)
