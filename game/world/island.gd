extends Node3D


const Shapes = preload("res://game/world/shapes.gd")
const Deposit = preload("res://game/world/deposit.gd")
const SEGMENTS := 144
var rng := RandomNumberGenerator.new()
const CENTERS := [Vector2.ZERO,Vector2(310,-84),Vector2(310,84)]
const QUAYS := [Vector3(174,2,0),Vector3(268,2,-84),Vector3(268,2,84)]
const METAL := [Vector2(148,-8),Vector2(112,6),Vector2(-95,8),Vector2(298,-84),Vector2(320,-73),Vector2(310,-96)]
const BRASS := [Vector2(148,8),Vector2(112,-6),Vector2(-95,-8),Vector2(298,84),Vector2(320,73),Vector2(310,96)]
var water_material: ShaderMaterial
var fiber_start := -1
var legacy_count := 0
var placements: Array[Dictionary] = []
const HOME_TREES = [Vector2(157,5),Vector2(145,15),Vector2(128,8),Vector2(135,-9),Vector2(142,12),Vector2(153,-11),Vector2(158,7),Vector2(119,-10)]
const EXTRA_ROCKS = [Vector2(125,-7),Vector2(132,10),Vector2(140,-6),Vector2(155,11)]
var home_tree_start := -1

const STREAM_HALF_WIDTH := 2.025
const STREAM_Z := -12.4
const STREAM_FOCUS := Vector3(149,2,STREAM_Z)


func stream_z(x: float) -> float:
	var turn := smoothstep(0,100,120-x)
	return STREAM_Z-1.08+1.08*cos((x-150)*0.22)+turn*(-26.0+4.4*sin(x*0.056))


func on_stream(x:float) -> bool:
	return x<178 and elevation(Vector2(x,stream_z(x)))>=1.9


func stream():
	var random := RandomNumberGenerator.new()
	random.seed = 702
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-218,185):
		var z = stream_z(x)
		var y := elevation(Vector2(x,z))+0.15
		if y<0.0:
			continue
		for corner in [Vector2(0,-1),Vector2(1,-1),Vector2(0,1),Vector2(0,1),Vector2(1,-1),Vector2(1,1)]:
			var px = x+corner.x
			mesh.set_uv(Vector2(px,corner.y))
			mesh.add_vertex(Vector3(px,elevation(Vector2(px,stream_z(px)))+0.15,stream_z(px)+corner.y*STREAM_HALF_WIDTH))
		for side in [-1,1]:
			var bank = Vector3(x,y-0.09,z+side*STREAM_HALF_WIDTH)
			var rock = Shapes.taper(self,bank,0.84,0.52,random.randf_range(0.18,0.51),Color("838578").darkened(random.randf_range(0,0.27)))
			rock.scale = Vector3(1,1,random.randf_range(0.47,0.88))
			rock.rotation.y = random.randf_range(-0.25,0.25)
			if y<2.1:
				rock.rotation.z = 0.54 if x<0 else -0.54
			elif not on_sand(bank) and random.randf()<0.16:
				for j in 3:
					var stalk = Shapes.taper(self,bank+Vector3(j*0.17,0.22,side*0.36),0.09,0.016,random.randf_range(0.63,1.14),Color("709535"))
					stalk.rotation.z = (j-1)*0.32
	mesh.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = mesh.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/world/stream.gdshader")
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)


func _ready() -> void:
	rng.seed = 734
	terrain()
	stream()
	var sea := PlaneMesh.new()
	sea.size = Vector2(1200, 1200)
	sea.subdivide_width = 144
	sea.subdivide_depth = 144
	var water := Shapes.part(self, sea, Vector3.ZERO, Color.WHITE)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://game/world/ocean.gdshader")
	water.material_override = shader
	water_material = shader
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	populate()
	legacy_count = placements.size()
	more_resources()
	fiber_start = placements.size()
	var patches := [Vector2(149,13),Vector2(155,9),Vector2(145,4),Vector2(152,-3),Vector2(139,12),Vector2(137,-5)]
	for region_id in 3:
		for i in 12:
			var p: Vector2 = CENTERS[region_id]+Vector2.from_angle(i*TAU/12)*24
			if region_id==0 and absf(p.y-stream_z(p.x))<4:
				p.y+=7
			patches.append(p)
	var fiber_sites: Array[Vector2] = []
	for p in patches:
		var id := region(Vector3(p.x,0,p.y))
		var at := Vector3(p.x,elevation(p),p.y)
		if id==0 and (on_sand(at) or p.distance_to(Vector2(175.5,8))<9.0 or fiber_sites.any(func(other): return p.distance_to(other)<4)):
			for j in 40:
				var candidate = Vector2(158,0)+Vector2.from_angle(j*2.4)*(6+0.4*j)
				var spot = Vector3(candidate.x,elevation(candidate),candidate.y)
				if candidate.x<155 and not on_sand(spot) and absf(candidate.y-stream_z(candidate.x))>3 and not fiber_sites.any(func(other): return candidate.distance_to(other)<4):
					at = spot
					break
		fiber_sites.append(Vector2(at.x,at.z))
		placements.append({"at":at,"size":1.0,"region":id})
	home_tree_start = placements.size()
	for i in range(fiber_start,home_tree_start):
		if placements[i].region==0:
			spawn_deposit(i)
	# Retired entries preserve the deposit indices of older worlds.
	for pos in HOME_TREES + EXTRA_ROCKS:
		placements.append({"at":Vector3(pos.x,elevation(pos)-0.12,pos.y),"size":0.95,"region":0})
		spawn_deposit(placements.size()-1)
	grass()
	ore_patches(IRON+METAL.slice(0,3), Color("ae5631"), Color("534451"))
	ore_patches(COPPER+BRASS.slice(0,3), Color("29aa97"), Color("ff9355"))


# Radius at sea level. Keep the foam contour in ocean.gdshader in sync.
func coast(a: float) -> float:
	return 3*(57 + 5*sin(3*a) + 4*cos(5*a) + 2*sin(9*a))


func region(p: Vector3) -> int:
	if p.x < 238:
		return 0
	return 1 if p.z < 0 else 2


func more_resources():
	var random := RandomNumberGenerator.new()
	random.seed = 987
	for i in 3:
		var spots := []
		for j in (420 if i==0 else 95):
			var angle := random.randf_range(0,TAU)
			var radius := random.randf_range(60,coast(angle)*0.82) if i==0 else random.randf_range(16,42)
			var p: Vector2 = CENTERS[i] + Vector2.from_angle(angle)*radius
			if absf(p.y-CENTERS[i].y)<14 and (p.x>85 if i==0 else p.x<310):
				continue
			if spots.any(func(v): return p.distance_to(v)<5):
				continue
			spots.append(p)
			placements.append({"at":Vector3(p.x,elevation(p)-0.12,p.y),"size":random.randf_range(0.9,1.3),"region":i})
			if i==0:
				spawn_deposit(placements.size()-1)
	# Retired house slots remain in the save index only.
	for p in [Vector3(129,1.88,16),Vector3(145,1.88,16),Vector3(161,1.88,5),Vector3(161,1.88,10)]:
		placements.append({"at":p,"size":1.0,"region":0})


func open_island(id: int, populate_now: bool):
	water_material.set_shader_parameter("discovered",id)
	var root := Node3D.new()
	add_child(root)
	var center: Vector2 = CENTERS[id]
	root.position = Vector3(center.x,0,center.y)
	terrain(id,root)
	ore_patches((METAL if id==1 else BRASS).slice(3),Color("ae5631") if id==1 else Color("29aa97"),Color("534451") if id==1 else Color("ff9355"),root)
	if populate_now:
		for i in range(legacy_count,placements.size()):
			if placements[i].region==id:
				spawn_deposit(i)
	return root


# The terrain mesh paints rings 44 through 49 with pale sand.
func on_sand(at: Vector3) -> bool:
	var point := Vector2(at.x,at.z)
	var id := region(at)
	var offset: Vector2 = point-CENTERS[id]
	var radius := coast(offset.angle()) if id==0 else 50.0
	if id==0 and offset.normalized().x>0.98:
		var direction := offset.normalized()
		radius = lerpf(radius,183/direction.x,1-smoothstep(0.09,0.19,absf(direction.y)))
	var ratio := offset.length()/radius
	return ratio>=0.86 and ratio<0.98 and elevation(point)>0.35


func elevation(p: Vector2) -> float:
	if p.x>238:
		var local: Vector2 = p-CENTERS[1 if p.y<0 else 2]
		return 2.0-maxf(0,local.length()-46)*0.5
	var r := p.length() / coast(p.angle())
	var hills := 1.6 + sin(p.x*0.10) + cos(p.y*0.14)
	var y := 2.0 + hills * smoothstep(0.38,0.72,r)*(1.0-smoothstep(0.72,0.91,r))-24.0*maxf(0,r-0.917)
	# Straight, level logistics corridor, with a slope only beyond the pier.
	var weight := smoothstep(72,100,p.x)*(1.0-smoothstep(15,35,absf(p.y)))
	var ground := lerpf(y,2.0-maxf(0,p.x-180)*0.6,weight)
	# Flatten the banks through the hills and let the channel slope into the sea.
	var bank := 1.0-smoothstep(5.5,12.0,absf(p.y-stream_z(p.x)))
	return lerpf(ground,minf(ground,2.0),bank)


func terrain(id:=0, parent: Node3D=self) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var previous := PackedVector3Array()
	previous.resize(SEGMENTS)
	previous.fill(Vector3.UP * 2.0)
	for ring in range(1, 57):
		var points := PackedVector3Array()
		for i in SEGMENTS:
			var a := TAU*i/SEGMENTS
			var distance := coast(a) if id==0 else 50.0
			if id==0 and cos(a)>0.98:
				distance = lerpf(distance,183/cos(a),1-smoothstep(0.09,0.19,absf(sin(a))))
			var p := Vector2.from_angle(a)*distance*ring/50.0
			points.append(Vector3(p.x, elevation(p+CENTERS[id]), p.y))
		for i in SEGMENTS:
			var j := (i+1)%SEGMENTS
			var color := Color("91bf55")
			if ring >= 44:
				color = Color("f5d490") if ring < 50 else Color("d7ac70")
			elif ring >= 42:
				color = Color("bec963")
			elif points[i].y > 4:
				color = Color("79ac51")
			surface.set_color(color.darkened(rng.randf_range(0,0.035)).srgb_to_linear())
			surface.add_vertex(previous[i])
			surface.add_vertex(points[i])
			surface.add_vertex(points[j])
			if ring > 1:
				surface.add_vertex(previous[i])
				surface.add_vertex(points[j])
				surface.add_vertex(previous[j])
		previous = points
	surface.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	land.material_override = mat
	parent.add_child(land)
	land.create_trimesh_collision()
	# Separate ground from obstacles for placement rays.
	land.get_child(0).collision_layer = 2


func populate() -> void:
	var spots: Array[Vector2] = [Vector2(-1.9,-1.7), Vector2(2.4,-2.3)]
	for attempt in 280:
		var p := Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(9,49)
		if p.length() > coast(p.angle())/3*0.81 or p.distance_to(Vector2(0,15)) < 12:
			continue
		var free := true
		for other in spots:
			if p.distance_to(other) < 4.5:
				free = false
				break
		if free:
			spots.append(p)
	for i in spots.size():
		var p := spots[i]
		placements.append({"at":Vector3(p.x,elevation(p)-0.12,p.y),"size":rng.randf_range(0.85,1.35)})
		spawn_deposit(i)
	for i in 22:
		var cloud := Node3D.new()
		add_child(cloud)
		cloud.position = Vector3(420, rng.randf_range(18,55),0).rotated(Vector3.UP,TAU*i/22)
		cloud.look_at(Vector3(0,cloud.position.y,0))
		for j in 3:
			var puff := Shapes.box(cloud,Vector3(j*7,0,0),Vector3(10, rng.randf_range(2,7),7),Color.WHITE)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF



func is_rock(index):
	if index>=home_tree_start and home_tree_start>=0:
		return index>=home_tree_start+HOME_TREES.size()
	return index%3==1 and (home_tree_start<0 or index<home_tree_start)


# Keep reserved slots so an old save never shifts the IDs of rocks or island resources.
func reserved(index: int) -> bool:
	return (index>=fiber_start-4 and index<fiber_start) or (index>=home_tree_start+2 and index<home_tree_start+HOME_TREES.size())


func spawn_deposit(index: int, remaining := 0) -> void:
	if home_tree_start>=0 and reserved(index):
		return
	var spot: Vector3 = placements[index].at
	if placements[index].get("region",0)==0 and absf(spot.z-stream_z(spot.x))<3.0:
		return
	var item := Deposit.new()
	item.position = placements[index].at
	item.set_meta("index",index)
	add_child(item)
	if fiber_start>=0 and index>=fiber_start and index<home_tree_start:
		item.setup(&"fiber",1.0,index)
		item.amount = remaining if remaining else 5
		return
	item.setup(&"stone" if is_rock(index) else &"wood", placements[index].size, index)
	# Keep the introductory pair unchanged. Outlying deposits fund parallel lines.
	if index >= 2:
		item.amount = 5 if item.kind == &"wood" else 8
	if remaining:
		item.amount = remaining


# All grass blades share one mesh and have no collision.
func grass() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 1800:
		var a := rng.randf_range(0, TAU)
		var p := Vector2.from_angle(a)*sqrt(rng.randf())*coast(a)*0.81
		if p.length() < 1.5 or p.distance_to(Vector2(148,8))<2.8 or (p.x>85 and absf(p.y)<14) or absf(p.y-stream_z(p.x))<3.0:
			continue
		var base := Vector3(p.x,elevation(p)-0.07,p.y)
		for j in 5:
			var side := Vector3.RIGHT.rotated(Vector3.UP, j*2.4)
			var tip := base + Vector3.UP*rng.randf_range(0.18,0.44) + side*0.23
			surface.set_color(Color("649b39").srgb_to_linear())
			surface.add_vertex(base)
			surface.add_vertex(base+side*0.16)
			surface.set_color(Color("cbdf67").srgb_to_linear())
			surface.add_vertex(tip)
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


const IRON := [Vector2(-12,-6),Vector2(12,0),Vector2(-6,6), Vector2(6,5), Vector2(0,18), Vector2(14,-7), Vector2(-14,-7)]
const COPPER := [Vector2(0,-12),Vector2(-5,12), Vector2(6,13), Vector2(0,-6), Vector2(15,4), Vector2(-15,3)]


func on_vein(at: Vector3, copper: bool) -> bool:
	for center in (COPPER+BRASS if copper else IRON+METAL):
		if center.distance_to(Vector2(at.x,at.z)) <= 2.0:
			return true
	return false


func ore_patches(centers: Array, base: Color, accent: Color,parent: Node3D=self) -> void:
	var batch := MultiMeshInstance3D.new()
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	var rock := CylinderMesh.new()
	rock.radial_segments = 6
	rock.rings = 0
	rock.top_radius = 0.32
	rock.bottom_radius = 0.49
	rock.height = 0.32
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	rock.material = mat
	instances.mesh = rock
	instances.instance_count = 18 * centers.size()
	var index := 0
	for center in centers:
		var vein := Deposit.new()
		parent.add_child(vein)
		vein.global_position = Vector3(center.x,elevation(center),center.y)
		vein.kind = &"copper_ore" if center in COPPER+BRASS else &"ore"
		vein.collision_layer = 0
		vein.add_to_group("veins")
		vein.add_child(vein.model)
		var ring := TorusMesh.new()
		ring.outer_radius = 2.15
		ring.inner_radius = 2.06
		vein.marker = Shapes.part(vein,ring,Vector3.UP*0.24,Color("ffda56"))
		vein.marker.hide()
		for i in 18:
			var p: Vector2 = center - Vector2(parent.position.x,parent.position.z) + Vector2.from_angle(i*2.4)*sqrt(i)*0.43
			var color := base if i%3 else accent
			var basis := Basis(Vector3.UP,i*1.72).scaled_local(Vector3(1,1+0.45*sin(i*1.6),0.92))
			instances.set_instance_transform(index,Transform3D(basis,Vector3(p.x,elevation(p+Vector2(parent.position.x,parent.position.z)),p.y)))
			instances.set_instance_color(index,color.srgb_to_linear())
			index += 1
	batch.multimesh = instances
	parent.add_child(batch)
