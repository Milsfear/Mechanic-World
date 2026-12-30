extends StaticBody3D

const Shapes = preload("res://game/world/shapes.gd")
var kind: StringName
var amount: int
var marker: MeshInstance3D
var model := Node3D.new()
var obscured := false


func setup(resource: StringName, size: float, index: int) -> void:
	kind = resource
	amount = 3 if kind == &"wood" else 2
	add_child(model)
	model.scale = Vector3.ONE*size
	model.rotation.y = index*2.4
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	if kind == &"fiber":
		shape.radius = 0.68
		shape.height = 0.85
		collision_layer = 0
		for i in 16:
			var angle := i*2.4
			var height := 0.9+0.12*(i%5)
			var pos := Vector3(0.17+0.13*(i%4),height*0.43,0).rotated(Vector3.UP,angle)
			var leaf := Shapes.taper(model,pos,0.115,0.012,height,Color("65a832").lightened(0.1*(i%4)))
			leaf.rotation = Vector3(0,-angle,-0.28)
			if i%3==0:
				Shapes.taper(model,pos+Vector3.UP*height*0.44,0.09,0.04,0.26,Color("ffdf73"))
	elif kind == &"wood":
		shape.radius = 0.32*size
		shape.height = 3.8*size
		Shapes.taper(model,Vector3(0,1.3,0),0.34,0.17,3.3,Color("885134"))
		var green := [Color("237854"),Color("50883c"),Color("267463"),Color("658c32")]
		for i in 3:
			var crown := Shapes.taper(model,Vector3(0,2.4+i*0.92,0),1.45-i*0.29,0,2.2,green[index%4].lightened(i*0.095))
			crown.rotation.y = i*0.4
	else:
		shape.radius = 0.89*size
		shape.height = 1.15*size
		for i in 3:
			var rock := Shapes.taper(model,Vector3(i*0.51-0.28,0.44-i*0.1,0),0.91-i*0.19,0.56-i*0.14,1.26-i*0.3,Color("8291a3").lightened(i*0.13))
			rock.rotation = Vector3(0.13,i,0.23-i*0.32)
	# One vertex-coloured mesh per harvestable object keeps occlusion independently adjustable.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for part in model.get_children():
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		surface.set_color(part.mesh.material.albedo_color.srgb_to_linear())
		for vertex in arrays[Mesh.ARRAY_INDEX]:
			surface.add_vertex(part.transform * vertices[vertex])
		part.free()
	surface.generate_normals()
	var combined := MeshInstance3D.new()
	combined.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	combined.material_override = mat
	model.add_child(combined)
	collider.shape = shape
	collider.position.y = shape.height/2
	add_child(collider)
	var ring := TorusMesh.new()
	ring.outer_radius = shape.radius + 0.39
	ring.inner_radius = ring.outer_radius - 0.065
	marker = Shapes.part(self,ring,Vector3(0,0.23,0),Color("ffda56"))
	(marker.mesh.material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.visible = false
	add_to_group("deposits")


func deplete():
	if is_queued_for_deletion():
		return
	if kind in [&"wood",&"stone"] and has_meta("index"):
		get_parent().schedule_regrowth(get_meta("index"))
	queue_free()


func harvest(inventory: Node) -> void:
	if is_queued_for_deletion():
		return
	inventory.add(kind,amount)
	deplete()


# Check the camera sightline at the trunk and each tier of foliage.
func update_occlusion(focus: Vector3, toward_camera: Vector3) -> void:
	if kind != &"wood":
		return
	var offset := global_position - focus
	var blocked := false
	if offset.length_squared() < 144:
		var size := model.scale.x
		for i in range(-1, 3):
			var height := 1.15 if i < 0 else 1.65 + i * 0.92
			var radius := 0.32 if i < 0 else 1.45 - i * 0.29
			var point := offset + Vector3.UP * height * size
			if point.dot(toward_camera) > 0 and point.cross(toward_camera).length() < radius * size + 0.55:
				blocked = true
				break
	if blocked != obscured:
		obscured = blocked
		for part in model.get_children():
			part.transparency = 0.82 if blocked else 0.0
