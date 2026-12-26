extends SceneTree

const Player := preload("res://scripts/player.gd")
const Wings := preload("res://tests/wing_routes.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("CastleClock").set_process(false) # Keep the HP cap fixed for exact damage assertions.
	change_scene_to_file("res://scenes/levels/01_basement.tscn")
	await scene_changed
	var hero: Player = current_scene.get_node("Vampire")
	hero.blood_drinks = 11
	hero.health = 42
	hero.position.x = 170
	await _frames(3)
	Input.action_press("feed")
	await _frames(2)
	Input.action_release("feed")
	await _frames(36)
	if not _expect(hero.blood_drinks == 12 and hero.health == 62, "Twelfth drink heals 20 HP"):
		return

	change_scene_to_file("res://scenes/levels/03_grand_gallery.tscn")
	await scene_changed
	current_scene.player.position = current_scene.get_node("LowerExit").position
	await scene_changed
	if not _expect(current_scene.chapter == 8, "Lower gallery door also leads to aqueduct"):
		return

	for chapter in Wings.AREAS:
		change_scene_to_file("res://scenes/levels/%s.tscn" % Wings.AREAS[chapter][0])
		await scene_changed
		var point: Vector2 = current_scene.get_node("CheckpointAnchor").position
		hero = current_scene.player
		hero.health = 18
		hero.blood_drinks = 12
		hero.position = point
		await _frames(4)
		if not _expect(hero.health == hero.max_health and current_scene.trial != null, "Altar starts and heals"):
			return
		var trial = current_scene.trial
		var until: float = trial.remaining
		paused = true
		await _frames(6)
		paused = false
		if not _expect(is_equal_approx(until, trial.remaining), "Pause stops the pattern"):
			return
		# Stand still through six attacks. Check the damage and the saved wave.
		await _frames(240)
		if not _expect(hero.health == hero.max_health - 9, "One hit, once per rune in %d, HP %d of %d" % [chapter, hero.health, hero.max_health]):
			return
		for i in 1150:
			await physics_frame
			if trial.wave == 1:
				break
		if not _expect(trial.wave == 1, "Second wave reached"):
			return
		hero.take_damage(999)
		await scene_changed
		await _frames(3)
		hero = current_scene.player
		if not _expect(hero.position.distance_to(point) < 3 and hero.blood_drinks == 12 and current_scene.deaths == 1
				and current_scene.trial.wave == 1 and current_scene.elapsed > 14, "Checkpoint keeps the saved wave, time and blood"):
			return
		current_scene.restart()
		await scene_changed
		if not _expect(current_scene.player.position.x < 200 and current_scene.player.blood_drinks == 0
				and current_scene.trial == null, "Manual restart returns to entrance"):
			return
	change_scene_to_file("res://scenes/levels/05_throne_room.tscn")
	await scene_changed
	current_scene.player.position = Vector2(2340, 398)
	await _frames(4)
	if not _expect(not current_scene.finished, "Live boss locks throne"):
		return
	current_scene.regent.take_damage(500, "sword")
	await _frames(3)
	if not _expect(current_scene.finished and current_scene.get_node("HUD/Finish").visible, "Unlock while standing at throne"):
		return
	await _frames(78)
	if not _expect(not is_instance_valid(current_scene.regent), "Ash animation completes after the final hit at the throne"):
		return
	current_scene.get_node("HUD/Finish/Copy/Restart").pressed.emit()
	await scene_changed
	if not _expect(current_scene.chapter == 1 and current_scene.elapsed < 0.1 and current_scene.deaths == 0
			and current_scene.player.blood_drinks == 0, "New game clears run"):
		return
	print("Campaign passed: blood, lower door, six checkpoints, damage, pause, retries, throne and new game.")
	quit()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: ", message)
		quit(1)
	return condition
