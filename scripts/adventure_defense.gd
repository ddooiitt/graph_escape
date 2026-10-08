extends RefCounted
## Adventure defense (U21) and arrow geometry, shared pure helpers (B5).
## Angles are math coordinates: right 0°, up 90° (y grows downward on screen).
## A defense key covers the 30° sector an arrow comes FROM, seen from the
## defender: Q=195~165° … U=15~-15°. Below that (the lower half) is open.

const KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U]
const LETTERS: Array[String] = ["Q", "W", "E", "R", "T", "Y", "U"]
const MAX_KEYS: int = 2
# The shield is an arc this far from the defender's center: an arrow crossing
# it inside an active sector is blocked, which also covers a partner standing
# close by (user decision 2026-10-08: "주변까지").
const SHIELD_RADIUS: float = 70.0
const BODY_HALF: float = 15.0 # Player body 30×30 around its position.


## Sector center angle of key index 0..6 (Q=180° … U=0°).
static func sector_center(index: int) -> float:
	return 180.0 - 30.0 * index


## Key index whose sector holds this angle, or -1 (undefendable lower half).
static func sector_of(angle_deg: float) -> int:
	var angle: float = fposmod(angle_deg + 15.0, 360.0) - 15.0 # -15 … 345
	if angle < -15.0 or angle >= 195.0:
		return -1
	return clampi(int(floor((195.0 - angle) / 30.0)), 0, KEYS.size() - 1)


## Held keys in press order (oldest first) → bit mask of the newest MAX_KEYS:
## a newly pressed key always takes over from the oldest one (user report
## 2026-10-08: the first-in-Q→U rule ignored or stole new presses).
static func mask_from_order(order: Array[int]) -> int:
	var mask: int = 0
	for index: int in order.slice(maxi(order.size() - MAX_KEYS, 0)):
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


## An arrow moving prev → current crosses the defender's shield arc inside an
## active sector this step.
static func blocks(mask: int, center: Vector2, prev: Vector2, current: Vector2) -> bool:
	if mask == 0:
		return false
	if center.distance_to(prev) <= SHIELD_RADIUS or center.distance_to(current) > SHIELD_RADIUS:
		return false # Only the inward crossing counts.
	var sector: int = sector_of(angle_from(center, current))
	return sector >= 0 and (mask >> sector) & 1 == 1


## The arrow tip is inside a player body.
static func hits_body(center: Vector2, point: Vector2) -> bool:
	return absf(point.x - center.x) <= BODY_HALF + 1.0 and absf(point.y - center.y) <= BODY_HALF + 1.0
