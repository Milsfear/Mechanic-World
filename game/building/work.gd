extends Node3D

const S = preload("res://game/world/shapes.gd")
var target
var pieces := []
var loads := []
var beam: MeshInstance3D
var label := Label3D.new()
var style := 0
var height := 1.0


func setup(site):
	target = site
	add_to_group("active_jobs")
	var belt = site.is_in_group("belts")
	var span: Vector3 = site.shape.size if belt else site.footprint.size
	height = span.y
	style = 1 if belt else site.type_id%3
	for part in site.get_children():
		if part is MeshInstance3D or (not belt and part==site.rotor):
			pieces.append([part,part.position,part.scale])
	pieces.sort_custom(func(a,b): return a[1].y<b[1].y)
	var width = minf(2.0,span.x*0.78)
	for j in 5:
		var crate = S.box(self,Vector3(0,0.22+j*0.24,0),Vector3(width,0.22,minf(1.2,span.z)),Color("b76e39") if j%2 else Color("fcb851"))
		loads.append(crate)
	for side in [-1,1]:
		for z in [-1,1]:
			S.box(self,Vector3(side*span.x/2,height/2,z*span.z/2),Vector3(0.1,height,0.1),Color("ffc457"))
		for j in 3:
			S.box(self,Vector3(side*span.x/2,height*(j+1)/3,0),Vector3(0.1,0.08,span.z),Color("7d99a5"))
	beam = S.box(self,Vector3.ZERO,Vector3(span.x,0.1,0.18),Color("62ffca"))
	beam.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(label)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = height+1.5
	label.font_size = 34
	label.outline_size = 9
	label.pixel_size = 0.015
	update_job(0.0)


func update_job(delta):
	var state: Dictionary = target.work
	state.left = maxf(0,state.left-delta)
	var f: float = 1.0-state.left/state.duration
	var upgrade: bool = state.upgrade
	label.text = ("Улучшение" if upgrade else "Стройка")+"  %d%%" % int(f*100)
	for i in loads.size():
		loads[i].visible = f < (5-i)*0.16
	beam.position.y = f*height
	beam.position.z = sin(f*TAU*3)
	for i in pieces.size():
		var part = pieces[i]
		var progress := smoothstep(0,0.32,f-0.65*i/pieces.size())
		if upgrade:
			part[0].scale = part[2]*(1+0.025*sin(PI*f))
		else:
			part[0].visible = progress>0
			match style:
				0: part[0].scale = part[2]*maxf(0.001,progress)
				1: part[0].position = part[1]+Vector3.UP*(1-progress)*2
				2: part[0].position = part[1]+Vector3.RIGHT*(1-progress)*(-2 if i%2 else 2)
	if state.left<=0:
		if upgrade:
			target.set_tier(target.tier+1)
		target.work = {}
		get_tree().current_scene.get_node("Grid").rebuild()
		queue_free()


func _physics_process(delta):
	if target.work:
		update_job(delta)
