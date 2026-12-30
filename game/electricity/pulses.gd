extends MultiMeshInstance3D

const SPEED := 10.0
const SPACING := 15.0
var paths: Array[Dictionary] = []
var clock := 0.0


func _ready() -> void:
	var bead := SphereMesh.new()
	bead.radius = 0.115
	bead.height = 0.23
	bead.radial_segments = 8
	bead.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("b5ffed")
	bead.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = bead
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func rebuild(links: Array) -> void:
	paths.clear()
	clock = 0
	# Only directed links carrying actual power receive pulses.
	var offsets := {}
	for edge in links:
		if edge[0].kw>0:
			offsets[edge[0]]=0.0
	for i in links.size():
		var changed := false
		for edge in links:
			if offsets.has(edge[0]) and not offsets.has(edge[1]):
				offsets[edge[1]]=offsets[edge[0]]+edge[0].terminal.global_position.distance_to(edge[1].terminal.global_position)
				changed=true
		if not changed:
			break
	for edge in links:
		var a: Vector3 = edge[0].terminal.global_position
		var b: Vector3 = edge[1].terminal.global_position
		paths.append({"a":a,"b":b,"length":a.distance_to(b),"offset":offsets.get(edge[0],0.0)})
	multimesh.instance_count = paths.size()*2
	multimesh.visible_instance_count = 0
	set_process(not paths.is_empty())


func _process(delta: float) -> void:
	clock += SPEED*delta
	var count := 0
	for path in paths:
		if clock < path.offset:
			continue
		var d := fposmod(clock-path.offset,SPACING)
		while d < path.length:
			var t: float = d / path.length
			var p: Vector3 = path.a.lerp(path.b,t) - Vector3.UP*sin(PI*t)*path.length*0.065
			var direction: Vector3 = path.b - path.a - Vector3.UP*cos(PI*t)*PI*path.length*0.065
			var basis := Basis.looking_at(direction).scaled_local(Vector3(1,1,2.1))
			multimesh.set_instance_transform(count,Transform3D(basis,p))
			count += 1
			d += SPACING
	multimesh.visible_instance_count = count
