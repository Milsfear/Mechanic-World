extends MeshInstance3D

# A shared vertex-coloured mesh keeps the lattice to one draw per tower.
static var shared: ArrayMesh
const STEEL := Color("637b90")
const EDGE := Color("b9d1da")
const BRACE := Color("364d64")
const GOLD := Color("ffb735")
const GLASS := Color("42c6c6")
var surface := SurfaceTool.new()


func _init():
	if not shared:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		lattice()
		surface.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.68
		surface.set_material(mat)
		shared = surface.commit()
	mesh = shared


func bar(a:Vector3,b:Vector3,width:float,paint:Color):
	var axis := a.direction_to(b)
	var ref := Vector3.RIGHT if absf(axis.y)>0.9 else Vector3.UP
	var x := axis.cross(ref).normalized()*width*0.5
	var z := axis.cross(x)
	var corners := [x+z,z-x,-x-z,x-z]
	surface.set_color(paint.srgb_to_linear())
	for i in 4:
		var u:Vector3 = corners[i]
		var v:Vector3 = corners[(i+1)%4]
		for point in [a+u,b+u,b+v,a+u,b+v,a+v,a,a+u,a+v,b,b+v,b+u]:
			surface.add_vertex(point)


func lattice():
	var heights := [0.0,1.9,3.55,5.0,6.42,7.88,9.42]
	var widths := [1.13,0.86,0.62,0.46,0.36,0.28,0.11]
	for i in 4:
		var a := Vector3(1,0,1).rotated(Vector3.UP,i*PI/2)
		var b := a.rotated(Vector3.UP,PI/2)
		var foot := a*float(widths[0])
		bar(foot-Vector3.UP*0.28,foot+Vector3.UP*0.34,0.46,STEEL)
		bar(foot+Vector3.UP*0.34,foot+Vector3.UP*0.52,0.34,GOLD)
		for j in heights.size()-1:
			var p := Vector3.UP*float(heights[j])
			var q := Vector3.UP*float(heights[j+1])
			var lo := float(widths[j])
			var hi := float(widths[j+1])
			bar(p+a*lo,q+a*hi,0.145,EDGE)
			bar(q+a*hi,q+b*hi,0.12,STEEL)
			bar(p+a*lo,q+b*hi,0.075,BRACE)
			bar(p+b*lo,q+a*hi,0.075,BRACE)
	for j in 3:
		var y := 5.35+j*1.48
		var reach := 2.64-0.31*j
		bar(Vector3(-reach,y,0),Vector3(reach,y,0),0.17,STEEL)
		for side in [-1,1]:
			var tip := Vector3(side*reach,y,0)
			bar(tip,Vector3(0,y+0.98,0),0.11,EDGE)
			bar(tip,tip-Vector3.UP*0.92,0.065,BRACE)
			for k in 4:
				var disk := tip-Vector3.UP*(0.21+k*0.16)
				bar(disk,disk+Vector3.UP*0.09,0.29,GLASS)
			bar(tip-Vector3.UP*0.96,tip-Vector3.UP*0.78,0.18,GOLD)
	bar(Vector3.UP*9.3,Vector3.UP*9.6,0.29,GOLD)
