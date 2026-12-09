extends Node

const SETTINGS_PATH := "user://driver_view.cfg"
const MIRROR_KEYS := ["left", "right"]

var _profile := ConfigFile.new()
var _pending := ConfigFile.new()
var _save_timer: Timer


func _ready() -> void:
	_profile.load(SETTINGS_PATH)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.35
	_save_timer.timeout.connect(save_pending)
	add_child(_save_timer)


func _exit_tree() -> void:
	save_pending()


func horizontal_fov() -> float:
	var value: Variant = _profile.get_value("driver_view", "horizontal_fov", 0.0)
	if (value is float or value is int) and is_finite(float(value)):
		return float(value)
	return 0.0


func mirror_aim(side: int) -> Vector2:
	var value: Variant = _profile.get_value("side_mirrors", MIRROR_KEYS[side], Vector2.ZERO)
	if value is Vector2 and value.is_finite():
		return value
	return Vector2.ZERO


func set_horizontal_fov(degrees: float) -> void:
	_stage_value("driver_view", "horizontal_fov", degrees)


func set_mirror_aim(side: int, angles: Vector2) -> void:
	_stage_value("side_mirrors", MIRROR_KEYS[side], angles)


func save_pending() -> void:
	if _pending.get_sections().is_empty():
		return

	var latest := ConfigFile.new()
	latest.load(SETTINGS_PATH)
	for section in _pending.get_sections():
		for key in _pending.get_section_keys(section):
			latest.set_value(section, key, _pending.get_value(section, key))

	var temporary_path := ProjectSettings.globalize_path("%s.%d.tmp" % [SETTINGS_PATH, OS.get_process_id()])
	var result := latest.save(temporary_path)
	if result == OK:
		result = DirAccess.rename_absolute(temporary_path, ProjectSettings.globalize_path(SETTINGS_PATH))
	if result == OK:
		_pending.clear()
	else:
		push_warning("驾驶设置保存失败：" + error_string(result))


func _stage_value(section: String, key: String, value: Variant) -> void:
	_profile.set_value(section, key, value)
	_pending.set_value(section, key, value)
	_save_timer.start()
