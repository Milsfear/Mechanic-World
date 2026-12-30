extends RefCounted

const S = preload("res://game/world/shapes.gd")
const Vehicle = preload("res://game/production/vehicle.gd")
const DARK = Color("243d53")
const GOLD = Color("ffac2d")
const WHITE = Color("fcf6df")
const BLUE = Color("178a99")


static func model(kind: int) -> Node3D:
	var root := Node3D.new()
	match kind:
		0:
			Vehicle.chassis(root)
			S.box(root,Vector3(1.05,1,0),Vector3(1.19,1.05,1.52),GOLD)
			S.box(root,Vector3(1.09,1.29,0),Vector3(1.19,0.44,1.55),DARK)
			S.box(root,Vector3(1.05,1.6,0),Vector3(1.24,0.14,1.6),GOLD)
			S.box(root,Vector3(-0.65,0.94,0),Vector3(2.16,0.86,1.63),BLUE)
			for z in [-0.5,0.5]:
				S.box(root,Vector3(1.66,0.81,z),Vector3(0.08,0.2,0.36),WHITE)
			root.scale *= 0.72
		1:
			S.box(root,Vector3.ZERO,Vector3(7,1.1,3),DARK)
			S.box(root,Vector3(0,0.49,0),Vector3(7.1,0.24,3.1),Color("e05631"))
			S.box(root,Vector3(-2,1.35,0),Vector3(2,1.55,2.4),WHITE)
			S.box(root,Vector3(-2,1.8,0),Vector3(2.1,0.43,2.5),BLUE)
			S.taper(root,Vector3(-2.2,2.55,0),0.38,0.38,1,DARK)
			for z in [-0.66,0.66]:
				S.box(root,Vector3(1,1.19,z),Vector3(3.2,1.1,1.24),GOLD if z>0 else BLUE)
		2:
			S.box(root,Vector3.ZERO,Vector3(3,1.5,1.6),GOLD)
			S.box(root,Vector3(1,0.2,0),Vector3(1.36,1.08,1.65),DARK)
			S.box(root,Vector3(-2.7,0.24,0),Vector3(3,0.35,0.42),GOLD)
			S.box(root,Vector3(-4,0.61,0),Vector3(0.55,1.32,0.2),BLUE)
			S.taper(root,Vector3(0,1,0),0.13,0.13,0.72,DARK)
			for z in [-0.75,0.75]:
				S.box(root,Vector3(0,-0.97,z),Vector3(2.8,0.14,0.16),DARK)
				S.box(root,Vector3(0,-0.73,z),Vector3(0.32,0.44,0.16),DARK)
			var rotor := Node3D.new()
			rotor.name = "Rotor"
			root.add_child(rotor)
			for i in 2:
				S.box(rotor,Vector3(0,1.33,0),Vector3(6.6,0.09,0.2),DARK).rotation.y = i*PI/2
	return root


static func signpost(root,title,at):
	var label := Label3D.new()
	root.add_child(label)
	label.position = at
	label.text = title
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.00072
	label.font_size = 32
	label.outline_size = 9


static func harbor(parent,anchor,remote:=false):
	var dock := Node3D.new()
	parent.add_child(dock)
	dock.position = anchor
	for i in 16:
		S.box(dock,Vector3(3.5+i,0,0),Vector3(0.96,0.4,4),Color("b87841"))
	for x in [5,10,15,18]:
		for z in [-1.85,1.85]:
			S.taper(dock,Vector3(x,-1,z),0.24,0.24,3.6,DARK)
	S.box(dock,Vector3(0,-0.28,0),Vector3(6.4,0.48,4.4),Color("87644b"))
	if remote:
		dock.rotation.y = PI
		return
	var shop := StaticBody3D.new()
	dock.add_child(shop)
	shop.position = Vector3(5.5,0,-4.5)
	shop.add_to_group("shop")
	S.box(shop,Vector3(0,-0.4,0),Vector3(4,1,4),Color("98643d"))
	S.box(shop,Vector3(0,1,0),Vector3(3.4,2,2.7),BLUE)
	S.box(shop,Vector3(0,1.22,1.4),Vector3(2.9,0.9,0.2),DARK)
	for i in 7:
		S.box(shop,Vector3((i-3)*0.56,2.3,0.23),Vector3(0.56,0.4,3.8),WHITE if i%2 else Color("ef593c"))
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(4,3,4)
	hit.position.y = 1
	shop.add_child(hit)

