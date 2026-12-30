extends RefCounted

const Shapes = preload("res://game/world/shapes.gd")
const TIRE := Color("172431")
const ALLOY := Color("b4c6cf")
const PAINT := Color("f54e29")


static func chassis(root: Node3D) -> void:
	Shapes.box(root,Vector3(0,0.36,0),Vector3(3.35,0.23,1.35),TIRE)
	for x in [-1.12,1.12]:
		for side in [-1,1]:
			var wheel := Shapes.taper(root,Vector3(x,0.38,side*0.77),0.38,0.38,0.29,TIRE)
			wheel.rotation.x = PI/2
			Shapes.taper(wheel,Vector3(0,side*0.16,0),0.2,0.2,0.035,ALLOY)


static func motor(root: Node3D) -> void:
	Shapes.box(root,Vector3.ZERO,Vector3(0.75,0.56,0.85),ALLOY)
	for i in 4:
		Shapes.box(root,Vector3(i*0.18-0.27,0.23,0),Vector3(0.1,0.22,0.78),Color("c7662e"))


static func body(root: Node3D) -> void:
	Shapes.box(root,Vector3(0,0.73,0),Vector3(3.62,0.54,1.49),PAINT)
	Shapes.box(root,Vector3(-0.2,1.26,0),Vector3(1.87,0.57,1.38),Color("1a455e"))
	Shapes.box(root,Vector3(-0.23,1.58,0),Vector3(1.94,0.13,1.47),PAINT)
	Shapes.box(root,Vector3(-0.3,1.24,0),Vector3(0.13,0.59,1.42),PAINT)
	for side in [-1,1]:
		Shapes.box(root,Vector3(1.82,0.84,side*0.47),Vector3(0.06,0.17,0.4),Color("fff1a6"))
		Shapes.box(root,Vector3(-1.82,0.81,side*0.51),Vector3(0.06,0.22,0.24),Color("931e24"))
	Shapes.box(root,Vector3(1.83,0.56,0),Vector3(0.08,0.17,1.42),ALLOY)
