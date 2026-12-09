class_name TrainingHud
extends CanvasLayer

signal view_fov_requested(degrees: float)
signal calibrated_fov_requested

const FONT := preload("res://scenes/chinese_font.tres")
const INK := Color("#eaf2f4")
const MUTED := Color("#b4c8cd")
const ACCENT := Color("#8de0bd")
const CAUTION := Color("#ffc587")
const PANEL := Color("#101e28e9")
const BORDER := Color("#52636b")
const GEARS := ["P", "R", "N", "D"]
const DRIVE_HELP := [
	"W 加速   ·   S / 空格 刹车   ·   A / D 每次转 45°",
	"踩住刹车，用 Q / E 在 P、R、N、D 间换挡",
	"鼠标 / ← → 观察   ·   V 视角回正   ·   Z / X 转向灯",
	"1–4 切换项目   ·   R 返回该项起点",
	"F 切换自由视角   ·   M 调后视镜",
]
const FREE_VIEW_HELP := [
	"W / A / S / D 平移   ·   鼠标转向",
	"空格上升   ·   Ctrl 下降   ·   Shift 加速",
	"V 回到车旁上方",
	"1–4 切换项目   ·   R 返回该项起点",
	"F 回到驾驶席",
]

var _ui: Control
var _station_labels: Array[Label] = []
var _gear_labels: Array[Label] = []
var _selection := 0
var _section: Label
var _speed: Label
var _signal: Label
var _state: Label
var _wheel_angle: Label
var _mode: Label
var _instruments: PanelContainer
var _quick_keys: Label
var _quick_view_keys: Label
var _help: Control
var _help_title: Label
var _help_lines: Array[Label] = []
var _view_settings: VBoxContainer
var _fov_label: Label
var _fov_slider: HSlider
var _reset_fov: Button


func _ready() -> void:
	_ui = Control.new()
	add_child(_ui)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_station_bar()
	_build_instruments()
	_build_key_guide()
	_build_controls()
	set_free_view(false)


func select_station(index: int) -> void:
	_selection = index
	for i in _station_labels.size():
		_station_labels[i].add_theme_color_override(&"font_color", ACCENT if i == index else MUTED)


func update_instruments(car: TrainingCar, station: int, on_line: bool, notice: String) -> void:
	var active := station if station >= 0 else _selection
	_section.text = ExamCourse.TITLES[active] if station >= 0 or car.gear == TrainingCar.Gear.PARK else "场内行驶"
	_speed.text = "%02d" % roundi(absf(car.speed) * 3.6)
	var wheel_degrees := car.steering_wheel_degrees()
	if wheel_degrees == 0:
		_wheel_angle.text = "方向盘  0°"
	else:
		_wheel_angle.text = "方向盘  %s %d°" % ["左" if wheel_degrees > 0 else "右", absi(wheel_degrees)]
	for i in _gear_labels.size():
		_gear_labels[i].add_theme_color_override(&"font_color", ACCENT if i == car.gear else MUTED)
	_signal.visible = car.signal_direction != 0 and Time.get_ticks_msec() % 820 < 520
	_signal.text = "←" if car.signal_direction < 0 else "→"
	var status := notice
	var color := CAUTION
	if car.blocked:
		status = "车辆受阻"
	elif on_line:
		status = "轮胎压线"
	elif notice.is_empty() and car.gear == TrainingCar.Gear.PARK:
		status = "踩住 S · 按 E 换挡"
		color = MUTED
	_state.text = status
	_state.add_theme_color_override(&"font_color", color)


func show_controls(show: bool) -> void:
	_help.visible = show


func set_free_view(enabled: bool) -> void:
	_mode.text = "自由视角" if enabled else "单项练习"
	_instruments.visible = not enabled
	if enabled:
		_quick_keys.text = "W A S D 平移    空格上升    Ctrl 下降"
		_quick_view_keys.text = "鼠标转向    Shift 加速    F 回驾驶席    Esc 键位"
	else:
		_quick_keys.text = "W 加速    S 刹车    A / D 转向    Q / E 换挡"
		_quick_view_keys.text = "鼠标 / ← → 观察    F 自由视角    M 调后视镜    Esc 键位"
	_help_title.text = "自由视角键位" if enabled else "驾驶控制"
	_view_settings.visible = not enabled
	var help_lines := FREE_VIEW_HELP if enabled else DRIVE_HELP
	for i in _help_lines.size():
		_help_lines[i].text = help_lines[i]


func update_view_fov(degrees: float, manual: bool) -> void:
	_fov_label.text = "水平 FOV  %.1f°" % degrees
	_fov_slider.set_block_signals(true)
	_fov_slider.min_value = minf(15.0, floorf(degrees))
	_fov_slider.max_value = maxf(120.0, ceilf(degrees))
	_fov_slider.set_value_no_signal(degrees)
	_fov_slider.set_block_signals(false)
	_reset_fov.disabled = not manual


func show_mirror_adjustment(side: TrainingCar.SideMirror) -> void:
	_mode.text = "调节左后视镜" if side == TrainingCar.SideMirror.LEFT else "调节右后视镜"
	_quick_keys.text = "← / → 选镜    W A S D 调镜面"
	_quick_view_keys.text = "V 恢复该镜默认角度    M / Esc 结束调节"


func _build_station_bar() -> void:
	var module := _panel(Vector2(22, 22), Vector2(0, 0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 7)
	module.add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	bar.add_theme_constant_override(&"separation", 15)
	bar.add_child(_label("深圳科目二   C2", 20, INK))
	_mode = _label("", 16, MUTED)
	bar.add_child(_mode)
	var stations := HBoxContainer.new()
	stations.add_theme_constant_override(&"separation", 15)
	column.add_child(stations)
	for i in ExamCourse.TITLES.size():
		var item := _label("%d  %s" % [i + 1, ExamCourse.TITLES[i]], 16, MUTED)
		stations.add_child(item)
		_station_labels.append(item)


func _build_instruments() -> void:
	_instruments = _panel(Vector2(22, -22), Vector2(0, 1), Vector2(0, 1))
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 200
	column.add_theme_constant_override(&"separation", 3)
	_instruments.add_child(column)
	var headline := HBoxContainer.new()
	column.add_child(headline)
	_section = _label("", 15, MUTED)
	_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headline.add_child(_section)
	_signal = _label("←", 19, ACCENT)
	headline.add_child(_signal)
	var readout := HBoxContainer.new()
	readout.add_theme_constant_override(&"separation", 9)
	column.add_child(readout)
	_speed = _label("00", 52, INK)
	_speed.custom_minimum_size.x = 76
	readout.add_child(_speed)
	var units := _label("km/h", 15, MUTED)
	units.size_flags_vertical = Control.SIZE_SHRINK_END
	readout.add_child(units)
	var gear_row := HBoxContainer.new()
	gear_row.add_theme_constant_override(&"separation", 17)
	column.add_child(gear_row)
	for name in GEARS:
		var gear := _label(name, 19, MUTED)
		gear_row.add_child(gear)
		_gear_labels.append(gear)
	_wheel_angle = _label("方向盘  0°", 15, MUTED)
	column.add_child(_wheel_angle)
	_state = _label("", 15, MUTED)
	_state.custom_minimum_size.y = 24
	column.add_child(_state)


func _build_key_guide() -> void:
	var module := _panel(Vector2(-22, -22), Vector2.ONE, Vector2.ONE)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 5)
	module.add_child(column)
	_quick_keys = _label("", 16, INK)
	_quick_view_keys = _label("", 15, MUTED)
	column.add_child(_quick_keys)
	column.add_child(_quick_view_keys)


func _build_controls() -> void:
	_help = _panel(Vector2.ZERO, Vector2(0.5, 0.5), Vector2(0.5, 0.5))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	_help.add_child(column)
	_help_title = _label("", 27, INK)
	column.add_child(_help_title)
	for _line in DRIVE_HELP:
		var label := _label("", 18, INK)
		column.add_child(label)
		_help_lines.append(label)
	_build_view_settings(column)
	column.add_child(_label("单击画面或按 Esc 继续", 17, ACCENT))
	_help.hide()


func _build_view_settings(parent: VBoxContainer) -> void:
	_view_settings = VBoxContainer.new()
	_view_settings.add_theme_constant_override(&"separation", 6)
	parent.add_child(_view_settings)
	_view_settings.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	_view_settings.add_child(row)
	_fov_label = _label("", 18, INK)
	_fov_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_fov_label)
	_reset_fov = Button.new()
	_reset_fov.text = "恢复标定"
	_reset_fov.add_theme_font_override(&"font", FONT)
	_reset_fov.add_theme_font_size_override(&"font_size", 16)
	_reset_fov.pressed.connect(calibrated_fov_requested.emit)
	row.add_child(_reset_fov)
	_fov_slider = HSlider.new()
	_fov_slider.step = 0.1
	_fov_slider.custom_minimum_size.y = 26.0
	_fov_slider.value_changed.connect(view_fov_requested.emit)
	_view_settings.add_child(_fov_slider)


func _panel(at: Vector2, anchor: Vector2, alignment := Vector2.ZERO) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 11
	style.content_margin_bottom = 11
	panel.add_theme_stylebox_override(&"panel", style)
	_ui.add_child(panel)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = anchor.x
	panel.anchor_right = anchor.x
	panel.anchor_top = anchor.y
	panel.anchor_bottom = anchor.y
	# Grow anchored panels toward the viewport interior when their minimum size resolves.
	panel.grow_horizontal = _grow_direction(alignment.x)
	panel.grow_vertical = _grow_direction(alignment.y)
	panel.offset_left = at.x
	panel.offset_top = at.y
	panel.offset_right = at.x
	panel.offset_bottom = at.y
	return panel


func _grow_direction(alignment: float) -> Control.GrowDirection:
	if alignment == 0.5:
		return Control.GROW_DIRECTION_BOTH
	return Control.GROW_DIRECTION_BEGIN if alignment == 1.0 else Control.GROW_DIRECTION_END


func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	return label
