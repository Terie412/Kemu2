extends Node3D

const FreeViewCamera := preload("res://scripts/free_view_camera.gd")
const DriverCamera := preload("res://scripts/driver_camera.gd")
const DriverPreferences := preload("res://scripts/driver_preferences.gd")

var _selected_station := 0
var _notice := ""
var _notice_remaining := 0.0
var _captured := false

@onready var _course: ExamCourse = $Course
@onready var _car: TrainingCar = $PlayerCar
@onready var _hud: TrainingHud = $HUD
@onready var _driver_camera: DriverCamera = $PlayerCar/DriverSeat/DriverCamera
@onready var _free_camera: FreeViewCamera = $FreeViewCamera
@onready var _preferences: DriverPreferences = $DriverPreferences


func _ready() -> void:
	_driver_camera.view_fov_changed.connect(_hud.update_view_fov)
	_driver_camera.set_fov_override(_preferences.horizontal_fov())
	for side in [TrainingCar.SideMirror.LEFT, TrainingCar.SideMirror.RIGHT]:
		_car.set_side_mirror_aim(side, _preferences.mirror_aim(side))
	_driver_camera.fov_override_changed.connect(_preferences.set_horizontal_fov)
	_car.side_mirror_aim_changed.connect(_preferences.set_mirror_aim)
	_hud.view_fov_requested.connect(_driver_camera.set_fov_override)
	_hud.calibrated_fov_requested.connect(_driver_camera.set_fov_override.bind(0.0))
	_select_station(0)
	_set_mouse_capture(true)


func _process(dt: float) -> void:
	_notice_remaining = maxf(0.0, _notice_remaining - dt)
	if _captured and _car.mirror_under_adjustment != TrainingCar.SideMirror.NONE:
		var direction := Input.get_vector(&"mirror_left", &"mirror_right", &"mirror_up", &"mirror_down")
		_car.adjust_side_mirror(direction, dt)
	if _free_camera.current:
		if _captured:
			_free_camera.fly(dt)
		return
	var wheels := _car.tire_tracks()
	var station := _course.station_at(wheels)
	var on_line := station >= 0 and _course.touches_boundary(wheels, _car.tire_half_width)
	var status := _notice if _notice_remaining > 0.0 else ""
	_hud.update_instruments(_car, station, on_line, status)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if _car.mirror_under_adjustment != TrainingCar.SideMirror.NONE:
			_set_mirror_adjustment(TrainingCar.SideMirror.NONE)
		_set_mouse_capture(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		if _car.mirror_under_adjustment != TrainingCar.SideMirror.NONE:
			_set_mirror_adjustment(TrainingCar.SideMirror.NONE)
		else:
			_set_mouse_capture(not _captured)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_set_mouse_capture(true)
		return
	if event is InputEventMouseMotion and _captured:
		if _free_camera.current:
			_free_camera.look_around(event.relative)
		elif _car.mirror_under_adjustment == TrainingCar.SideMirror.NONE:
			_car.look_around(event.relative)
		return
	if event.is_action_pressed(&"toggle_mirror_adjustment") and not _free_camera.current:
		var side := TrainingCar.SideMirror.LEFT if _car.mirror_under_adjustment == TrainingCar.SideMirror.NONE else TrainingCar.SideMirror.NONE
		_set_mirror_adjustment(side)
		_set_mouse_capture(true)
		return
	if event.is_action_pressed(&"toggle_free_view"):
		if _car.mirror_under_adjustment != TrainingCar.SideMirror.NONE:
			_set_mirror_adjustment(TrainingCar.SideMirror.NONE)
		_toggle_free_view()
		return
	if not _captured:
		return
	if _car.mirror_under_adjustment != TrainingCar.SideMirror.NONE:
		if event.is_action_pressed(&"glance_left"):
			_set_mirror_adjustment(TrainingCar.SideMirror.LEFT)
		elif event.is_action_pressed(&"glance_right"):
			_set_mirror_adjustment(TrainingCar.SideMirror.RIGHT)
		elif event.is_action_pressed(&"center_view"):
			_car.reset_side_mirror()
		return
	for i in ExamCourse.TITLES.size():
		if event.is_action_pressed("station_%d" % (i + 1)):
			_select_station(i)
			return
	if event.is_action_pressed(&"reset_car"):
		_select_station(_selected_station)
	elif _free_camera.current:
		if event.is_action_pressed(&"center_view"):
			_free_camera.frame_car(_car)
	elif event.is_action_pressed(&"steer_left"):
		_car.step_steering(1)
	elif event.is_action_pressed(&"steer_right"):
		_car.step_steering(-1)
	elif event.is_action_pressed(&"center_view"):
		_car.recenter()
	elif event.is_action_pressed(&"shift_up"):
		_shift(1)
	elif event.is_action_pressed(&"shift_down"):
		_shift(-1)
	elif event.is_action_pressed(&"signal_left"):
		_car.signal_direction = 0 if _car.signal_direction == -1 else -1
	elif event.is_action_pressed(&"signal_right"):
		_car.signal_direction = 0 if _car.signal_direction == 1 else 1


func _set_mouse_capture(enabled: bool) -> void:
	if enabled and not _captured:
		_preferences.save_pending()
	_captured = enabled
	_update_pedal_lock()
	_hud.show_controls(not enabled)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


func _update_pedal_lock() -> void:
	_car.pedals_locked = not _captured or _free_camera.current or _car.mirror_under_adjustment != TrainingCar.SideMirror.NONE


func _set_mirror_adjustment(side: TrainingCar.SideMirror) -> void:
	_car.mirror_under_adjustment = side
	_update_pedal_lock()
	if side == TrainingCar.SideMirror.NONE:
		_preferences.save_pending()
		_hud.set_free_view(false)
	else:
		_hud.show_mirror_adjustment(side)


func _select_station(index: int) -> void:
	_selected_station = index
	_car.reset_at(ExamCourse.SPAWNS[index], ExamCourse.HEADINGS[index])
	if _free_camera.current:
		_free_camera.frame_car(_car)
	_hud.select_station(index)
	_notice_remaining = 0.0


func _toggle_free_view() -> void:
	if _free_camera.current:
		_driver_camera.make_current()
	else:
		_free_camera.frame_car(_car)
		_free_camera.make_current()
	_hud.set_free_view(_free_camera.current)
	_set_mouse_capture(true)


func _shift(step: int) -> void:
	if _car.shift(step):
		_notice_remaining = 0.0
	else:
		_notice = "踩住刹车，停稳后换挡"
		_notice_remaining = 2.6
