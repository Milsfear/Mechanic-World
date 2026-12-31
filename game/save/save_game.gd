extends Node

const Factory = preload("res://game/building/factory.gd")
const Belt = preload("res://game/production/belt.gd")
const VERSION := 1
const MAGIC := 0x4d575331
var path := "user://island.mws"
var confirmation := ConfirmationDialog.new()
@onready var player := $"../Player"
@onready var pivot := $"../Player/Pivot"
@onready var inventory := $"../Player/Inventory"
@onready var island := $"../Island"
@onready var builder := $"../Construction"
@onready var hud := $"../HUD"


func _ready() -> void:
	confirmation.process_mode = Node.PROCESS_MODE_ALWAYS
	confirmation.title = "Загрузка острова"
	confirmation.dialog_text = "Загрузить сохранение?\nНесохранённые изменения будут потеряны."
	confirmation.ok_button_text = "Загрузить"
	confirmation.cancel_button_text = "Отмена"
	confirmation.get_ok_button().custom_minimum_size = Vector2(146,42)
	confirmation.get_cancel_button().custom_minimum_size = Vector2(146,42)
	confirmation.add_theme_stylebox_override("panel",preload("res://game/ui/workshop_art.gd").window(18))
	hud.style_button(confirmation.get_ok_button())
	hud.style_button(confirmation.get_cancel_button())
	confirmation.get_cancel_button().focus_mode = Control.FOCUS_ALL
	confirmation.get_ok_button().focus_mode = Control.FOCUS_ALL
	add_child(confirmation)
	confirmation.confirmed.connect(confirm_action)
	

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F6:
			ask_save()
		elif event.keycode == KEY_F9:
			ask_load()


var selected_slot := ""

func ask_save():
	selected_slot = ""
	confirmation.title = "Сохранить игру?"
	confirmation.dialog_text = "Текущий мир станет последним сохранением. Останутся пять записей вместе с новой."
	confirmation.ok_button_text = "Сохранить"
	show_confirmation()


func show_confirmation():
	pivot.release_cursor()
	confirmation.popup_centered()
	confirmation.get_cancel_button().grab_focus()


func confirm_action():
	if selected_slot.is_empty():
		save_game()
	else:
		load_game(selected_slot)


func ask_load():
	var menu = $"../Transport"
	menu.page("Загрузить игру")
	var count := 0
	for suffix in ["",".bak",".2",".3",".4"]:
		var slot = path+suffix
		if read_slot(slot).is_empty():
			continue
		var date = Time.get_datetime_dict_from_unix_time(FileAccess.get_modified_time(slot)+Time.get_time_zone_from_system().bias*60)
		var stamp = "%02d.%02d.%04d   %02d:%02d:%02d" % [date.day,date.month,date.year,date.hour,date.minute,date.second]
		count += 1
		menu.button(("Последнее сохранение" if count==1 else "Сохранение %d" % count)+"   •   "+stamp,choose_slot.bind(slot,stamp))
	if count==0:
		menu.note("Сохранений пока нет")
	menu.return_button(menu.settings)


func choose_slot(slot,stamp):
	$"../Transport".close()
	selected_slot = slot
	confirmation.title = "Загрузка острова"
	confirmation.dialog_text = "Загрузить %s? Несохранённые изменения будут потеряны." % stamp
	confirmation.ok_button_text = "Загрузить"
	show_confirmation()


func snapshot() -> Dictionary:
	var sites := get_tree().get_nodes_in_group("buildings")
	var records := []
	for site in sites:
		var record := {"kind":site.type_id,"pose":site.transform,"paid":site.paid,
			"work":site.work.duplicate(),"enabled":site.enabled,"tier":site.tier,"burn":site.burn}
		if site.processor:
			record.stock = site.processor.stock.duplicate()
			if site.processor.relay:
				record.product = site.processor.output
			record.elapsed = site.processor.elapsed
			record.next_output = site.processor.next_output
		records.append(record)
	var lines := []
	for belt in get_tree().get_nodes_in_group("belts"):
		lines.append({"electric":belt.electric,"from":sites.find(belt.source),"to":sites.find(belt.destination),
			"slots":belt.slots.duplicate(),"tier":belt.tier,"work":belt.work.duplicate(),"item":belt.item,"paid":belt.paid,"travel":belt.travel})
	var remaining := []
	var amounts := {}
	for item in get_tree().get_nodes_in_group("deposits"):
		if not item.is_queued_for_deletion():
			remaining.append(item.get_meta("index"))
			amounts[item.get_meta("index")] = item.amount
	var cables := []
	for edge in $"../Grid".cables:
		cables.append([sites.find(edge[0]),sites.find(edge[1])])
	return {"transport":$"../Transport".snapshot(sites),"cables":cables,"spools":$"../Grid".spools,"version":VERSION, "player":player.position, "facing":player.get_node("Mechanic").rotation.y,
		"inventory":inventory.counts.duplicate(), "learned":builder.learned,"level":builder.level, "buildings":records,
		"belts":lines, "remaining":remaining,"amounts":amounts,"regrowth":island.regrowth.duplicate(), "free":pivot.top_level, "view":pivot.transform,
		"pitch":pivot.arm.rotation.x, "distance":pivot.distance}


func read_slot(file_path: String) -> Dictionary:
	var file := FileAccess.open(file_path,FileAccess.READ)
	if not file or file.get_length() < 12 or file.get_length() > 16777216:
		return {}
	if file.get_32() != MAGIC:
		return {}
	var checksum := file.get_32()
	var bytes := file.get_buffer(file.get_length()-8)
	if hash(bytes) != checksum:
		return {}
	# No serialized objects or executable resources are accepted.
	var data = bytes_to_var(bytes)
	return data if data is Dictionary and valid_header(data) else {}


func valid_header(data: Dictionary) -> bool:
	if data.get("version") != VERSION:
		return false
	if not data.has_all(["player","facing","inventory","level","buildings","belts",
			"remaining","free","view","pitch","distance"]):
		return false
	if not data.player is Vector3 or not data.player.is_finite() or not data.view is Transform3D:
		return false
	if not data.inventory is Dictionary or not data.inventory.has_all([&"wood",&"stone"]):
		return false
	if not data.level is int or data.level < 0 or data.level > builder.MILESTONES.size():
		return false
	if not data.remaining is Array or not data.buildings is Array or not data.belts is Array:
		return false
	for index in data.remaining:
		if not index is int or index < 0 or index >= island.placements.size():
			return false
	if not data.view.is_finite() or is_zero_approx(data.view.basis.determinant()) or not data.free is bool:
		return false
	for value in [data.facing,data.pitch,data.distance]:
		if not (value is float or value is int) or not is_finite(value):
			return false
	if data.distance<=0 or not data.get("cables",[]) is Array or not data.get("transport",{}) is Dictionary:
		return false
	return data.get("spools",0) is int and data.get("spools",0)>=0


func save_game() -> bool:
	if $"../Transport".ferry:
		hud.notify_player("Сохранение доступно после высадки")
		return false
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return failed_save()
	var bytes := var_to_bytes(snapshot())
	file.store_32(MAGIC)
	file.store_32(hash(bytes))
	file.store_buffer(bytes)
	file.close()
	if read_slot(temp).is_empty():
		return failed_save()
	# Keep the last readable version even if the primary file was damaged.
	if not read_slot(path).is_empty():
		for pair in [[".3",".4"],[".2",".3"],[".bak",".2"],["",".bak"]]:
			if FileAccess.file_exists(path+pair[0]) and DirAccess.rename_absolute(path+pair[0],path+pair[1]) != OK:
				return failed_save()
	elif FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return failed_save()
	if DirAccess.rename_absolute(temp,path) != OK:
		return failed_save()
	hud.notify_player("Игра сохранена")
	return true


func failed_save() -> bool:
	hud.notify_player("Не удалось записать сохранение")
	return false


func load_game(slot := "") -> bool:
	confirmation.hide()
	for file_path in ([slot] if slot!="" else [path,path+".bak",path+".2",path+".3",path+".4"]):
		var data := read_slot(file_path)
		if not data.is_empty() and restore(data):
			var result := "Игра загружена" if file_path == path or slot!="" else "Загружена резервная копия"
			if $"../Grid".recovered>0:
				result+="   •   Возвращено проводов %d" % $"../Grid".recovered
			hud.notify_player(result)
			return true
	hud.notify_player("Нет исправного сохранения")
	return false


func valid_work(state,rank,maximum):
	if not state is Dictionary:
		return false
	if state.is_empty():
		return true
	return state.has_all(["left","duration","upgrade"]) and state.duration is float and state.left is float and state.upgrade is bool and state.left>0 and state.left<=state.duration and (not state.upgrade or rank<maximum)


func stage_network(data: Dictionary, staged: Array) -> bool:
	if not data.get("learned",data.level) is int or data.get("learned",data.level)<0 or data.get("learned",data.level)>data.level:
		return false
	for record in data.buildings:
		if not record is Dictionary or not record.has_all(["kind","pose","paid","enabled"]):
			return false
		if not record.kind is int or record.kind < 0 or record.kind >= Factory.CATALOG.size() or record.kind == Factory.Kind.BELT:
			return false
		if not record.pose is Transform3D or not record.pose.is_finite() or is_zero_approx(record.pose.basis.determinant()):
			return false
		if not record.paid is Dictionary or not record.enabled is bool:
			return false
		var fuel = record.get("burn",0.0)
		if not fuel is float or not is_finite(fuel) or fuel<0 or fuel>180:
			return false
		var site := Factory.new()
		site.burn = minf(fuel,1.0) if record.kind==Factory.Kind.DYNAMO else fuel
		# Keep an old inland dock's inventory, local belts and truck endpoints intact.
		var old_port: bool = record.kind==Factory.Kind.PORT and not data.has("learned")
		site.setup(Factory.Kind.STORE if old_port else record.kind)
		site.transform = record.pose
		site.paid = record.paid
		site.enabled = record.enabled
		builder.add_child(site)
		site.finish()
		staged.append(site)
		var tier = record.get("tier",1)
		if not tier is int or tier < 1 or tier > site.max_tier():
			return false
		site.set_tier(tier)
		if not valid_work(record.get("work",{}),tier,site.max_tier()):
			return false
		if record.get("work",{}):
			builder.begin_work(site,false,record.work)
		if site.processor:
			if not record.has("stock") and site.type_id in [Factory.Kind.STATION,Factory.Kind.POLE]:
				continue
			var next_output = record.get("next_output",0)
			if not next_output is int or next_output<0:
				return false
			site.processor.next_output = next_output
			if not record.get("stock") is Dictionary:
				return false
			# Older saves predate automotive components and hand crafting.
			for key in [&"chassis",&"motor",&"car",&"coal",&"part",&"magnet",&"rubber",&"bearing",&"electronics",&"fuel",&"timber",&"fe_dust",&"cu_dust"]:
				if not record.stock.has(key):
					record.stock[key] = 0
			for component in inventory.COMPONENTS:
				if not record.stock.has(component):
					record.stock[component] = 0
			if not record.stock.has_all(site.processor.stock.keys()):
				return false
			for quantity in record.stock.values():
				if not quantity is int or quantity<0:
					return false
			if site.processor.relay:
				var product = record.get("product",&"")
				if not product is StringName or (product!=&"" and not site.processor.ITEMS.has(product)):
					return false
				site.processor.output = product
			if not record.get("elapsed") is float or not is_finite(record.elapsed) or record.elapsed < 0 or record.elapsed > site.processor.seconds:
				return false
			site.processor.stock = record.stock
			site.processor.elapsed = record.elapsed
	if not data.has("learned") and data.buildings.any(func(v): return v.kind==Factory.Kind.PORT):
		var replacement = Factory.new()
		replacement.setup(Factory.Kind.PORT)
		replacement.position = island.QUAYS[0]
		replacement.paid = {&"wood":0,&"stone":0}
		builder.add_child(replacement)
		replacement.finish()
		staged.append(replacement)
	for line in data.belts:
		if not line is Dictionary or not line.has_all(["from","to","travel","paid"]):
			return false
		if not line.get("item",&"") is StringName:
			return false
		for index in [line.from,line.to]:
			if not index is int or index < 0 or index >= data.buildings.size():
				return false
		if builder.has_output(staged[line.from]) or not staged[line.from].processor:
			return false
		var belt := Belt.new()
		builder.add_child(belt)
		staged.append(belt)
		if not belt.route(staged[line.from],staged[line.to],true,line.get("item",&"")).is_empty():
			return false
		if not line.travel is float or not is_finite(line.travel) or not line.paid is Dictionary or line.travel < 0 or line.travel > belt.length_m + belt.entry + belt.exit_distance:
			return false
		if not line.get("electric",false) is bool:
			return false
		belt.electric = line.get("electric",false)
		belt.paid = line.paid
		belt.travel = line.travel
		if line.has("slots"):
			if not line.slots is Array or line.slots.size()>3:
				return false
			var previous = belt.length_m+belt.entry+belt.exit_distance+0.001
			for pos in line.slots:
				if not pos is float or not is_finite(pos) or pos<0 or pos>=previous:
					return false
				previous=pos
			if line.slots.size()>belt.source.available(belt.item):
				return false
			belt.slots = line.slots.duplicate()
		belt.finish()
		var rank = line.get("tier",1)
		if not rank is int or rank<1 or rank>belt.max_tier() or not valid_work(line.get("work",{}),rank,belt.max_tier()):
			return false
		belt.set_tier(rank)
		if line.get("work",{}):
			builder.begin_work(belt,false,line.work)
	for edge in data.get("cables",[]):
		if not edge is Array or edge.size()!=2:
			return false
		for i in edge:
			if not i is int or i<0 or i>=data.buildings.size() or not staged[i].terminal:
				return false
	var t = data.get("transport",{})
	if not $"../Transport".valid(t,staged.filter(func(n): return n is Factory)):
		return false
	return true


func restore(data: Dictionary) -> bool:
	if not valid_header(data):
		return false
	var amounts = data.get("amounts",{})
	if not amounts is Dictionary:
		return false
	for index in amounts:
		if not index is int or index<0 or index>=island.placements.size() or not amounts[index] is int or amounts[index]<1 or amounts[index]>8:
			return false
	var pending = data.get("regrowth",{})
	if not pending is Dictionary:
		return false
	var live = {}
	for index in data.remaining:
		if not index is int or index<0 or index>=island.placements.size() or live.has(index):
			return false
		live[index] = true
	for index in pending:
		if not index is int or index<0 or index>=island.placements.size() or (not island.is_renewable(index) and not island.is_rock(index)) or live.has(index):
			return false
		var delay = pending[index]
		if not (delay is float or delay is int) or not is_finite(delay) or delay<0 or delay>island.REGROW_SECONDS:
			return false
	for key in data.inventory:
		if not (key is String or key is StringName):
			return false
		var count = data.inventory[key]
		if not (count is int or count is float) or not is_finite(count) or count<0:
			return false
	# Construct all replacements before discarding anything from this session.
	var old := get_tree().get_nodes_in_group("belts") + get_tree().get_nodes_in_group("buildings")
	var staged := []
	if not stage_network(data,staged):
		for node in staged:
			node.free()
		return false
	if hud.menu.visible:
		builder.toggle_menu()
	builder.select(-1)
	$"../Transport".stop_mode()
	$"../Demolition".request = null
	$"../Demolition".details.hide()
	$"../Grid".switch_request = null
	player.cancel_work()
	if is_instance_valid(player.target):
		player.target.marker.hide()
	player.target = null
	hud.prompt.hide()
	for node in old:
		node.free()
	for item in get_tree().get_nodes_in_group("deposits"):
		item.free()
	for index in data.remaining:
		island.spawn_deposit(index,amounts.get(index,0))
	if not data.has("amounts") and data.has("learned"):
		for i in range(island.fiber_start,island.home_tree_start):
			if island.placements[i].region<=data.get("transport",{}).get("islands",0):
				island.spawn_deposit(i)
				live[i] = true
	if not data.has("learned"):
		for i in range(island.legacy_count,island.home_tree_start):
			if island.placements[i].region<=data.get("transport",{}).get("islands",0):
				island.spawn_deposit(i)
				live[i] = true
	player.position = data.player
	island.load_regrowth(pending,live,data.get("transport",{}).get("islands",0))
	player.velocity = Vector3.ZERO
	player.get_node("Mechanic").rotation.y = data.facing
	pivot.release_cursor()
	pivot.top_level = data.free
	pivot.transform = data.view
	pivot.arm.rotation.x = data.pitch
	pivot.distance = data.distance
	pivot.camera.position.z = data.distance
	builder.level = data.level
	builder.learned = data.get("learned",data.level)
	hud.update_unlocks(Factory.CATALOG,mini(builder.level,builder.learned))
	for kind in inventory.counts:
		inventory.counts[kind] = data.inventory.get(kind,0)
		hud.pickup(kind,inventory.counts[kind],0)
	$"../Grid".restore_cables(data,staged)
	$"../Transport".restore(data.get("transport",{}),staged)
	player.select_nearest()
	return true
