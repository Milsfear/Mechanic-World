extends RefCounted

signal produced(item: StringName)
const ITEMS := {&"mount":"Монтажная рама", &"fasteners":"Крепёж", &"axle":"Вал", &"actuator":"Электропривод", &"circuit":"Электросхема", &"cell":"Фотоэлемент", &"inverter":"Инвертор", &"blade":"Лопасть", &"winding":"Обмотка", &"turbine":"Турбина", &"lining":"Футеровка", &"bit":"Буровая коронка", &"roller":"Ролик", &"strip":"Лента", &"hydraulic":"Гидроцилиндр",
	&"fuse":"Предохранитель",
	&"starter":"Пускатель",
	&"thermo":"Термодатчик",
	&"coupler":"Муфта",
	&"crucible":"Тигель",
	&"reducer":"Редуктор",
	&"radiator":"Радиатор",
	&"servo":"Сервомотор",
	&"winch":"Лебёдка",
	&"robot":"Манипулятор",
	&"ore":"Железная руда", &"ingot":"Железный слиток", &"gear":"Шестерни",
	&"copper_ore":"Медная руда", &"copper":"Медный слиток", &"wire":"Проволока", &"coil":"Катушки",
	&"sand":"Песок", &"glass":"Лобовое стекло", &"wheel":"Колесо",
	&"chassis":"Шасси", &"motor":"Моторы", &"car":"Автомобили",
	&"coal":"Уголь", &"part":"Детали",
	&"magnet":"Магниты", &"rubber":"Резина", &"bearing":"Подшипники",
	&"electronics":"Электроника", &"fuel":"Топливо",
	&"timber":"Брёвна", &"fe_dust":"Железный концентрат", &"cu_dust":"Медный концентрат"}
const LIMIT := 8
const STORAGE := 100
var input: StringName
var output: StringName
var required := 0
var seconds := 0.0
var elapsed := 0.0
var stock := {}
var capacity := STORAGE
var extractor := false
var ore_only := false
var coal_only := false
var fuel_only := false
var relay := false
var relay_site: WeakRef
const RELAY_BUFFER := 3
var recipe := {}
var running := false
var batch := 1
var next_output := 0
var state := ""


func _init(raw: StringName, amount: int, product: StringName, duration: float) -> void:
	for key in ITEMS:
		stock[key] = 0
	input = raw
	required = amount
	if amount:
		recipe[raw] = amount
	output = product
	seconds = duration


func total() -> int:
	var sum := 0
	for quantity in stock.values():
		sum += quantity
	return sum


func accepts(item: StringName) -> bool:
	if extractor:
		return false
	if fuel_only:
		return item==&"coal" or (not coal_only and item==&"fuel")
	if relay:
		return ITEMS.has(item) and (output.is_empty() or output == item)
	if ore_only:
		return item in [&"ore", &"copper_ore"]
	return ITEMS.has(item) and (output.is_empty() or recipe.has(item) or (recipe.is_empty() and output==item))


func input_label() -> String:
	if extractor:
		return "нет входа"
	if fuel_only:
		return "уголь" if coal_only else "уголь или топливо"
	if not recipe.is_empty():
		var parts := PackedStringArray()
		for key in recipe:
			parts.append("%s ×%d" % [ITEMS[key],recipe[key]])
		return " + ".join(parts)
	if ore_only:
		return "железная или медная руда"
	return ITEMS.get(output,"любой груз")


func room(item: StringName) -> bool:
	if relay:
		return accepts(item) and waiting() < RELAY_BUFFER
	if output.is_empty():
		return accepts(item) and total() < capacity
	return accepts(item) and stock[item] < LIMIT


# The stock ledger includes cargo already travelling on all outbound belts.
func waiting() -> int:
	var site = relay_site.get_ref() if relay_site else null
	return site.available(output) if site and not output.is_empty() else total()


func ready_to_make() -> bool:
	for key in recipe:
		if stock[key] < recipe[key]:
			return false
	return true


func tick(delta: float, powered: bool) -> void:
	running = false
	if relay:
		state = "Передача" if total() else "Ожидание"
	elif output.is_empty():
		state = "Заполнен" if total() >= capacity else "Хранение"
	elif not powered:
		state = "Нет питания"
	elif stock[output] + batch > LIMIT:
		state = "Выход заполнен"
	elif not ready_to_make():
		state = "Ожидание сырья"
	else:
		running = true
		elapsed += delta
		if elapsed >= seconds:
			elapsed -= seconds
			for key in recipe:
				stock[key] -= recipe[key]
			stock[output] += batch
			produced.emit(output)
		state = "Цикл %d%%" % int(100 * elapsed / seconds)


func description() -> String:
	if relay:
		return "Сначала подведите ленту" if output.is_empty() else "%s   •   %s   в очереди %d" % [state,ITEMS[output],waiting()]
	if output.is_empty():
		var lines := PackedStringArray(["%s   %d / %d" % [state,total(),capacity]])
		var row := ""
		for key in ITEMS:
			if stock[key] == 0:
				continue
			var part := "%s %d" % [ITEMS[key],stock[key]]
			if row.is_empty():
				row = part
			else:
				lines.append(row + "    •    " + part)
				row = ""
		if not row.is_empty():
			lines.append(row)
		return "\n".join(lines)
	var text := "%s %d/%d" % [ITEMS[output],stock[output],LIMIT]
	if not recipe.is_empty():
		var parts := PackedStringArray()
		for key in recipe:
			parts.append("%s %d/%d" % [ITEMS[key],stock[key],recipe[key]])
		var inputs := "   +   ".join(parts)
		if parts.size()==4:
			inputs = "%s   +   %s\n%s   +   %s" % [parts[0],parts[1],parts[2],parts[3]]
		text = inputs + "\n→   " + text
	return "%s   ·   %.1f с%s\n%s" % [state,seconds,"   ×%d" % batch if batch>1 else "",text]
