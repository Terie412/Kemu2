extends TrainingCar


func _ready() -> void:
	for part in [&"FrontLeft", &"FrontRight", &"RearLeft", &"RearRight"]:
		var wheel := _model.find_child(part, true, false) as Node3D
		_wheels.append(wheel)
		_wheel_offsets.append(wheel.transform)
	_steering_wheel = _model.find_child(&"SteeringWheel", true, false)
	var left := _model.find_child(&"LeftMirror", true, false) as MeshInstance3D
	var right := _model.find_child(&"RightMirror", true, false) as MeshInstance3D
	_left_mirror_angles = _angles_to_mirror(left)
	_right_mirror_angles = _angles_to_mirror(right, right_mirror_eye_offset)
	if DisplayServer.get_name() != "headless":
		_mount_mirror(left, Vector3(-0.16, -0.20, 1.0), Vector2i(320, 200), 36.0)
		_mount_mirror(right, Vector3(0.16, -0.20, 1.0), Vector2i(320, 200), 36.0)
		var center := _model.find_child(&"CenterMirror", true, false) as MeshInstance3D
		_mount_mirror(center, Vector3(0, -0.015, 1.0), Vector2i(320, 80), 11.0)


func _mount_mirror(surface: MeshInstance3D, direction: Vector3, resolution: Vector2i, mirror_fov: float) -> void:
	var eye := to_local(surface.to_global(surface.get_aabb().get_center()))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _mirror_view(eye, direction, resolution, mirror_fov)
	surface.material_override = material
	surface.layers = 2
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
