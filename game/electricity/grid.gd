extends Node3D

const Factory = preload("res://game/building/factory.gd")
const SPAN := 14.0
const SERVICE := 10.0
const LIVE := Color("78ffba")
const DEAD := Color("ff987a")
const SHORTAGE := Color("ffcc59")

class Circuit:
	var capacity := 0
	var used := 0

var flow := preload("res://game/electricity/power_flow.gd").new()
var constrained := {}
var recovered := 0
var cables := []
var spools := 0
var migrating := false
var variable_sites := []
var dispatched := {}


func generation(site) -> int:
	match site.type_id:
		Factory.Kind.DYNAMO:
			return site.kw if site.burn>0 else 0
		Factory.Kind.GENERATOR,Factory.Kind.COAL_POWER:
			if site.burn<=0 and site.available(&"coal")<=0 and site.available(&"fuel")<=0:
				return 0
	return site.kw


func advance(delta):
	$"../Sun".light_energy = 0.94
	var changed := false
	for site in variable_sites:
		if not is_instance_valid(site) or not site.is_inside_tree() or not site.work.is_empty():
			continue
		if site.type_id==Factory.Kind.DYNAMO:
			site.burn = maxf(0,site.burn-delta)
			changed = changed or generation(site)!=site.output_kw
			continue
		if dispatched.has(site) and site.enabled:
			if site.burn<=0:
				for key in [&"coal",&"fuel"]:
					if site.available(key)>0:
						site.processor.stock[key] -= 1
						site.burn = 60.0 if key==&"coal" else 180.0
						break
			site.burn = maxf(0,site.burn-delta)
		changed = changed or generation(site)!=site.output_kw
	if changed:
		rebuild()


func connected(a, b) -> bool:
	return cables.has([a,b]) or cables.has([b,a])


func wire(a, b) -> String:
	if not a or not b or not a.work.is_empty() or not b.work.is_empty() or a == b or not a.terminal or not b.terminal:
		return "Выберите разные электрические объекты"
	if Factory.Kind.DYNAMO in [a.type_id,b.type_id] and Factory.Kind.POLE not in [a.type_id,b.type_id]:
		if b.type_id==Factory.Kind.DYNAMO:
			return wire(b,a) if a.kw<0 else "Выберите потребителя"
		if connected(a,b):
			cables.erase([a,b])
			spools += 1
			rebuild()
			return "Провод снят"
		if b.kw>=0 or separation(a,b)>SERVICE or cables.any(func(edge): return a in edge or b in edge):
			return "Нужен свободный потребитель в радиусе 10 м"
		if spools<1:
			return "Купите провод в морской лавке"
		spools -= 1
		cables.append([a,b])
		rebuild()
		return "Динамо подключено"
	if a.type_id != Factory.Kind.POLE:
		if b.type_id != Factory.Kind.POLE:
			return "Нужна опора"
		return wire(b,a)
	if connected(a,b):
		cables.erase([a,b])
		cables.erase([b,a])
		spools += 1
		rebuild()
		return "Провод снят"
	if b.type_id==Factory.Kind.DYNAMO and cables.any(func(edge): return b in edge):
		return "Динамо уже подключено"
	for endpoint in [a,b]:
		if endpoint.type_id == Factory.Kind.POLE and endpoint.wire_count >= endpoint.wire_limit():
			return "Лимит проводов %d   •   Опора ур. %d" % [endpoint.wire_limit(),endpoint.tier]
	if separation(a,b) > (SPAN if b.type_id == Factory.Kind.POLE else SERVICE+3*(a.tier-1)):
		return "Слишком далеко от опоры"
	for edge in cables:
		if b.type_id != Factory.Kind.POLE and b in edge:
			return "Сначала снимите старое подключение"
	if spools < 1:
		return "Купите провод в морской лавке"
	spools -= 1
	cables.append([a,b])
	rebuild()
	return "Провод установлен"


func restore_cables(data, sites) -> void:
	cables.clear()
	recovered = 0
	spools = data.get("spools",0)
	migrating = not data.has("cables")
	for pair in data.get("cables",[]):
		cables.append([sites[pair[0]],sites[pair[1]]])
	rebuild()
	if migrating:
		cables = links.duplicate()
		migrating = false
		rebuild()


var circuits: Dictionary = {}
var poles: Array[Factory] = []
var links: Array = []
var supply := 0
var load_kw := 0
var stopped := 0
var reach := Node3D.new()
var switch_request: Variant = null
var wires := MeshInstance3D.new()
var pulses := preload("res://game/electricity/pulses.gd").new()
@onready var hud := $"../HUD"


func _ready() -> void:
	add_child(reach)
	reach.hide()
	add_ring(SERVICE, LIVE)
	add_ring(SPAN, SHORTAGE)
	add_child(wires)
	add_child(pulses)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wires.material_override = mat
	$"../Construction".built.connect(rebuild)


func separation(a: Node3D, b: Node3D) -> float:
	var d := a.global_position - b.global_position
	return Vector2(d.x, d.z).length()


func full(site) -> bool:
	return site.type_id==Factory.Kind.POLE and site.wire_count>=site.wire_limit()


func count_pair(pair):
	for endpoint in pair:
		if endpoint.type_id==Factory.Kind.POLE:
			endpoint.wire_count+=1


func rebuild() -> void:
	for edge in cables.duplicate():
		if not is_instance_valid(edge[0]) or not is_instance_valid(edge[1]) or not edge[0].is_inside_tree() or not edge[1].is_inside_tree():
			cables.erase(edge)
			spools += 1
	variable_sites.clear()
	dispatched.clear()
	circuits.clear()
	poles.clear()
	links.clear()
	supply = 0
	load_kw = 0
	stopped = 0
	var buildings := get_tree().get_nodes_in_group("buildings")
	for site in buildings:
		if site.type_id == Factory.Kind.POLE:
			site.through_kw = 0
			site.local_kw = 0
			site.wire_count = 0
			if site.work.is_empty():
				poles.append(site)
	# Preserve the oldest cables of legacy maps and return excess wire.
	for pair in cables.duplicate():
		if full(pair[0]) or full(pair[1]):
			cables.erase(pair)
			spools+=1
			recovered+=1
			continue
		count_pair(pair)
	for pole in poles:
		if not circuits.has(pole):
			connect_poles(pole)
	# Attach each station once. Consumers never bridge separate networks.
	var generators := []
	for site in buildings:
		if site.kw > 0 and site.work.is_empty():
			if site.type_id in [Factory.Kind.GENERATOR,Factory.Kind.COAL_POWER,Factory.Kind.DYNAMO]:
				variable_sites.append(site)
			site.output_kw = generation(site)
			if site.type_id in [Factory.Kind.GENERATOR,Factory.Kind.COAL_POWER]:
				generators.append(site)
			else:
				attach_station(site)
	# Prefer fuel-free sources on paths of equal length.
	for site in generators:
		attach_station(site)
	if not migrating:
		for pair in cables:
			if pair[0] in poles and pair[1] in poles:
				links.append(pair)
	constrained.clear()
	flow.setup(poles,links)
	for site in buildings:
		if site.kw < 0 and site.work.is_empty():
			attach_consumer(site)
	# Later, smaller consumers may have taken the unused capacity.
	var bottlenecks := {}
	for site in constrained:
		var pole = constrained[site]
		if circuits[site].capacity == circuits[site].used:
			site.set_power(false,"Мало мощности",SHORTAGE)
			continue
		if not flow.reserve(pole,-site.kw):
			var ids := flow.limits(pole,poles)
			for id in ids:
				bottlenecks[poles[int(id)-1]] = id
			var label := "Лимит опоры №" + ", ".join(ids) if not ids.is_empty() else "Лимит сети"
			site.set_power(false,label,SHORTAGE)
			site.status = label + "\nДоступно %d из %d кВт" % [-site.kw-flow.missing_kw,-site.kw]
	for line in get_tree().get_nodes_in_group("belts"):
		if line.electric and line.work.is_empty():
			power_belt(line)
	for pole in poles:
		var live: bool = circuits[pole].capacity > 0
		pole.through_kw = flow.used(pole)
		var saturated := pole.through_kw==pole.kw_limit()
		var message := pole.load_caption() if live else "Нет тока"
		if pole in bottlenecks:
			message = "№%s • " % bottlenecks[pole] + message
		pole.set_power(live,message,SHORTAGE if saturated or pole in bottlenecks else (LIVE if live else DEAD))
	draw_wires()
	var active = flow.active_links(links)
	for pair in active:
		if pair[0].type_id in [Factory.Kind.GENERATOR,Factory.Kind.COAL_POWER]:
			dispatched[pair[0]] = true
	pulses.rebuild(active)
	hud.show_grid(load_kw, supply, stopped)


# The motor at the midpoint uses the local distribution range, not a cable socket.
func belt_in_range(line,pole):
	return separation(line,pole)<=SERVICE+3*(pole.tier-1)


func power_belt(line):
	var candidates := []
	for pole in poles:
		if belt_in_range(line,pole):
			candidates.append(pole)
	candidates.sort_custom(func(a,b): return separation(line,a)<separation(line,b))
	for pole in candidates:
		var circuit = circuits[pole]
		if circuit.used<circuit.capacity and flow.reserve(pole,1):
			pole.local_kw += 1
			circuit.used += 1
			load_kw += 1
			line.set_power(true,"1 кВт")
			return
	stopped += 1
	line.set_power(false,"Нет опоры у середины ленты" if candidates.is_empty() else "Нет питания • нужен 1 кВт")


func connect_poles(root: Factory) -> void:
	var circuit := Circuit.new()
	circuits[root] = circuit
	var queue: Array[Factory] = [root]
	while not queue.is_empty():
		var pole: Factory = queue.pop_back()
		for other in poles:
			if migrating and (full(pole) or full(other)):
				continue
			if not circuits.has(other) and (migrating or connected(pole,other)) and separation(pole,other) <= SPAN:
				circuits[other] = circuit
				if migrating:
					links.append([pole,other])
					count_pair([pole,other])
				queue.append(other)


func nearest(site: Factory) -> Factory:
	var best: Factory
	var best_rank := 3
	var distance := INF
	for pole in poles:
		if (migrating and full(pole)) or (not migrating and not connected(site,pole)):
			continue
		var d := separation(site,pole)
		if d > SERVICE + (pole.tier-1)*3:
			continue
		var circuit: Circuit = circuits[pole]
		var rank := 0
		if site.kw < 0 and circuit.capacity - circuit.used < -site.kw:
			rank = 1 if circuit.capacity > 0 else 2
		if rank < best_rank or (rank == best_rank and d < distance):
			best = pole
			distance = d
			best_rank = rank
	return best


func attach_station(site: Factory) -> void:
	var pole := nearest(site)
	if pole:
		circuits[site] = circuits[pole]
		links.append([site,pole])
		if migrating:
			count_pair([site,pole])
	if site.type_id==Factory.Kind.DYNAMO and not pole:
		if site.enabled and cables.any(func(pair): return pair[0]==site and pair[1].work.is_empty()):
			supply += site.output_kw
		site.set_power(site.enabled and site.output_kw>0,"+%d кВт" % site.output_kw if site.output_kw else "",LIVE if site.output_kw else DEAD)
		return
	if not site.enabled:
		site.set_power(false,"Выключена",DEAD)
	elif pole == null:
		site.set_power(false,"Провод [G]",DEAD)
	else:
		circuits[site].capacity += site.output_kw
		supply += site.output_kw
		if site.output_kw>0:
			site.set_power(true,"+%d кВт" % site.output_kw,LIVE)
		else:
			site.set_power(false,"" if site.type_id==Factory.Kind.DYNAMO else "Нет топлива [H]",SHORTAGE)


func attach_consumer(site: Factory) -> void:
	for pair in cables:
		if pair[1]==site and pair[0].type_id==Factory.Kind.DYNAMO and pair[0].work.is_empty():
			var source = pair[0]
			links.append(pair)
			if source.enabled and source.output_kw>=-site.kw:
				site.set_power(true,"%d кВт" % -site.kw,LIVE)
				load_kw -= site.kw
			else:
				site.set_power(false,"Нет тока" if -site.kw<=source.kw else "Нужно больше %d кВт" % source.kw,SHORTAGE)
				stopped += 1
			return
	var pole := nearest(site)
	if pole:
		links.append([site,pole])
		if migrating:
			count_pair([site,pole])
		circuits[site] = circuits[pole]
	if pole == null:
		site.set_power(false,"Провод [G]",DEAD)
	elif circuits[site].capacity == 0:
		site.set_power(false,"Нет тока",DEAD)
	elif circuits[site].used - site.kw > circuits[site].capacity:
		site.set_power(false,"Мало мощности",SHORTAGE)
	elif not flow.reserve(pole,-site.kw):
		constrained[site] = pole
	else:
		pole.local_kw -= site.kw
		circuits[site].used -= site.kw
		load_kw -= site.kw
		site.set_power(true,"%d кВт" % -site.kw,LIVE)
		return
	stopped += 1


func hint(site: Factory) -> String:
	if site.type_id==Factory.Kind.DYNAMO:
		return "E крутить   •   G подключить бур напрямую"
	if site.kw == 0 and site.type_id != Factory.Kind.POLE:
		return ""
	if site.type_id==Factory.Kind.POLE:
		return "3 провода   •   100 кВт   •   10 м / 14 м"
	return "G   Проложить провод после постройки"


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F):
		return
	if hud.menu.visible:
		return
	switch_request = get_viewport().get_mouse_position()


func _physics_process(delta: float) -> void:
	advance(delta)
	var preview: Factory = $"../Construction".preview
	reach.visible = preview != null and preview.visible and preview.type_id == Factory.Kind.POLE
	if reach.visible:
		reach.position = preview.position + Vector3.UP*0.2
	if switch_request == null:
		return
	var mouse: Vector2 = switch_request
	switch_request = null
	var camera := get_viewport().get_camera_3d()
	var start := camera.project_ray_origin(mouse)
	var ray := PhysicsRayQueryParameters3D.create(start, start + camera.project_ray_normal(mouse)*600, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.collider is Factory and hit.collider.kw > 0:
		switch_station(hit.collider)


func add_ring(radius: float, color: Color) -> void:
	var ring := TorusMesh.new()
	ring.outer_radius = radius + 0.045
	ring.inner_radius = radius - 0.045
	ring.rings = 96
	ring.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.albedo_color = Color(color, 0.55)
	ring.material = mat
	var guide := MeshInstance3D.new()
	guide.mesh = ring
	guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reach.add_child(guide)


func switch_station(site: Factory) -> void:
	site.enabled = not site.enabled
	rebuild()


# All sagging cable segments are batched into one mesh.
func draw_wires() -> void:
	wires.mesh = null
	if links.is_empty():
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for link in links:
		var a: Vector3 = link[0].terminal.global_position
		var b: Vector3 = link[1].terminal.global_position
		var side := (b-a).cross(Vector3.UP).normalized() * 0.045
		var up := Vector3.UP * 0.045
		var offsets := [side,up,-side,-up]
		var previous := a
		surface.set_color(Color("10354a").srgb_to_linear() if link[0].powered else Color("94483e").srgb_to_linear())
		for step in range(1,9):
			var t := step / 8.0
			var point := a.lerp(b,t) - Vector3.UP * sin(PI*t) * a.distance_to(b)*0.065
			for i in 4:
				var u: Vector3 = offsets[i]
				var v: Vector3 = offsets[(i+1)%4]
				for vertex in [previous+u,previous+v,point+v,previous+u,point+v,point+u]:
					surface.add_vertex(vertex)
			previous = point
	surface.generate_normals()
	wires.mesh = surface.commit()
