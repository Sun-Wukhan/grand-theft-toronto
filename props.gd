extends Node3D
## Toronto Blender pack props — separate, guarded loader.
## Reads res://props_placement.json and instances each GLB from
## res://assets/props/ at its recorded world position/rotation/scale.
## city.gd is untouched; this node is a child in main.tscn, and its _ready
## runs before the City root's _ready, so props exist before the
## screenshot captures at the end of city.gd._ready.
## Any missing file / bad entry is skipped with a warning, never a crash.

const PLACEMENT_PATH := "res://props_placement.json"
const PROPS_DIR := "res://assets/props/"

func _ready() -> void:
	if not FileAccess.file_exists(PLACEMENT_PATH):
		push_warning("props.gd: no placement file, skipping props")
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACEMENT_PATH))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("props"):
		push_warning("props.gd: placement file malformed, skipping props")
		return
	var placed := 0
	for entry in parsed["props"]:
		var glb: String = entry.get("glb", "")
		var path: String = PROPS_DIR + glb
		if glb == "" or not ResourceLoader.exists(path):
			push_warning("props.gd: missing GLB " + path)
			continue
		var scene: Resource = load(path)
		if scene == null:
			push_warning("props.gd: failed to load " + path)
			continue
		var inst: Node = scene.instantiate()
		if inst == null:
			push_warning("props.gd: failed to instantiate " + path)
			continue
		inst.name = String(entry.get("name", glb.get_basename()))
		var p: Array = entry.get("position", [0, 0, 0])
		if inst is Node3D:
			(inst as Node3D).position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			(inst as Node3D).rotation_degrees.y = float(entry.get("rotation_y_deg", 0.0))
			var s: float = float(entry.get("scale", 1.0))
			(inst as Node3D).scale = Vector3(s, s, s)
		add_child(inst)
		placed += 1
	print("props.gd: placed ", placed, " props")
