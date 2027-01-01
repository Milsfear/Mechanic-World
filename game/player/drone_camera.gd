extends Node3D

const MIN_DISTANCE := 13.0
const MAX_DISTANCE := 490.0
@onready var arm: Node3D = $Arm
@onready var camera: Camera3D = $Arm/Camera
@onready var distance := camera.position.z
var rotating := false
var panning := false
@onready var follow_offset := position
@onready var island := get_node("../../Island")
@onready var sun: DirectionalLight3D = $"../../Sun"
var cursor_origin: Vector2


func _process(delta: float) -> void:
	camera.position.z = lerpf(camera.position.z, distance, 1.0 - exp(-13.0 * delta))
	var shadow_distance := clampf(ceilf(camera.position.z/20.0)*20+60,100,350)
	if sun.directional_shadow_max_distance != shadow_distance:
		sun.directional_shadow_max_distance = shadow_distance


func _unhandled_input(event: InputEvent) -> void:
	if $"../../Transport".tutorial.landing():
		return
	# Scroll containers pass wheel events on at either end of the list.
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if $"../../Transport".shade.visible or $"../../HUD".menu.visible or $"../../Demolition".shade.visible or $"../../SaveGame".confirmation.visible:
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		if panning or rotating:
			release_cursor()
			get_viewport().warp_mouse(cursor_origin)
		top_level = false
		position = follow_offset
		rotation.y = deg_to_rad(21)
		arm.rotation.x = deg_to_rad(-52)
		distance = 45.0
	if event is InputEventMouseButton and event.pressed and not (rotating or panning):
		match event.button_index:
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				cursor_origin = event.position
				rotating = event.button_index == MOUSE_BUTTON_RIGHT
				panning = not rotating
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			MOUSE_BUTTON_WHEEL_UP:
				distance = maxf(MIN_DISTANCE, distance / 1.16)
			MOUSE_BUTTON_WHEEL_DOWN:
				distance = minf(MAX_DISTANCE, distance * 1.16)


func _input(event: InputEvent) -> void:
	if $"../../Transport".tutorial.landing():
		return
	if not (rotating or panning):
		return
	if event is InputEventMouseMotion:
		if panning:
			pan(event.relative)
			return
		rotation.y -= event.relative.x * 0.005
		arm.rotation.x = clampf(arm.rotation.x - event.relative.y * 0.004,
				deg_to_rad(-89), deg_to_rad(-35))
	elif event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton
			and event.button_index == (MOUSE_BUTTON_RIGHT if rotating else MOUSE_BUTTON_MIDDLE) and not event.pressed):
		release_cursor()
		get_viewport().warp_mouse(cursor_origin)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and (rotating or panning):
		release_cursor()


func release_cursor() -> void:
	panning = false
	rotating = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func pan(motion: Vector2) -> void:
	# Keep a fixed world focus when the mechanic moves under the camera.
	top_level = true
	var metres := 2.0 * camera.position.z * tan(deg_to_rad(camera.fov * 0.5)) / get_viewport().get_visible_rect().size.y
	var shift := basis * Vector3(motion.x, 0, motion.y / -sin(arm.rotation.x)) * metres
	var point := Vector2(position.x - shift.x, position.z - shift.z).limit_length(395.0)
	position = Vector3(point.x, maxf(0, island.elevation(point)) + follow_offset.y, point.y)
