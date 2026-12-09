extends PanelContainer

@export var target: Node3D

@onready var _camera: Camera3D = $Display/View/Camera


func _process(_dt: float) -> void:
	if is_instance_valid(target):
		_camera.global_position = target.global_position + Vector3.UP * 32.0
