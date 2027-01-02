extends StaticBody3D

const Shapes = preload("res://game/world/shapes.gd")
const Processor = preload("res://game/production/processor.gd")
const Vehicle = preload("res://game/production/vehicle.gd")
enum Kind { STATION, MINE, SMELTER, STORE, POLE, PRESS, BELT,
	COPPER_MINE, COPPER_FURNACE, DRAWBENCH, WINDER, SILO, DEPOT, CORNER, FRAME, MOTOR, AUTO, PORT, GENERATOR, SOLAR, WIND, WATER, DRILL, SAW, CRUSHER, COPPER_CRUSHER, KILN, COPPER_KILN, DYNAMO, ORE_KILN, CU_ORE_KILN, CHARCOAL, COAL_POWER, SAND, GLASS, RUBBER, WHEEL }
const CATALOG := [
	{"title":"Электростанция", "kw":100, "size":Vector3(6,5,4), "cost":{&"credits":40, &"mount":1, &"turbine":1, &"circuit":1, &"radiator":1}},
	{"title":"Железная шахта", "kw":-40, "size":Vector3(5,5,4), "cost":{&"credits":28, &"mount":1, &"bit":1, &"actuator":1, &"reducer":1}},
	{"title":"Плавильня", "kw":-60, "size":Vector3(4,4,4), "cost":{&"credits":30, &"mount":1, &"lining":1, &"circuit":1, &"crucible":1}},
	{"title":"Склад", "kw":0, "size":Vector3(6,3.8,4), "cost":{&"credits":12, &"mount":1, &"fasteners":2}},
	{"title":"Электростолб", "kw":0, "size":Vector3(1,5,1), "cost":{&"credits":4, &"fasteners":2, &"winding":1}},
	{"title":"Станок", "kw":-30, "size":Vector3(4,4,4), "cost":{&"credits":22, &"mount":1, &"axle":1, &"actuator":1, &"coupler":1}},
	{"title":"Конвейер", "kw":-1, "cost":{&"credits":2, &"roller":1, &"strip":1}},
	{"title":"Медная шахта", "kw":-40, "size":Vector3(5,5,4), "cost":{&"credits":30, &"mount":1, &"bit":1, &"actuator":1, &"reducer":1}},
	{"title":"Медная печь", "kw":-60, "size":Vector3(4,4,4), "cost":{&"credits":32, &"mount":1, &"lining":1, &"circuit":1, &"crucible":1}},
	{"title":"Волочильный стан", "kw":-25, "size":Vector3(4,4,4), "cost":{&"credits":24, &"axle":1, &"roller":1, &"actuator":1, &"coupler":1}, "unlock":1},
	{"title":"Намотчик", "kw":-35, "size":Vector3(4,4,4), "cost":{&"credits":26, &"winding":1, &"actuator":1, &"circuit":1}, "unlock":2},
	{"title":"Рудный бункер", "kw":0, "size":Vector3(4,5,4), "cost":{&"credits":14, &"mount":1, &"fasteners":2}},
	{"title":"Большой склад", "kw":0, "size":Vector3(8,5,4), "cost":{&"credits":32, &"mount":1, &"fasteners":2, &"hydraulic":1}, "unlock":3},
	{"title":"Поворот ленты", "kw":0, "size":Vector3(1.6,1,1.6), "cost":{&"credits":2, &"roller":1, &"fasteners":2}},
	{"title":"Цех шасси", "kw":-45, "size":Vector3(5,4,4), "cost":{&"credits":44, &"mount":1, &"hydraulic":1, &"axle":1, &"servo":1}, "unlock":3},
	{"title":"Моторный цех", "kw":-55, "size":Vector3(5,4,4), "cost":{&"credits":48, &"actuator":1, &"winding":1, &"circuit":1, &"servo":1}, "unlock":3},
	{"title":"Автозавод", "kw":-100, "size":Vector3(8,5,4), "cost":{&"credits":80, &"mount":1, &"hydraulic":1, &"circuit":1, &"robot":1}, "unlock":3},
	{"title":"Порт", "kw":0, "size":Vector3(6,5,4), "cost":{&"credits":40, &"mount":1, &"hydraulic":1, &"fasteners":2, &"winch":1}},
	{"title":"Генератор", "kw":50, "size":Vector3(3,3,4), "cost":{&"credits":12, &"axle":1, &"winding":1, &"circuit":1, &"starter":1}},
	{"title":"Солнечная панель", "kw":30, "size":Vector3(5,3,4), "cost":{&"credits":20, &"cell":1, &"inverter":1, &"circuit":1}},
	{"title":"Ветряк", "kw":50, "size":Vector3(5,8,4), "cost":{&"credits":28, &"blade":1, &"axle":1, &"winding":1}},
	{"title":"Водяное колесо", "kw":8, "size":Vector3(4,4,6), "cost":{&"credits":5, &"wood":3, &"stone":1, &"fiber":2}},
	{"title":"Бур", "kw":-3, "size":Vector3(3,3.8,4), "cost":{&"credits":8, &"bit":1, &"fasteners":2}},
	{"title":"Электропила", "kw":-3, "size":Vector3(3,2.6,4), "cost":{&"credits":8, &"actuator":1, &"fasteners":2}},
	{"title":"Дробилка Fe", "kw":-4, "size":Vector3(3,3.2,4), "cost":{&"credits":10, &"axle":1, &"roller":1, &"fuse":1}},
	{"title":"Дробилка Cu", "kw":-4, "size":Vector3(3,3.2,4), "cost":{&"credits":10, &"axle":1, &"roller":1, &"fuse":1}},
	{"title":"Электропечь Fe", "kw":-8, "size":Vector3(3,3.1,4), "cost":{&"credits":14, &"lining":1, &"winding":1, &"thermo":1}},
	{"title":"Электропечь Cu", "kw":-8, "size":Vector3(3,3.1,4), "cost":{&"credits":14, &"lining":1, &"winding":1, &"thermo":1}},
	{"title":"Динамо", "kw":4, "size":Vector3(2,2,2), "cost":{&"credits":0}},
	{"title":"Рудная печь Fe", "kw":-4, "size":Vector3(3,3.1,4), "cost":{&"credits":8, &"lining":1, &"fasteners":2}},
	{"title":"Рудная печь Cu", "kw":-4, "size":Vector3(3,3.1,4), "cost":{&"credits":8, &"lining":1, &"fasteners":2}},
	{"title":"Угольный цех","kw":-3,"size":Vector3(4,4,4),"cost":{&"credits":10,&"lining":2,&"fasteners":2}},
	{"title":"Угольная станция","kw":75,"size":Vector3(6,5,4),"cost":{&"credits":34,&"mount":1,&"turbine":1,&"lining":2}},
	{"title":"Карьер","kw":-15,"size":Vector3(4,4,4),"cost":{&"credits":22,&"mount":1,&"bit":1,&"roller":1},"unlock":3},
	{"title":"Стеклопечь","kw":-50,"size":Vector3(4,4,4),"cost":{&"credits":36,&"lining":2,&"crucible":1,&"thermo":1},"unlock":3},
	{"title":"Цех резины","kw":-20,"size":Vector3(4,4,4),"cost":{&"credits":26,&"mount":1,&"lining":1,&"reducer":1},"unlock":3},
	{"title":"Колёсный цех","kw":-30,"size":Vector3(4,4,4),"cost":{&"credits":38,&"mount":1,&"hydraulic":1,&"servo":1},"unlock":3},
]
const Small = preload("res://game/production/small_machines.gd")
var tree_target: Node3D
var search_left := 0.0
const ENERGY = preload("res://game/electricity/sources.gd")
const RATINGS = {Kind.GENERATOR:[50,75,100],Kind.SOLAR:[30,30,30],Kind.WIND:[50,50,50],Kind.WATER:[8,25,60],Kind.DYNAMO:[4,6,8]}
var rotor: Node3D
var burn := 0.0
var output_kw := 0
const DARK := Color("27394b")
const STEEL := Color("657f91")
const LIGHT := Color("dce6e4")
const AMBER := Color("ffae22")
const RED := Color("c95032")
var processor: Processor
var piston: MeshInstance3D
var paid: Dictionary
var tier := 1
var work := {}
var freight := []
var incoming: Array[Node] = []


func available(item: StringName) -> int:
	var count: int = processor.stock[item]
	for line in outgoing:
		if line.item == item:
			count -= line.slots.size()
	for route in freight:
		var sender = route.b if route.returning else route.a
		var key = route.back if route.returning else route.item
		if self==sender and key==item:
			count -= route.load
	return count


var outgoing: Array[Node] = []
var base_seconds := 0.0
var base_capacity := 0
const POLE_KW := [100,200,350,500,750]
const RANK_LABELS := ["","II   ·   ","III   ·   ","IV   ·   ","V   ·   "]
var wire_count := 0
var through_kw := 0
var local_kw := 0


func max_tier() -> int:
	if type_id==Kind.CORNER:
		return 1
	return POLE_KW.size() if type_id==Kind.POLE else 3


func wire_limit() -> int:
	return tier+2


func kw_limit() -> int:
	return POLE_KW[tier-1]


const POWER := [100,175,275]
const RATE := [1.0,1.5,2.0]
const SIZE_FACTOR := [1,2,4]
var title: String
var type_id: int
var kw: int
var enabled := true
var powered := false
var status := ""
var terminal: MeshInstance3D
var indicator: Label3D
var drill: MeshInstance3D
var furnace: MeshInstance3D
var fans: Array[MeshInstance3D] = []
var rollers: Array[MeshInstance3D] = []
var carriage: Node3D
var engine: Node3D
var wheels: Node3D
var windshield: Node3D
var shell: Node3D
var footprint := BoxShape3D.new()


func box(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return Shapes.box(self, at, size, color)


func setup(index: int) -> void:
	set_process(false)
	type_id = index
	title = CATALOG[index].title
	kw = CATALOG[index].kw
	output_kw = kw
	footprint.size = CATALOG[index].size
	if index == Kind.POLE:
		pole()
		return
	if index == Kind.CORNER:
		Shapes.taper(self,Vector3(0,0.2,0),0.73,0.73,0.85,STEEL)
		Shapes.taper(self,Vector3(0,0.65,0),0.81,0.81,0.2,AMBER)
		Shapes.taper(self,Vector3(0,0.76,0),0.68,0.68,0.05,DARK)
		for i in 4:
			var angle := i*PI/2
			box(Vector3(0,0.8,0.42).rotated(Vector3.UP,angle),Vector3(0.42,0.05,0.14),AMBER).rotation.y = angle
		return
	if index==Kind.DYNAMO:
		make_dynamo()
		return
	if index==Kind.WATER:
		rotor = ENERGY.water(self)
		return
	var width := footprint.size.x
	box(Vector3.ZERO, Vector3(width,0.8,4), STEEL)
	box(Vector3(0,0.41,0), Vector3(width,0.09,4), DARK)
	# Yellow chevron indicates the front edge during rotation.
	for sign_x in [-1,1]:
		box(Vector3(sign_x*0.17,0.46,1.76), Vector3(0.42,0.04,0.12), AMBER).rotation.y = sign_x*0.55
	match index:
		Kind.DRILL: Small.drill(self)
		Kind.SAW: Small.saw(self)
		Kind.CRUSHER,Kind.COPPER_CRUSHER: Small.crusher(self,index==Kind.COPPER_CRUSHER)
		Kind.KILN,Kind.COPPER_KILN: Small.kiln(self,index==Kind.COPPER_KILN)
		Kind.ORE_KILN,Kind.CU_ORE_KILN:
			Small.kiln(self,index==Kind.CU_ORE_KILN)
			for y in [0.83,1.91]:
				Small.S.taper(self,Vector3(0,y,0),1.18,1.12,0.12,Color("d9a451"))
		Kind.CHARCOAL: Small.kiln(self,false)
		Kind.COAL_POWER,Kind.STATION: power_station()
		Kind.GENERATOR: ENERGY.generator(self)
		Kind.SOLAR: ENERGY.solar(self)
		Kind.WIND: rotor = ENERGY.wind(self)
		Kind.MINE, Kind.COPPER_MINE: mine()
		Kind.SMELTER, Kind.COPPER_FURNACE: smelter()
		Kind.STORE: warehouse()
		Kind.PORT:
			warehouse()
			box(Vector3(2,2.7,1),Vector3(0.35,5,0.35),AMBER)
			box(Vector3(3.1,5,1),Vector3(3,0.35,0.4),AMBER)
			box(Vector3(4.4,4,1),Vector3(0.06,2,0.06),DARK)
			box(Vector3(4.4,3,1),Vector3(1.45,0.85,1),RED)
		Kind.PRESS: gear_cutter()
		Kind.DRAWBENCH, Kind.WINDER: wire_machine()
		Kind.SILO: silo()
		Kind.FRAME, Kind.MOTOR: component_shop()
		Kind.SAND:
			mine()
			Shapes.taper(self,Vector3(0,0.5,1.35),0.95,0.15,0.86,Color("f7ce79"))
		Kind.GLASS:
			smelter()
			for i in 3:
				box(Vector3(1.6,1.1,i*0.34),Vector3(0.1,1.9,1.4),Color("72e4f6")).rotation.z = -0.15
		Kind.RUBBER:
			box(Vector3(0,0.45,0),Vector3(3.9,0.9,3.8),DARK)
			for x in [-0.88,0.88]:
				Shapes.taper(self,Vector3(x,1.84,0),0.8,0.8,2.1,Color("27867a"))
				Shapes.taper(self,Vector3(x,3,0),0.8,0.48,0.36,STEEL)
				for y in [1.1,2.6]:
					Shapes.taper(self,Vector3(x,y,0),0.84,0.84,0.16,AMBER)
		Kind.WHEEL:
			press()
			for x in [-0.7,0.7]:
				Vehicle.wheel(self,Vector3(x,1.04,1.55),0.58)
		Kind.AUTO: assembly_line()
		Kind.DEPOT:
			warehouse()
			for x in [-3.35,3.35]:
				box(Vector3(x,2,0), Vector3(1,3.25,3.5),STEEL)
				box(Vector3(x,3.72,0), Vector3(1.12,0.2,3.68),AMBER)
				for y in [1.2,2.1,3.0]:
					box(Vector3(x,y,1.77),Vector3(0.82,0.5,0.06),DARK)
	if index in [Kind.COPPER_MINE,Kind.COPPER_FURNACE]:
		for part in get_children():
			var mat: StandardMaterial3D = part.mesh.material
			if mat.albedo_color.is_equal_approx(AMBER) or mat.albedo_color.is_equal_approx(RED):
				mat.albedo_color = Color("219e90")


static func production_recipe(kind: int, rich := true) -> Processor:
	var result: Processor
	match kind:
		Kind.DRILL:
			result = Processor.new(&"",0,&"ore",6)
		Kind.SAW:
			result = Processor.new(&"",0,&"timber",4)
		Kind.CRUSHER,Kind.COPPER_CRUSHER:
			var cu = kind==Kind.COPPER_CRUSHER
			result = Processor.new(&"copper_ore" if cu else &"ore",1,&"cu_dust" if cu else &"fe_dust",4)
		Kind.CHARCOAL:
			result = Processor.new(&"timber",2,&"coal",12)
		Kind.ORE_KILN,Kind.CU_ORE_KILN:
			var cu = kind==Kind.CU_ORE_KILN
			result = Processor.new(&"copper_ore" if cu else &"ore",2,&"copper" if cu else &"ingot",12)
		Kind.KILN,Kind.COPPER_KILN:
			var cu = kind==Kind.COPPER_KILN
			result = Processor.new(&"cu_dust" if cu else &"fe_dust",2,&"copper" if cu else &"ingot",6)
		Kind.FRAME:
			result = Processor.new(&"ingot",2,&"chassis",6)
		Kind.MOTOR:
			result = Processor.new(&"gear",2,&"motor",6)
			result.recipe[&"coil"] = 1
		Kind.SAND:
			result = Processor.new(&"",0,&"sand",3)
		Kind.GLASS:
			result = Processor.new(&"sand",3,&"glass",12)
		Kind.RUBBER:
			result = Processor.new(&"timber",1,&"rubber",5)
		Kind.WHEEL:
			result = Processor.new(&"rubber",1,&"wheel",5)
			result.recipe[&"ingot"] = 1
		Kind.AUTO:
			result = Processor.new(&"chassis",1,&"car",16)
			result.recipe[&"wheel"] = 4
			result.recipe[&"glass"] = 1
			result.recipe[&"motor"] = 1
		Kind.MINE, Kind.COPPER_MINE:
			var copper := kind == Kind.COPPER_MINE
			result = Processor.new(&"",0,&"copper_ore" if copper else &"ore",2.0 if rich else 4.0)
		Kind.SMELTER:
			result = Processor.new(&"ore",2,&"ingot",4)
		Kind.PRESS:
			result = Processor.new(&"ingot",1,&"gear",3)
		Kind.COPPER_FURNACE:
			result = Processor.new(&"copper_ore",2,&"copper",4)
		Kind.DRAWBENCH:
			result = Processor.new(&"copper",1,&"wire",3)
		Kind.WINDER:
			result = Processor.new(&"wire",2,&"coil",5)
	return result


func finish() -> void:
	var collider := CollisionShape3D.new()
	if type_id == Kind.CORNER:
		collision_layer = 4
	collider.shape = footprint
	collider.position.y = footprint.size.y * 0.5
	add_child(collider)
	add_to_group("buildings")
	if type_id==Kind.DYNAMO:
		add_to_group("manual_generators")
	match type_id:
		Kind.COAL_POWER,Kind.GENERATOR:
			processor = Processor.new(&"",0,&"",0)
			processor.fuel_only = true
			processor.coal_only = type_id==Kind.COAL_POWER
			processor.capacity = 8
		Kind.CORNER, Kind.POLE, Kind.STATION:
			processor = Processor.new(&"",0,&"",0)
			processor.relay = true
			processor.relay_site = weakref(self)
		Kind.STORE, Kind.SILO, Kind.DEPOT, Kind.PORT:
			processor = Processor.new(&"",0,&"",0)
			if type_id == Kind.SILO:
				processor.ore_only = true
				processor.capacity = 200
			elif type_id == Kind.DEPOT:
				processor.capacity = 400
		_:
			var rich := true
			if type_id in [Kind.MINE, Kind.COPPER_MINE]:
				rich = get_tree().current_scene.get_node("Island").on_vein(global_position,type_id==Kind.COPPER_MINE)
			processor = production_recipe(type_id,rich)
			if rich and type_id in [Kind.MINE,Kind.COPPER_MINE]:
				var region = get_tree().current_scene.get_node("Island").region(global_position)
				if (region==1 and type_id==Kind.MINE) or (region==2 and type_id==Kind.COPPER_MINE):
					processor.batch = 2
					title += "   ×2"
			if type_id==Kind.DRILL and get_tree().current_scene.get_node("Island").on_vein(global_position,true):
				processor.output = &"copper_ore"
				title = "Бур   •   Медная руда"
			if type_id in [Kind.DRILL,Kind.SAW]:
				processor.extractor = true
	if processor:
		base_seconds = processor.seconds
		base_capacity = processor.capacity
		processor.produced.connect(get_parent().record_product)
		processor.produced.connect(func(item): get_parent().hud.production_float(self,item,processor.batch))
	if kw != 0 or type_id == Kind.POLE:
		add_terminal()


func power_station() -> void:
	box(Vector3(-0.75,1.45,0), Vector3(3.9,2,3.1), Color("227f88"))
	box(Vector3(-0.75,2.52,0), Vector3(4.1,0.2,3.25), LIGHT)
	for i in 6:
		box(Vector3(-2.2+i*0.36,1.5,1.57), Vector3(0.2,1.3,0.1), DARK)
	for z in [-0.85,0.85]:
		Shapes.taper(self,Vector3(1.95,2.45,z),0.72,0.46,4,RED)
		for y in [3.1,4.1]:
			Shapes.taper(self,Vector3(1.95,y,z),0.57,0.54,0.32,LIGHT)
		Shapes.taper(self,Vector3(1.95,4.46,z),0.37,0.37,0.04,DARK)
	for x in [-1.6,0.1]:
		Shapes.taper(self,Vector3(x,2.68,0),0.65,0.65,0.18,DARK)
		for i in 3:
			var blade := box(Vector3(x,2.8,0),Vector3(1.1,0.06,0.14),STEEL)
			blade.rotation.y = i*PI/3
			fans.append(blade)


func mine() -> void:
	box(Vector3(0,0.5,0), Vector3(2.4,0.1,2.5),Color("101c28"))
	for x in [-1,1]:
		for z in [-1,1]:
			var support := box(Vector3(x*1.35,2.26,z*0.95),Vector3(0.26,4,0.28),AMBER)
			support.rotation.z = x*0.32
		box(Vector3(x*1.28,2.42,0),Vector3(0.34,0.26,2.4),DARK)
	box(Vector3(0,4.2,0), Vector3(2.2,0.32,2.6),AMBER)
	box(Vector3(0,2.8,0), Vector3(0.16,2.6,0.16), DARK)
	drill = Shapes.taper(self,Vector3(0,1.22,0),0.16,0.66,1.35,STEEL)
	for j in 3:
		Shapes.box(drill,Vector3(0,-0.23+j*0.34,0),Vector3(0.55+j*0.24,0.14,0.59),LIGHT).rotation.y = j


func smelter() -> void:
	Shapes.taper(self,Vector3(0,1.73,0),1.65,1.29,2.6,RED)
	for i in 3:
		var radius := 1.68-i*0.145
		Shapes.taper(self,Vector3(0,0.65+i,0),radius,radius,0.21,DARK)
	Shapes.taper(self,Vector3(0,3.28,0),1.37,0.83,0.56,STEEL)
	Shapes.taper(self,Vector3(0,3.59,0),0.72,0.72,0.1,DARK)
	box(Vector3(0,1.26,1.46),Vector3(1.55,1.36,0.44),DARK)
	furnace = box(Vector3(0,1.26,1.69),Vector3(1.21,0.93,0.08),DARK)
	for x in [-0.32,0,0.32]:
		box(Vector3(x,1.26,1.75),Vector3(0.1,1,0.08),DARK)


func warehouse() -> void:
	box(Vector3(0,1.64,0),Vector3(5.5,2.4,3.2),LIGHT)
	for side in [-1,1]:
		box(Vector3(0,3.02,side*0.93),Vector3(5.9,0.2,2.02),Color("31749b")).rotation.x = side*0.31
		box(Vector3(side*2.52,1.63,1.62),Vector3(0.27,2.4,0.16),AMBER)
	box(Vector3(0,3.36,0),Vector3(5.95,0.15,0.21),DARK)
	for j in 6:
		box(Vector3(0,0.61+j*0.31,1.64),Vector3(2.62,0.28,0.08),STEEL)
	box(Vector3(0,2.52,1.71),Vector3(2.96,0.15,0.32),AMBER)


func pole() -> void:
	box(Vector3(0,0.2,0),Vector3(1,1.2,1),STEEL)
	box(Vector3(0,2.55,0),Vector3(0.32,4.6,0.32),DARK)
	for y in [1.1,1.6]:
		box(Vector3(0,y,0),Vector3(0.35,0.24,0.35),AMBER)
	box(Vector3(0,4.45,0),Vector3(2.1,0.2,0.28),STEEL)
	for x in [-0.85,0.85]:
		Shapes.taper(self,Vector3(x,4.7,0),0.14,0.14,0.4,LIGHT)


func add_terminal() -> void:
	var socket := Vector3(0,3.8,0)
	match type_id:
		Kind.DYNAMO: socket = Vector3(0.27,1.88,0)
		Kind.DRILL: socket = Vector3(0,3.68,0)
		Kind.SAW: socket = Vector3(1,2.13,-1)
		Kind.CRUSHER,Kind.COPPER_CRUSHER,Kind.KILN,Kind.COPPER_KILN,Kind.ORE_KILN,Kind.CU_ORE_KILN: socket = Vector3(1.13,2.74,-0.87)
		Kind.GENERATOR: socket = Vector3(1,2.2,0.8)
		Kind.SOLAR: socket = Vector3(2.1,2.1,1.3)
		Kind.WIND: socket = Vector3(0,3.8,0.38)
		Kind.WATER: socket = Vector3(0,2.55,1.38)
		Kind.STATION: socket = Vector3(0.85,3.52,-0.9)
		Kind.MINE, Kind.COPPER_MINE: socket.y = 4.75
		Kind.SMELTER, Kind.COPPER_FURNACE: socket.y = 3.98
		Kind.POLE: socket.y = 5
		Kind.DRAWBENCH, Kind.WINDER: socket = Vector3(0,3.4,-1.25)
		Kind.AUTO: socket = Vector3(0,4.0,-1.55)
		Kind.FRAME, Kind.MOTOR: socket = Vector3(-1.84,3.72,-1.24)
	box(socket - Vector3.UP*0.45, Vector3(0.18,0.9,0.18), DARK)
	terminal = Shapes.taper(self,socket,0.26,0.26,0.36,LIGHT)
	terminal.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	indicator = Label3D.new()
	# Offset in billboard space so even the overhead view clears the lamp.
	indicator.position = terminal.position
	indicator.offset = Vector2(0,78)
	indicator.no_depth_test = true
	indicator.render_priority = 10
	indicator.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	indicator.font_size = 48
	indicator.outline_size = 14
	indicator.pixel_size = 0.011
	indicator.visibility_range_end = 65
	add_child(indicator)


func upgrade_cost() -> Dictionary:
	if type_id == Kind.DYNAMO:
		return {&"credits":20*tier}
	var price = CATALOG[type_id].cost.duplicate()
	for key in price:
		price[key] *= tier
	return price


func effect(rank: int) -> String:
	var i := rank - 1
	if type_id in RATINGS:
		return "%s   •   до %d кВт" % [ENERGY.HYDRO[i] if type_id==Kind.WATER else title,RATINGS[type_id][i]]
	match type_id:
		Kind.STATION: return "%d кВт" % POWER[i]
		Kind.POLE: return "%d м   •   %d пров.   •   %d кВт" % [10+3*i,rank+2,POLE_KW[i]]
		Kind.STORE,Kind.SILO,Kind.DEPOT,Kind.PORT: return "Мест %d" % (base_capacity*SIZE_FACTOR[i])
		Kind.SMELTER,Kind.COPPER_FURNACE: return "Слитков за цикл %d   •   Выходов %d" % [rank,3]
		Kind.CORNER: return ""
	return "Цикл %.1f с   •   Выходов %d" % [base_seconds/RATE[i],3]


func make_dynamo() -> void:
	var enamel := Color("227951")
	var edge := Color("27955d")
	var iron := Color("272f44")
	var black := Color("111728")
	# The shaft lies along X. Rotate only the crank so the grip stays parallel to it.
	for z in [-0.62,0.62]:
		box(Vector3(0,0.09,z),Vector3(1.69,0.18,0.25),Color("784225"))
		box(Vector3(0,0.205,z),Vector3(1.71,0.09,0.265),Color("bc793c"))
		for x in [-0.7,0.7]:
			Shapes.taper(self,Vector3(x,0.264,z),0.076,0.076,0.046,black)
			Shapes.taper(self,Vector3(x,0.29,z),0.042,0.042,0.022,STEEL)
	box(Vector3(0,0.32,0),Vector3(1.1,0.14,1.22),iron)
	box(Vector3(0,0.57,0),Vector3(0.7,0.53,0.77),DARK)
	for x in [-0.43,0.43]:
		for z in [-0.51,0.51]:
			Shapes.taper(self,Vector3(x,0.42,z),0.065,0.065,0.068,STEEL)
	Shapes.taper(self,Vector3(0,1.03,0),0.485,0.485,1.35,enamel).rotation.z = PI/2
	for i in 12:
		var angle := TAU*i/12
		var point := Vector3(0,1.03,0)+Vector3(0,0.493,0).rotated(Vector3.RIGHT,angle)
		var rib = box(point,Vector3(1.21,0.124,0.148),edge if i%2 else Color("25865a"))
		rib.rotation.x = angle
	for side in [-1,1]:
		Shapes.taper(self,Vector3(side*0.65,1.03,0),0.62,0.62,0.13,edge).rotation.z = PI/2
		Shapes.taper(self,Vector3(side*0.75,1.03,0),0.57,0.556,0.16,iron if side>0 else enamel).rotation.z = PI/2
		box(Vector3(side*0.73,1.59,0),Vector3(0.26,0.14,0.5),iron)
	Shapes.taper(self,Vector3(0.87,1.03,0),0.235,0.235,0.18,black).rotation.z = PI/2
	Shapes.taper(self,Vector3(-0.88,1.03,0),0.18,0.18,0.26,black).rotation.z = PI/2
	rotor = Node3D.new()
	add_child(rotor)
	rotor.position = Vector3(-1.0,1.03,0)
	Shapes.taper(rotor,Vector3.ZERO,0.105,0.105,0.16,STEEL).rotation.z = PI/2
	Shapes.box(rotor,Vector3(0,-0.27,0),Vector3(0.11,0.59,0.105),LIGHT)
	Shapes.taper(rotor,Vector3(-0.23,-0.54,0),0.093,0.093,0.49,Color("be3027")).rotation.z = PI/2
	Shapes.taper(rotor,Vector3(-0.46,-0.54,0),0.124,0.124,0.09,Color("911919")).rotation.z = PI/2
	# Insulated terminal and a porcelain cap.
	Shapes.taper(self,Vector3(0.27,1.59,0),0.135,0.135,0.28,black)
	var cap := SphereMesh.new()
	cap.radius = 0.235
	cap.height = 0.47
	cap.radial_segments = 16
	cap.rings = 8
	Shapes.part(self,cap,Vector3(0.27,1.88,0),Color("ebf4ff"))


func upgrade_dynamo(rank: int) -> void:
	if rank==2:
		for i in 8:
			var angle := TAU*i/8
			var at := Vector3(0.84,1.03,0)+Vector3(0,0.42,0).rotated(Vector3.RIGHT,angle)
			Shapes.taper(self,at,0.045,0.045,0.06,STEEL).rotation.z = PI/2
		return
	for x in [-0.48,0.48]:
		Shapes.taper(self,Vector3(x,1.03,0),0.572,0.572,0.055,AMBER).rotation.z = PI/2


func set_tier(rank: int) -> void:
	var fraction := processor.elapsed/processor.seconds if processor and processor.seconds > 0 else 0.0
	for i in range(tier,rank):
		if type_id == Kind.DYNAMO:
			upgrade_dynamo(i+1)
			continue
		var stripe := box(Vector3(-0.2+0.4*(i-1),0.14,footprint.size.z*0.5+0.025),
				Vector3(0.26,0.28,0.06),Color("54ffe0"))
		stripe.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if type_id!=Kind.CORNER:
			var width := footprint.size.x
			var y := 0.64+i*0.37
			if type_id==Kind.POLE:
				box(Vector3(0,2.1+i*0.75,0),Vector3(1.7,0.17,0.24),AMBER)
			else:
				for side in [-1,1]:
					box(Vector3((width*0.5-0.16)*side,y,1.76),Vector3(0.27,0.5,0.42),LIGHT)
					box(Vector3((width*0.5-0.16)*side,y,1.99),Vector3(0.24,0.19,0.04),AMBER)
				box(Vector3(0,0.49+i*0.13,-1.92),Vector3(width*0.97,0.11,0.14),AMBER)
		for part in get_children():
			if (part is MeshInstance3D or part==rotor) and part!=terminal:
				part.scale.y *= 1.055
				part.position.y *= 1.055
		if terminal:
			terminal.position.y *= 1.055
	if type_id==Kind.POLE and rank==max_tier() and tier<rank:
		for part in get_children():
			if (part is MeshInstance3D or part==rotor) and part!=terminal:
				part.free()
			elif part is CollisionShape3D:
				footprint.size.y = 9.6
				part.position.y = footprint.size.y/2
		add_child(preload("res://game/electricity/tower.gd").new())
		terminal.position = Vector3(0,9.6,0)
		title = "Высоковольтная опора"
	if indicator:
		indicator.position = terminal.position
	tier = rank
	if type_id in RATINGS:
		kw = RATINGS[type_id][tier-1]
		if type_id==Kind.WATER:
			title = ENERGY.HYDRO[tier-1]
			ENERGY.upgrade_water(self,rank)
	elif type_id == Kind.STATION:
		kw = POWER[tier-1]
	elif type_id in [Kind.SMELTER,Kind.COPPER_FURNACE]:
		processor.batch = tier
	elif processor and not processor.relay:
		if processor.output.is_empty():
			processor.capacity = base_capacity*SIZE_FACTOR[tier-1]
		else:
			processor.seconds = base_seconds/RATE[tier-1]
			processor.elapsed = fraction*processor.seconds


func load_caption() -> String:
	return "%d/%d кВт" % [through_kw,kw_limit()]


func set_power(active: bool, message: String, color: Color) -> void:
	powered = active
	status = message
	terminal.mesh.material.albedo_color = color
	indicator.text = message
	if type_id==Kind.DYNAMO:
		indicator.text = "+%d кВт" % output_kw if active and output_kw>0 else ""
	indicator.offset.y = 110 if message.contains("\n") else 78
	indicator.modulate = color
	set_process(active and (rotor != null or drill != null or piston != null or not fans.is_empty() or not rollers.is_empty()))
	if furnace:
		var mat := furnace.mesh.material as StandardMaterial3D
		mat.albedo_color = AMBER if active else DARK
		mat.emission_enabled = active
		mat.emission = RED


func _process(delta: float) -> void:
	if not powered:
		return
	if rotor:
		if type_id==Kind.PRESS:
			if processor.running:
				rotor.rotate_object_local(Vector3.UP,-delta*10)
		elif type_id==Kind.SAW:
			if processor.running:
				rotor.rotate_z(delta*11)
		elif type_id==Kind.DYNAMO:
			rotor.rotate_x(delta*12)
		elif type_id==Kind.WIND:
			rotor.rotate_z(-delta*3.0*output_kw/kw)
		else:
			rotor.rotate_z(delta*1.1)
	if piston and processor.running:
		piston.position.y = 1.94 + 0.52 * cos(processor.elapsed * TAU)
	if drill and processor.running:
		drill.rotate_y(delta * 3)
	if processor and processor.running:
		for roller in rollers:
			roller.rotate_y(delta * 3.5)
	for blade in fans:
		blade.rotate_y(delta * 5)


func controls(at:Vector3) -> void:
	var panel := box(at,Vector3(0.61,0.64,0.19),DARK)
	panel.rotation.x = -0.32
	Shapes.box(panel,Vector3(0,0.105,0.1),Vector3(0.47,0.27,0.03),Color("72dad7"))
	for i in 3:
		Shapes.box(panel,Vector3(0.17*(i-1),-0.16,0.11),Vector3(0.11,0.1,0.06),[RED,AMBER,LIGHT][i])


func gear_cutter() -> void:
	var enamel := Color("21847e")
	box(Vector3(0,0.85,0),Vector3(3.55,0.82,3.32),enamel)
	box(Vector3(0,1.31,0),Vector3(3.62,0.16,3.4),DARK)
	for x in [-1,0,1]:
		box(Vector3(x,0.87,1.67),Vector3(0.83,0.54,0.06),Color("175b60"))
		box(Vector3(x,1.01,1.72),Vector3(0.32,0.065,0.06),LIGHT)
	# Vertical slide and the feed head for the horizontal hob.
	box(Vector3(-0.15,2.4,-1.16),Vector3(2.2,2.1,0.84),enamel)
	for x in [-0.86,0.54]:
		box(Vector3(x,2.4,-0.71),Vector3(0.17,1.94,0.12),LIGHT)
	box(Vector3(0,3.04,-0.36),Vector3(0.24,0.19,0.96),DARK)
	box(Vector3(-0.15,3.39,-1.16),Vector3(2.32,0.18,0.98),DARK)
	box(Vector3(-0.15,2.46,-0.65),Vector3(2.03,0.69,0.52),AMBER)
	for x in [-0.95,0.65]:
		box(Vector3(x,2.25,-0.37),Vector3(0.31,0.99,0.59),AMBER)
	rotor = Shapes.taper(self,Vector3(-0.15,2.04,-0.32),0.14,0.14,2.1,STEEL)
	rotor.rotation.z = PI/2
	for i in 7:
		Shapes.taper(rotor,Vector3(0,(i-3)*0.16,0),0.29,0.29,0.1,LIGHT).rotation.x = 0.14
	# A toothed blank clamped to the rotary table.
	Shapes.taper(self,Vector3(-0.15,1.6,0.77),0.84,0.78,0.42,STEEL)
	var blank := Shapes.taper(self,Vector3(-0.15,1.96,0.77),0.73,0.73,0.29,Color("f7b347"))
	rollers.append(blank)
	for i in 14:
		var angle := TAU*i/14
		Shapes.box(blank,Vector3(0,0,0.75).rotated(Vector3.UP,angle),Vector3(0.18,0.28,0.24),Color("f7b347")).rotation.y = angle
	Shapes.taper(blank,Vector3(0,0.18,0),0.37,0.37,0.12,DARK)
	Shapes.taper(blank,Vector3(0,0.3,0),0.19,0.19,0.18,LIGHT)
	box(Vector3(1.38,1.91,0.52),Vector3(0.21,1.05,0.21),STEEL)
	controls(Vector3(1.38,2.54,0.58))


func press() -> void:
	box(Vector3(0,0.87,0),Vector3(3.2,0.86,2.7),DARK)
	for x in [-1.34,1.34]:
		box(Vector3(x,1.95,0),Vector3(0.42,2.5,2.1),Color("258989"))
	box(Vector3(0,3.1,0),Vector3(3.4,0.62,2.45),AMBER)
	piston = box(Vector3(0,2,0),Vector3(2.2,0.23,1.8),LIGHT)
	Shapes.taper(piston,Vector3(0,0.7,0),0.38,0.38,1.4,STEEL)
	for i in 6:
		box(Vector3(-1.28+i*0.5,3.1,1.24),Vector3(0.2,0.52,0.05),DARK).rotation.z = -0.4


func _physics_process(delta: float) -> void:
	if not work.is_empty():
		return
	if processor:
		if type_id==Kind.SAW and powered:
			saw_cycle(delta)
		else:
			processor.tick(delta,powered)
		if carriage:
			var progress := processor.elapsed / processor.seconds
			if progress == 0 and processor.stock.car > 0:
				progress = 1.0
			carriage.visible = progress > 0
			carriage.position.x = lerpf(-2.44,2.44,progress)
			engine.visible = progress >= 0.3 and progress < 0.63
			wheels.visible = progress >= 0.48
			shell.visible = progress >= 0.63
			windshield.visible = progress >= 0.84


func saw_cycle(delta):
	var player = get_tree().current_scene.get_node("Player")
	if not is_instance_valid(tree_target) or tree_target.is_queued_for_deletion() or tree_target==player.working:
		tree_target = null
		search_left -= delta
		if search_left<=0:
			search_left = 1.0
			tree_target = Small.find_tree(self,player.working)
	if not tree_target:
		processor.running = false
		processor.state = "Нет свободных деревьев в радиусе 10 м"
		return
	var before = processor.stock.timber
	processor.tick(delta,true)
	if processor.stock.timber>before:
		tree_target.amount -= 1
		if tree_target.amount<=0:
			tree_target.deplete()
			tree_target = null
			search_left = 0


func description() -> String:
	if type_id==Kind.DYNAMO:
		return "%s   •   Удерживайте E   •   %d с\nG   •   Прямой провод к буру или опоре" % [status,ceili(burn)]
	if type_id==Kind.COAL_POWER:
		return "Уголь %d   •   Горение %d с" % [processor.stock.coal,ceili(burn)]
	if type_id==Kind.GENERATOR:
		return "%s   •   F вкл / выкл\nГорение %d с   •   Уголь %d   •   Топливо %d\nЗагрузите через H или конвейер" % [status,ceili(burn),processor.stock.coal,processor.stock.fuel]
	if type_id in [Kind.WIND,Kind.SOLAR]:
		return "%s   •   %d кВт   •   F вкл / выкл" % [status,kw]
	if type_id==Kind.POLE:
		return ("Провода  %d/%d    •    Нагрузка  %d/%d кВт\n" % [wire_count,wire_limit(),through_kw,kw_limit()]
			+ "Свои здания  %d  +  Транзит  %d кВт\n" % [local_kw,through_kw-local_kw]
			+ processor.description())
	if processor and processor.relay and type_id!=Kind.CORNER:
		return status + ("   •   F   Вкл / выкл" if kw>0 else "") + "\n" + processor.description()
	if processor:
		if status.begins_with("Лимит опоры"):
			return status + "\n" + processor.description()
		return processor.description()
	return status + ("   •   F   Вкл / выкл" if kw>0 else "")


func wire_machine() -> void:
	var winding := type_id == Kind.WINDER
	var paint := Color("755499") if winding else Color("187780")
	box(Vector3(0,0.96,0),Vector3(3.55,1.05,3.3),paint)
	box(Vector3(0,1.46,0),Vector3(3.68,0.16,3.45),DARK)
	box(Vector3(0,2.2,-1.25),Vector3(3.4,1.42,0.55),paint)
	for x in [-1,0,1]:
		box(Vector3(x,0.97,1.66),Vector3(0.75,0.56,0.06),STEEL)
	var count := 1 if winding else 3
	var radius := 0.96 if winding else 0.44
	for i in count:
		var x := 0.0 if winding else (i-1)*1.12
		var drum := Shapes.taper(self,Vector3(x,2.1,0.22),radius,radius,1.0,Color("d8723b"))
		rollers.append(drum)
		for y in [-0.5,0.5]:
			Shapes.taper(drum,Vector3(0,y,0),radius*1.14,radius*1.14,0.12,LIGHT)
		Shapes.taper(drum,Vector3(0,0.61,0),radius*0.41,radius*0.41,0.17,DARK)
		Shapes.box(drum,Vector3(0,0.72,0),Vector3(radius*0.66,0.08,0.13),STEEL)
		if winding:
			for ring in 5:
				Shapes.taper(drum,Vector3(0,ring*0.17-0.34,0),0.99,0.99,0.095,Color("ff954e"))
			for j in 6:
				var angle := TAU*j/6
				Shapes.taper(drum,Vector3(0,0.56,0.73).rotated(Vector3.UP,angle),0.15,0.15,0.025,DARK)
	if winding:
		box(Vector3(-1.41,2.12,0.81),Vector3(0.26,1.24,0.3),AMBER)
		box(Vector3(-0.79,2.15,1.14),Vector3(1.33,0.069,0.069),Color("ff954e"))
	else:
		for x in [-0.56,0.56]:
			box(Vector3(x,1.88,0.71),Vector3(0.26,0.71,0.29),AMBER)
		box(Vector3(0,2.15,0.69),Vector3(3.38,0.074,0.074),Color("ff954e"))
	controls(Vector3(1.29,2.66,-0.82))


func silo() -> void:
	Shapes.taper(self,Vector3(0,2.25,0),1.25,1.72,3.4,STEEL)
	for y in [1.3,2.65,3.95]:
		var radius: float = 1.35 + y*0.12
		Shapes.taper(self,Vector3(0,y,0),radius,radius,0.2,AMBER)
	Shapes.taper(self,Vector3(0,4.1,0),1.6,1.6,0.15,DARK)
	for x in [-1.2,1.2]:
		box(Vector3(x,1,1.12),Vector3(0.24,1.54,0.24),DARK)


func component_shop() -> void:
	var paint := Color("32719a") if type_id == Kind.FRAME else Color("c75030")
	box(Vector3(0,0.93,0),Vector3(4.44,1,3.35),paint)
	box(Vector3(0,1.48,0),Vector3(4.52,0.18,3.44),DARK)
	box(Vector3(0,2.38,-1.34),Vector3(4.45,1.74,0.62),STEEL)
	for i in 5:
		box(Vector3(-1.6+i*0.8,0.97,1.7),Vector3(0.52,0.44,0.07),DARK)
	if type_id == Kind.FRAME:
		# Ladder frame held by the assembly jig.
		for z in [-0.41,0.91]:
			box(Vector3(0,1.91,z),Vector3(3.55,0.27,0.18),LIGHT)
		for x in [-1.34,-0.44,0.44,1.34]:
			box(Vector3(x,1.87,0.25),Vector3(0.16,0.23,1.2),STEEL)
			box(Vector3(x,1.7,0.25),Vector3(0.22,0.25,1.65),DARK)
		for x in [-1.6,1.6]:
			box(Vector3(x,2.37,0.95),Vector3(0.24,1.5,0.38),AMBER)
			box(Vector3(x,3.06,0),Vector3(0.28,0.26,2.2),AMBER)
			Shapes.taper(self,Vector3(x,2.65,0.04),0.12,0.12,0.75,LIGHT)
			Shapes.taper(self,Vector3(x,2.21,0.04),0.08,0.17,0.24,RED)
	else:
		for x in [-1.31,0,1.31]:
			var rotor := Shapes.taper(self,Vector3(x,1.75,0.25),0.58,0.58,0.32,DARK)
			rollers.append(rotor)
			var block := Node3D.new()
			rotor.add_child(block)
			block.position.y = 0.46
			Vehicle.motor(block)
			for side in [-1,1]:
				var head := Shapes.box(block,Vector3(0,0.21,side*0.36),Vector3(0.86,0.32,0.3),RED)
				head.rotation.x = side*0.42
			Shapes.taper(block,Vector3(0.43,0,0),0.21,0.21,0.15,STEEL).rotation.z = PI/2
			box(Vector3(x,3.09,-0.4),Vector3(0.16,0.18,1.4),AMBER)
			Shapes.taper(self,Vector3(x,2.88,0.25),0.085,0.14,0.34,DARK)
	controls(Vector3(0,2.86,-0.9) if type_id==Kind.FRAME else Vector3(1.87,2.4,-0.89))


func assembly_line() -> void:
	box(Vector3(0,0.71,0),Vector3(7.86,0.52,2.34),DARK)
	box(Vector3(0,2,-1.58),Vector3(7.75,3.1,0.56),Color("2e6085"))
	for i in 14:
		box(Vector3(-3.64+i*0.56,1,0),Vector3(0.39,0.09,2.06),STEEL)
		box(Vector3(-3.64+i*0.56,0.76,1.2),Vector3(0.22,0.4,0.06),AMBER).rotation.z = -0.46
	for x in [-2.7,0,2.7]:
		box(Vector3(x,3.31,-1.26),Vector3(2.14,0.22,0.12),LIGHT)
		box(Vector3(x,2.46,-1.18),Vector3(1.86,0.94,0.16),DARK)
		var arm := box(Vector3(x,2.31,-0.9),Vector3(0.35,1.6,0.45),AMBER)
		arm.rotation.z = -0.4
		box(Vector3(x+0.29,3.02,-0.38),Vector3(0.39,0.35,1.4),AMBER)
		box(Vector3(x+0.29,2.75,0.22),Vector3(0.26,0.53,0.25),DARK)
	carriage = Node3D.new()
	add_child(carriage)
	carriage.position.y = 1.08
	carriage.scale = Vector3.ONE*0.78
	Vehicle.chassis(carriage,false)
	wheels = Node3D.new()
	carriage.add_child(wheels)
	Vehicle.wheel_set(wheels)
	windshield = Node3D.new()
	carriage.add_child(windshield)
	Vehicle.windshield(windshield)
	engine = Node3D.new()
	carriage.add_child(engine)
	engine.position = Vector3(1.04,0.74,0)
	Vehicle.motor(engine)
	shell = Node3D.new()
	carriage.add_child(shell)
	Vehicle.body(shell,false)
