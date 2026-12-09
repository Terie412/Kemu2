extends Camera3D

const FLY_SPEED := 10.0
const FAST_SPEED := 28.0


func frame_car(car: Node3D) -> void:
	var heading := car.global_transform.basis
	global_position = car.global_position + heading * Vector3(5.0, 14.0, 9.0)
	look_at(car.global_position + heading * Vector3(0.0, 0.0, -10.0))


func look_around(motion: Vector2) -> void:
	rotation.y -= motion.x * 0.0028
	rotation.x = clampf(rotation.x - motion.y * 0.0028, deg_to_rad(-89.0), deg_to_rad(89.0))


func fly(dt: float) -> void:
	var planar := Input.get_vector(&"fly_left", &"fly_right", &"fly_forward", &"fly_back")
	var vertical := Input.get_axis(&"fly_down", &"fly_up")
	var direction := Vector3(planar.x, vertical, planar.y).limit_length()
	var speed := FAST_SPEED if Input.is_action_pressed(&"fly_fast") else FLY_SPEED
	var displacement := direction.rotated(Vector3.UP, rotation.y) * speed * dt
	global_position += displacement
	global_position.y = clampf(global_position.y, 0.35, 150.0)
