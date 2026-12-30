extends SceneTree

func _initialize() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	run()


func run() -> void:
	await scene_changed
	var pivot := current_scene.get_node("Player/Pivot")
	for distance in [30.0,170.0]:
		pivot.distance = distance
		pivot.camera.position.z = distance
		for i in 12:
			await process_frame
		var samples := []
		for i in 40:
			var start := Time.get_ticks_usec()
			await process_frame
			samples.append(Time.get_ticks_usec()-start)
		samples.sort()
		print("View ", distance, " median ms ", samples[20]/1000.0, " calls ",
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " primitives ",
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
