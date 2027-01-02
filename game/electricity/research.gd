extends RefCounted

const Art = preload("res://game/ui/menu_art.gd")
const Factory = preload("res://game/building/factory.gd")
const K = Factory.Kind
const MACHINES = [K.DRILL,K.SAW,K.ORE_KILN,K.CU_ORE_KILN,K.CRUSHER,K.COPPER_CRUSHER,K.KILN,K.COPPER_KILN]
const AUTOMATION = [K.BELT,K.CORNER,K.STORE,K.SILO,K.DEPOT]
const HEAVY = [K.MINE,K.COPPER_MINE,K.SMELTER,K.COPPER_FURNACE,K.PRESS,K.DRAWBENCH,K.WINDER,K.FRAME,K.MOTOR,K.SAND,K.GLASS,K.RUBBER,K.WHEEL,K.AUTO]
var industry := 0
var level := 0
var hydro := false
var t


const BRANCHES = [
	[[K.WATER],[K.GENERATOR],[K.SOLAR],[K.WIND],[K.COAL_POWER],[K.STATION]],
	[[K.CRUSHER,K.COPPER_CRUSHER],[K.KILN,K.COPPER_KILN],[K.SMELTER,K.COPPER_FURNACE]],
	[[K.DRILL],[K.SAW],[K.ORE_KILN,K.CU_ORE_KILN,K.CHARCOAL],[K.BELT,K.CORNER,K.STORE,K.SILO],[K.MINE,K.COPPER_MINE,K.PRESS],[K.DRAWBENCH],[K.WINDER],[K.FRAME,K.MOTOR,K.SAND,K.GLASS,K.RUBBER,K.WHEEL,K.AUTO,K.DEPOT]]
]
const NAMES = [
	["Водяное колесо","Генератор","Солнечные панели","Ветряки","Угольная станция","Электростанция"],
	["Дробилки","Малые электропечи","Крупные плавильни"],
	["Бур","Электропила","Рудные печи и угольный цех","Ленты и склады","Шахты и экспедиции","Волочение","Обмотка","Машиностроение"]]
const PRICES = [[10,20,30,40,45,50],[12,20,40],[4,4,4,24,50,30,40,60]]
var ranks = [0,0,0]
var active = -1
var remaining = 0.0
var branch_id = -1
var last_second = -1


func known(kind):
	if kind==K.DYNAMO:
		return t!=null and t.kit.owned and not t.sites().any(func(s): return s.type_id==K.DYNAMO)
	for i in BRANCHES.size():
		for j in BRANCHES[i].size():
			if kind in BRANCHES[i][j]:
				return j<ranks[i]
	return true


func hint(kind):
	for i in BRANCHES.size():
		for j in BRANCHES[i].size():
			if kind in BRANCHES[i][j]:
				return "Ноутбук → "+["Энергия","Переработка","Производство"][i]+" → "+NAMES[i][j]
	return "Ноутбук"


func branch(i):
	branch_id = i
	last_balance = t.inv.counts.credits
	t.page(["Энергия","Переработка","Производство"][i]+"   •   %d $" % t.inv.counts.credits)
	t.column.get_child(0).set_meta("research_page",true)
	if active>=0:
		t.note(progress_text(),18)
	for j in NAMES[i].size():
		var label = NAMES[i][j]
		if active==i and j==ranks[i]:
			label += "   •   В работе"
		elif j<ranks[i]:
			label += "   •   Изучено"
		elif j>ranks[i]:
			label += "   •   Сначала изучите предыдущий"
		else:
			label += "   •   %d $   •   %s" % [PRICES[i][j],"%d с" % ((210-t.home_rank*30)/(2 if t.by_home() else 1))]
		var choice = t.button(label,start.bind(i,j),active>=0 or j!=ranks[i] or t.inv.counts.credits<PRICES[i][j])
		if i==2 and j==ranks[i]:
			t.tutorial.guide("research",choice)
		Art.attach(choice,BRANCHES[i][j][0],60 if NAMES[i].size()>5 else 64)
	t.return_button(industry_menu.bind(parent_menu))


func start(i,j):
	if i<0 or i>=BRANCHES.size() or j<0:
		return
	if active>=0 or j!=ranks[i] or j>=NAMES[i].size() or not t.inv.pay({&"credits":PRICES[i][j]}):
		return
	active = i
	remaining = 180.0 - 30.0*(t.home_rank-1)
	branch(i)


func progress_text():
	var home = t.by_home()
	var seconds = ceili(remaining/(2.0 if home else 1.0))
	return "%s   •   %d с%s" % [NAMES[active][ranks[active]],seconds,"   •   У дома навык изучается вдвое быстрее" if home else ""]


var last_balance = -1
func tick(delta):
	if last_balance!=t.inv.counts.credits:
		last_balance = t.inv.counts.credits
		if branch_id>=0 and t.shade.visible and t.column.get_child_count()>0 and t.column.get_child(0).has_meta("research_page"):
			branch(branch_id)
	if active<0:
		return
	remaining = maxf(0,remaining-delta*(2.0 if t.by_home() else 1.0))
	if remaining==0:
		var name = NAMES[active][ranks[active]]
		ranks[active] += 1
		active = -1
		sync()
		t.hud.notify_player("Изучено   •   "+name)
		t.hud.sound.cue(&"upgrade")
	var seconds = ceili(remaining/(2.0 if t.by_home() else 1.0))
	if last_second!=seconds:
		last_second = seconds
		if branch_id>=0 and t.shade.visible and t.column.get_child_count()>0 and t.column.get_child(0).has_meta("research_page"):
			if active<0:
				branch(branch_id)
			else:
				t.column.get_child(1).text = progress_text()


func sync():
	hydro = ranks[0]>0
	level = clampi(ranks[0]-1,0,4)
	industry = mini(3,maxi(0,ranks[2]-2))
	t.builder.learned = maxi(0,ranks[2]-5)
	t.builder.level = maxi(t.builder.level,t.builder.learned)
	t.hud.update_unlocks(Factory.CATALOG,t.builder.learned)
	if t.hud.menu.visible:
		t.hud.menu.page.queue_redraw()


func snapshot():
	return {"split":true,"ranks":ranks.duplicate(),"active":active,"remaining":remaining}


func valid(data):
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if not data.get("ranks") is Array or data.ranks.size()!=3 or not data.get("active") is int or data.active not in [-1,0,1,2]:
		return false
	for i in 3:
		if not data.ranks[i] is int or data.ranks[i]<0 or data.ranks[i]>NAMES[i].size():
			return false
	return data.get("remaining") is float and is_finite(data.remaining) and data.remaining>=0 and data.remaining<=180 and (data.active==-1 if data.remaining==0 else data.active>=0 and data.ranks[data.active]<NAMES[data.active].size())


func restore(data):
	# A legacy plant can depend on an entire branch of prerequisites.
	var energy_rank = [0,2,3,4,5][level] if level else int(hydro)
	var processing_rank = [0,2,2,3][industry]
	var production_rank = 3+t.builder.learned if t.builder.learned else industry
	ranks = data.get("ranks",[energy_rank,processing_rank,production_rank]).duplicate()
	if not data.get("split",false):
		if ranks[2]>0:
			ranks[2]+=2
		if ranks[0]>=5:
			ranks[0]+=1
	active = data.get("active",-1)
	remaining = data.get("remaining",0.0)
	sync()


var parent_menu := Callable()


func industry_menu(parent=Callable()):
	parent_menu = parent if parent.is_valid() else t.workbench
	t.page("Ноутбук")
	t.return_button(parent_menu)
	if active>=0:
		t.note("Изучается   •   "+NAMES[active][ranks[active]],18)
	else:
		t.note("%d с на навык   •   У дома учёба вдвое быстрее" % (210-t.home_rank*30),15)
	for i in 3:
		var option = t.button(["Энергия","Переработка","Производство"][i],branch.bind(i))
		if i==2:
			t.tutorial.guide("research",option)
		Art.attach(option,[&"energy",&"process",&"actuator"][i],48)


func menu():
	branch(0)
