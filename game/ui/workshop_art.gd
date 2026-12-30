extends Control

const MONEY = Color("99ef98")
const HEADING = Color("ffda84")
const BODY = Color("c2dfe9")
const TEXT = Color("eff8fa")


static func format_money(value):
	var pattern := RegEx.new()
	pattern.compile(r"([+]?[0-9]+(?:[.,][0-9]+)? \$)")
	return pattern.sub(value,"[color=#%s]$1[/color]" % MONEY.to_html(false),true)


static func window(margin=22):
	var frame = surface("0d1d22fc","355661",18)
	frame.shadow_size = 18
	frame.shadow_color = Color("00000055")
	frame.set_content_margin_all(margin)
	return frame


const GOLD = Color("ffcb58")
const INK = Color("102126")
const LIME = Color("ace36b")
var stall := false
var caption := ""
var sub := ""
var balance := ""


func _init():
	custom_minimum_size = Vector2(560,126)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func surface(fill,edge,radius):
	var s = StyleBoxFlat.new()
	s.bg_color = Color(fill)
	s.border_color = Color(edge)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s


static func decorate(b,primary):
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var look = surface("192f36","2a4650",12)
		if primary:
			look = surface("ace36b","b4e979",12)
		if state=="hover":
			look = surface("c3ef89","d0f699",12) if primary else surface("244448","599998",12)
		elif state in ["pressed","hover_pressed"]:
			look = surface("84cd58","ace36b",12) if primary else surface("193e40","ace36b",12)
		elif state=="disabled":
			look = surface("13252b","1a3037",12)
		b.add_theme_stylebox_override(state,look)
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,INK if primary else TEXT)
	b.add_theme_color_override("font_disabled_color",Color("acc6cd"))
	b.add_theme_font_size_override("font_size",16)
	b.custom_minimum_size.y = 42


static func machine(canvas,at,scale_factor):
	canvas.draw_set_transform(at,0,Vector2.ONE*scale_factor)
	canvas.draw_colored_polygon([Vector2(-54,24),Vector2(-26,6),Vector2(56,6),Vector2(28,24)],Color("88b7b9"))
	canvas.draw_rect(Rect2(-54,24,82,8),Color("375364"))
	canvas.draw_colored_polygon([Vector2(28,24),Vector2(56,6),Vector2(56,14),Vector2(28,32)],Color("233945"))
	canvas.draw_rect(Rect2(-33,-17,64,39),Color("ec9825"))
	canvas.draw_colored_polygon([Vector2(-33,-17),Vector2(-13,-30),Vector2(49,-30),Vector2(31,-17)],Color("ffd573"))
	canvas.draw_colored_polygon([Vector2(31,-17),Vector2(49,-30),Vector2(49,9),Vector2(31,22)],Color("ad6028"))
	for i in 4:
		canvas.draw_line(Vector2(35+i*3,-14-i*2),Vector2(35+i*3,9-i*2),INK,1.7)
	for i in 2:
		canvas.draw_rect(Rect2(-12+i*16,-36,8,11),Color("394e59"))
		canvas.draw_circle(Vector2(-8+i*16,-36),4,Color("f27845") if i else Color("65dfce"))
	var hub = Vector2(-4,1)
	canvas.draw_circle(hub,26,INK)
	canvas.draw_circle(hub,22,Color("90afb8"))
	canvas.draw_circle(hub,17,INK)
	for i in 6:
		canvas.draw_line(hub,hub+Vector2.from_angle(i*TAU/6)*19,Color("7594a1"),4,true)
	canvas.draw_circle(hub,8,GOLD)
	canvas.draw_line(hub,hub+Vector2(-14,-10),GOLD,5,true)
	canvas.draw_circle(hub+Vector2(-14,-10),5,Color("f25f37"))
	canvas.draw_set_transform(Vector2.ZERO)


func _draw():
	draw_style_box(surface("11292f","2b5056",16),Rect2(Vector2.ZERO,size))
	draw_circle(Vector2(83,63),53,Color("1c393d"))
	if stall:
		draw_rect(Rect2(41,49,84,47),Color("508a9b"))
		draw_rect(Rect2(49,58,68,31),INK)
		for i in 3:
			draw_rect(Rect2(56+i*18,72-i%2*8,15,16+i%2*8),[GOLD,LIME,Color("78c9db")][i])
		draw_rect(Rect2(36,87,94,9),Color("d49651"))
		for i in 7:
			var x = 34+i*14
			var c = Color("fc7450") if i%2==0 else Color("fff0cb")
			draw_colored_polygon([Vector2(x,55),Vector2(48+i*14,55),Vector2(58+i*11,33),Vector2(47+i*11,33)],c)
			draw_circle(Vector2(x+7,55),7,c.darkened(0.13))
	else:
		draw_rect(Rect2(48,50,68,48),Color("eab565"))
		draw_rect(Rect2(95,50,21,48),Color("b77745"))
		draw_rect(Rect2(59,64,23,34),INK)
		draw_circle(Vector2(76,82),2,GOLD)
		draw_rect(Rect2(90,64,19,17),INK)
		draw_rect(Rect2(93,67,13,11),Color("63ded0"))
		draw_rect(Rect2(98,31,11,21),Color("ac6742"))
		draw_colored_polygon([Vector2(37,56),Vector2(82,22),Vector2(128,56)],Color("469da9"))
		draw_polyline([Vector2(37,56),Vector2(82,22),Vector2(128,56)],Color("85e1d3"),5,true)
		draw_circle(Vector2(82,43),6,GOLD)
		draw_rect(Rect2(42,96,79,6),Color("78949b"))
		for i in 3:
			draw_circle(Vector2(107+i*4,25-i*7),3+i,Color("abcdd3"))
	var font = get_theme_default_font()
	draw_string(font,Vector2(157,38),sub.to_upper(),0,-1,14,GOLD)
	draw_string(font,Vector2(155,76),caption,0,-1,30,Color("f5fcff"))
	if not stall:
		return
	draw_string(font,Vector2(157,102),"Заказы и продажа",0,-1,16,Color("abd0d9"))
	draw_style_box(surface("0b1c20","345150",20),Rect2(size.x-136,42,119,42))
	draw_string(font,Vector2(size.x-136,69),balance,HORIZONTAL_ALIGNMENT_CENTER,119,19,MONEY)
