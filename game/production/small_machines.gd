extends RefCounted

const S = preload("res://game/world/shapes.gd")
const GREEN = Color("26ac93")
const BLUE = Color("417ac0")
const ORANGE = Color("ff9b29")
const DARK = Color("253c54")
const LIGHT = Color("c2d7de")


static func find_tree(site,excluded):
	var best = null
	var distance := 100.0
	for tree in site.get_tree().get_nodes_in_group("deposits"):
		if tree.kind!=&"wood" or tree.is_queued_for_deletion() or tree==excluded:
			continue
		var d = site.global_position.distance_squared_to(tree.global_position)
		if d<=distance:
			distance = d
			best = tree
	return best


static func drill(site):
	for x in [-1,1]:
		site.box(Vector3(x,1.81,0),Vector3(0.23,2.7,0.42),ORANGE)
	site.box(Vector3(0,3.04,0),Vector3(2.56,0.43,1.25),ORANGE)
	site.drill = S.taper(site,Vector3(0,1.67,0),0.18,0.23,2.27,LIGHT)
	for i in 12:
		S.box(site.drill,Vector3(0,0.14*i-0.95,0),Vector3(1.02,0.11,0.32),DARK).rotation.y = i*0.49
	site.box(Vector3(0,0.78,-1.15),Vector3(1.9,0.65,0.82),BLUE)


static func saw(site):
	site.box(Vector3(0,0.83,0),Vector3(2.66,0.75,2.26),GREEN)
	site.box(Vector3(0,1.26,0),Vector3(2.82,0.14,2.45),LIGHT)
	var disk = S.taper(site,Vector3(0,1.46,0),0.9,0.9,0.12,DARK)
	disk.rotation.x = PI/2
	var pivot := Node3D.new()
	site.add_child(pivot)
	pivot.position = disk.position
	site.rotor = pivot
	for i in 14:
		var a = TAU*i/14
		S.box(pivot,Vector3(0.86*sin(a),0.86*cos(a),0),Vector3(0.25,0.27,0.13),LIGHT).rotation.z = -a+0.32
	S.taper(pivot,Vector3.ZERO,0.27,0.27,0.25,ORANGE).rotation.x = PI/2
	S.taper(site,Vector3(0,1.54,0.69),0.24,0.24,2.9,Color("a25729")).rotation.z = PI/2


static func crusher(site,cu):
	var color = GREEN if cu else BLUE
	site.box(Vector3(0,1.03,0),Vector3(2.38,1.16,2.64),color)
	site.box(Vector3(0,0.94,1.34),Vector3(1.62,0.57,0.12),DARK)
	S.taper(site,Vector3(0,2.02,0),0.81,1.39,0.93,color)
	S.taper(site,Vector3(0,2.52,0),1.39,1.39,0.14,LIGHT)
	S.taper(site,Vector3(0,2.6,0),1.23,1.23,0.06,DARK)
	for x in [-0.46,0.46]:
		var drum = S.taper(site,Vector3(x,2.62,0),0.39,0.39,1.55,ORANGE)
		drum.rotation.x = PI/2
		site.rollers.append(drum)
		for i in 4:
			S.box(drum,Vector3.ZERO,Vector3(0.87,1.48,0.09),DARK).rotation.y = i*PI/4


static func kiln(site,cu):
	var color = GREEN if cu else BLUE
	S.taper(site,Vector3(0,1.4,0),1.16,0.97,1.89,color)
	for y in [0.59,2.28]:
		S.taper(site,Vector3(0,y,0),1.19,1.19,0.22,DARK)
	S.taper(site,Vector3(0,2.48,0),1.08,0.75,0.21,LIGHT)
	S.taper(site,Vector3(0,2.62,0),0.72,0.72,0.12,ORANGE)
	site.box(Vector3(0,1.35,1.04),Vector3(1.43,1.18,0.49),DARK)
	site.furnace = site.box(Vector3(0,1.35,1.31),Vector3(1.03,0.67,0.06),ORANGE)
	for x in [-1,1]:
		site.box(Vector3(x*1.14,1.45,-0.38),Vector3(0.27,1.44,0.53),LIGHT)
