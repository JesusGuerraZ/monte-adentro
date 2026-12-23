extends SceneTree
## Tiempos de carga: arranque y cambio de misión.  godot --verbose -s tests/load.gd
const Camp = preload("res://scripts/camp.gd")
const Opts = preload("res://scripts/opts.gd")
const Main = preload("res://scripts/main.gd")
func ready_scene() -> void:
	while current_scene == null or not "hud" in current_scene or current_scene.hud == null or current_scene.hud.screen == null: await process_frame
func _initialize() -> void:
	Camp.path = "user://prueba.json"; Opts.path = "user://prueba.cfg"; Camp.fresh(); Camp.save(); run()
func run() -> void:
	var t := Time.get_ticks_msec(); change_scene_to_file("res://main.tscn"); await ready_scene(); print("ARRANQUE ", Time.get_ticks_msec() - t)
	Camp.d.mission = 1; t = Time.get_ticks_msec(); var old := current_scene; old.go("hub")
	while current_scene == old or current_scene == null: await process_frame
	await ready_scene(); print("CAMBIO ", Time.get_ticks_msec() - t); quit()
