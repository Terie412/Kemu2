@tool
class_name ExamCourse
extends Node3D

const TITLES := ["倒车入库", "侧方停车", "曲线行驶", "直角转弯"]
const SPAWNS := [
	Vector3(-43.0, 0.0, 8.65),
	Vector3(10.0, 0.0, 10.63),
	Vector3(-2.25, 0.0, -37.0),
	Vector3(-48.0, 0.0, -11.80),
]
const HEADINGS := [-PI / 2.0, -PI / 2.0, PI, -PI / 2.0]
const ZONES := [
	Rect2(-48, 3.0, 32.0, 16.5),
	Rect2(8.0, 6.8, 36.0, 10.7),
	Rect2(-6.0, -39.0, 39.5, 28.0),
	Rect2(-52.0, -23.5, 24.1, 16.5),
]
const EDGE_WIDTH := 0.10
const WHITE := Color("#efeee2")
const YELLOW := Color("#efbb4f")
const RADIUS := 7.5
const CURVE_WIDTH := 3.5

@export var vehicle_body: CollisionShape3D

var _paint := SurfaceTool.new()
var _boundaries := PackedVector2Array()


func _ready() -> void:
	_paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	_reverse_parking()
	_parallel_parking()
	_s_curve()
	_right_angle()
	_lane_guides()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.88
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.set_material(material)
	var markings := MeshInstance3D.new()
	markings.name = "ExamMarkings"
	markings.mesh = _paint.commit()
	markings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(markings)


func station_at(wheels: PackedVector2Array) -> int:
	for i in ZONES.size():
		for wheel in wheels:
			if ZONES[i].has_point(wheel):
				return i
	return -1


func touches_boundary(wheels: PackedVector2Array, tire_half_width: float) -> bool:
	var reach := tire_half_width + EDGE_WIDTH * 0.5
	var reach_squared := reach * reach
	for i in range(0, _boundaries.size(), 2):
		var a := _boundaries[i]
		var b := _boundaries[i + 1]
		for wheel in wheels:
			var nearest := Geometry2D.get_closest_point_to_segment(wheel, a, b)
			if nearest.distance_squared_to(wheel) <= reach_squared:
				return true
	return false


func _reverse_parking() -> void:
	var mouth := Vector2(-29.0, 12.0)
	var half_bay := 2.3 / 2.0
	var bay_depth := (vehicle_body.shape as BoxShape3D).size.z + 0.7
	var road_width := 6.7
	var control := half_bay + 6.7
	var extent := control + 1.2
	_edge(mouth, [Vector2(-extent, 0), Vector2(-half_bay, 0), Vector2(-half_bay, bay_depth),
		Vector2(half_bay, bay_depth), Vector2(half_bay, 0), Vector2(extent, 0)], -1.0)
	_edge(mouth, [Vector2(-extent, -road_width), Vector2(extent, -road_width)], 1.0)
	var control_center := control + EDGE_WIDTH * 0.5
	_dashes(mouth + Vector2(-control_center, -road_width), mouth + Vector2(-control_center, 0), YELLOW)
	_dashes(mouth + Vector2(control_center, -road_width), mouth + Vector2(control_center, 0), YELLOW)
	_bay_mouth(mouth, half_bay)


func _parallel_parking() -> void:
	var mouth := Vector2(25.0, 12.0)
	var half_bay := (1.5 * (vehicle_body.shape as BoxShape3D).size.z + 1.0) / 2.0
	var bay_depth := 2.5
	var road_width := 3.4
	var before := half_bay + 6.0
	var after := half_bay + 7.0
	_edge(mouth, [Vector2(-before, 0), Vector2(-half_bay, 0), Vector2(-half_bay, bay_depth),
		Vector2(half_bay, bay_depth), Vector2(half_bay, 0), Vector2(after, 0)], -1.0)
	_edge(mouth, [Vector2(-before, -road_width), Vector2(after, -road_width)], 1.0)
	_bay_mouth(mouth, half_bay)


func _bay_mouth(mouth: Vector2, half_width: float) -> void:
	var center := mouth + Vector2(0, EDGE_WIDTH * 0.5)
	_dashes(center - Vector2(half_width, 0), center + Vector2(half_width, 0), WHITE)


func _s_curve() -> void:
	# GA 1029 Figure 10 uses two tangent 135-degree arcs. The stated radius is the inner edge.
	var first_center := Vector2(7.0, -29.0)
	var middle_angle := PI / 4.0
	var offset := Vector2.from_angle(middle_angle) * (2.0 * RADIUS + CURVE_WIDTH)
	var second_center := first_center + offset
	for inner in [true, false]:
		var first_radius := RADIUS if inner else RADIUS + CURVE_WIDTH
		var second_radius := RADIUS + CURVE_WIDTH if inner else RADIUS
		var points: Array[Vector2] = []
		for i in range(37):
			points.append(first_center + Vector2.from_angle(lerpf(PI, middle_angle, i / 36.0)) * first_radius)
		for i in range(1, 37):
			points.append(second_center + Vector2.from_angle(lerpf(PI + middle_angle, TAU, i / 36.0)) * second_radius)
		_edge(Vector2.ZERO, points, 1.0 if inner else -1.0)


func _right_angle() -> void:
	var width := 3.6
	var length := 10.0
	var corner := Vector2(-40, -10)
	_edge(corner, [Vector2.ZERO, Vector2(length, 0), Vector2(length, -length)], -1.0)
	_edge(corner, [Vector2(0, -width), Vector2(length - width, -width), Vector2(length - width, -length)], 1.0)


func _lane_guides() -> void:
	for x in [-51.0, -46.0, -17.0, -11.0, -5.0, 1.0, 7.0, 41.0]:
		_stripe(Vector2(x, 7.0), Vector2(x + 1.5, 7.0), EDGE_WIDTH, WHITE)
	_arrow(Vector2(-46.0, 8.65), Vector2.RIGHT)
	_arrow(Vector2(12.5, 10.63), Vector2.RIGHT)
	_arrow(Vector2(-2.25, -37.0), Vector2.DOWN)
	_arrow(Vector2(-44.0, -11.8), Vector2.RIGHT)
	for i in range(8):
		var z := 24.0 + i * 0.52
		_stripe(Vector2(31.0, z), Vector2(35.3, z), 0.23, WHITE)
	_dashes(Vector2(-46, 25.8), Vector2(29, 25.8), YELLOW)
	_dashes(Vector2(37.0, 25.8), Vector2(47.0, 25.8), YELLOW)


func _arrow(point: Vector2, direction: Vector2) -> void:
	var side := direction.orthogonal()
	_stripe(point - direction * 1.0, point, 0.15, WHITE)
	_triangle(point + direction * 0.52, point - side * 0.31, point + side * 0.31, WHITE)


func _edge(origin: Vector2, points: Array[Vector2], outside: float) -> void:
	# The standard's dimension arrows align with the clear edge of the paint.
	# Extend the strip outward and track its midpoint for tire contact.
	var offset := PackedVector2Array()
	for i in points.size():
		var before := (points[i] - points[maxi(0, i - 1)]).normalized().orthogonal()
		var after := (points[mini(i + 1, points.size() - 1)] - points[i]).normalized().orthogonal()
		var bisector := (before + after).normalized()
		var miter := maxf(bisector.dot(after if after != Vector2.ZERO else before), 0.5)
		offset.append(bisector * outside * EDGE_WIDTH * 0.5 / miter)
	for i in range(1, points.size()):
		var a := origin + points[i - 1] + offset[i - 1]
		var b := origin + points[i] + offset[i]
		_boundaries.append(a)
		_boundaries.append(b)
		_quad(a, b, offset[i - 1] * outside, offset[i] * outside, WHITE)


func _dashes(a: Vector2, b: Vector2, color: Color) -> void:
	var length := a.distance_to(b)
	var count := maxi(1, roundi(length / 0.85))
	var step := (b - a) / float(count)
	for i in count:
		_stripe(a + step * (i + 0.18), a + step * (i + 0.8), EDGE_WIDTH, color)


func _stripe(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var normal := (b - a).normalized().orthogonal() * width * 0.5
	_quad(a, b, normal, normal, color)


func _quad(a: Vector2, b: Vector2, offset_a: Vector2, offset_b: Vector2, color: Color) -> void:
	_triangle(a + offset_a, b + offset_b, b - offset_b, color)
	_triangle(a + offset_a, b - offset_b, a - offset_a, color)


func _triangle(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	for p in [a, b, c]:
		_paint.set_color(color)
		_paint.set_normal(Vector3.UP)
		_paint.add_vertex(Vector3(p.x, 0.008, p.y))
