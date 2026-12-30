extends RefCounted

# A pole has an input node and an output node. Every path, local or
# through a chain of poles, must cross the same capacity edge exactly once.
var origin := RefCounted.new()
var residual := {}
var reachable := {}
var missing_kw := 0


func edge(a,b,kw:int):
	residual.get_or_add(a,{})[b] = kw
	residual.get_or_add(b,{})[a] = 0


func setup(poles,links):
	residual.clear()
	residual[origin] = {}
	for pole in poles:
		edge(pole,pole.terminal,pole.kw_limit())
	for pair in links:
		var a = pair[0]
		var b = pair[1]
		if a.kw>0 and a.enabled:
			edge(origin,a,a.output_kw)
			edge(a,b,a.output_kw)
		elif a in poles and b in poles:
			edge(a.terminal,b,a.kw_limit())
			edge(b.terminal,a,b.kw_limit())


func push_path(sink,need:int,changes:Array) -> int:
	var queue := [origin]
	var parent := {origin:null}
	var cursor := 0
	while cursor<queue.size() and not parent.has(sink):
		var node = queue[cursor]
		cursor+=1
		for other in residual[node]:
			if residual[node][other]>0 and not parent.has(other):
				parent[other]=node
				queue.append(other)
	if not parent.has(sink):
		reachable = parent
		return 0
	var end = sink
	var amount := need
	while end!=origin:
		amount = mini(amount,residual[parent[end]][end])
		end=parent[end]
	end=sink
	while end!=origin:
		var start = parent[end]
		residual[start][end]-=amount
		residual[end][start]+=amount
		changes.append([start,end,amount])
		end=start
	return amount


func reserve(pole,kw:int) -> bool:
	# Keep previous consumers supplied. A new demand can split across
	# generators or reroute earlier flows, but cannot take partial power.
	reachable.clear()
	missing_kw = 0
	var changes := []
	while kw>0:
		var amount := push_path(pole.terminal,kw,changes)
		if amount==0:
			missing_kw = kw
			for change in changes:
				residual[change[0]][change[1]]+=change[2]
				residual[change[1]][change[0]]-=change[2]
			return false
		kw-=amount
	return true


# Walk only the consumer side of the failed search. A reachable pole
# input with an unreachable output is a saturated transit point.
func limits(sink, poles) -> PackedStringArray:
	var queue := [sink.terminal]
	var visited := {sink.terminal:true}
	while not queue.is_empty():
		var node = queue.pop_back()
		for other in residual[node]:
			if not reachable.has(other) and not visited.has(other):
				visited[other] = true
				queue.append(other)
	var ids := PackedStringArray()
	for i in poles.size():
		if reachable.has(poles[i]) and visited.has(poles[i].terminal):
			ids.append(str(i+1))
	return ids


func used(pole) -> int:
	return residual[pole.terminal][pole]


func active_links(links):
	var result := []
	for pair in links:
		var a = pair[0]
		var b = pair[1]
		if a.kw>0:
			if a.enabled and (residual[a][origin]>0 if residual.has(a) else b.powered):
				result.append(pair)
		elif a.kw<0:
			if a.powered:
				result.append([b,a])
		elif residual[b][a.terminal]>0:
			result.append(pair)
		elif residual[a][b.terminal]>0:
			result.append([b,a])
	return result
