extends "res://tests/logistics.gd"

var t

func expect_hint(fragment):
	t.tutorial._process(0.3)
	var text = t.tutorial.task.text
	check(t.tutorial.task.visible and text.contains(fragment),fragment+" in "+text)


func run():
	await scene_changed
	builder = current_scene.get_node("Construction")
	t = current_scene.get_node("Transport")
	t.harbor.intro(27)
	t.player.tools = true
	t.kit.owned = true
	t.sack = true
	await frames()
	expect_hint("Углежог")
	t.inv.add(&"wood",7)
	t.inv.add(&"stone",14)
	for id in ["kiln","furnace","coal"]:
		expect_hint(t.forge.label(id))
		t.forge.start(id)
		expect_hint("Осталось")
		t.forge.tick(21)
	expect_hint("Железная руда")
	t.pack[&"ore"] = 3
	expect_hint("слиток")
	t.forge.start("ingot")
	t.forge.tick(21)
	expect_hint("В руки")
	await photo("lesson_smelting")
	t.withdraw(&"ingot")
	t.player.position = t.anchor+Vector3(5,0,-2)
	expect_hint("Продать")
	t.trade.sell(&"ingot",1)
	expect_hint("погрузки")
	t.deliver(21)
	t.deliver(15)
	expect_hint("Ноутбук")
	saves = current_scene.get_node("SaveGame")
	saves.path = "res://build/test_lessons.mws"
	var toggle = InputEventKey.new()
	toggle.keycode = KEY_F2
	toggle.pressed = true
	root.push_input(toggle,true)
	check(t.tutorial.muted and saves.save_game(),"Save muted lessons")
	t.tutorial.restore({})
	check(saves.load_game() and t.tutorial.muted and t.tutorial.trade_lesson.smelted and t.tutorial.trade_lesson.sold,"Resume lessons")
	root.push_input(toggle,true)
	expect_hint("Ноутбук")
	t.energy.start(2,0)
	expect_hint("Ноутбук занят")
	t.energy.tick(181)
	expect_hint("Не хватает")
	t.inv.add(&"credits",50)
	expect_hint("Провод")
	t.trade.orders()
	await photo("lesson_order")
	t.trade.basket = {&"bit":1,&"fasteners":2,&"spool":1}
	expect_hint("Заказать")
	t.trade.checkout()
	t.deliver(25)
	expect_hint("Забрать")
	t.trade.collect_order()
	t.close()
	expect_hint("Добыча")
	var drill = site(K.DRILL,148,-7)
	expect_hint("Динамо")
	var dynamo = site(K.DYNAMO,153,-7)
	expect_hint("[G]")
	t.start("wire")
	expect_hint("Выберите динамо")
	t.first = dynamo
	expect_hint("Выберите бур")
	t.grid.wire(dynamo,drill)
	t.stop_mode()
	expect_hint("удерживайте")
	dynamo.burn = 1.0
	t.grid.rebuild()
	expect_hint("До первой руды")
	drill._physics_process(drill.processor.seconds)
	t.tutorial._process(0.3)
	check(t.tutorial.complete and not t.tutorial.task.visible,"First ore closes tutorial")
	print("Lessons failures: ", failures)
	quit(failures)
