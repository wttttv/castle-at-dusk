extends Control

const FIRST_LEVEL := "res://scenes/levels/01_basement.tscn"


func _ready() -> void:
	CastleClock.set_process(false)
	preload("res://scripts/castle_ui.gd").button($Start)
	$Start.grab_focus()
	if DisplayServer.is_touchscreen_available():
		$Help.text = "Для игры поверните экран горизонтально"


func _exit_tree() -> void:
	CastleClock.set_process(true)


func _start_game() -> void:
	var result := get_tree().change_scene_to_file(FIRST_LEVEL)
	if result != OK:
		push_error("Could not start the game (error %d)" % result)
