extends RefCounted
## Adventure inventory (U20): four A/S/D/F slots, one kind per slot with a
## count, in first-acquired order. Using the last of a kind pulls the later
## slots forward. A slot key selects; another key switches; the same key again
## clears the selection. Pickup/use wiring arrives with the first Items (B4/B5).

const SLOT_COUNT: int = 4
var slots: Array[Dictionary] = [] # [{"kind": String, "count": int}], ≤ 4
var selected: int = -1 # Slot index, -1 = none.


func add(kind: String) -> bool:
	for slot: Dictionary in slots:
		if slot["kind"] == kind:
			slot["count"] = int(slot["count"]) + 1
			return true
	if slots.size() >= SLOT_COUNT:
		return false # A fifth kind has no slot.
	slots.append({"kind": kind, "count": 1})
	return true


## Slot key (0..3). Empty slots cannot be selected.
func press(index: int) -> void:
	if index == selected:
		selected = -1
	elif index >= 0 and index < slots.size():
		selected = index


## Consumes one of the selected kind; returns that kind ("" when nothing).
func use_selected() -> String:
	if selected < 0 or selected >= slots.size():
		return ""
	var kind: String = slots[selected]["kind"]
	slots[selected]["count"] = int(slots[selected]["count"]) - 1
	if int(slots[selected]["count"]) <= 0:
		slots.remove_at(selected) # Later slots move forward.
		selected = -1
	return kind


func clear() -> void:
	slots.clear()
	selected = -1
