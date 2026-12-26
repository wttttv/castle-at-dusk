@tool
extends Node2D

const SHADER := preload("res://shaders/window_view.gdshader")
const CLOUDS := preload("res://assets/game/castle/clouds.png")
const MOUNTAINS := preload("res://assets/game/castle/mountains.png")
const FOREST := preload("res://assets/game/castle/forest.png")
const CASTLE := preload("res://assets/game/castle/old_castle_props.png")
const FRAME_SHADER := preload("res://shaders/prop_alpha.gdshader")
const WINDOW_BAY := Rect2(735, 41, 150, 179)
const GLASS := Rect2(782, 69, 56, 144)
const SILL := Vector2(810, 218)
const DAY_LIGHT := Color("#ddd8b4")
const NIGHT_LIGHT := Color("#8baafa")

@export var opening := Vector2(102, 174)
@export_enum("Двор", "Лес и горы", "Крыши", "Небо") var view_kind: int
@export var view_shift := 0.0
@export var show_moon := false
@export var light_offset := Vector2(0, 46)
@export var light_size := Vector2(270, 228)
@export var bars := true

@onready var _sky := ColorRect.new()
@onready var _frame := Node2D.new()
@onready var _lamp := PointLight2D.new()


func _ready() -> void:
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("view_kind", view_kind)
	shader_material.set_shader_parameter("view_shift", view_shift)
	shader_material.set_shader_parameter("show_moon", show_moon)
	shader_material.set_shader_parameter("cloud_art", CLOUDS)
	shader_material.set_shader_parameter("hill_art", MOUNTAINS)
	shader_material.set_shader_parameter("wood_art", FOREST)
	shader_material.set_shader_parameter("window_art", CASTLE)
	shader_material.set_shader_parameter("glass_rect", Vector4(GLASS.position.x, GLASS.position.y, GLASS.size.x, GLASS.size.y))
	shader_material.set_shader_parameter("ironwork", 0.82 if bars else 0.24)
	var glass := _bay_rect(GLASS)
	shader_material.set_shader_parameter("opening_ratio", glass.size.x / glass.size.y)
	_sky.position = glass.position
	_sky.size = glass.size
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.material = shader_material
	add_child(_sky)

	var frame_material := ShaderMaterial.new()
	frame_material.shader = FRAME_SHADER
	frame_material.set_shader_parameter("cut_glass", true)
	frame_material.set_shader_parameter("glass_rect", Vector4(GLASS.position.x, GLASS.position.y, GLASS.size.x, GLASS.size.y))
	_frame.material = frame_material
	_frame.draw.connect(_draw_frame)
	add_child(_frame)

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.47, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.43), Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.width = int(light_size.x)
	glow.height = int(light_size.y)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	_lamp.texture = glow
	_lamp.position = light_offset
	_lamp.range_z_min = -4
	_lamp.range_z_max = 5
	add_child(_lamp)
	set_night(0.0)
	if not Engine.is_editor_hint():
		CastleClock.light_changed.connect(set_night)
		set_night(CastleClock.night)


func set_night(night: float) -> void:
	(_sky.material as ShaderMaterial).set_shader_parameter("night", night)
	_lamp.color = DAY_LIGHT.lerp(NIGHT_LIGHT, night)
	_lamp.energy = lerpf(0.96, 0.24, night)


func _draw_frame() -> void:
	_frame.draw_texture_rect_region(CASTLE, _bay_rect(WINDOW_BAY), WINDOW_BAY, Color(1.43, 1.45, 1.42))


func _bay_rect(region: Rect2) -> Rect2:
	var fit := opening / Vector2(132.0, 176.0)
	# Frame and glass share this transform so their source pixels line up.
	return Rect2((region.position - SILL) * fit, region.size * fit)
