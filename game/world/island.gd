extends Node3D

signal deposit_restored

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
const REGROW_SECONDS = 180.0
const HOME_TREES = [Vector2(169,8),Vector2(171,4),Vector2(128,8),Vector2(135,-9),Vector2(142,12),Vector2(153,-11),Vector2(158,7),Vector2(119,-10)]
const EXTRA_ROCKS = [Vector2(125,-7),Vector2(132,10),Vector2(140,-6),Vector2(155,11)]
var home_tree_start := -1
var regrowth := {}
var retry_clock := 0.0
const STREAM_Z := -12.4
const STREAM_FOCUS := Vector3(149,2,STREAM_Z)


func stream_z(x: float) -> float:
	return STREAM_Z-1.08+1.08*cos((x-150)*0.22)


func stream():
	var random := RandomNumberGenerator.new()
	random.seed = 702
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := stream_z(123)
	for i in 62:
		var x = 123+i
		var z = stream_z(x)
		var y = 2.15-maxf(0,x-180)*0.6
		for corner in [Vector2(0,-1),Vector2(1,-1),Vector2(0,1),Vector2(0,1),Vector2(1,-1),Vector2(1,1)]:
			var px = x+corner.x
			mesh.set_uv(Vector2(px,corner.y))
			mesh.add_vertex(Vector3(px,2.15-maxf(0,px-180)*0.6,stream_z(px)+corner.y*1.35))
		for side in [-1,1]:
			var bank = Vector3(x,y-0.09,z+side*1.32)
			var rock = Shapes.taper(self,bank,0.84,0.52,random.randf_range(0.18,0.51),Color("838578").darkened(random.randf_range(0,0.27)))
			rock.scale = Vector3(1,1,random.randf_range(0.47,0.88))
			rock.rotation.y = random.randf_range(-0.25,0.25)
			if x>180:
				rock.rotation.z = -0.54
			elif random.randf()<0.34:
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
	Shapes.taper(self,Vector3(123,2.04,z0),2.1,2.1,0.19,Color("369fc1"))
	for i in 8:
		var a = (i-3.5)*0.54
		Shapes.taper(self,Vector3(123-2*cos(a),2.25,z0+2*sin(a)),0.9,0.42,1.3+cos(a),Color("7a938c"))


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
	var patches := [Vector2(169,13),Vector2(165,14),Vector2(161,14),Vector2(164,2),Vector2(158,7),Vector2(154,12)]
	for region_id in 3:
		for i in 12:
			patches.append(CENTERS[region_id]+Vector2.from_angle(i*TAU/12)*24)
	for p in patches:
		var id := region(Vector3(p.x,0,p.y))
		placements.append({"at":Vector3(p.x,elevation(p),p.y),"size":1.0,"region":id})
	home_tree_start = placements.size()
	for i in range(fiber_start,home_tree_start):
		if placements[i].region==0:
			spawn_deposit(i)
	# Append after the old slots to keep every pre-existing save index stable.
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
	for p in [Vector3(167,1.88,5),Vector3(167,1.88,10),Vector3(161,1.88,5),Vector3(161,1.88,10)]:
		placements.append({"at":p,"size":1.0,"region":0})
		spawn_deposit(placements.size()-1)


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


func elevation(p: Vector2) -> float:
	if p.x>238:
		var local: Vector2 = p-CENTERS[1 if p.y<0 else 2]
		return 2.0-maxf(0,local.length()-46)*0.5
	var r := p.length() / coast(p.angle())
	var hills := 1.6 + sin(p.x*0.10) + cos(p.y*0.14)
	var y := 2.0 + hills * smoothstep(0.38,0.72,r)*(1.0-smoothstep(0.72,0.91,r))-24.0*maxf(0,r-0.917)
	# Straight, level logistics corridor, with a slope only beyond the pier.
	var weight := smoothstep(72,100,p.x)*(1.0-smoothstep(15,35,absf(p.y)))
	return lerpf(y,2.0-maxf(0,p.x-180)*0.6,weight)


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


func is_renewable(index):
	return index>=0 and index<placements.size() and not is_rock(index) and (index<fiber_start or index>=home_tree_start)


func schedule_regrowth(index):
	if is_renewable(index):
		regrowth[index] = REGROW_SECONDS


func load_regrowth(pending,existing,opened):
	regrowth.clear()
	retry_clock = 0.0
	var alive = {}
	for index in existing:
		alive[index] = true
	for index in placements.size():
		if not is_renewable(index) or alive.has(index) or placements[index].get("region",0)>opened:
			continue
		# Older saves have no timers. Newly introduced trees use the same occupancy check.
		regrowth[index] = pending.get(index,0.0 if index>=home_tree_start else REGROW_SECONDS)


func free_for_regrowth(index):
	var spot = placements[index]
	var location: Vector3 = spot.at
	var circle := CylinderShape3D.new()
	circle.radius = (1.3 if is_rock(index) else 0.85)*spot.size
	circle.height = 3.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = circle
	query.transform = Transform3D(Basis.IDENTITY,location+Vector3.UP*1.35)
	# Ignore terrain only. Include buildings under construction, conveyors and people.
	query.collision_mask = 0xfffffffd
	query.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()


func _physics_process(delta):
	if regrowth.is_empty():
		return
	retry_clock += delta
	if retry_clock<1.0:
		return
	var step = retry_clock
	retry_clock = 0.0
	for index in regrowth.keys():
		regrowth[index] = maxf(0,regrowth[index]-step)
		if regrowth[index]==0 and free_for_regrowth(index):
			regrowth.erase(index)
			spawn_deposit(index,0,true)
			deposit_restored.emit()


func spawn_deposit(index: int, remaining := 0, growing := false) -> void:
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
	if growing:
		item.scale = Vector3.ONE*0.15
		item.create_tween().tween_property(item,"scale",Vector3.ONE,60.0).set_trans(Tween.TRANS_SINE)


# All grass blades share one mesh and have no collision.
func grass() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 1800:
		var a := rng.randf_range(0, TAU)
		var p := Vector2.from_angle(a)*sqrt(rng.randf())*coast(a)*0.81
		if p.length() < 1.5:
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
