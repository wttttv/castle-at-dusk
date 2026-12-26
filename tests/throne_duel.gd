extends SceneTree

const Regent := preload("res://scripts/throne_regent.gd")
const Player := preload("res://scripts/player.gd")

var _victories := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not _expect(change_scene_to_file("res://scenes/levels/05_throne_room.tscn") == OK, "Load the throne room"):
		return
	await scene_changed
	var boss := current_scene.get_node_or_null("Enemies/ThroneRegent") as Regent
	if not _expect(boss != null, "ThroneRegent is in the throne room"):
		return
	var player: Player = current_scene.get_node("Vampire")
	for enemy in current_scene.get_node("Enemies").get_children():
		if enemy != boss:
			enemy.queue_free()
	boss.slain.connect(func(): _victories += 1)
	await _frames(250)
	if not _expect(not boss.active and boss.is_on_floor(), "The boss waits for the player"):
		return
	# Start at the foot of the stairs. All movement and sword hits use normal controls.
	player.position = Vector2(1652, 524)
	var start_health := player.health
	var checks := 0
	var last_warning := false
	var seen_triple := false
	var landings := {}
	for frame in 5400:
		await physics_frame
		Input.action_release(&"attack")
		if _victories > 0:
			Input.action_release(&"move_left")
			Input.action_release(&"move_right")
			Input.action_release(&"jump")
			if not _expect(boss.health == 0 and not boss.active and landings.size() == 3 and seen_triple,
					"All three perches, second phase and defeat"):
				return
			if not _expect(start_health - player.health == boss.attack_damage, "Only the first volley hit"):
				return
			await _frames(75)
			if not _expect(_victories == 1 and not is_instance_valid(boss), "One death and clean despawn"):
				return
			print("Regent defeated in %.1f s by sword alone, %d volleys, one hit, both phases." % [frame / 60.0, checks])
			quit()
			return
		if not _expect(is_instance_valid(player) and player.health > 0, "Survive the duel"):
			return
		var distance := boss.position.x - player.position.x
		landings[boss._perch] = true
		var warning := boss._ritual == Regent.Ritual.WARNING
		if warning and not last_warning:
			checks += 1
			var hp := boss.health
			if not _expect(not boss.take_damage(10, "dash") and boss.health == hp and not boss.is_drainable(),
					"Shield blocks damage and feeding"):
				return
			if not _expect(boss._runes.size() == (3 if boss.phase == 2 else 1), "Each volley is marked"):
				return
			seen_triple = seen_triple or boss._runes.size() == 3
		last_warning = warning
		# Deliberately take the first hit. Jump close to the end of each later warning.
		if checks > 1 and warning and boss._elapsed > boss._warning_time - 0.17:
			Input.action_press(&"jump")
		elif boss._ritual != Regent.Ritual.FLAME:
			Input.action_release(&"jump")
		if distance > 36:
			Input.action_press(&"move_right")
		else:
			Input.action_release(&"move_right")
		if distance < -36:
			Input.action_press(&"move_left")
		else:
			Input.action_release(&"move_left")
		if absf(distance) < 52 and not boss.guard_up and frame % 12 == 0:
			Input.action_press(&"attack")
	_expect(false, "Win with sword and jump within 90 simulated seconds")


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
