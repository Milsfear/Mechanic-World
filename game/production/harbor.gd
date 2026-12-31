extends Node3D

const S = preload("res://game/world/shapes.gd")
const F = preload("res://game/production/fleet.gd")
const OLD_HOME = Vector3(173,2,8)
const SHORE_HOME = Vector3(175.5,2,8)
const EXIT_END = 11.4
var HOME := SHORE_HOME
var door := Node3D.new()
const BERTH = Vector3(196,0.2,0)
const GOLD = Color("ffac2d")
const DARK = Color("243d53")
var home := StaticBody3D.new()
var body := Node3D.new()
var parts := Node3D.new()
var crane := Node3D.new()
var arm: MeshInstance3D
var hook: MeshInstance3D
var crate := Node3D.new()
var received: Node3D
var pallet: Vector3
var opening := 0.0
var upgrade := 0.0
var shot := true
var manager
var ship
var player
var pivot


func setup(t):
	manager = t
	ship = t.merchant
	player = t.get_node("../Player")
	pivot = player.get_node("Pivot")
	add_child(home)
	home.add_to_group("home")
	home.add_child(body)
	body.add_child(parts)
	S.box(body,Vector3(0,1.3,0),Vector3(5,2.4,2.5),Color("ebcc82"))
	S.box(body,Vector3(0,2.57,0),Vector3(5.25,0.23,2.75),Color("3487a0"))
	for x in [-2.4,2.4]:
		for z in [-1.22,1.22]:
			S.box(body,Vector3(x,1.3,z),Vector3(0.15,2.56,0.15),DARK)
	S.box(body,Vector3(1.48,1.1,1.26),Vector3(1.12,2.1,0.1),DARK)
	body.add_child(door)
	door.position = Vector3(2.04,0,1.34)
	S.box(door,Vector3(-0.56,1.1,0),Vector3(1.12,2.1,0.08),Color("39647a"))
	S.box(door,Vector3(-0.56,1.64,0.05),Vector3(0.78,0.64,0.04),Color("85d4d7"))
	S.box(door,Vector3(-0.94,1,0.09),Vector3(0.16,0.07,0.1),GOLD)
	S.box(body,Vector3(-1,1.58,1.26),Vector3(2.15,1.16,0.09),DARK)
	S.box(body,Vector3(-1,1.56,1.32),Vector3(1.86,0.89,0.07),Color("4fcbbd"))
	S.box(body,Vector3(-1,0.83,1.5),Vector3(2,0.12,0.6),Color("866143"))
	S.box(body,Vector3(-1,0.95,1.55),Vector3(1.3,0.08,0.35),DARK)
	var collider := CollisionShape3D.new()
	# Chamfer the corners so the player slides around the rear posts.
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for y in [-1.4,1.4]:
		for x in [-1,1]:
			for z in [-1,1]:
				points.append(Vector3(2.65*x,y,1.1*z))
				points.append(Vector3(2.25*x,y,1.5*z))
	hull.points = points
	collider.shape = hull
	collider.position.y = 1.4
	home.add_child(collider)
	add_child(crane)
	crane.position = Vector3(185,2,1.8)
	S.box(crane,Vector3(0,4.5,0),Vector3(0.55,9,0.55),GOLD)
	for i in 6:
		S.box(crane,Vector3(0,1+i,0),Vector3(0.6,0.26,0.6),DARK)
	arm = S.box(crane,Vector3(0,9,0),Vector3(14,0.44,0.66),GOLD)
	hook = S.box(crane,Vector3.ZERO,Vector3(0.09,1,0.09),DARK)
	add_child(crate)
	S.box(crate,Vector3(0,0.64,0),Vector3(3.2,1.3,2.45),Color("e86737"))
	for x in [-1.1,1.1]:
		S.box(crate,Vector3(x,0.64,0),Vector3(0.14,1.34,2.5),DARK)
	crate.hide()
	pallet = t.anchor+Vector3(4.5,0.42,-8.5)
	var base := Node3D.new()
	add_child(base)
	base.position = pallet
	S.box(base,Vector3(-1.88,-0.23,1.22),Vector3(0.94,0.19,2.65),Color("a96d40"))
	for x in [-1.55,1.55]:
		for z in [-1.1,1.1]:
			S.box(base,Vector3(x,-1.7,z),Vector3(0.33,2.85,0.33),DARK)
	for x in [-1.52,0,1.52]:
		S.box(base,Vector3(x,-0.23,0),Vector3(0.27,0.26,2.95),Color("75452c"))
	for i in 7:
		S.box(base,Vector3(0,-0.06,(i-3)*0.43),Vector3(3.75,0.12,0.39),Color("ce9359"))
	received = crate.duplicate()
	add_child(received)
	received.position = pallet
	received.hide()
	player.position = HOME+Vector3(1.48,0.05,1.1)
	pivot.top_level = true
	pivot.position = Vector3(187,3,2)
	pivot.rotation.y = 0
	pivot.distance = 62
	pivot.camera.position.z = 62
	pivot.arm.rotation_degrees.x = -39
	intro(0)


func loading_point():
	return pallet+Vector3.UP*(1.34 if received.visible else 0.0)


func update_pallet():
	received.visible = not manager.trade.pier.is_empty()


func lift(load_node,from:Vector3,to:Vector3,t:float,h:float):
	var point = from.lerp(to,smoothstep(0.22,0.78,t))
	point.y = lerpf(point.y,7.5,smoothstep(0.0,0.22,t)*(1-smoothstep(0.78,1,t)))
	load_node.position = point
	var radius = Vector2(from.x-crane.position.x,from.z-crane.position.z)
	var target = Vector2(to.x-crane.position.x,to.z-crane.position.z)
	var phase = smoothstep(0.22,0.78,t)
	var angle = lerp_angle(radius.angle(),target.angle(),phase)
	var offset = Vector3(cos(angle),0,sin(angle))
	var horizontal = crane.position+offset*lerpf(radius.length(),target.length(),phase)
	load_node.position = Vector3(horizontal.x,point.y,horizontal.z)
	point = load_node.position
	arm.position = Vector3.UP*9+offset*7
	arm.rotation.y = atan2(-offset.z,offset.x)
	hook.visible = t>0 and t<1
	hook.scale.y = maxf(0.01,11-point.y-h)
	hook.global_position = point+Vector3.UP*(h+hook.scale.y/2)


func sail(t):
	ship.visible = t<1
	ship.position = BERTH+Vector3(165*t,0,-12*sin(t*PI))
	ship.rotation.y = PI*(1-smoothstep(0,0.06,t))
	ship.scale = Vector3.ONE*maxf(0.01,1-smoothstep(0.8,1,t))


func position_arrival(delta, previous):
	var mechanic = player.get_node("Mechanic")
	mechanic.visible = opening>=10
	if opening<EXIT_END or previous<EXIT_END:
		var step = smoothstep(10.2,11.25,opening)
		player.position = HOME+Vector3(1.48,0.05,lerpf(1.1,2.38,step))
		player.velocity = Vector3.ZERO
		mechanic.rotation.y = PI
		mechanic.walk(Vector3.BACK if step>0 and step<1 else Vector3.ZERO,delta)
	door.rotation.y = 1.65*(smoothstep(10,10.25,opening)-smoothstep(11.1,EXIT_END,opening))
	if opening>=10:
		var release = smoothstep(EXIT_END,EXIT_END+2.2,opening)
		var heading = crane.position.direction_to(Vector3(HOME.x,2,HOME.z))
		arm.rotation.y = atan2(-heading.z,heading.x)*(1.0-release)
		arm.position = Vector3.UP*9+Vector3.RIGHT.rotated(Vector3.UP,arm.rotation.y)*7
	elif opening<4:
		arm.rotation.y = 0
		arm.position = Vector3.UP*9+Vector3.RIGHT*7


func intro(delta):
	var previous = opening
	opening = minf(26,opening+delta)
	position_arrival(delta,previous)
	if shot and opening<EXIT_END:
		var focus = smoothstep(7.5,10,opening)
		pivot.position = Vector3(187,3,2).lerp(HOME+Vector3(1,1,1),focus)
		pivot.distance = lerpf(62,18,focus)
		pivot.arm.rotation_degrees.x = lerpf(-39,-26,focus)
	if opening<4:
		ship.scale = Vector3.ONE
		ship.show()
		ship.position = BERTH+Vector3(30*(1-smoothstep(0,4,opening)),0,0)
		ship.rotation.y = PI
		home.position = ship.position+Vector3(-1,0.66,0)
		hook.hide()
	elif opening<10:
		ship.scale = Vector3.ONE
		ship.rotation.y = PI
		ship.position = BERTH
		ship.show()
		lift(home,BERTH+Vector3(-1,0.66,0),HOME,(opening-4)/6,2.7)
	else:
		home.position = HOME
		hook.hide()
		sail((opening-10)/16)
		if shot and opening>=EXIT_END:
			reset_view()
			manager.hud.notify_player("Дом [E]   •   Заберите динамо и инструменты")
	if shot and (not pivot.top_level or pivot.panning or pivot.rotating):
		shot = false


func reset_view():
	shot = false
	pivot.top_level = false
	pivot.position = pivot.follow_offset
	pivot.rotation.y = deg_to_rad(21)
	pivot.arm.rotation_degrees.x = -52
	pivot.distance = 45


func detail():
	for node in parts.get_children():
		node.queue_free()
	body.scale = Vector3.ONE*(1+0.055*(manager.home_rank-1))
	if manager.home_rank>=2:
		for x in [-1.3,0.5]:
			S.box(parts,Vector3(x,2.87,0),Vector3(1.62,0.18,1.97),Color("205487")).rotation.x = 0.16
	if manager.home_rank==3:
		S.box(parts,Vector3(2,3.8,0),Vector3(0.1,2.6,0.1),DARK)
		S.taper(parts,Vector3(2,5,0),0.17,0.46,0.41,GOLD)


func _physics_process(delta):
	if opening<26:
		intro(delta)
	if upgrade>0:
		upgrade = maxf(0,upgrade-delta)
		body.scale.y = 1+0.055*(manager.home_rank-1)+0.085*absf(sin(upgrade*4))
		if upgrade==0:
			manager.home_rank += 1
			detail()
			manager.hud.notify_player("Вагончик улучшен")
