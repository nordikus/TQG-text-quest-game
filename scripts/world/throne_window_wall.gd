@tool
extends CSGBox3D

const GROUP_CENTERS := [-4.16, 0.0, 4.16]
const PAIR_OFFSET := 0.82
const HALF_OPENING := 0.69
const SILL_Y := 5.12
const SPRING := 4.06
const ARCH := 1.04

@export var dressed_stone: Material
@export var lead: Material

func _ready() -> void:
	var outline := PackedVector2Array([
		Vector2(-HALF_OPENING, 0), Vector2(HALF_OPENING, 0),
		Vector2(HALF_OPENING, SPRING), Vector2(0.54, SPRING + 0.38),
		Vector2(0.29, SPRING + 0.72), Vector2(0, SPRING + ARCH),
		Vector2(-0.29, SPRING + 0.72), Vector2(-0.54, SPRING + 0.38),
		Vector2(-HALF_OPENING, SPRING),
	])
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tracery := SurfaceTool.new()
	tracery.begin(Mesh.PRIMITIVE_TRIANGLES)
	var block := BoxMesh.new()
	var glass := _glass_mesh(outline)
	var pane_shape := _pane_shape(outline)
	for center: float in GROUP_CENTERS:
		for side: float in [-1.0, 1.0]:
			var base := Vector3(center + side * PAIR_OFFSET, SILL_Y - position.y, 0)
			_add_window(base, outline, glass, pane_shape)
			_add_frame(base, outline, block, trim, tracery)
		var sill := Vector3(center, SILL_Y - position.y - 0.10, 0)
		_add_bar(trim, block, sill, Vector3(3.32, 0.19, 1.33))
		_add_bar(trim, block, sill - Vector3.UP * 0.13, Vector3(3.09, 0.09, 1.18))
		_add_daylight(center)
	trim.set_material(dressed_stone)
	tracery.set_material(lead)
	var windows := trim.commit()
	tracery.commit(windows)
	_add_model("WindowMasonryAndLead", windows, Vector3.ZERO)

func _add_window(base: Vector3, outline: PackedVector2Array, glass: ArrayMesh, shape: Shape3D) -> void:
	var cut := CSGPolygon3D.new()
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	cut.polygon = outline
	cut.depth = size.z + 0.12
	cut.position = base + Vector3.BACK * cut.depth * 0.5
	cut.material = material
	add_child(cut)

	var model := _add_model("ThroneWindowGlass", glass, base)
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "ThroneWindowPane"
	body.position = base
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body, true)

func _add_frame(base: Vector3, outline: PackedVector2Array, block: BoxMesh,
		trim: SurfaceTool, tracery: SurfaceTool) -> void:
	for face: float in [-1.0, 1.0]:
		var rim := base + Vector3.BACK * face * (size.z * 0.5 + 0.027)
		for i in range(1, outline.size()):
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			var mid := (a + b) * 0.5
			_add_bar(trim, block, rim + Vector3(mid.x, mid.y, 0),
				Vector3(a.distance_to(b) + 0.095, 0.16, 0.139), (b - a).angle())
	for x: float in [-0.34, 0.0, 0.34]:
		var height := SPRING + ARCH - 0.75 * absf(x) / 0.34
		_add_bar(tracery, block, base + Vector3(x, height * 0.5, 0), Vector3(0.040, height, 0.072))
	for y: float in [0.68, 1.36, 2.04, 2.72, 3.40, 4.08, 4.66]:
		var width := lerpf(2.0 * HALF_OPENING, 0.63, clampf((y - SPRING) / 0.69, 0.0, 1.0))
		_add_bar(tracery, block, base + Vector3(0, y, 0), Vector3(width, 0.035, 0.072))

func _add_bar(surface: SurfaceTool, block: BoxMesh, at: Vector3, dimensions: Vector3,
		angle := 0.0) -> void:
	var orientation := Basis(Vector3.BACK, angle).scaled_local(dimensions)
	surface.append_from(block, 0, Transform3D(orientation, at))

func _glass_mesh(outline: PackedVector2Array) -> ArrayMesh:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(0.49, 0.68, 0.75, 0.58)
	glass.roughness = 0.32
	glass.emission_enabled = true
	glass.emission = Color(0.25, 0.44, 0.52)
	glass.emission_energy_multiplier = 0.47
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := Geometry2D.triangulate_polygon(outline)
	indices.reverse()
	for i in indices:
		var point := outline[i]
		surface.add_vertex(Vector3(point.x, point.y, 0))
	surface.generate_normals()
	surface.set_material(glass)
	return surface.commit()

func _pane_shape(outline: PackedVector2Array) -> ConvexPolygonShape3D:
	var points := PackedVector3Array()
	for point in outline:
		points.append(Vector3(point.x, point.y, -0.025))
		points.append(Vector3(point.x, point.y, 0.025))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape

func _add_daylight(x: float) -> void:
	var light := SpotLight3D.new()
	light.name = "ThroneWindowDaylight"
	light.position = Vector3(x, SILL_Y + 2.95 - position.y, 0.42)
	light.transform.basis = Basis.looking_at(Vector3(-x * 0.12, -0.6, 1))
	light.light_color = Color(0.67, 0.80, 0.93)
	light.light_energy = 1.85
	light.light_volumetric_fog_energy = 2.05
	light.spot_range = 15.7
	light.spot_angle = 23.0
	add_child(light, true)

func _add_model(model_name: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = model_name
	model.mesh = mesh
	model.position = at
	add_child(model, true)
	return model
