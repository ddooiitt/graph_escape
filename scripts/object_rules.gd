extends RefCounted
## Object, ride and door numbers shared by the single and the multi adventure
## (user request 2026-10-18: the same role works the same way in both modes;
## docs/rules/physics.md). Change a value here and both modes follow.

const BOX_SIZE: float = 40.0
const BALL_RADIUS: float = 18.0
# Ball (user request 2026-10-17, single too since 2026-10-18): light, bouncy, held overhead, kicked ahead.
const CARRY_LIFT: float = 39.0 # Box center above the player center while held.
const REACH_X: float = 55.0
const REACH_Y: float = 40.0
const BOX_PUSH_SPEED: float = 120.0 # Walking into a box on the floor (walk = 250).
const THROW_SPEED: Vector2 = Vector2(380, -260) # Let go in the air with ← or → held.
const THROW_TICKS: int = 90 # A thrown box flies free of the push speed limit this long.
const CARRY_EASY_SLOPE: float = 0.1 # Carrying or pushing uphill: slower from this slope ...
const CARRY_STEEP_FACTOR: float = 0.15 # ... down to 15 % at slope 1.0.
const BALL_DAMP: float = 0.35
const BALL_MASS: float = 0.6
const BALL_BOUNCE: float = 0.45
const BALL_PUSH_FACTOR: float = 0.9 # Walking into a ball: 90 % speed.
const BALL_KICK_SPEED: float = 320.0 # A ball walked into rolls ahead at least this fast.
const BALL_THROW_SPEED: Vector2 = Vector2(460, -300) # F up with ← or → held.
const RIDE_SPEED: float = 400.0 # The same speed along the Graph on any slope (walk 250).
const RIDE_HOP: Vector2 = Vector2(200, -230) # Leaving at an end: a small hop forward.
const RIDE_JUMP_SPEED: float = 450.0
const RIDE_JUMP_MAX_UP: float = 720.0 # Momentum adds height, up to 1.6× a normal jump.
const RIDE_REBOARD_TICKS: int = 12
const WIND_SPEED: float = 300.0
const WIND_REACH: float = 22.0 # The body center this close to its float spot is caught.
const WIND_LIFT: Vector2 = Vector2(0, -18) # Floats just above the path.
const WIND_LEAVE_UP: float = 300.0
const PORTAL_MIN_SPEED: float = 250.0 # Out at least at walking speed (single player rule).
const CLONE_POP_UP: float = 320.0 # Out of the machine with a small hop.
const CLONE_TINT: Color = Color(0.7, 0.85, 1.0, 0.8)
