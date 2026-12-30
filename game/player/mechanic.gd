extends Node3D

const Shapes = preload("res://game/world/shapes.gd")
const NAVY := Color("223852")
const GOLD := Color("ffae21")
var limbs: Array[Node3D] = []
var knees: Array[Node3D] = []
var backpack := Node3D.new()
var hammer := Node3D.new()
var axe := Node3D.new()
var pick := Node3D.new()
var saw := Node3D.new()
var breaker := Node3D.new()
var phase := 0.0


func _ready() -> void:
	Shapes.box(self,Vector3(0,1.03,0),Vector3(0.61,0.7,0.39),NAVY)
	Shapes.box(self,Vector3(0,0.85,0),Vector3(0.66,0.11,0.44),Color("673c2e"))
	Shapes.box(self,Vector3(0,1.58,0),Vector3(0.52,0.48,0.49),Color("cf8656"))
	Shapes.box(self,Vector3(0,1.62,0.15),Vector3(0.55,0.33,0.24),Color("502d25"))
	Shapes.box(self,Vector3(0,1.61,-0.23),Vector3(0.54,0.16,0.11),NAVY)
	Shapes.taper(self,Vector3(0,1.86,0),0.39,0.27,0.28,GOLD)
	Shapes.taper(self,Vector3(0,1.76,-0.04),0.43,0.43,0.065,GOLD)
	Shapes.box(self,Vector3(0,1.93,0),Vector3(0.09,0.2,0.57),GOLD)
	add_child(backpack)
	backpack.hide()
	Shapes.box(backpack,Vector3(0,1.04,0.31),Vector3(0.61,0.67,0.3),Color("b75622"))
	Shapes.box(backpack,Vector3(0,1.23,0.47),Vector3(0.62,0.21,0.08),GOLD)
	Shapes.box(backpack,Vector3(0,1.12,0.52),Vector3(0.12,0.14,0.03),NAVY)
	for side in [-1,1]:
		var arm := pivot(Vector3(side*0.41,1.31,0))
		Shapes.box(arm,Vector3(0,-0.21,0),Vector3(0.22,0.52,0.3),GOLD)
		Shapes.box(arm,Vector3(0,-0.54,0),Vector3(0.23,0.2,0.31),NAVY)
		var leg := pivot(Vector3(side*0.16,0.74,0))
		Shapes.box(leg,Vector3(0,-0.16,0),Vector3(0.26,0.37,0.32),Color("365472"))
		var knee := Node3D.new()
		leg.add_child(knee)
		knee.position.y = -0.32
		knees.append(knee)
		Shapes.box(knee,Vector3(0,-0.13,0),Vector3(0.25,0.32,0.31),Color("365472"))
		Shapes.box(knee,Vector3(0,-0.30,-0.05),Vector3(0.28,0.24,0.45),Color("382d30"))

	for tool in [axe,pick,hammer]:
		limbs[2].add_child(tool)
		tool.position = Vector3(0,-0.56,0)
		tool.hide()
		Shapes.box(tool,Vector3(0,0,-0.36),Vector3(0.09,0.09,1.04),Color("985635"))
	Shapes.box(hammer,Vector3(0,0,-0.81),Vector3(0.23,0.44,0.2),Color("798d9e"))
	Shapes.box(axe,Vector3(0,-0.09,-0.82),Vector3(0.15,0.42,0.23),Color("bccdd5"))
	Shapes.box(axe,Vector3(0,-0.29,-0.82),Vector3(0.1,0.08,0.34),Color.WHITE)
	Shapes.box(pick,Vector3(0,0,-0.84),Vector3(0.13,0.68,0.13),Color("758795"))
	for sign_y in [-1,1]:
		Shapes.box(pick,Vector3(0,0.42*sign_y,-0.78),Vector3(0.08,0.24,0.1),Color("cbe4ef")).rotation.x = sign_y*0.53


	for tool in [saw,breaker]:
		limbs[2].add_child(tool)
		tool.position = Vector3(0,-0.56,0)
		tool.hide()
		Shapes.box(tool,Vector3.ZERO,Vector3(0.32,0.3,0.47),GOLD)
		Shapes.box(tool,Vector3(0,0.17,0),Vector3(0.16,0.09,0.31),NAVY)
	Shapes.box(saw,Vector3(0,0,-0.59),Vector3(0.07,0.19,0.84),NAVY)
	Shapes.box(saw,Vector3(0,0,-0.59),Vector3(0.08,0.13,0.76),Color("cadbe2"))
	Shapes.taper(breaker,Vector3(0,-0.31,0),0.11,0.13,0.4,NAVY)
	Shapes.taper(breaker,Vector3(0,-0.65,0),0.01,0.07,0.37,Color("cadbe2"))


func work(kind, tools, progress, direction, electric=false):
	saw.visible = electric and kind==&"wood"
	breaker.visible = electric and not saw.visible
	tools = tools and not electric
	hammer.visible = kind==&"hammer"
	axe.visible = tools and kind==&"wood"
	pick.visible = tools and kind in [&"stone",&"ore",&"copper_ore"]
	if direction.length()>0.05:
		rotation.y = atan2(-direction.x,-direction.z)
	if electric:
		limbs[2].rotation.x = 0.25+0.06*sin(progress*85)
		limbs[0].rotation.x = 0.65
		rotation.x = -0.22
		return
	var swing := sin(progress*PI*2)
	limbs[2].rotation.x = 0.3+swing*0.95
	limbs[0].rotation.x = 0.0
	rotation.x = 0.0
	position.y = 0.0


func pivot(at: Vector3) -> Node3D:
	var joint := Node3D.new()
	add_child(joint)
	joint.position = at
	limbs.append(joint)
	return joint


func walk(direction: Vector3, delta: float, lift:=0.0, rise:=0.0) -> void:
	var moving := direction.length() > 0.01
	if moving:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x,-direction.z), 1-exp(-16*delta))
		phase += delta*(10.0 if lift>0.01 else 12.0)
	var swing := sin(phase)*0.63 if moving else 0.0
	for i in limbs.size():
		var angle := swing if i == 0 or i == 3 else -swing
		limbs[i].rotation.x = lerpf(limbs[i].rotation.x,angle,1-exp(-24*delta))
	var climb := smoothstep(0,0.6,lift)
	var step := clampf(absf(rise)/3.0,0,1)
	var blend := 1-exp(-22*delta)
	for i in 2:
		var side := 2*i-1
		var arm := limbs[2*i]
		var leg := limbs[2*i+1]
		var lead := maxf(0,side*sin(phase)) if moving else 0.0
		var bend := lead*(0.78*climb+0.55*step)
		knees[i].rotation.x = lerpf(knees[i].rotation.x,-bend,blend)
		leg.rotation.x = lerpf(leg.rotation.x,lead*1.32,blend*maxf(climb,step))
		arm.rotation.z = side*(0.7*climb+0.36*step)
	rotation.x = lerpf(rotation.x,-0.18*clampf(rise/3.0,-1,1),blend)
	position.y = lift + absf(swing)*0.1
