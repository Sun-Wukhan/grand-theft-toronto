extends Node3D
## Grand Theft Toronto: first walkable explorer rig (nightly 2026-12-05).
## Separate node in main.tscn; city.gd and props.gd are untouched.
## Spawn is on Front Street near the bespoke CN Tower / Rogers Centre
## spots, at downtown flat-chunk ground height plus eye height.
## Controls (physical keys, no InputMap changes needed):
##   W A S D or arrow keys: move    Q / E: turn    Shift: hurry
##   F: take over / release the player camera
## The player camera starts inactive so city.gd's capture cameras run
## exactly as before in headless screenshot runs. No gravity or building
## collision yet; that is a later gameplay night. The only law in this
## city so far is the parking bylaw, and it does not apply to pedestrians.

const SPAWN := Vector3(0.0, 21.7, -350.0)
const WALK_SPEED := 12.0
const HURRY_SPEED := 32.0
const TURN_SPEED_DEG := 90.0
const EYE_HEIGHT := 1.7

var _cam: Camera3D

func _ready() -> void:
	position = SPAWN
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = EYE_HEIGHT
	body.mesh = cap
	body.position.y = EYE_HEIGHT * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.45, 0.1)
	body.material_override = mat
	add_child(body)
	_cam = Camera3D.new()
	_cam.position = Vector3(0, EYE_HEIGHT, 0)
	_cam.fov = 70
	add_child(_cam)
	print("player.gd: explorer spawned at ", SPAWN, " (press F in game for player camera)")

func _process(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_Q):
		rotation_degrees.y += TURN_SPEED_DEG * delta
	if Input.is_physical_key_pressed(KEY_E):
		rotation_degrees.y -= TURN_SPEED_DEG * delta
	var dir := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir -= basis.z
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir += basis.z
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir -= basis.x
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir += basis.x
	if dir.length() > 0.01:
		var speed := HURRY_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
		position += dir.normalized() * speed * delta
		position.y = SPAWN.y

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		_cam.current = not _cam.current
		print("player.gd: player camera ", "on" if _cam.current else "off")
