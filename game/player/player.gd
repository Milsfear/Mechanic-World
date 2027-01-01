extends CharacterBody3D

signal focus_changed(kind: StringName, amount: int)
const REACH := 3.0
@onready var pivot: Node3D = $Pivot
var target: StaticBody3D
var tools := false
var movement_lesson = preload("res://game/ui/movement_lesson.gd").new()
var tool_levels := {"axe":1,"pick":1}
var electric := false
var at_home := false
var at_shop := false
var working: StaticBody3D
var assisting := false
var hammer_time := 0.0
var duration := 0.0
var elapsed := 0.0
@onready var transport = $"../Transport"
@onready var hud = $"../HUD"
var crossing := 0.0
var probe := PhysicsShapeQueryParameters3D.new()


func _ready():
	# Both straight spans and turns use the conveyor collision layer.
	probe.shape = SphereShape3D.new()
	probe.shape.radius = 1.65
	probe.collision_mask = 4


func step_height() -> float:
	probe.transform = Transform3D(Basis.IDENTITY,global_position+Vector3.UP*0.8)
	var height := 0.0
	for hit in get_world_3d().direct_space_state.intersect_shape(probe,12):
		var site = hit.collider
		var point: Vector3 = site.to_local(global_position)
		var turn: bool = site.is_in_group("buildings")
		var extent: Vector3 = site.footprint.size/2 if turn else site.shape.size/2
		var gap := Vector2(maxf(0,absf(point.x)-extent.x),maxf(0,absf(point.z)-extent.z)).length()
		var weight := 1.0-smoothstep(0.16,0.93,gap)
		# Walking alongside the rail should not start a climb.
		if gap>0.42 and crossing<0.01:
			var local_motion: Vector3 = site.global_basis.inverse()*Vector3(velocity.x,0,velocity.z)
			if not turn and absf(local_motion.x)<0.2:
				continue
		var top: float = site.global_position.y+0.88 if turn else site.to_global(Vector3(0,0.22,point.z)).y
		var clearance := maxf(0,top-global_position.y)
		if not turn:
			var extra := 0.0
			for travel in site.slots:
				var dz := absf(point.z-(site.length_m*0.5+site.entry-travel))
				extra = maxf(extra,0.62*(1.0-smoothstep(0.45,1.55,dz)))
			clearance += extra
		height = maxf(height,weight*clearance)
	return height


func _physics_process(delta: float) -> void:
	if transport.harbor.opening<transport.harbor.EXIT_END:
		return
	if transport.ferry or transport.shade.visible or hud.menu.visible or $"../Demolition".shade.visible or $"../SaveGame".confirmation.visible:
		cancel_work()
		return
	var axis := Input.get_vector("move_left","move_right","move_forward","move_back")
	var direction := pivot.basis * Vector3(axis.x,0,axis.y)
	var pace := lerpf(5.0,2.55,clampf(crossing*1.6,0,1))
	if transport.kit.pushing:
		pace *= 0.75
	velocity.x = direction.x*pace
	velocity.z = direction.z*pace
	velocity.y = -0.5 if is_on_floor() else velocity.y-22*delta
	var before := position
	move_and_slide()
	# Stop at shallow water until swimming is available.
	if position.y < -0.18:
		position = before
		velocity = Vector3.ZERO
	if not tools and not movement_lesson.done() and not axis.is_zero_approx():
		movement_lesson.record(axis,pivot.basis.inverse()*(position-before))
	var previous := crossing
	crossing = move_toward(crossing,step_height(),delta*7.0)
	$Mechanic.walk((position-before)*Vector3(1,0,1)/delta,delta,crossing,(crossing-previous)/delta)
	select_nearest()
	assisting = false
	$Mechanic.hammer.hide()
	if hud.build_status.visible or transport.mode!="":
		cancel_work()
		return
	if transport.kit.busy(axis,delta):
		cancel_work()
		return
	if tools and not target and not at_home and axis.is_zero_approx():
		for job in get_tree().get_nodes_in_group("active_jobs"):
			if job.is_queued_for_deletion() or job.target.work.is_empty():
				continue
			var site = job.target
			var span: Vector3 = site.shape.size if site.is_in_group("belts") else site.footprint.size
			var local: Vector3 = site.to_local(global_position).abs()-span*0.5
			if Vector2(maxf(0,local.x),maxf(0,local.z)).length()>1.8:
				continue
			assisting = true
			hud.prompt.text = "Удерживайте E   •   Молоток ×2"
			if Input.is_action_pressed("interact"):
				hammer_time += delta
				$Mechanic.work(&"hammer",true,hammer_time,site.global_position-global_position)
				job.update_job(delta)
			break
	if working:
		if target!=working or blocked_reason(target.kind)!="" or axis.length_squared()>0.01 or (electric and not transport.kit.powered(target)):
			cancel_work()
			return
		elapsed += delta
		$Mechanic.work(target.kind,tools,elapsed/duration,target.global_position-global_position,electric)
		hud.prompt.text = "%s   •   %d%%" % [hud.NAMES[target.kind],mini(100,int(100*elapsed/duration))]
		if elapsed>=duration:
			finish_work()
	elif Input.is_action_just_pressed("interact"):
		if at_shop:
			transport.shop()
		elif at_home:
			movement_lesson.remaining.clear()
			transport.workbench()
		elif target:
			var reason := blocked_reason(target.kind)
			if not reason.is_empty():
				hud.notify_player(reason)
				return
			if yield_count()==0:
				hud.notify_player("Нет места   •   Разгрузите вещи у дома [E]")
				return
			electric = transport.kit.powered(target)
			working = target
			elapsed = 0
			duration = work_duration(target,electric)


func work_duration(item,boosted:bool) -> float:
	if item.kind==&"fiber":
		return 0.8
	var vein = item.is_in_group("veins")
	var base = (2.0 if boosted else 4.0) if vein else (0.6 if boosted else 1.6)
	var tier = tool_levels.axe if item.kind==&"wood" else tool_levels.pick
	return base*([1.0,0.75,0.5][tier-1] if tools else 1.0)



func blocked_reason(kind: StringName) -> String:
	if not tools:
		return "Заберите инструменты в сундуке у дома [E]"
	if kind==&"copper_ore" and tool_levels.pick<2:
		return "Для меди нужна кирка II   •   Дом → Верстак"
	if transport.tutorial.active() and kind not in [&"wood",&"fiber"]:
		return "Сначала создайте мешок у дома"
	return ""


func yield_count() -> int:
	if blocked_reason(target.kind)!="":
		return 0
	var kind = target.kind
	var units: int = 2 if target.is_in_group("veins") else target.amount
	var boosted: bool = electric if working else transport.kit.powered(target)
	if boosted:
		if target.is_in_group("veins"):
			units = 5
	var mass: float = 6.0 if target.is_in_group("veins") else $Inventory.MASS[kind]
	var space: float = transport.carry_limit()-transport.burden()
	if transport.kit.can_load(kind):
		space = transport.kit.capacity()-transport.kit.mass()
	return clampi(floori((space+0.0001)/mass),0,units)


func show_action():
	if at_shop:
		hud.prompt.text = "[ E ]   Торговать"
	elif at_home:
		hud.prompt.text = "[ E ]   Войти в дом"
	elif target:
		var reason := blocked_reason(target.kind)
		if reason!="":
			hud.prompt.text = reason
			return
		var action := "Собрать"
		if tools and target.kind!=&"fiber":
			action = "Топор" if target.kind==&"wood" else "Кирка"
		if transport.kit.powered(target):
			action = "Электропила" if target.kind==&"wood" else "Отбойник"
		if transport.kit.can_load(target.kind):
			action += " → тележка" if transport.kit.metal else " → тачка"
		var count := yield_count()
		hud.prompt.text = "[ E ]   %s   •   %s +%d" % [action,hud.NAMES[target.kind],count] if count else "Нет места   •   Разгрузите вещи"


func cancel_work():
	$Mechanic.hammer.hide()
	working = null
	electric = false
	$Mechanic.saw.hide()
	$Mechanic.breaker.hide()
	$Mechanic.axe.hide()
	$Mechanic.pick.hide()
	show_action()


func finish_work():
	var count := yield_count()
	var kind = target.kind
	if count>0:
		hud.sound.cue(&"wood" if kind in [&"fiber",&"wood"] else &"stone")
		if transport.kit.can_load(kind):
			transport.kit.collect(kind,count)
		elif target.is_in_group("veins"):
			transport.pack[kind] = transport.pack.get(kind,0)+count
			hud.pickup(kind,0,count)
		else:
			$Inventory.collect(kind,count)
		if not target.is_in_group("veins"):
			target.amount -= count
			if target.amount<=0:
				target.deplete()
	cancel_work()
	select_nearest()


func select_nearest() -> void:
	var nearest: StaticBody3D
	var distance := REACH
	var focus := global_position + Vector3.UP
	var toward_camera := focus.direction_to(get_viewport().get_camera_3d().global_position)
	for item in get_tree().get_nodes_in_group("deposits"):
		var d_squared := global_position.distance_squared_to(item.global_position)
		if d_squared < 169 or item.obscured:
			item.update_occlusion(focus, toward_camera)
		if d_squared > REACH*REACH:
			continue
		var d := sqrt(d_squared)
		if d <= distance and not item.is_queued_for_deletion():
			nearest = item
			distance = d
	for vein in get_tree().get_nodes_in_group("veins"):
		var d := global_position.distance_to(vein.global_position)
		if d>distance:
			continue
		var occupied := false
		for site in get_tree().get_nodes_in_group("buildings"):
			if site.type_id in [site.Kind.MINE,site.Kind.COPPER_MINE,site.Kind.DRILL] and Vector2(site.position.x,site.position.z).distance_to(Vector2(vein.global_position.x,vein.global_position.z))<=2.0:
				occupied = true
				break
		if not occupied:
			nearest = vein
			distance = d
	at_home = transport.by_home()
	at_shop = not transport.tutorial.active() and not at_home and transport.trade.near() and transport.harbor.opening>=10
	if at_home or at_shop:
		nearest = null
	if target == nearest:
		if not working:
			show_action()
		return
	if is_instance_valid(target):
		target.marker.hide()
	target = nearest
	if target:
		target.marker.show()
		focus_changed.emit(target.kind,target.amount)
	else:
		focus_changed.emit(&"",0)
	show_action()
