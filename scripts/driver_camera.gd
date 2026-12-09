extends Camera3D

signal view_fov_changed(degrees: float, manual: bool)
signal fov_override_changed(degrees: float)

@export_range(10.0, 400.0, 0.1) var screen_width_cm := 60.0
@export_range(10.0, 500.0, 0.1) var eye_distance_cm := 52.0

var _manual_fov := 0.0

@onready var _window := get_window()


func _ready() -> void:
	_window.size_changed.connect(_update_fov)
	_window.focus_entered.connect(_update_fov)
	_update_fov()


func is_fov_manual() -> bool:
	return _manual_fov > 0.0


func set_fov_override(degrees: float) -> void:
	_manual_fov = clampf(degrees, 1.0, 179.0) if degrees > 0.0 else 0.0
	_update_fov()
	fov_override_changed.emit(_manual_fov)


func _update_fov() -> void:
	if is_fov_manual():
		fov = _manual_fov
	else:
		fov = _calibrated_fov()
	view_fov_changed.emit(fov, is_fov_manual())


func _calibrated_fov() -> float:
	var window_size := _window.size
	if window_size.x <= 0 or window_size.y <= 0:
		return fov

	# Match the physical width of the visible image. Letterboxing can make it
	# narrower than the window client area.
	var width_px := float(window_size.x)
	var frame := _window.content_scale_size
	if _window.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP and frame.y > 0:
		width_px = minf(width_px, float(window_size.y) * float(frame.x) / float(frame.y))

	var screen_width_px := window_size.x
	if DisplayServer.get_name() != "headless":
		var monitor_size := DisplayServer.screen_get_size(_window.current_screen)
		if monitor_size.x > 0:
			screen_width_px = monitor_size.x

	var image_width_cm := screen_width_cm * width_px / float(screen_width_px)
	return rad_to_deg(2.0 * atan(image_width_cm / (2.0 * eye_distance_cm)))
