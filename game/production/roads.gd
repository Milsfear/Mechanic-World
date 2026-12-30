extends RefCounted

const Factory = preload("res://game/building/factory.gd")
var shoreline := {}
var t
var land


func _init(host):
	t = host
	land = host.land


func grid(id):
	var graph := AStarGrid2D.new()
	var center := Vector2i(land.CENTERS[id])
	var radius := 205 if id==0 else 51
	graph.region = Rect2i(center-Vector2i.ONE*radius,Vector2i.ONE*(2*radius+1))
	graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	if not shoreline.has(id):
		shoreline[id] = []
		for x in range(center.x-radius,center.x+radius+1):
			var start = center.y-radius
			for z in range(center.y-radius,center.y+radius+2):
				if z>center.y+radius or land.elevation(Vector2(x,z))>=0.25:
					if z>start:
						shoreline[id].append(Rect2i(x,start,1,z-start))
					start = z+1
	for rect in shoreline[id]:
		graph.fill_solid_region(rect,true)
	var footprints = {}
	var shared = {}
	for obstacle in t.sites()+t.get_tree().get_nodes_in_group("deposits")+[t.harbor.home]:
		if land.region(obstacle.position)!=id:
			continue
		var extent := Vector2(1.25,1.25)
		if obstacle is Factory:
			var size = obstacle.basis*obstacle.footprint.size
			extent = Vector2(absf(size.x),absf(size.z))*0.5+Vector2.ONE
		elif obstacle==t.harbor.home:
			extent = Vector2(3.5,2.5)
		var pos = Vector2(obstacle.position.x,obstacle.position.z)
		var rect = Rect2i(Vector2i((pos-extent).ceil()),Vector2i((extent*2).ceil())).intersection(graph.region)
		if not rect.has_area():
			continue
		footprints[obstacle] = rect
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				var cell = Vector2i(x,y)
				if graph.is_point_solid(cell):
					shared[cell] = true
		graph.fill_solid_region(rect,true)
	return {"graph":graph,"footprints":footprints,"shared":shared}


func road(a,b,grids):
	var id = land.region(a.position)
	if land.region(b.position)!=id:
		return PackedVector3Array()
	if not grids.has(id):
		grids[id] = grid(id)
	var graph = grids[id].graph
	var footprints = grids[id].footprints
	# Only the two terminals are passable for this trip.
	var cleared := []
	for site in [a,b]:
		var rect = footprints.get(site,Rect2i())
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				var cell = Vector2i(x,y)
				if graph.is_point_solid(cell) and not grids[id].shared.has(cell):
					graph.set_point_solid(cell,false)
					cleared.append(cell)
	var path = graph.get_point_path(Vector2i(roundi(a.position.x),roundi(a.position.z)),Vector2i(roundi(b.position.x),roundi(b.position.z)))
	for cell in cleared:
		graph.set_point_solid(cell,true)
	var result := PackedVector3Array()
	for p in path:
		result.append(Vector3(p.x,land.elevation(p)+0.08,p.y))
	return result
