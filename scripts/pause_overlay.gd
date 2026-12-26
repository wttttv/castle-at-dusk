extends CanvasLayer

const UI := preload("res://scripts/castle_ui.gd")

@onready var pause_copy: VBoxContainer = $Shade/Center/Card/Copy
@onready var daylight: VBoxContainer = $Shade/Center/Card/Daylight


func _ready() -> void:
	$Shade/Center/Card.add_theme_stylebox_override("panel", UI.plaque())
	UI.button(daylight.get_node("Continue"))
	UI.button(pause_copy.get_node("Resume"))
	UI.button(pause_copy.get_node("Retry"))
	pause_copy.get_node("Resume").pressed.connect(_resume)
	pause_copy.get_node("Retry").pressed.connect(_retry)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not get_node("../Finish").visible:
		get_viewport().set_input_as_handled()
		if visible:
			_resume()
		elif not get_tree().paused:
			_set_paused(true)
			pause_copy.get_node("Resume").grab_focus()


func show_daylight_hint(day_hp: int, day_heal: int) -> void:
	pause_copy.hide()
	daylight.show()
	daylight.get_node("Body").text = "В освещённых залах днём у вас до %d HP. Кровь лечит на %d HP. Ночью предел вернётся к 100 HP." % [day_hp, day_heal]
	_set_paused(true)
	daylight.get_node("Continue").grab_focus()


func _retry() -> void:
	_resume()
	get_parent().get_parent().restart()


func _resume() -> void:
	_set_paused(false)
	daylight.hide()
	pause_copy.show()


func _set_paused(paused: bool) -> void:
	visible = paused
	get_tree().paused = paused


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
