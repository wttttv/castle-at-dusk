extends Node2D

const ROUTE := [1, 2, 3, 4, 5]
const FIRST_LEVEL := "res://scenes/levels/01_basement.tscn"
const Analytics := preload("res://scripts/game_analytics.gd")
const Player := preload("res://scripts/player.gd")
const PLAYER_TRIGGER_LAYER := 4

@export var chapter := 1
@export var level_title := "Подвал"
@export var objective := ""
@export var world_size := Vector2i(1780, 1050)
@export_file("*.tscn") var next_level: String
@export var has_windows := false
@export var open_air := false
@export_range(1, Player.MAX_HEALTH, 1) var starting_health := Player.MAX_HEALTH

var finished := false
var _changing_scene := false
var _entry_health := 0
var _entry_feed_cooldown := 0.0
var _entry_blood_drinks := 0
var _entry_dash_cooldown := 0.0
var _entry_attempt_source := "initial"
var _show_daylight_hint := false

@onready var player: Player = $Vampire
@onready var exit_area: Area2D = $Exit
@onready var _analytics: Analytics = get_node("/root/GameAnalytics")


func _ready() -> void:
	player.health = _entry_health if _entry_health > 0 else starting_health
	player.feed_cooldown_remaining = _entry_feed_cooldown
	player.blood_drinks = _entry_blood_drinks
	player.dash_cooldown_remaining = _entry_dash_cooldown
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y
	camera.reset_smoothing()
	var exposed_to_daylight := has_windows or open_air
	$HUD.configure(exposed_to_daylight)
	$HUD.track_player(player)
	$HUD.set_chapter(ROUTE.find(chapter) + 1, ROUTE.size(), level_title, objective)
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_restart_after_defeat)
	player.dash_ability_unlocked.connect(_analytics.dash_unlocked)
	if exposed_to_daylight:
		CastleClock.light_changed.connect(_update_daylight)
		_update_daylight(CastleClock.night)
	$HUD.update_health(player.health, player.max_health)
	exit_area.set_collision_mask_value(PLAYER_TRIGGER_LAYER, true)
	exit_area.body_entered.connect(_reach_exit)
	if _show_daylight_hint:
		$HUD/Pause.show_daylight_hint(Player.DAY_MAX_HEALTH, Player.DAY_FEED_HEAL)
	_analytics.enter_level(chapter, scene_file_path.get_file().get_basename(),
		player.dash_unlocked(), _entry_attempt_source)


func _on_player_health_changed(current: int, maximum: int) -> void:
	$HUD.update_health(current, maximum)
	if current == 0:
		_analytics.finish_attempt("defeat")


func _update_daylight(night: float) -> void:
	player.set_daylight(night < CastleClock.DAY_THRESHOLD)


func _process(_delta: float) -> void:
	if _changing_scene or finished:
		return
	player.position.x = clampf(player.position.x, 15.0, world_size.x - 15.0)


func _physics_process(_delta: float) -> void:
	if not _changing_scene and not finished and player.position.y > world_size.y + 132.0:
		player.recover_from_fall()


func restart() -> void:
	_load_level(scene_file_path, "level_restart")


func new_game() -> void:
	_load_level(FIRST_LEVEL, "new_game")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart") and not finished:
		restart()
	elif event.is_action_pressed(&"ui_accept") and finished:
		_load_level(FIRST_LEVEL, "new_game")


func _reach_exit(body: Node2D, destination := "") -> void:
	if body != player or _changing_scene or finished or player.health == 0:
		return
	var target: String = next_level if destination.is_empty() else destination
	if not target.is_empty():
		_load_level(target, "advance")
		return
	finished = true
	player.stop_at_exit()
	for foe in $Enemies.get_children():
		foe.set_physics_process(false)
	$HUD.show_finish()
	_analytics.finish_attempt("victory")


func _restart_after_defeat() -> void:
	if not finished:
		player.set_physics_process(false)
		_load_level(scene_file_path, "auto_retry")


func _load_level(path: String, source: String) -> void:
	if _changing_scene:
		return
	_changing_scene = true
	_switch_scene.call_deferred(path, source)


func _switch_scene(path: String, source: String) -> void:
	var result := _change_level(path, source)
	if result != OK:
		push_error("Could not open level %s (error %d)" % [path, result])
		_changing_scene = false


func _change_level(path: String, source: String) -> Error:
	var scene := load(path) as PackedScene
	if scene == null:
		return ERR_CANT_OPEN
	var level := scene.instantiate()
	if level == null:
		return ERR_CANT_CREATE
	level.set("_entry_attempt_source", source)
	if source == "advance":
		level.set("_entry_health", player.health)
		level.set("_entry_feed_cooldown", player.feed_cooldown_remaining)
		level.set("_entry_blood_drinks", player.blood_drinks)
		level.set("_entry_dash_cooldown", player.dash_cooldown_remaining)
		level.set("_show_daylight_hint", chapter == 1 and level.get("chapter") == 2)
	elif path == scene_file_path:
		level.set("_entry_blood_drinks", _entry_blood_drinks)
	var result := get_tree().change_scene_to_node(level)
	if result != OK:
		level.free()
	return result
