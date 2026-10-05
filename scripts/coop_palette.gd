extends RefCounted

# Co-op presentation only; Single Player themes and physics remain independent.
const WORLD: Color = Color("f4efe3")
const GRID: Color = Color("ddd6c8")
const AXIS: Color = Color("8c928f")
const TEXT: Color = Color("4d5654")
const P1: Color = Color("37cfc8")
const P2: Color = Color("ff946b")
const PREVIEW_ALPHA: float = 0.5

static func owner_color(slot: int) -> Color:
	return P1 if slot == 1 else P2
