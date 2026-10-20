extends SceneTree
## Writes the pixel icons in tools/pixel_icons/icons.json to PNG files (1 cell = 1 px).
## Run: Godot --headless --path . -s res://tools/export_pixel_icons.gd
## Mono UI icons ("#" cells) are written white so Godot can tint them (icon colors / self_modulate).
## Edit the icons in tools/pixel_icons/make_maps.py, then run `python make_maps.py .` there first.

const SOURCE: String = "res://tools/pixel_icons/icons.json"
const APPLIED: String = "res://tools/pixel_icons/r4_applied.json"
const UI_DIR: String = "res://assets/sprites/ui/"
const WORLD_DIR: String = "res://assets/sprites/world/"
const UI_ICONS: Array[String] = [
	"gear", "back", "arrow_left", "arrow_right", "lock", "star", "star_empty", "check",
	"volume", "mute", "keyboard", "monitor", "bulb", "pause", "home", "person", "people",
	"plus", "join", "graph",
]


func _initialize() -> void:
	var text: String = FileAccess.get_file_as_string(SOURCE)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		push_error("Cannot read %s" % SOURCE)
		quit(1)
		return
	var palette: Dictionary = (data as Dictionary)["palette"]
	var icons: Dictionary = (data as Dictionary)["icons"]
	# R4 pictures copied over these names by tools/pixel_icons/r4_apply.py: keep them.
	var applied: Variant = JSON.parse_string(FileAccess.get_file_as_string(APPLIED)) if FileAccess.file_exists(APPLIED) else []
	var written: int = 0
	for name: String in icons.keys():
		if applied is Array and name in (applied as Array):
			continue
		var entry: Dictionary = icons[name]
		var rows: Array = entry["rows"]
		var image: Image = Image.create_empty(int(entry["w"]), int(entry["h"]), false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for y: int in rows.size():
			var row: String = rows[y]
			for x: int in row.length():
				var cell: String = row[x]
				if cell == ".":
					continue
				var color: Color = Color.WHITE if cell == "#" else Color("#" + String(palette[cell]))
				image.set_pixel(x, y, color)
		var folder: String = UI_DIR if name in UI_ICONS else WORLD_DIR
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		var error: Error = image.save_png(folder + name + ".png")
		if error != OK:
			push_error("Cannot save %s (%d)" % [name, error])
			quit(1)
			return
		written += 1
	print("pixel icons written: %d" % written)
	quit(0)
