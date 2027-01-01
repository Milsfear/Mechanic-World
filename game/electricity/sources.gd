extends RefCounted

const S = preload("res://game/world/shapes.gd")
const HYDRO = ["Водяное колесо","Малая ГЭС","Промышленная ГЭС"]
const WHITE = Color("e4f0e9")
const BLUE = Color("24899b")
const DARK = Color("243c54")
const GOLD = Color("ffb329")
const WOOD = Color("ae6133")


static func generator(site):
	site.box(Vector3(0,1.14,0),Vector3(2.44,1.36,2.95),GOLD)
	for i in 7:
		site.box(Vector3(-0.88+i*0.25,1.12,1.49),Vector3(0.13,0.96,0.05),DARK)
	site.box(Vector3(0,1.84,0),Vector3(2.52,0.1,3.05),WHITE)
	S.taper(site,Vector3(-0.74,2.22,-0.83),0.15,0.15,0.78,DARK)
	S.taper(site,Vector3(-0.74,2.66,-0.83),0.22,0.22,0.14,site.STEEL)
	site.box(Vector3(1.24,1.26,0.25),Vector3(0.1,0.62,0.97),DARK)
	site.box(Vector3(1.3,1.33,0.32),Vector3(0.06,0.23,0.49),Color("67edb7"))


static func solar(site):
	for x in [-1.4,1.4]:
		site.box(Vector3(x,1,0),Vector3(0.21,1.2,0.24),WHITE)
	var panel = site.box(Vector3(0,1.58,0),Vector3(4.6,0.15,3.2),WHITE)
	panel.rotation.x = 0.42
	for x in 6:
		for z in 4:
			S.box(panel,Vector3((x-2.5)*0.756,0.094,(z-1.5)*0.78),Vector3(0.718,0.05,0.746),Color("20548f") if (x+z)%2 else Color("2465aa"))
	site.box(Vector3(2.1,0.95,1.3),Vector3(0.55,1,0.8),BLUE)


static func wind(site):
	S.taper(site,Vector3(0,3.09,0),0.46,0.18,5.5,WHITE)
	S.taper(site,Vector3(0,0.96,0),0.53,0.51,1.02,BLUE)
	site.box(Vector3(0,5.79,-0.12),Vector3(0.77,0.7,1.5),WHITE)
	var hub := Node3D.new()
	site.add_child(hub)
	hub.position = Vector3(0,5.8,0.81)
	S.taper(hub,Vector3.ZERO,0.37,0.25,0.65,GOLD).rotation.x = PI/2
	for i in 3:
		var blade := Node3D.new()
		hub.add_child(blade)
		blade.rotation.z = TAU*i/3
		S.taper(blade,Vector3(0,1.28,0),0.25,0.1,2.36,WHITE).scale.z = 0.48
		S.box(blade,Vector3(0,2.38,0),Vector3(0.18,0.3,0.11),site.RED)
	return hub


static func water(site):
	for side in [-1,1]:
		site.box(Vector3(0,0.32,side*2.28),Vector3(4,0.64,0.86),site.STEEL)
		site.box(Vector3(0,1.01,side*2.115),Vector3(0.52,1.16,0.46),WOOD)
	site.box(Vector3(0,1.39,2.19),Vector3(1.36,1.08,0.95),BLUE)
	S.taper(site,Vector3(0,1.54,0),0.18,0.18,5.25,DARK).rotation.x = PI/2
	var wheel := Node3D.new()
	site.add_child(wheel)
	wheel.position.y = 1.54
	for i in 12:
		var spoke := Node3D.new()
		wheel.add_child(spoke)
		spoke.rotation.z = TAU*i/12
		S.box(spoke,Vector3(0,1.33,0),Vector3(0.16,0.42,2.58),WOOD)
		for z in [-1.2,1.2]:
			S.box(spoke,Vector3(0,1.21,z),Vector3(0.69,0.15,0.14),GOLD)
			if i%2==0:
				S.box(spoke,Vector3(0,0.62,z),Vector3(0.14,1.24,0.13),WOOD)
	return wheel


static func upgrade_water(site,rank):
	for i in range(2,rank+1):
		if site.has_node("Dam"+str(i)):
			continue
		var frame := Node3D.new()
		frame.name = "Dam"+str(i)
		site.add_child(frame)
		for side in [-1,1]:
			if i==2:
				S.box(frame,Vector3(1.43*side,1.2,2.22),Vector3(0.84,1.9,0.83),BLUE)
				S.box(frame,Vector3(1.43*side,2.17,2.22),Vector3(0.96,0.14,0.97),WHITE)
			else:
				S.box(frame,Vector3(1.77*side,1.75,-2.205),Vector3(0.46,3.4,0.93),site.STEEL)
				S.box(frame,Vector3(0.99*side,3.65,0),Vector3(1.98,0.21,5.7),BLUE)
