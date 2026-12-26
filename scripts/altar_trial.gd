extends Node2D

## Each altar teaches one pattern before mixing it with earlier ones.
## J = floor fire, C = high blades, M = lightning, S = sanctuary, B = break crystal.
const PATTERNS := {
	6:  ["MMSJJS", "JMSMJS", "JJSJMS"],
	7:  ["CCSJCS", "JCJMCS", "CJMCJS"],
	8:  ["SSMSMS", "MCSJMS", "SJSMCS", "SMSJCS"],
	9:  ["BBSBMS", "BCSBJS", "JBCBMS", "BSMJBS"],
	10: ["MMJSMS", "MJCMJS", "CSMMBS", "JMCSMS"],
	11: ["BCJMBS", "MCBJMS", "BSJCBS", "CJMBJS"],
}
const NAMES := ["Горн", "Звон", "Прилив", "Зеркала", "Гроза", "Клятва"]
const PROMPTS := {
	"J": "Прыгните за 0,3 с до огня",
	"C": "Присядьте под лезвиями",
	"M": "Уйдите от молнии",
	"S": "Встаньте в голубой круг",
	"B": "Разбейте кристалл мечом",
}
const EMBER := Color("fb6845")
const ICE := Color("74edff")
const GOLD := Color("ffcd73")
const Player := preload("res://scripts/player.gd")
const Sound := preload("res://scripts/castle_audio.gd")
const Flash := preload("res://scripts/combat_flash.gd")
const HALF_WIDTH := 155.0
const AFTERGLOW := 0.42

signal completed
signal wave_saved(wave: int)

@onready var _audio := get_node("/root/CastleAudio") as Sound
var move := ""
var remaining := 0.0
var target_x := 0.0
var wave := 0
var step := 0
var _chapter: int
var _player: Player
var _span := 0.0
var _hit := false
var _success := false
var _elapsed := 0.0
var _broken := false


func start(hero: Player, chapter: int, resume_wave: int) -> void:
	_chapter = chapter
	_player = hero
	wave = resume_wave
	z_index = 6
	material = CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_begin()


func _begin() -> void:
	move = PATTERNS[_chapter][wave][step]
	_span = 2.64 - 0.08 * (_chapter - 6) - 0.08 * wave
	if step == 0:
		_span += 0.65
	elif move == "B":
		_span += 0.35
	remaining = _span
	_hit = false
	_broken = false
	var side := -1 if _player.global_position.x > global_position.x else 1
	target_x = global_position.x + side * (103 if move == "B" else 115)
	if move == "M":
		target_x = _player.global_position.x
	if step == 5:
		target_x = global_position.x
	_audio.play_at(global_position, Sound.KINDLE, -21.0, 0.8 if move in ["J", "M"] else 1.15)


func title() -> String:
	return "%s   ·   Волна %d / %d    ·    %d / 6" % [NAMES[_chapter - 6], wave + 1, PATTERNS[_chapter].size(), step + 1]


func hint() -> String:
	if _broken:
		return "Кристалл разбит"
	if move == "J" and remaining > 0 and remaining <= 0.45:
		return "Прыгайте!"
	if _hit and step == 5 and _player.health > 0:
		return "Волна пройдена   ·   прогресс сохранён"
	if _hit:
		return "Печать ослабла" if _success else "Печать нанесла удар"
	return "%s    ·    %.1f с" % [PROMPTS[move], remaining]


func _physics_process(delta: float) -> void:
	if _player.health == 0:
		return
	_elapsed += delta
	remaining -= delta
	_player.global_position.x = clampf(_player.global_position.x, global_position.x - HALF_WIDTH, global_position.x + HALF_WIDTH)
	var dx := target_x - _player.global_position.x
	var height := global_position.y - _player.global_position.y
	if move == "B" and not _broken and not _hit and _player.is_striking() and height < 36:
		if absf(dx - _player.strike.position.x) <= 35:
			_broken = true
			_audio.play_at(global_position, Sound.WARD_BREAK, -14)
			Flash.burst(self, Vector2(target_x - global_position.x, -28), GOLD)
	if remaining <= 0.0 and not _hit:
		_hit = true
		match move:
			"J": _success = height > 31
			"C": _success = _player.crouching or height > 52
			"M": _success = absf(dx) > 61
			"S": _success = absf(dx) <= 39
			"B": _success = _broken
		if not _success:
			_player.take_damage(9)
		_audio.play_at(global_position, Sound.WARD if _success else Sound.FIRE_HIT, -18)
	if remaining <= -AFTERGLOW:
		step += 1
		if step == 6:
			wave += 1
			step = 0
			wave_saved.emit(wave)
			if wave == PATTERNS[_chapter].size():
				set_physics_process(false)
				completed.emit()
				return
		_begin()
	queue_redraw()


func _draw() -> void:
	var x := roundf(target_x - global_position.x)
	var pulse := clampf(1.0 - remaining / _span, 0.0, 1.0)
	var color := ICE if move == "S" else GOLD if move == "B" else EMBER
	var moment := clampf(-remaining / AFTERGLOW, 0.0, 1.0)
	for side: int in [-1, 1]:
		var edge := side * 166
		draw_rect(Rect2(edge, -124, 2, 124), Color(GOLD, 0.5))
		for j in 7:
			var y := -roundf(fposmod(j * 17 + _elapsed * 27, 119))
			draw_rect(Rect2(edge - 1, y, 4, 4), GOLD)
		# Two burning fuses meet above the altar on the exact impact frame.
		for i in 30:
			var pos := Vector2(side * (150 - 5 * i) - 2, -126)
			draw_rect(Rect2(pos, Vector2(4, 5)), color if i < pulse * 30 else Color("423042"))
	if move == "S":
		var shine := Color(ICE, 0.22 + 0.08 * sin(_elapsed * 9))
		draw_rect(Rect2(x - 39, -65, 78, 64), shine)
		for j in 40:
			var pos := Vector2(39 * cos(j * TAU / 40), 6 * sin(j * TAU / 40))
			draw_rect(Rect2(Vector2(x, -6) + pos.round(), Vector2(4, 3)), ICE)
		for j in 10:
			var pos := Vector2(x - 35 + j * 7, -fposmod(_elapsed * 34 + j * 13, 61))
			draw_rect(Rect2(pos.round(), Vector2(2, 4)), ICE)
	elif move == "B" and not _broken:
		for i in range(-10, 11):
			var w := 11 - absi(i)
			var y := -28 + i * 2 + roundf(sin(_elapsed * 4) * 3)
			draw_rect(Rect2(x - w, y, w * 2, 2), Color("b8492f"))
			draw_rect(Rect2(x - w, y, w, 2), GOLD)
			draw_rect(Rect2(x - w, y, 2, 2), Color("fff7cb"))
	elif move == "C":
		for side: int in [-1, 1]:
			var tip := side * roundf(190 * (1 - pulse * pulse))
			draw_rect(Rect2(minf(tip, side * 190), -43, 190 - absf(tip), 6), Color("b65448"))
			for j in 7:
				draw_rect(Rect2(tip + side * j * 3, -40 - j, 4, j * 2 + 1), GOLD)
		draw_dashed_line(Vector2(-170, -40), Vector2(170, -40), Color(GOLD, 0.55), 2, 5)
	elif move == "M":
		draw_rect(Rect2(x - 61, -142, 122, 142), Color(EMBER, 0.18 + pulse * 0.13))
		draw_rect(Rect2(x - 61, -5, 122, 5), EMBER)
		for i in 12:
			var a := Vector2(x + (i % 2 - 0.5) * 15, -146 + i * 12)
			var b := Vector2(x - (i % 2 - 0.5) * 15, -134 + i * 12)
			draw_line(a, b, Color.WHITE if _hit else Color(GOLD, 0.78), 6 if _hit else 2)
	elif move == "J":
		for i in 85:
			var h := 4 + roundi((28 * (1 - moment) if _hit else 8 * pulse) * (0.85 + sin(_elapsed * 16 + i) * 0.35))
			draw_rect(Rect2(-170 + i * 4, -h, 4, h), EMBER if i % 2 else GOLD)
	if _hit and move == "J":
		for i in 10:
			var frame := mini(7, floori(moment * 8))
			draw_texture_rect_region(preload("res://assets/game/throne/pyre.png"),
				Rect2(-170 + i * 34, -35, 34, 36), Rect2(28 * frame, 0, 28, 32))
	if _hit:
		draw_rect(Rect2(-165, -130, 330, 130), Color(ICE if _success else EMBER, 0.2 * (1 - moment)))
