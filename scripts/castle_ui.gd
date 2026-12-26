extends RefCounted

const GOLD := Color("ffda9d")
const IVORY := Color("fff1d3")
const INK := Color("11101cf2")

static func plaque(background := INK, rim := Color("936140")) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = rim
	box.set_border_width_all(1)
	box.border_width_bottom = 2
	box.set_content_margin_all(9)
	box.content_margin_left = 16
	box.content_margin_right = 16
	return box


static func button(control: Button) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_size_override("font_size", 15)
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		control.add_theme_color_override(state, IVORY)
	control.add_theme_stylebox_override("normal", plaque(Color("642337")))
	control.add_theme_stylebox_override("hover", plaque(Color("96314a"), GOLD))
	control.add_theme_stylebox_override("pressed", plaque(Color("41162b"), GOLD))
	var focus := plaque(Color.TRANSPARENT, GOLD)
	focus.draw_center = false
	control.add_theme_stylebox_override("focus", focus)


static func label(parent: Node, pos: Vector2, width: float, font_size := 13, tint := GOLD) -> Label:
	var item := Label.new()
	item.position = pos
	item.size.x = width
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	item.add_theme_color_override("font_outline_color", Color("100d19"))
	item.add_theme_constant_override("outline_size", 4)
	parent.add_child(item)
	return item
