extends Node

signal changed(kind: StringName, total: float, delta: float)
var counts: Dictionary[StringName, float] = {&"wood": 0.0, &"stone": 0.0, &"fiber": 0.0, &"credits":0.0}
const COMPONENTS = {&"mount":"Монтажная рама", &"fasteners":"Крепёж", &"axle":"Вал", &"actuator":"Электропривод", &"circuit":"Электросхема", &"cell":"Фотоэлемент", &"inverter":"Инвертор", &"blade":"Лопасть", &"winding":"Обмотка", &"turbine":"Турбина", &"lining":"Футеровка", &"bit":"Буровая коронка", &"roller":"Ролик", &"strip":"Лента", &"hydraulic":"Гидроцилиндр",
	&"fuse":"Предохранитель",
	&"starter":"Пускатель",
	&"thermo":"Термодатчик",
	&"coupler":"Муфта",
	&"crucible":"Тигель",
	&"reducer":"Редуктор",
	&"radiator":"Радиатор",
	&"servo":"Сервомотор",
	&"winch":"Лебёдка",
	&"robot":"Манипулятор"}
const LABELS = {&"wood":"Дерево",&"stone":"Камень",&"fiber":"Волокна",&"credits":"$"}


func _init():
	for key in COMPONENTS:
		counts[key] = 0.0


static func title(key):
	return COMPONENTS.get(key,LABELS.get(key,str(key)))


static func recipe_text(cost):
	var lines = PackedStringArray()
	for key in cost:
		if cost[key]>0:
			lines.append("%s ×%d" % [title(key),cost[key]])
	return "  •  ".join(lines) if lines else "Из сундука"


const MASS := {&"wood":2.0,&"stone":3.0,&"fiber":0.1}
var carried := {}
var gathered := {&"wood":0,&"stone":0,&"fiber":0}


func collect(kind:StringName, amount:int):
	carried[kind] = carried.get(kind,0)+amount
	gathered[kind] += amount
	add(kind,amount)


func mass() -> float:
	var result := 0.0
	for key in carried:
		result += carried[key]*MASS[key]
	return result


func add(kind: StringName, amount: float) -> void:
	if amount <= 0:
		return
	counts[kind] = counts.get(kind, 0) + amount
	changed.emit(kind, counts[kind], amount)


func missing(cost):
	var items = PackedStringArray()
	for key in cost:
		var deficit = cost[key]-counts.get(key,0)
		if deficit>0:
			items.append("%s ×%d" % [title(key),ceili(deficit)])
	return "   •   ".join(items)


func can_pay(cost: Dictionary) -> bool:
	for kind in cost:
		if counts.get(kind, 0) < cost[kind]:
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for kind in cost:
		counts[kind] -= cost[kind]
		if MASS.has(kind):
			carried[kind] = maxf(0,carried.get(kind,0)-cost[kind])
	for kind in cost:
		changed.emit(kind, counts[kind], -cost[kind])
	return true
