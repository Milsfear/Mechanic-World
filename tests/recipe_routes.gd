extends "res://tests/logistics.gd"

const Belt = preload("res://game/production/belt.gd")
const RECIPES = {
	K.CRUSHER:{&"ore":1}, K.COPPER_CRUSHER:{&"copper_ore":1},
	K.KILN:{&"fe_dust":2}, K.COPPER_KILN:{&"cu_dust":2},
	K.SMELTER: {&"ore":2}, K.COPPER_FURNACE: {&"copper_ore":2},
	K.PRESS: {&"ingot":1}, K.FRAME: {&"ingot":2},
	K.DRAWBENCH: {&"copper":1}, K.WINDER: {&"wire":2},
	K.MOTOR: {&"gear":2,&"coil":1}, K.AUTO: {&"chassis":1,&"motor":1,&"wheel":4,&"glass":1},
	K.GLASS:{&"sand":3}, K.RUBBER:{&"timber":1}, K.WHEEL:{&"rubber":1,&"ingot":1}
}


func run():
	await scene_changed
	central_fixture()
	await frames()
	builder = current_scene.get_node("Construction")
	var grid = current_scene.get_node("Grid")
	grid.spools = 1
	grid.wire(site(K.STATION,6,-3),site(K.POLE,0,-1))
	var island = current_scene.get_node("Island")
	check(not island.on_sand(Vector3.ZERO),"Quarry rejects inland terrain")
	check(island.on_sand(Vector3(166,2,0)),"Beach beside the main pier")
	check(island.on_sand(Vector3(310,2,-129)),"Outer island beach")
	var pit=Factory.production_recipe(K.SAND)
	pit.tick(3,false)
	check(pit.stock.sand==0,"Quarry needs power")
	pit.tick(3,true)
	check(pit.stock.sand==1,"Sand extracted")
	var car=Factory.production_recipe(K.AUTO)
	car.stock.chassis=1
	car.stock.motor=1
	car.stock.wheel=3
	car.tick(20,true)
	check(car.elapsed==0 and car.stock.chassis==1,"Missing glass and fourth wheel")
	car.stock.glass=1
	car.tick(20,true)
	check(car.elapsed==0 and car.stock.glass==1,"Three wheels cannot start assembly")
	car.stock.wheel=4
	car.tick(15,true)
	check(car.stock.car==0,"Assembly lasts 16 seconds")
	car.tick(1,true)
	check(car.stock.car==1 and car.total()==1,"Exact assembly consumption")
	for kind in RECIPES:
		var machine = site(kind,0,9)
		var stores := []
		var feeds := []
		for cargo in Belt.Processor.ITEMS:
			var store = site(K.STORE,-9,0)
			var corner = site(K.CORNER,0,0)
			var inlet = Belt.new()
			var outlet = Belt.new()
			builder.add_child(inlet)
			builder.add_child(outlet)
			check(inlet.route(store,corner,true,cargo)=="","Warehouse selection")
			inlet.finish()
			var error = outlet.route(corner,machine,true)
			if not RECIPES[kind].has(cargo):
				check(error.contains(Belt.Processor.ITEMS[cargo]) and error.contains(machine.processor.input_label()),"Explain rejected cargo")
				outlet.free()
				inlet.free()
				corner.free()
				store.free()
				continue
			check(error.is_empty(),machine.title+" accepts "+cargo)
			outlet.finish()
			store.processor.stock[cargo] = RECIPES[kind][cargo]
			stores.append(store)
			feeds.append_array([inlet,outlet])
		grid.rebuild()
		for i in 100:
			for line in feeds:
				line._physics_process(0.1)
		check(machine.processor.ready_to_make() and stores.all(func(s): return s.processor.total()==0),"All recipe inputs delivered")
		machine.processor.tick(machine.processor.seconds,true)
		check(machine.processor.stock[machine.processor.output]==1,"Produced "+machine.processor.output)
	print("Recipe route failures: ",failures)
	quit(failures)
