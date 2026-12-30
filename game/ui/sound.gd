extends AudioStreamPlayer

const CLIPS := {
	&"click":preload("res://assets/audio/click.wav"),
	&"wood":preload("res://assets/audio/wood.wav"),
	&"stone":preload("res://assets/audio/stone.wav"),
	&"build":preload("res://assets/audio/build.wav"),
	&"remove":preload("res://assets/audio/remove.wav"),
	&"upgrade":preload("res://assets/audio/upgrade.wav")
}
var muted := false
var music := AudioStreamPlayer.new()
var prefs := ConfigFile.new()
var effects := 0.8


func _ready():
	prefs.load("user://audio.cfg")
	music.process_mode = PROCESS_MODE_ALWAYS
	add_child(music)
	var track := load("res://assets/audio/harbor.wav") as AudioStreamWAV
	track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	track.loop_end = int(track.get_length()*track.mix_rate)
	music.stream = track
	apply_audio()
	if DisplayServer.get_name() != "headless":
		music.play()
		apply_audio()


func setting(key):
	return prefs.get_value("audio",key,true if key in ["music","sounds"] else (0.32 if key=="music_gain" else 0.8))


func change(value,key):
	prefs.set_value("audio",key,value)
	apply_audio()
	prefs.save("user://audio.cfg")


func apply_audio():
	muted = not setting("sounds")
	effects = setting("effects")
	if muted:
		stop()
	music.volume_db = linear_to_db(maxf(setting("music_gain"),0.00001))
	music.stream_paused = not setting("music") or setting("music_gain")==0


func cue(key: StringName) -> void:
	if muted or effects <= 0 or DisplayServer.get_name() == "headless":
		return
	stream = CLIPS[key]
	volume_db = linear_to_db(effects) + (-12 if key == &"click" else -6)
	pitch_scale = {&"wood":0.68, &"stone":1.35, &"click":1.12}.get(key,1.0)
	play()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_M and event.pressed and not event.echo:
		change(muted,"sounds")
		stop()
		cue(&"click")
		get_parent().notify_player("Звук выключен" if muted else "Звук включён")
