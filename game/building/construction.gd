extends Node3D

signal built

const Belt = preload("res://game/production/belt.gd")
const Factory = preload("res://game/building/factory.gd")
var selected_item: StringName
var linking := false
var source: Factory
var belt: Belt
var guide := MeshInstance3D.new()
@onready var hud := $"../HUD"
@onready var inventory := $"../Player/Inventory"
@onready var pivot := $"../Player/Pivot"
var preview: Factory
var tint := StandardMaterial3D.new()
var click: Variant = null
var level := 0
var learned := 0
const MILESTONES := [&"copper", &"wire", &"coil"]


func _ready() -> void:
	guide.mesh = BoxMesh.new()
	guide.material_override = tint
	guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(guide)
	guide.hide()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hud.create_menu(select, toggle_menu)
	hud.update_unlocks(Factory.CATALOG,mini(level,learned))
	hud.toggle.pressed.connect(toggle_menu)


func record_product(item: StringName) -> void:
	if level<MILESTONES.size() and item==MILESTONES[level]:
		level += 1


func toggle_menu() -> void:
	if $"../Transport".tutorial.active() and not hud.menu.visible:
		return
	var was_open = hud.menu.visible
	select(-1)
	if was_open:
		hud.menu.hide()
	else:
		pivot.release_cursor()
		hud.menu.open()
	hud.toggle.text = "Закрыть   [B]" if hud.menu.visible else "Строить   [B]"


func select(index: int, repeat_placement := false) -> void:
	if index>=0 and ($"../Transport".tutorial.active() or not can_build(index)):
		return
	click = null
	selected_item = &""
	guide.hide()
	if belt:
		belt.queue_free()
		belt = null
	linking = index == Factory.Kind.BELT
	if linking:
		belt = Belt.new()
		add_child(belt)
	source = null
	if preview:
		preview.queue_free()
		preview = null
	hud.build_status.visible = index >= 0
	hud.prompt.visible = index < 0 and $"../Player".target != null
	hud.menu.leave()
	hud.toggle.text = "Строить   [B]"
	if index < 0 or linking:
		return
	preview = Factory.new()
	if index == Factory.Kind.PORT and not repeat_placement:
		$"../Transport".focus_quay()
	if index==Factory.Kind.WATER and not repeat_placement:
		$"../Transport".jump($"../Island".STREAM_FOCUS)
	preview.setup(index)
	add_child(preview)
	preview.hide()
	for mesh in preview.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = tint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _unhandled_input(event: InputEvent) -> void:
	if $"../Transport".tutorial.active() or $"../Transport".shade.visible or $"../Demolition".shade.visible or $"../SaveGame".confirmation.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_B:
			hud.sound.cue(&"click")
			toggle_menu()
		elif event.keycode == KEY_ESCAPE and (preview or linking or hud.menu.visible):
			select(-1)
			get_viewport().set_input_as_handled()
		elif hud.menu.visible and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
			select(event.physical_keycode - KEY_1)
		elif preview and event.physical_keycode == KEY_R:
			preview.rotate_y(PI / 2)
	elif (preview or linking) and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not pivot.rotating and not pivot.panning:
			click = event.position


func _physics_process(_delta: float) -> void:
	if $"../Transport".tutorial.active() or $"../Transport".shade.visible or $"../Demolition".shade.visible or $"../SaveGame".confirmation.visible:
		click = null
		return
	if not preview and not linking:
		return
	var screen: Vector2 = click if click != null else get_viewport().get_mouse_position()
	var place := click != null
	click = null
	var camera := get_viewport().get_camera_3d()
	var origin := camera.project_ray_origin(screen)
	var end := origin + camera.project_ray_normal(screen) * 600
	if linking:
		plan_belt(origin,end,place)
		return
	var ray := PhysicsRayQueryParameters3D.create(origin, end, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	# A ray through a shared triangle edge can miss both terrain faces.
	if hit.is_empty():
		var offset := Vector3(0.003,0,0.001)
		hit = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin+offset,end+offset,2))
	preview.visible = not hit.is_empty()
	var reason := "Выберите сушу"
	if preview.visible:
		preview.position = hit.position
		reason = validate_site()
	var valid := reason.is_empty()
	tint.albedo_color = Color(0.13,1,0.54,0.48) if valid else Color(1,0.16,0.08,0.53)
	var hint: String = $"../Grid".hint(preview) if preview.visible else ""
	if preview.type_id == Factory.Kind.CORNER:
		hint = "Подведите ленты через B → 7"
	if preview.visible and preview.type_id==Factory.Kind.DRILL:
		hint = "Медная руда" if $"../Island".on_vein(preview.position,true) else "Железо"
	if preview.visible and preview.type_id in [Factory.Kind.MINE, Factory.Kind.COPPER_MINE]:
		var copper := preview.type_id == Factory.Kind.COPPER_MINE
		hint += "   •   " + ("Жила  ×2" if $"../Island".on_vein(preview.position,copper) else "Вне жилы")
	var instruction := "ЛКМ   Построить" if valid else reason
	if not hint.is_empty():
		instruction += "   •   " + hint
	hud.build_status.text = instruction + "   •   R   Повернуть   •   Esc   Отмена"
	hud.build_status.modulate = Color("98ffbf") if valid else Color("ffc19c")
	if place and not valid:
		hud.notify_player(reason)
	if place and valid:
		commit()


func validate_site() -> String:
	var space := get_world_3d().direct_space_state
	var dock = $"../Transport"
	var region: int = $"../Island".region(preview.position)
	var anchor: Vector3 = $"../Island".QUAYS[region]
	var price = Factory.CATALOG[preview.type_id].cost.credits
	if inventory.counts.credits<price:
		return "Нужно %d $   •   В наличии %d $" % [price,inventory.counts.credits]
	var land = $"../Island"
	var stream_z = land.stream_z(preview.position.x)
	if preview.type_id==Factory.Kind.WATER:
		if absf(preview.position.z-stream_z)>land.STREAM_HALF_WIDTH or not land.on_stream(preview.position.x):
			return "Поставьте колесо на реку главного острова"
		preview.position.z = stream_z
		preview.rotation.y = -atan(land.stream_z(preview.position.x+0.5)-land.stream_z(preview.position.x-0.5))
	elif region==0:
		# A bend can reach the corner of a long building even when its centre is clear.
		var half_size: Vector3 = preview.footprint.size * 0.5
		if absf(preview.basis.z.z)<0.5:
			half_size = Vector3(half_size.z,half_size.y,half_size.x)
		for offset in [-half_size.x,0.0,half_size.x]:
			if absf(preview.position.z-land.stream_z(preview.position.x+offset))<land.STREAM_HALF_WIDTH+half_size.z:
				return "Русло реки"
	if preview.type_id==Factory.Kind.DRILL:
		var match_found := false
		for vein in get_tree().get_nodes_in_group("veins"):
			if Vector2(vein.global_position.x,vein.global_position.z).distance_to(Vector2(preview.position.x,preview.position.z))<=2.0:
				preview.position = vein.global_position
				match_found = true
				break
		if not match_found:
			return "Поставьте бур на железную или медную жилу"
	if preview.type_id==Factory.Kind.SAND and not $"../Island".on_sand(preview.position):
		return "Поставьте карьер на светлый песок у моря"
	if preview.type_id==Factory.Kind.SAW and not Factory.Small.find_tree(preview,null):
		return "Нужны деревья в радиусе 10 м"
	if preview.type_id in [Factory.Kind.MINE,Factory.Kind.COPPER_MINE] and not $"../Island".on_vein(preview.position,preview.type_id==Factory.Kind.COPPER_MINE):
		return "Нужна жила соответствующей руды"
	if preview.type_id == Factory.Kind.PORT:
		if dock.port(region,true):
			return "Порт уже построен"
		if preview.position.distance_to(anchor) > 8:
			return "Выберите площадку у пирса"
		preview.position = anchor
		preview.rotation.y = 0 if region==0 else PI
	elif preview.position.distance_to(anchor) < 5:
		return "Площадка порта"
	if preview.type_id == Factory.Kind.PORT:
		var check := PhysicsShapeQueryParameters3D.new()
		check.shape = preview.footprint
		check.transform = preview.global_transform.translated(Vector3.UP*2.5)
		check.collision_mask = 5
		if not space.intersect_shape(check,1).is_empty():
			return "Освободите площадку порта"
		return "" if inventory.can_pay(Factory.CATALOG[preview.type_id].cost) else "Не хватает ресурсов"
	var size := preview.footprint.size
	# Sample the centre, edges and corners against the actual terrain mesh.
	var high := preview.position.y
	var low := high
	for x in [-0.5, 0, 0.5]:
		for z in [-0.5, 0, 0.5]:
			var p := preview.to_global(Vector3(x * size.x, 0, z * size.z))
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP*10, p - Vector3.UP*10, 2)
			var ground := space.intersect_ray(ray)
			if ground.is_empty() or ground.position.y < 0.35:
				return "Слишком близко к воде"
			high = maxf(high, ground.position.y)
			low = minf(low, ground.position.y)
	if high - low > 0.65:
		return "Слишком крутой склон"
	preview.position.y = (high + low) * 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = preview.footprint
	query.transform = preview.global_transform.translated(Vector3.UP * (size.y * 0.5 - 0.35))
	query.collision_mask = 5
	query.margin = 0.1
	if not space.intersect_shape(query, 1).is_empty():
		return "Место занято"
	if not inventory.can_pay(Factory.CATALOG[preview.type_id].cost):
		return "Нужно: "+inventory.missing(Factory.CATALOG[preview.type_id].cost)
	return ""


func can_build(kind: int) -> bool:
	if not $"../Transport".energy.known(kind):
		hud.notify_player("Сначала изучите технологию на компьютере")
		return false
	return Factory.CATALOG[kind].get("unlock",0)<=mini(level,learned)


func commit() -> void:
	if not preview or not can_build(preview.type_id):
		return
	if not inventory.pay(Factory.CATALOG[preview.type_id].cost):
		return
	for mesh in preview.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = null
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	preview.paid = Factory.CATALOG[preview.type_id].cost.duplicate()
	preview.finish()
	begin_work(preview,false)
	hud.sound.cue(&"build")
	built.emit()
	var placed := preview
	preview = null
	if placed.type_id==Factory.Kind.DYNAMO:
		select(-1)
		return
	select(placed.type_id,true)
	if preview:
		preview.rotation = placed.rotation


func plan_belt(origin: Vector3, end: Vector3, place: bool) -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end,7))
	guide.hide()
	var site := hit.get("collider") as Factory
	if hit and hit.collider.is_in_group("shop"):
		site = $"../Transport".port()
	$"../Demolition".highlight(site)
	var reason := "ЛКМ   Выберите источник"
	if source:
		var cargo := source.processor.output if not source.processor.output.is_empty() else selected_item
		reason = "%s   •   %s   →   Выберите получателя" % [source.title,Belt.Processor.ITEMS.get(cargo,"Выберите груз")]
	var valid := false
	if not inventory.can_pay(Factory.CATALOG[Factory.Kind.BELT].cost):
		reason = "Не хватает $ на конвейер" if inventory.counts.credits<Factory.CATALOG[Factory.Kind.BELT].cost.credits else "Нужно: "+inventory.missing(Factory.CATALOG[Factory.Kind.BELT].cost)
	elif site and site.is_in_group("buildings"):
		if not site.work.is_empty():
			reason = "Дождитесь окончания работ"
		elif not source:
			if site.processor and site.processor.relay and site.processor.output.is_empty():
				reason = "Сначала подведите входящую ленту"
			elif not site.processor:
				reason = "Нет выхода продукции"
			elif has_output(site):
				reason = "Все выходы заняты"
			else:
				valid = true
				reason = "ЛКМ   %s   •   Выходы %d/%d" % [site.title,site.outgoing.size(),3]
				if place:
					source = site
					if site.processor.output.is_empty():
						$"../Transport".choose_item(site)
		else:
			reason = belt.route(source,site,false,selected_item)
			var cost: Dictionary = Factory.CATALOG[Factory.Kind.BELT].cost
			if reason.is_empty() and not inventory.can_pay(cost):
				reason = "Не хватает ресурсов"
			if belt.length_m > 0:
				guide.global_transform = belt.global_transform
				guide.mesh.size = belt.shape.size
				tint.albedo_color = Color(0.13,1,0.54,0.55) if reason.is_empty() else Color(1,0.16,0.08,0.55)
				guide.show()
			if reason.is_empty():
				valid = true
				reason = "ЛКМ   %s   →   %s   •   %s" % [source.title,site.title,Belt.Processor.ITEMS[belt.item]]
				var grid = $"../Grid"
				if grid.poles.any(func(p): return grid.belt_in_range(belt,p)):
					reason += "   •   1 кВт"
				else:
					reason += "   •   Нужна опора у середины"
					tint.albedo_color = Color(1,0.65,0.08,0.65)
				if place and inventory.pay(cost):
					belt.paid = cost.duplicate()
					belt.finish()
					begin_work(belt,false)
					hud.sound.cue(&"build")
					belt = null
					select(Factory.Kind.BELT,true)
					return
	hud.build_status.modulate = Color("98ffbf") if valid else Color("ffdb94")
	hud.build_status.text = reason + "   •   Esc   Отмена"


func begin_work(site,upgrade: bool, saved: Dictionary={}) -> void:
	var duration := 1.6 if site.is_in_group("belts") else clampf(site.footprint.size.x*0.7+1,2.0,7.0)
	duration *= (0.8 if upgrade else 1.0)*[1.0,0.8,0.6][$"../Transport".home_rank-1]
	site.work = saved.duplicate() if saved else {"left":duration,"duration":duration,"upgrade":upgrade}
	var job = preload("res://game/building/work.gd").new()
	site.add_child(job)
	job.setup(site)


func has_output(site: Factory) -> bool:
	return site.outgoing.size() >= 3
