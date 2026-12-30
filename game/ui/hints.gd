extends Control

const YELLOW := Color("ffd14c")
const DARK := Color("112536")
const WHITE := Color("f5fafc")
const ROWS := [["WASD","Движение"],["right","Обзор"],["middle","Сдвиг камеры"],["wheel","Масштаб"],["Пробел","К игроку"],["left","Выбор / стройка"],["E","Действие"],["B","Постройки"],["R","Поворот"],["U","Улучшить"],["Del","Снести"],["F","Станция"],["G","Провода"],["H","Груз"],["F1","Справочник"],["I","Скрыть"]]


func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_BOTTOM_RIGHT)
	position = get_viewport_rect().size - Vector2(411,291)
	size = Vector2(394,274)


func rounded(rect: Rect2, color: Color, radius: int):
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box,rect)


func _draw():
	rounded(Rect2(Vector2.ZERO,size),Color("0a22381a"),14)
	for i in ROWS.size():
		var key: String = ROWS[i][0]
		var p := Vector2(12+207*int(i/9.0),10+28*(i%9))
		var font := get_theme_default_font()
		if key in ["right","left","middle","wheel"]:
			var q := p+Vector2(29,0)
			rounded(Rect2(q,Vector2(16,23)),WHITE,7)
			rounded(Rect2(q+Vector2(1,1),Vector2(14,21)),DARK,6)
			if key in ["left","right"]:
				rounded(Rect2(q+Vector2(1 if key=="left" else 8,1),Vector2(7,10)),YELLOW,3)
			draw_line(q+Vector2(8,0),q+Vector2(8,11),WHITE)
			draw_line(q+Vector2(0,11),q+Vector2(16,11),WHITE)
			rounded(Rect2(q+Vector2(6,3),Vector2(4,7)),YELLOW if key in ["middle","wheel"] else WHITE,2)
			if key=="wheel":
				draw_string(font,q+Vector2(19,17),"↕",0,-1,16,YELLOW)
		else:
			var n := 4 if key=="WASD" else 1
			var w := 17 if n==4 else (60 if key.length()>3 else 32)
			for j in n:
				var q := p+Vector2(37-(w+2)*n*0.5+(w+2)*j,0)
				rounded(Rect2(q,Vector2(w,23)),Color("7893a4"),4)
				rounded(Rect2(q,Vector2(w,20)),WHITE,4)
				draw_string(font,q+Vector2(0,15),key[j] if n==4 else key,HORIZONTAL_ALIGNMENT_CENTER,w,12,DARK)
		draw_string_outline(font,p+Vector2(78,17),ROWS[i][1],0,-1,14,5,DARK)
		draw_string(font,p+Vector2(78,17),ROWS[i][1],0,-1,14,WHITE)
