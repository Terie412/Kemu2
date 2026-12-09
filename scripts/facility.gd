@tool
extends Node3D

const ASPHALT := preload("res://shaders/asphalt.gdshader")
const FONT := preload("res://scenes/chinese_font.tres")
const BOARD := Color("#184967")
const WHITE := Color("#eae9dc")
const CONCRETE := Color("#a5ada9")
const ANTHRACITE := Color("#343e40")
const GLASS := Color("#395c66")
const GRASS := Color("#748157")
const PARK_SIZE := Vector2(110, 82)

var _materials: Dictionary[Color, StandardMaterial3D] = {}


func _ready() -> void:
	_surface()
	_perimeter()
	_control_building()
	_exam_sign("01", ExamCourse.TITLES[0], Vector3(-32.0, 0, 3.95), -PI / 2)
	_exam_sign("02", ExamCourse.TITLES[1], Vector3(21.0, 0, 5.7), -PI / 2)
	_exam_sign("03", ExamCourse.TITLES[2], Vector3(1.05, 0, -28.6), PI)
	_exam_sign("04", ExamCourse.TITLES[3], Vector3(-35.0, 0, -7.15), -PI / 2)
	_landscape()


func _surface() -> void:
	var paving := ShaderMaterial.new()
	paving.shader = ASPHALT
	var road := _box(Vector3(0, -0.16, 0), Vector3(PARK_SIZE.x, 0.32, PARK_SIZE.y), CONCRETE)
	road.name = "Asphalt"
	road.material_override = paving
	_box(Vector3(0, -0.31, 0), Vector3(525, 0.27, 525), GRASS)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 53.95, 0.055, 0), Vector3(1.95, 0.11, 82), CONCRETE, true)
		_box(Vector3(0, 0.055, side * 40.65), Vector3(106, 0.11, 0.68), CONCRETE, true)
	# A pedestrian apron at the control building.
	_box(Vector3(45.2, 0.01, 6.5), Vector3(14.8, 0.02, 30.5), Color("#949f9c"))
	for i in range(10):
		_box(Vector3(37.9, 0.008, -5.0 + i * 2.65), Vector3(4.6, 0.013, 0.08), WHITE)
	_box(Vector3(40.16, 0.009, 6.94), Vector3(0.09, 0.015, 24.0), WHITE)


func _perimeter() -> void:
	var steel := Color("#657879")
	for z in [-41.28, 41.28]:
		for x in range(-54, 55, 6):
			_box(Vector3(x, 0.91, z), Vector3(0.08, 1.82, 0.08), steel)
		for y in [0.30, 0.91, 1.52]:
			_box(Vector3(0, y, z), Vector3(109, 0.035, 0.047), steel)
	for x in [-55.1, 55.1]:
		for z in range(-40, 41, 5):
			_box(Vector3(x, 0.91, z), Vector3(0.08, 1.82, 0.08), steel)
		for y in [0.30, 0.91, 1.52]:
			_box(Vector3(x, y, 0), Vector3(0.045, 0.035, 82.5), steel)
	for z in [-26.0, 29.0]:
		for x in [-49.5, 49.5]:
			_light_pole(Vector3(x, 0, z), signf(-x))


func _control_building() -> void:
	_box(Vector3(46.6, 1.95, 6.8), Vector3(9.3, 3.9, 23.4), WHITE, true)
	_box(Vector3(46.9, 4.0, 6.8), Vector3(10.0, 0.27, 24.0), ANTHRACITE)
	_box(Vector3(41.91, 2.06, 6.8), Vector3(0.105, 2.31, 22.2), ANTHRACITE)
	for i in 12:
		var z := -3.37 + i * 1.85
		_box(Vector3(41.84, 2.04, z), Vector3(0.06, 2.13, 1.75), GLASS)
		_box(Vector3(41.79, 1.58, z), Vector3(0.04, 0.05, 1.76), CONCRETE)
	_box(Vector3(40.45, 3.44, 6.8), Vector3(3.24, 0.22, 23.9), BOARD)
	_box(Vector3(38.89, 3.3, 6.8), Vector3(0.1, 0.075, 23.9), CONCRETE)
	for z in [-3.65, 3.15, 10.45, 17.25]:
		_box(Vector3(39.03, 1.7, z), Vector3(0.15, 3.4, 0.15), ANTHRACITE, true)
	_lettering("场地驾驶技能考场", Vector3(38.82, 3.47, 6.8), -PI / 2, 0.18)
	_box(Vector3(49.0, 2.8, 27.2), Vector3(4.9, 5.6, 4.8), WHITE, true)
	_box(Vector3(49.0, 4.95, 27.2), Vector3(5.05, 0.78, 4.97), GLASS)
	_box(Vector3(49.0, 5.68, 27.2), Vector3(5.45, 0.18, 5.35), ANTHRACITE)
	for i in 5:
		var z := 23.55 + i * 1.83
		_box(Vector3(42.2, 0.7, z), Vector3(0.13, 1.4, 0.13), ANTHRACITE, true)
		_box(Vector3(42.2, 1.10, z), Vector3(0.145, 0.13, 0.145), Color("#d8bb61"))


func _exam_sign(number: String, title: String, foot: Vector3, heading: float) -> void:
	var mount := Node3D.new()
	mount.name = "Station" + number
	mount.position = foot
	mount.rotation.y = heading
	add_child(mount)
	_box(Vector3(0, 0.80, 0), Vector3(0.08, 1.60, 0.08), CONCRETE, true, mount)
	_box(Vector3(0, 1.64, 0), Vector3(2.22, 0.64, 0.055), WHITE, false, mount)
	_box(Vector3(0, 1.64, 0.034), Vector3(2.17, 0.59, 0.025), BOARD, false, mount)
	_box(Vector3(-0.69, 1.64, 0.049), Vector3(0.51, 0.35, 0.015), Color("#edf3ee"), false, mount)
	_lettering(number, Vector3(-0.69, 1.64, 0.062), 0.0, 0.211, mount, BOARD)
	_lettering(title, Vector3(0.30, 1.64, 0.053), 0.0, 0.237, mount)


func _light_pole(point: Vector3, inward: float) -> void:
	_box(point + Vector3(0, 3.3, 0), Vector3(0.105, 6.6, 0.105), ANTHRACITE, true)
	_box(point + Vector3(inward * 0.57, 6.55, 0), Vector3(1.2, 0.07, 0.12), ANTHRACITE)
	_box(point + Vector3(inward * 1.12, 6.50, 0), Vector3(0.51, 0.11, 0.31), WHITE)


func _landscape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 92026
	for side in [-1.0, 1.0]:
		for i in 17:
			var x := -57.0 + i * 7.1 + rng.randf_range(-1.1, 1.1)
			var z: float = side * rng.randf_range(44.0, 48.0)
			_tree(Vector3(x, -0.16, z), rng.randf_range(2.3, 4.8), rng.randf_range(1.15, 2.3), rng)
	for i in 10:
		var z := -47.0 + i * 10.0
		_tree(Vector3(58.0, -0.16, z), rng.randf_range(3.1, 5.8), rng.randf_range(1.2, 2.65), rng)
		_tree(Vector3(-58.0, -0.16, z), rng.randf_range(3.1, 5.8), rng.randf_range(1.2, 2.65), rng)
	for i in 11:
		var z := -94.0 + i * 18.0 + rng.randf_range(-4.0, 4.0)
		var height := rng.randf_range(9.0, 25.0)
		var x := rng.randf_range(105.0, 150.0)
		_box(Vector3(x, height * 0.5, z), Vector3(8.0, height, rng.randf_range(6.0, 13.0)), Color("#9daeb3"))
		_box(Vector3(x - 0.04, height * 0.46, z), Vector3(8.03, height * 0.75, 2.3), Color("#81989e"))
	for i in 8:
		var tint := Color("#789597").lerp(Color("#8a9d92"), rng.randf())
		_ellipsoid(Vector3(143.0 + i * 7.0, -8, -145.0 + i * 38.0), Vector3(42, rng.randf_range(17, 32), 47), tint)


func _tree(at: Vector3, height: float, spread: float, rng: RandomNumberGenerator) -> void:
	_box(at + Vector3(0, height * 0.45, 0), Vector3(0.16, height * 0.90, 0.17), Color("#695c4b"))
	var tint := Color("#43583b").lerp(Color("#6f814b"), rng.randf())
	_ellipsoid(at + Vector3(0, height, 0), Vector3(spread, spread * 0.83, spread), tint)
	_ellipsoid(at + Vector3(spread * 0.48, height + 0.14, spread * 0.21),
		Vector3(spread * 0.73, spread * 0.70, spread * 0.81), tint.lightened(0.05))


func _box(at: Vector3, size: Vector3, color: Color, solid := false, parent: Node3D = null) -> MeshInstance3D:
	var form := BoxMesh.new()
	form.size = size
	var instance := _mesh(at, form, color, parent)
	if solid and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(size.x, maxf(0.8, size.y), size.z)
		collider.shape = shape
		instance.add_child(body)
		body.add_child(collider)
	return instance


func _ellipsoid(at: Vector3, radii: Vector3, color: Color) -> void:
	var form := SphereMesh.new()
	form.radial_segments = 11
	form.rings = 6
	_mesh(at, form, color, self).scale = radii * 2.0


func _mesh(at: Vector3, form: PrimitiveMesh, color: Color, parent: Node3D) -> MeshInstance3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.86
		_materials[color] = material
	var instance := MeshInstance3D.new()
	instance.mesh = form
	instance.material_override = _materials[color]
	instance.position = at
	(parent if parent else self).add_child(instance)
	return instance


func _lettering(value: String, at: Vector3, heading: float, height: float, parent: Node3D = null, color := Color.WHITE) -> void:
	var label := Label3D.new()
	label.text = value
	label.font = FONT
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = height / label.font_size
	label.modulate = color
	label.position = at
	label.rotation.y = heading
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	(parent if parent else self).add_child(label)
