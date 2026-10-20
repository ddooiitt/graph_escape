extends RefCounted
## Adventure defense (U21) and arrow geometry, shared pure helpers (B5).
## Angles are math coordinates: right 0°, up 90° (y grows downward on screen).
## A defense key covers the sector an arrow comes FROM, seen from the defender.
## Four keys split the old 195°..-15° range in four 52.5° sectors (user decision
## 2026-10-11): Q=195~142.5° W=142.5~90° E=90~37.5° R=37.5~-15°. Below is open.

const KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R]
const LETTERS: Array[String] = ["Q", "W", "E", "R"]
const MAX_KEYS: int = 1 # One direction at a time; the first held key keeps it.
const SECTOR_TOP: float = 195.0
const SECTOR_WIDTH: float = 52.5
# The shield is an arc this far from the defender's center: an arrow crossing
# it inside an active sector is blocked, which also covers a partner standing
# close by (user decision 2026-10-08: "주변까지").
const SHIELD_RADIUS: float = 70.0
const BODY_HALF: float = 15.0 # Player body 30×30 around its position.
# T1-A (user 2026-10-20): spikes, spears and arrows hit this far inside their
# art, so a pixel of touch is safe (same as hazard.gd HITBOX_GRACE).
const HAZARD_GRACE: float = 5.0


## A hazard's hit size from its drawn size: HAZARD_GRACE inside on every side,
## at least half of it left.
static func graced(size: Vector2) -> Vector2:
	return Vector2(maxf(size.x - HAZARD_GRACE * 2.0, size.x * 0.5), maxf(size.y - HAZARD_GRACE * 2.0, size.y * 0.5))


## Sector center angle of key index 0..3 (Q=168.75° … R=11.25°).
static func sector_center(index: int) -> float:
	return SECTOR_TOP - SECTOR_WIDTH * (index + 0.5)


## Key index whose sector holds this angle, or -1 (undefendable lower half).
static func sector_of(angle_deg: float) -> int:
	var bottom: float = SECTOR_TOP - SECTOR_WIDTH * KEYS.size() # -15°
	var angle: float = fposmod(angle_deg - bottom, 360.0) + bottom # -15 … 345
	if angle >= SECTOR_TOP:
		return -1
	return clampi(int(floor((SECTOR_TOP - angle) / SECTOR_WIDTH)), 0, KEYS.size() - 1)


## Held keys in press order (oldest first) → bit mask of the oldest MAX_KEYS:
## while a key is held, pressing another never takes over (user decision
## 2026-10-11); releasing it hands over to the next key still held.
static func mask_from_order(order: Array[int]) -> int:
	var mask: int = 0
	for index: int in order.slice(0, MAX_KEYS):
		mask |= 1 << index
	return mask


## One key event: a press moves the key to the newest place, a release drops it.
static func note_key(order: Array[int], index: int, pressed: bool) -> void:
	order.erase(index)
	if pressed:
		order.append(index)


## Correction from the held state (missed events, focus loss): drops released
## keys and appends held ones that no event reported, in Q→U order.
static func update_order(order: Array[int], pressed: Array[bool]) -> void:
	for index: int in range(order.size() - 1, -1, -1):
		if not pressed[order[index]]:
			order.remove_at(index)
	for index: int in range(mini(pressed.size(), KEYS.size())):
		if pressed[index] and not order.has(index):
			order.append(index)


static func valid_mask(value: Variant) -> bool:
	if not (value is int or value is float) or float(value) != floorf(float(value)) or value < 0 or value >= 1 << KEYS.size():
		return false
	var bits: int = 0
	for index: int in range(KEYS.size()):
		bits += (int(value) >> index) & 1
	return bits <= MAX_KEYS


## Math angle (degrees) of the point seen from the center (screen y down).
static func angle_from(center: Vector2, point: Vector2) -> float:
	var offset: Vector2 = point - center
	return rad_to_deg(atan2(-offset.y, offset.x))


## The arrow is inside the defender's shield circle within an active sector.
## Any time inside counts, not only the inward crossing: a defender moving
## toward the arrow skipped that crossing and was hit (user report 2026-10-11).
static func blocks(mask: int, center: Vector2, _prev: Vector2, current: Vector2) -> bool:
	if mask == 0:
		return false
	if center.distance_to(current) > SHIELD_RADIUS:
		return false
	var sector: int = sector_of(angle_from(center, current))
	return sector >= 0 and (mask >> sector) & 1 == 1


## The arrow tip is inside a player body.
static func hits_body(center: Vector2, point: Vector2) -> bool:
	var reach: float = BODY_HALF - HAZARD_GRACE # T1-A: the tip must be 5 px inside the body.
	return absf(point.x - center.x) <= reach and absf(point.y - center.y) <= reach
