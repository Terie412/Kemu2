class_name TrainingCar
extends CharacterBody3D

enum Gear { PARK, REVERSE, NEUTRAL, DRIVE }
enum SideMirror { NONE = -1, LEFT = 0, RIGHT = 1 }

signal side_mirror_aim_changed(side: SideMirror, angles: Vector2)

@export var wheelbase := 3.0
@export var half_track := 0.829
## Diameter traced by the center of the outer front tire at full steering lock, in meters.
@export_range(8.0, 18.0, 0.1) var outer_front_turn_diameter := 11.3
@export var tire_half_width := 0.128
@export var wheel_radius := 0.353
@export var steering_wheel_axis := Vector3(0.94, 0.34, 0.0)
## Eye movement in vehicle coordinates when looking toward the passenger mirror.
@export var right_mirror_eye_offset := Vector3.ZERO

const STEERING_WHEEL_STEP_DEGREES := 45
const STEERING_LOCK_STEPS := 12
const STEERING_REPEAT_INTERVAL := 0.25
const STEERING_RESPONSE := 28.0
const STEERING_WHEEL_LOCK_ANGLE := PI * STEERING_WHEEL_STEP_DEGREES * STEERING_LOCK_STEPS / 180.0
const MIRROR_AIM_LIMIT := Vector2(0.32, 0.24)
const MIRROR_AIM_RATE := 0.28

var gear := Gear.PARK
var speed := 0.0
var steering_angle := 0.0
var signal_direction := 0
var blocked := false
var pedals_locked := false:
	set(value):
		pedals_locked = value
		if value:
			_steering_repeat_direction = 0
var mirror_under_adjustment := SideMirror.NONE
var _throttle := 0.0
var _wheel_spin := 0.0
var _steering_steps := 0
var _steering_repeat_direction := 0
var _steering_repeat_remaining := 0.0
var _previous_steering_angle := 0.0
var _steering_velocity := 0.0
var _wheels: Array[Node3D] = []
var _wheel_offsets: Array[Transform3D] = []
var _steering_wheel: Node3D
var _mirror_cameras: Array[Camera3D] = []
var _mirror_mounts: Array[Transform3D] = []
var _side_mirror_aim: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _left_mirror_angles := Vector2.ZERO
var _right_mirror_angles := Vector2.ZERO
var _look := Vector2.ZERO
var _glance := 0.0

@onready var _model: Node3D = $Model
@onready var _seat: Node3D = $DriverSeat
@onready var _forward_eye_position := _seat.position
@onready var _camera: Camera3D = $DriverSeat/DriverCamera


@onready var _full_lock_radius := sqrt(pow(outer_front_turn_diameter * 0.5, 2) - wheelbase * wheelbase) - half_track
@onready var _max_steering := atan(wheelbase / _full_lock_radius)


func _physics_process(dt: float) -> void:
	var brake := brake_pressure()
	var demand := 0.0 if pedals_locked else Input.get_action_strength(&"throttle")
	_throttle = move_toward(_throttle, demand, dt * (2.0 if demand > _throttle else 4.2))
	_repeat_steering(dt)
	_update_steering_angle(dt)
	_update_speed(brake, dt)
	_advance(dt)
	_update_wheels()


func _process(dt: float) -> void:
	var angle := lerpf(_previous_steering_angle, steering_angle, Engine.get_physics_interpolation_fraction())
	# The imported pivot axis points toward the driver. Positive rotation turns the rim left.
	_steering_wheel.basis = Basis(steering_wheel_axis.normalized(), angle * STEERING_WHEEL_LOCK_ANGLE / _max_steering)

	var glance_target := Input.get_axis(&"glance_right", &"glance_left")
	if mirror_under_adjustment != SideMirror.NONE:
		glance_target = 1.0 if mirror_under_adjustment == SideMirror.LEFT else -1.0
	_glance = move_toward(_glance, glance_target, dt * 3.9)
	var mirror_angles := _left_mirror_angles if _glance >= 0.0 else _right_mirror_angles
	var target := Vector2(_look.x, -0.122 + _look.y).lerp(mirror_angles, absf(_glance))
	var blend := 1.0 - exp(-dt * 18.0)
	_seat.rotation.y = lerpf(_seat.rotation.y, target.x, blend)
	if right_mirror_eye_offset != Vector3.ZERO:
		var lean := smoothstep(0.0, -_right_mirror_angles.x, -_seat.rotation.y)
		_seat.position = _forward_eye_position + right_mirror_eye_offset * lean
	_camera.rotation.x = lerpf(_camera.rotation.x, target.y, blend)
	for i in _mirror_cameras.size():
		var mount := _mirror_mounts[i]
		if i < _side_mirror_aim.size():
			var aim := _side_mirror_aim[i]
			mount.basis = Basis(Vector3.UP, aim.x) * mount.basis * Basis(Vector3.RIGHT, aim.y)
		_mirror_cameras[i].global_transform = global_transform * mount


func adjust_side_mirror(direction: Vector2, dt: float) -> void:
	var side := mirror_under_adjustment
	if side == SideMirror.NONE:
		return
	var aim_delta := Vector2(direction.x, -direction.y) * MIRROR_AIM_RATE * dt
	set_side_mirror_aim(side, _side_mirror_aim[side] + aim_delta)


func reset_side_mirror() -> void:
	if mirror_under_adjustment != SideMirror.NONE:
		set_side_mirror_aim(mirror_under_adjustment, Vector2.ZERO)


func set_side_mirror_aim(side: SideMirror, angles: Vector2) -> void:
	var aim := angles.clamp(-MIRROR_AIM_LIMIT, MIRROR_AIM_LIMIT)
	if _side_mirror_aim[side].is_equal_approx(aim):
		return
	_side_mirror_aim[side] = aim
	side_mirror_aim_changed.emit(side, aim)


func step_steering(direction: int) -> void:
	if pedals_locked:
		return
	_steering_repeat_direction = direction
	_steering_repeat_remaining = STEERING_REPEAT_INTERVAL
	_set_steering_steps(_steering_steps + direction)


func steering_wheel_degrees() -> int:
	return _steering_steps * STEERING_WHEEL_STEP_DEGREES


func brake_pressure() -> float:
	return 1.0 if pedals_locked else Input.get_action_strength(&"brake")


func shift(step: int) -> bool:
	var next := clampi(gear + step, Gear.PARK, Gear.DRIVE)
	if next == gear:
		return true
	if brake_pressure() < 0.2 or absf(speed) > 0.14:
		return false
	speed = 0.0
	gear = next as Gear
	return true


func reset_at(spawn_position: Vector3, heading: float) -> void:
	position = spawn_position
	rotation.y = heading
	speed = 0.0
	_steering_repeat_direction = 0
	_set_steering_steps(0)
	steering_angle = 0.0
	_previous_steering_angle = 0.0
	_steering_velocity = 0.0
	gear = Gear.PARK
	signal_direction = 0
	blocked = false
	_throttle = 0.0
	_wheel_spin = 0.0
	recenter()
	reset_physics_interpolation()


func look_around(motion: Vector2) -> void:
	_look.x = clampf(_look.x - motion.x * 0.0028, -1.81, 1.81)
	_look.y = clampf(_look.y - motion.y * 0.0025, -0.56, 0.43)


func recenter() -> void:
	_look = Vector2.ZERO


func tire_tracks() -> PackedVector2Array:
	var tracks := PackedVector2Array()
	for local_z in [0.0, -wheelbase]:
		for local_x in [-half_track, half_track]:
			var wheel := to_global(Vector3(local_x, 0.0, local_z))
			tracks.append(Vector2(wheel.x, wheel.z))
	return tracks


func _repeat_steering(dt: float) -> void:
	var direction := _steering_repeat_direction
	if direction == 0:
		return
	var action := &"steer_left" if direction > 0 else &"steer_right"
	if not Input.is_action_pressed(action):
		_steering_repeat_direction = 0
		return
	_steering_repeat_remaining -= dt
	if _steering_repeat_remaining <= 0.000001:
		_set_steering_steps(_steering_steps + direction)
		_steering_repeat_remaining += STEERING_REPEAT_INTERVAL


func _set_steering_steps(steps: int) -> void:
	_steering_steps = clampi(steps, -STEERING_LOCK_STEPS, STEERING_LOCK_STEPS)


func _update_steering_angle(dt: float) -> void:
	_previous_steering_angle = steering_angle
	var target := _max_steering * float(_steering_steps) / STEERING_LOCK_STEPS
	# A critically damped response keeps angular velocity continuous when a new step arrives mid-turn.
	var offset := steering_angle - target
	var movement := (_steering_velocity + STEERING_RESPONSE * offset) * dt
	var decay := exp(-STEERING_RESPONSE * dt)
	var next_angle := target + (offset + movement) * decay
	steering_angle = clampf(next_angle, -_max_steering, _max_steering)
	_steering_velocity = (_steering_velocity - STEERING_RESPONSE * movement) * decay
	if steering_angle != next_angle:
		_steering_velocity = 0.0
	elif absf(steering_angle - target) < 0.00002 and absf(_steering_velocity) < 0.001:
		steering_angle = target
		_steering_velocity = 0.0


func _update_speed(brake: float, dt: float) -> void:
	if gear == Gear.PARK:
		speed = 0.0
	elif brake > 0.04:
		speed = move_toward(speed, 0.0, (0.35 + 7.4 * brake) * dt)
	elif gear == Gear.NEUTRAL:
		speed = move_toward(speed, 0.0, 0.3 * dt)
	else:
		var limit := 8.33 if gear == Gear.DRIVE else 3.1
		var cruising_speed := lerpf(1.16, limit, _throttle)
		var acceleration := 0.72 + _throttle * 2.1
		if absf(speed) > cruising_speed:
			acceleration = 0.48 + (1.0 - _throttle) * 0.6
		var drive_direction := 1.0 if gear == Gear.DRIVE else -1.0
		speed = move_toward(speed, cruising_speed * drive_direction, acceleration * dt)


func _advance(dt: float) -> void:
	blocked = false
	var distance := speed * dt
	if absf(distance) < 0.00001:
		return
	var old_heading := rotation.y
	var yaw_delta := distance * tan(steering_angle) / wheelbase
	var next_heading := old_heading + yaw_delta
	var displacement := Vector3.FORWARD.rotated(Vector3.UP, old_heading + yaw_delta * 0.5) * distance
	var next_pose := Transform3D(Basis(Vector3.UP, next_heading), global_position + displacement)
	# Check the swept translation and the final rotated body, including a swinging bumper.
	if test_move(global_transform, displacement) or test_move(next_pose, Vector3.ZERO, null, 0.001, true):
		blocked = true
		speed = 0.0
		return
	global_transform = next_pose
	_wheel_spin = fposmod(_wheel_spin + distance / wheel_radius, TAU)


func _update_wheels() -> void:
	for i in _wheels.size():
		var rest := _wheel_offsets[i]
		var steering := 0.0
		if i < 2 and absf(steering_angle) > 0.0001:
			var side := 1.0 if i == 0 else -1.0
			var curvature := tan(steering_angle) / wheelbase
			steering = atan(wheelbase * curvature / (1.0 - side * half_track * curvature))
		_wheels[i].basis = Basis(Vector3.UP, steering) * rest.basis * _wheel_roll(i)


func _wheel_roll(_index: int) -> Basis:
	return Basis(Vector3.LEFT, _wheel_spin)


func _angles_to_mirror(surface: MeshInstance3D, eye_offset := Vector3.ZERO) -> Vector2:
	var offset := to_local(surface.to_global(surface.get_aabb().get_center())) - (_forward_eye_position + eye_offset)
	return Vector2(atan2(-offset.x, -offset.z), atan2(offset.y, Vector2(offset.x, offset.z).length()))


func _mirror_view(eye: Vector3, direction: Vector3, resolution: Vector2i, field_of_view: float) -> Texture2D:
	var viewport := SubViewport.new()
	viewport.size = resolution
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.current = true
	camera.fov = field_of_view
	camera.near = 0.12
	camera.far = 145.0
	camera.cull_mask = 1
	var mount := Transform3D(Basis.looking_at(direction), eye)
	camera.global_transform = global_transform * mount
	_mirror_cameras.append(camera)
	_mirror_mounts.append(mount)
	return viewport.get_texture()
