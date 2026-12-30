extends Panel

const Factory = preload("res://game/building/factory.gd")
const K = Factory.Kind
const P = preload("res://game/production/processor.gd")
const TITLES = ["Автомобиль","Грузовик","Вертолёт","Корабль"]
const GOLD = Color("ffda84")
const BLUE = Color("82d9fa")
const COPPER = Color("ffad75")
const GREEN = Color("89ebbc")
const POS = {
	K.MINE:Vector2(24,240), K.SMELTER:Vector2(244,240), K.PRESS:Vector2(464,240),
	K.FRAME:Vector2(684,146), K.MOTOR:Vector2(684,240), K.AUTO:Vector2(904,240),
	K.COPPER_MINE:Vector2(24,334), K.COPPER_FURNACE:Vector2(244,334),
	K.DRAWBENCH:Vector2(464,334), K.WINDER:Vector2(684,334)
}
var host
var target := 1
var recipes := {}
var producer := {}
var counts := {}
var tabs := []
var cards := {}
var summary: Label
var details: Label
var final_step: Label
var arrows := []


func box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style


func label_at(x,y,w,h,px,color) -> Label:
	var l := Label.new()
	add_child(l)
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	return l


func action(text,x,y,w,h,callback) -> Button:
	var b := Button.new()
	add_child(b)
	host.hud.style_button(b)
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.text = text
	b.pressed.connect(host.hud.sound.cue.bind(&"click"))
	b.pressed.connect(callback)
	return b


func setup(transport):
	host = transport
	hide()
	set_anchors_preset(PRESET_CENTER)
	size = Vector2(1112,648)
	position = (get_viewport_rect().size-size)*0.5
	add_theme_stylebox_override("panel",preload("res://game/ui/workshop_art.gd").window(0))
	label_at(24,10,660,44,25,GOLD).text = "Справочник производства"
	var back = action("Закрыть   [Esc]",914,14,174,38,host.close)
	back.shortcut = Shortcut.new()
	for code in [KEY_ESCAPE,KEY_F1]:
		var key := InputEventKey.new()
		key.keycode = code
		var events = back.shortcut.events
		events.append(key)
		back.shortcut.events = events
	for i in TITLES.size():
		var tab = action(TITLES[i],24+269*i,64,257,40,select.bind(i))
		tab.toggle_mode = true
		tabs.append(tab)
	summary = label_at(25,107,1062,33,16,BLUE)
	for kind in POS:
		var recipe = Factory.production_recipe(kind)
		recipes[kind] = recipe
		producer[recipe.output] = kind
		var at = POS[kind]
		var b = action("",at.x,at.y,184,68,inspect.bind(kind))
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size",15)
		cards[kind] = b
	details = label_at(40,422,1030,94,16,Color("e2f3ff"))
	final_step = label_at(24,521,1064,60,16,GOLD)
	
	action("Транспорт и маршруты",816,588,272,40,host.garage)
	label_at(202,588,600,40,15,BLUE).text = "B  →  Конвейер  →  источник  →  получатель     •     G  →  провод"


func need(item,quantity):
	var kind = producer[item]
	counts[kind] = counts.get(kind,0)+quantity
	var recipe = recipes[kind].recipe
	for ingredient in recipe:
		need(ingredient,quantity*recipe[ingredient])


func select(index):
	target = index
	counts.clear()
	arrows.clear()
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i==index)
	for b in cards.values():
		b.hide()
	if index==3:
		ship()
		queue_redraw()
		return
	var parts = [[&"car"],host.ASSEMBLY[0],host.ASSEMBLY[2]][index]
	for item in parts:
		need(item,1)
	var power := 0
	for kind in counts:
		var spec = Factory.CATALOG[kind]
		var card = cards[kind]
		var item = recipes[kind].output
		power -= spec.kw
		card.text = "%s\n%s ×%d" % [spec.title,P.ITEMS[item],counts[kind]]
		card.add_theme_color_override("font_color",tint(kind))
		card.show()
		for ingredient in recipes[kind].recipe:
			arrows.append([producer[ingredient],kind])
	summary.text = "На 1 шт.   •   Уровень I     |     Железная руда ×%d     Медная руда ×%d     |     %d кВт     •     Ленты ×%d" % [counts[K.MINE],counts[K.COPPER_MINE],power+arrows.size(),arrows.size()]
	if index==0:
		final_step.text = "Автозавод собирает автомобиль автоматически за 10 с. Подайте шасси и мотор по двум лентам."
	else:
		var names := PackedStringArray()
		for item in parts:
			names.append("%s  %d/1" % [P.ITEMS[item],host.amount(item)])
		final_step.text = "Для сборки   •   " + "     +     ".join(names) + "\nДоставьте их на главный остров. В меню «Транспорт и маршруты» нажмите «Собрать %s»." % TITLES[index].to_lower()
	inspect(K.MOTOR if index==2 else K.SMELTER)
	queue_redraw()


func inspect(kind):
	for k in cards:
		cards[k].set_pressed_no_signal(k==kind)
	var spec = Factory.CATALOG[kind]
	var p = recipes[kind]
	var needs = p.input_label() if p.recipe else "жила нужной руды"
	var outputs := PackedStringArray()
	for pair in arrows:
		if pair[0]==kind:
			outputs.append(Factory.CATALOG[pair[1]].title)
	var route := "Ленты на выходе   →   " + "    /    ".join(outputs) if outputs else "Готовая продукция остаётся на выходе."
	var unlock = spec.get("unlock",0)
	if host.energy.industry<3:
		route += "     •     Ноутбук → Производство → Шахты"
	elif host.builder.learned<unlock:
		route += "     •     Ноутбук → " + ["","Волочение","Обмотка","Машиностроение"][unlock]
	details.text = "%s   •   %d кВт   •   %s\nЗа цикл   %s   →   %s ×1   •   %.0f с\n%s" % [spec.title,-spec.kw,host.inv.recipe_text(spec.cost),needs,P.ITEMS[p.output],p.seconds,route]


func ship():
	var cost = Factory.CATALOG[K.PORT].cost
	summary.text = "Корабль перевозит товары между портами. Для сборки конвейеры не нужны."
	details.text = "Порт у пирса   •   %s\nКорабль   •   %d дерева и %d камня   •   Нужен один готовый порт\nДля рейса откройте другой остров и постройте там второй порт." % [host.inv.recipe_text(cost),host.SHIP_COST.wood,host.SHIP_COST.stone]
	final_step.text = "«Транспорт и маршруты»  →  «Построить корабль»  →  «Маршрут между портами»"


func tint(kind) -> Color:
	if kind in [K.MOTOR,K.AUTO,K.FRAME]:
		return GREEN
	return COPPER if POS[kind].y==334 else BLUE


func arrow(points: PackedVector2Array, color: Color):
	draw_polyline(points,color,2.4,true)
	var end = points[-1]
	var d = points[-2].direction_to(end)
	var n = d.orthogonal()*5
	draw_colored_polygon([end,end-d*9+n,end-d*9-n],color)


func _draw():
	draw_style_box(box(Color("192f36"),10),Rect2(24,419,1064,99))
	if target==3:
		var steps = ["1   Постройте порт","2   Соберите корабль","3   Назначьте рейс"]
		for i in 3:
			var at := Vector2(24+370*i,228)
			draw_style_box(box(Color("244448"),12),Rect2(at,Vector2(324,86)))
			draw_string(get_theme_default_font(),at+Vector2(0,51),steps[i],HORIZONTAL_ALIGNMENT_CENTER,324,20,GREEN)
			if i<2:
				arrow([at+Vector2(327,43),at+Vector2(366,43)],BLUE)
		return
	draw_string(get_theme_default_font(),Vector2(26,174),"Стрелка — отдельная лента. Нажмите на здание, чтобы увидеть рецепт.",0,-1,16,Color("c2dfe9"))
	for pair in arrows:
		var a = POS[pair[0]]
		var b = POS[pair[1]]
		var start = a+Vector2(186,34)
		var end = b+Vector2(-3,34)
		var color = tint(pair[0])
		if a.x==b.x:
			arrow([a+Vector2(92,-2),b+Vector2(92,70)],color)
		elif a.y==b.y:
			arrow([start,end],color)
		elif pair[1]==K.FRAME:
			arrow([start,start+Vector2(16,0),Vector2(start.x+16,end.y),end],color)
		else:
			arrow([start,start+Vector2(16,0),Vector2(start.x+16,end.y-12),end-Vector2(0,12)],color)
