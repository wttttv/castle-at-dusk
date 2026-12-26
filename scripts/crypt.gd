extends Node2D

# Recessed stone ribs behind the playable ledges, lit by the existing lanterns.
func _draw() -> void:
	for bay in 12:
		var x := bay * 232 - 18
		var y := 794 - mini(574, bay * 64)
		for side in [-1, 1]:
			for row in 14:
				var p := Vector2(x + 116 + 109 * side, y + row * 22)
				if row == 0:
					draw_rect(Rect2(p - Vector2(18, 7), Vector2(36, 7)), Color("304346"))
				draw_rect(Rect2(p - Vector2(11, 0), Vector2(22, 21)), Color("192b32"))
				draw_rect(Rect2(p - Vector2(7, 0), Vector2(3, 21)), Color("293e41"))
			for j in 17:
				var angle := j * PI / 36.0
				var next := (j + 0.96) * PI / 36.0
				var pts := PackedVector2Array()
				for point in [Vector2(103, angle), Vector2(118, angle), Vector2(118, next), Vector2(103, next)]:
					pts.append(Vector2(x + 116 + side * cos(point.y) * point.x, y - sin(point.y) * point.x * 1.3).round())
				draw_colored_polygon(pts, Color("25393c") if j % 3 else Color("203236"))
				draw_line(pts[0], pts[3], Color("3b514e"), 2)
		for j in range(13 + bay * 7 % 14):
			draw_rect(Rect2(x + 113 + j % 2, y - 146 + j * 7, 6 - j % 2 * 2, 9), Color("344245"), false, 1)
		var drop := Vector2(x + 116, y - 54 + bay * 7 % 14 * 7)
		draw_rect(Rect2(drop - Vector2(6, 2), Vector2(12, 4)), Color("967444"))
		for j in 36:
			var width := mini(14, 36 - j)
			draw_rect(Rect2(drop + Vector2(-width, 2 + j * 2), Vector2(2 * width, 2)), Color("642337"))
			if j < 31:
				draw_rect(Rect2(drop + Vector2(2 - width, 2 + j * 2), Vector2(1, 2)), Color("b68656"))
		for j in 14:
			var width := 7 - absi(j - 7)
			draw_rect(Rect2(drop + Vector2(-width, 15 + j * 2), Vector2(width * 2, 2)), Color("bb825a"))
