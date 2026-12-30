extends Control

var kind: String
const INK := Color("142a3d")
const GOLD := Color("ffcb51")


func _init(symbol, at):
	kind = symbol
	position = at
	mouse_filter = MOUSE_FILTER_IGNORE


func stroke(a,b,c,width):
	draw_line(a,b,INK,width+4,true)
	draw_line(a,b,c,width,true)


func _draw():
	var o := Vector2.ZERO
	match kind:
		"wood":
			stroke(Vector2(0,4),Vector2(0,16),Color("d78b49"),6)
			for y in [6,-2]:
				var tri := PackedVector2Array([Vector2(-13,y+4),Vector2(0,y-14),Vector2(13,y+4),Vector2(-13,y+4)])
				draw_colored_polygon(tri,Color("65e49a"))
				draw_polyline(tri,INK,2,true)
		"stone":
			for p in [Vector2(-5,0),Vector2(7,6)]:
				draw_circle(p,11,INK)
				draw_circle(p,9,Color("b1c9df"))
				draw_circle(p-Vector2(3,3),4,Color.WHITE)
		"fiber":
			for i in [-1,0,1]:
				stroke(Vector2(i*3,14),Vector2(i*12,-10-5*(1-absi(i))),Color("9fd562"),4)
			stroke(Vector2(-6,6),Vector2(6,6),GOLD,3)
		"ore","copper_ore","coal":
			var tint = {"ore":Color("bd8371"),"copper_ore":Color("ee914e"),"coal":Color("485863")}[kind]
			for p in [Vector2(-6,3),Vector2(5,-5),Vector2(6,7)]:
				draw_circle(p,10,INK)
				draw_circle(p,8,tint)
				draw_circle(p-Vector2(3,3),3,tint.lightened(0.35))
		"grid":
			for side in [-1,1]:
				stroke(Vector2(0,-16),Vector2(side*10,15),GOLD,3)
				stroke(Vector2(side*8,9),Vector2(-side*4,-3),GOLD,2)
			for y in [-9,-3]:
				stroke(Vector2(-12,y),Vector2(12,y),GOLD,2)
		"settings":
			for i in 4:
				var v := Vector2.RIGHT.rotated(i*PI/4)*16
				stroke(v,-v,Color.WHITE,6)
			draw_circle(o,12,Color.WHITE)
			draw_circle(o,6,INK)
		"tools":
			stroke(Vector2(-12,13),Vector2(10,-10),Color.WHITE,5)
			draw_arc(Vector2(10,-10),6,-0.3,4.7,18,INK,9,true)
			draw_arc(Vector2(10,-10),6,-0.3,4.7,18,Color.WHITE,5,true)
			stroke(Vector2(12,13),Vector2(-10,-9),GOLD,5)
			stroke(Vector2(-16,-3),Vector2(-4,-15),GOLD,8)

		_:
			draw_rect(Rect2(-14,-12,28,25),INK)
			draw_rect(Rect2(-12,-10,24,21),Color("bf793e"))
			stroke(Vector2(-10,9),Vector2(10,-8),Color("efbb77"),3)
