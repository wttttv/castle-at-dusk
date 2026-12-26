extends "res://scripts/melee_enemy.gd"

signal slain

# Fixed perches in the processional aisle and on the two levels of the dais.
const PERCHES := [Vector2(1610, 524), Vector2(1936, 470), Vector2(2235, 398)]
const PYRE := preload("res://assets/game/throne/pyre.png")
const OPEN_TIME := 3.25
const FLAME_TIME := 0.46
const SHIFT_TIME := 0.58
const RADIUS := 42.0
const SIDE_DISTANCE := 130.0
const HEIGHT := 44.0

enum Ritual { EXPOSED, WARNING, FLAME, SHIFT, ASH }

var active := false
var phase := 1
var guard_up := false
var _ritual := Ritual.EXPOSED
var _runes: Array[Vector2] = []
var _profiles: Array[PackedVector2Array] = []
var _warning_time := 1.25
var _landed_hit := false
var _perch := 1
var _step := 1
var _block_flash := 0.0


func can_receive_ward() -> bool:
	return false


func is_drainable() -> bool:
	return false


func take_damage(amount: int, method := "") -> bool:
	if health <= 0 or amount <= 0:
		return false
	if guard_up:
		if _block_flash <= 0.0:
			_audio.play_at(global_position, Sound.BLADE_CLASH, -17.0, 0.75)
			_block_flash = 0.25
		return false
	health = maxi(health - amount, 0)
	_hit_reaction.begin(-_facing)
	_audio.play_armor_hit(global_position)
	if health == 0:
		_ritual = Ritual.ASH
		active = false
		_defeat(method)
		_audio.play_at(global_position, Sound.WARD_BREAK, -11.0, 0.68)
		slain.emit()
	elif phase == 1 and health * 2 <= max_health:
		phase = 2
		_audio.play_at(global_position, Sound.FIREBALL, -16.0, 0.72)
	return true


func _physics_process(delta: float) -> void:
	_animation_time += delta
	_block_flash = maxf(0.0, _block_flash - delta)
	if health > 0:
		velocity = Vector2(0, GRAVITY * delta)
		move_and_slide()
		if _player_available():
			var dx := _player.global_position.x - global_position.x
			if absf(dx) > 1.0:
				_facing = signf(dx)
			if not active and _player.global_position.x >= 1650.0:
				active = true
			if active:
				_update_ritual(delta)
	else:
		_elapsed += delta
		if _elapsed >= 1.15:
			queue_free()
			return
	_update_pose(delta)
	queue_redraw()


func _update_ritual(delta: float) -> void:
	_elapsed += delta
	match _ritual:
		Ritual.EXPOSED:
			# A retreat pauses new volleys. Existing marks always resolve in place.
			if _elapsed >= OPEN_TIME and _player.global_position.x >= 1420.0:
				_begin_warning()
		Ritual.WARNING:
			if _elapsed >= _warning_time:
				_elapsed = 0.0
				_ritual = Ritual.FLAME
				_landed_hit = false
				_audio.play_at(_runes[0], Sound.FIRE_HIT, -12.0, 0.76)
		Ritual.FLAME:
			if not _landed_hit and _elapsed >= 0.08 and _elapsed < 0.28:
				_check_flames()
			if _elapsed >= FLAME_TIME:
				_ritual = Ritual.SHIFT
				_elapsed = 0.0
				_runes.clear()
				_profiles.clear()
				_audio.play_at(global_position, Sound.DASH, -20.0, 0.64)
		Ritual.SHIFT:
			if _elapsed - delta < SHIFT_TIME * 0.5 and _elapsed >= SHIFT_TIME * 0.5:
				_change_perch()
			if _elapsed >= SHIFT_TIME:
				_ritual = Ritual.EXPOSED
				_elapsed = 0.0
				guard_up = false
				_audio.play_at(global_position, Sound.WARD_BREAK, -17.0)


func _begin_warning() -> void:
	_ritual = Ritual.WARNING
	_elapsed = 0.0
	guard_up = true
	_warning_time = 1.25 if phase == 1 else 1.05
	var x := _player.global_position.x
	_runes.append(_ground_at(x))
	if phase == 2:
		_runes.append(_ground_at(x - SIDE_DISTANCE))
		_runes.append(_ground_at(x + SIDE_DISTANCE))
	# Sample the stone once. Each 2-pixel strip of the atlas follows the same
	# contour during the warning and eruption, including the edges of stairs.
	for rune in _runes:
		var profile := PackedVector2Array()
		for i in 14:
			profile.append(to_local(_ground_at(rune.x - RADIUS + 3 + 6 * i)).round())
		_profiles.append(profile)
	_audio.play_at(_runes[0], Sound.KINDLE, -12.0, 0.83)


func _ground_at(x: float) -> Vector2:
	# A vertical ray ignores the vampire's jump and follows both sloping stairs.
	var point := Vector2(x, 280)
	var hit := _terrain_ray(point, Vector2(x, 600))
	return hit.get("position", Vector2(x, 398))


func _check_flames() -> void:
	for rune in _runes:
		var dx := _player.global_position.x - rune.x
		if absf(dx) <= RADIUS and _ground_at(_player.global_position.x).y - _player.global_position.y <= HEIGHT:
			_player.take_damage(attack_damage, signf(dx))
			_landed_hit = true
			return


func _change_perch() -> void:
	if _perch == 0 or _perch == PERCHES.size() - 1:
		_step = -_step
	var destination: Vector2 = PERCHES[_perch + _step]
	# Never materialize on the player, even if they dashed into the next landing.
	if absf(destination.x - _player.global_position.x) >= 48.0:
		_perch += _step
		global_position = destination


func _update_pose(delta: float) -> void:
	var pose := floori(_animation_time * 7) % 8
	var opacity := 1.0
	match _ritual:
		Ritual.WARNING:
			pose = 8 + mini(4, floori(6 * _elapsed / _warning_time))
		Ritual.FLAME:
			pose = 13 + mini(2, floori(8 * _elapsed))
		Ritual.SHIFT:
			opacity = absf(1.0 - 2.0 * _elapsed / SHIFT_TIME)
		Ritual.ASH:
			pose = 14
			opacity = 1.0 - smoothstep(0.0, 0.87, _elapsed)
	_sprite.frame = pose
	_sprite.flip_h = _facing < 0.0
	_sprite.self_modulate.a = opacity
	_sprite.modulate = Color("ffa797") if phase == 2 else Color.WHITE
	var offset := 18.0 * _elapsed if _ritual == Ritual.ASH else 0.0
	_hit_reaction.draw_pose(_sprite, _sprite_anchor + Vector2(9 * _facing, offset), delta)


func _draw() -> void:
	if _ritual == Ritual.ASH:
		for i in 48:
			var dir := Vector2.from_angle(i * TAU / 48)
			var pos := Vector2(0, -50) + dir * (20 + 6 * (i % 9)) * _elapsed
			pos.y += (42.0 * _elapsed - 52) * _elapsed
			var tint := Color("ffd78a") if i % 2 == 0 else Color("f45347")
			draw_rect(Rect2(pos.round(), Vector2(3, 3)), Color(tint, 1.0 - _elapsed / 1.15))
		return
	if guard_up and _ritual != Ritual.SHIFT:
		var center := Vector2(0, -49)
		var shield := Color("92eafa").lerp(Color.WHITE, _block_flash * 4.0)
		draw_circle(center, 57, Color(shield, 0.13))
		for i in 60:
			var point := center + Vector2.from_angle(i * TAU / 60 + _animation_time) * 57
			var size := 4 if i % 5 == 0 else 2
			draw_rect(Rect2(point.round(), Vector2(size, size)), shield)
	for profile in _profiles:
		_draw_pyre(profile)


func _draw_pyre(profile: PackedVector2Array) -> void:
	if _ritual == Ritual.WARNING:
		var progress := _elapsed / _warning_time
		var edge := Color("ff9856").lerp(Color("fff7a7"), progress)
		for i in profile.size():
			var base := profile[i]
			draw_rect(Rect2(base - Vector2(3, 6), Vector2(6, 6)), Color("bc2533"))
			if absf(i - 6.5) <= 7 * progress:
				draw_rect(Rect2(base - Vector2(3, 5), Vector2(6, 3)), edge)
			var lift := 6 + fposmod(_elapsed * 49 + 19 * i, 28.0)
			draw_rect(Rect2(base - Vector2(1, roundf(lift)), Vector2(2, 4)), edge)
		for anchor in [profile[0], profile[-1]]:
			for i in 4:
				draw_rect(Rect2(anchor + Vector2(-i, i * 2 - 13), Vector2(i * 2 + 1, 2)), edge)
	else:
		var frame := mini(7, floori(_elapsed * 8 / FLAME_TIME))
		for i in profile.size():
			var rect := Rect2(profile[i] - Vector2(3, 56), Vector2(6, 58))
			draw_texture_rect_region(PYRE, rect, Rect2(frame * 28 + i * 2, 0, 2, 32))
