extends SceneTree

var transitions: Array[int] = []
var completions := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()
	create_timer(10.0).timeout.connect(func() -> void:
		push_error("Chapter 05 test timed out")
		quit(1)
	)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)


func _watch(timer: RunTimer) -> void:
	timer.stage_changed.connect(func(stage: int) -> void:
		transitions.append(stage)
		_check(timer.stage_elapsed == 0.0, "Transition at stage start")
	)
	timer.run_completed.connect(func() -> void: completions += 1)


func _test_boundaries() -> void:
	var timer := RunTimer.new()
	root.add_child(timer)
	_watch(timer)
	for stage in range(1, 8):
		var duration := 180 if stage < 7 else 120
		_check(timer.current_stage == stage, "Stage %d" % stage)
		_check(timer.elapsed == (stage - 1) * 180, "Start time %d" % stage)
		_check(timer.stage_duration == duration, "Duration %d" % stage)
		_check(timer.stage_progress == 0.0, "Empty stage %d" % stage)
		for tick in range(duration * 60 - 1):
			timer._process(1.0 / 60.0)
		_check(timer.current_stage == stage and completions == 0, "No early transition")
		_check(timer.stage_progress < 1.0 and timer.stage_progress > 0.999, "Last tick")
		timer._process(1.0 / 60.0)
	timer._process(5.0)
	_check(timer.elapsed == 1200 and timer.stage_progress == 1.0, "Completion clamp")
	_check(transitions == [2, 3, 4, 5, 6, 7] and completions == 1, "Natural signals")
	timer.free()
	transitions.clear()
	completions = 0


func _check_layout(hud: Node, panel: Node) -> void:
	var viewport := root.get_visible_rect().size
	var top: Rect2 = hud.get_node("Run").get_global_rect()
	var bottom: Rect2 = hud.get_node("Experience").get_global_rect()
	var developer: Rect2 = panel.get_node("Panel").get_global_rect()
	_check(absf(top.get_center().x - viewport.x / 2) <= 1 and top.position.y == 12, "Top anchor")
	_check(absf(bottom.get_center().x - viewport.x / 2) <= 1
		and absf(viewport.y - bottom.end.y - 16) <= 1, "Bottom anchor")
	_check(not developer.intersects(top) and not developer.intersects(bottom), "Panel clearance")
	_check(developer.end.y <= viewport.y, "Developer panel fits")
	_check(hud.get_node("%XPProgress").size.x > 300, "XP track width")


func _run() -> void:
	_test_boundaries()
	change_scene_to_file("res://scenes/andrew_test.tscn")
	await scene_changed
	var timer: RunTimer = current_scene.get_node("RunTimer")
	var hud := current_scene.get_node("GameplayHUD")
	var panel := current_scene.get_node("DeveloperPanel")
	var button: Button = panel.get_node("%NextStage")
	var bar: ProgressBar = hud.get_node("%StageProgress")
	_watch(timer)
	_check(hud.get_node("%Clock").text == "00:00", "Initial clock")
	_check(hud.get_node("%Level").text == "LV. 1" and hud.get_node("%XP").text == "0 / 100 XP"
		and hud.get_node("%XPProgress").value == 0, "Initial XP")
	await process_frame
	await process_frame
	_check_layout(hud, panel)
	var original_size := root.get_visible_rect().size
	root.size = Vector2i(1440, 900)
	await process_frame
	await process_frame
	_check(root.get_visible_rect().size != original_size, "Viewport resized")
	_check_layout(hud, panel)
	_check(timer.elapsed > 0, "Clock runs")
	paused = true
	var frozen := timer.elapsed
	await process_frame
	await process_frame
	timer.next_stage()
	_check(timer.elapsed == frozen, "Pause")
	paused = false
	for stage in range(2, 8):
		_check(not button.disabled, "Button enabled")
		button.pressed.emit()
		_check(timer.current_stage == stage and bar.value == 0, "Skip %d" % stage)
		_check(hud.get_node("%Clock").text == "%02d:00" % ((stage - 1) * 3), "Skip time")
		_check(hud.get_node("%Stage").text == "STAGE %02d / 07" % stage, "Stage label")
		timer._process(0.5)
		_check(bar.value > 0, "Progress resumes")
	_check(button.disabled and transitions == [2, 3, 4, 5, 6, 7], "Skip signals and limit")
	timer.next_stage()
	timer._process(59.5)
	_check(bar.value == 0.5 and hud.get_node("%Clock").text == "19:00", "Half of stage 7")
	timer._process(61.0)
	_check(bar.value == 1 and hud.get_node("%Clock").text == "20:00", "HUD clamp")
	_check(completions == 1 and not paused, "Gameplay continues")
	panel.get_node("%Population").value = 2
	current_scene.get_node("Andrew").take_damage(100)
	await scene_changed
	timer = current_scene.get_node("RunTimer")
	panel = current_scene.get_node("DeveloperPanel")
	_check(timer.elapsed == 0 and timer.current_stage == 1, "Fresh run")
	_check(not panel.get_node("%NextStage").disabled and panel.get_node("%Population").value == 2,
		"Button resets and developer settings persist")
	timer._process(180.0)
	_check(current_scene.get_node("GameplayHUD/%Clock").text == "03:00", "Natural HUD update")
	current_scene.get_node("Andrew").take_damage(100)
	await process_frame
	await process_frame
	_check(timer.elapsed == 180 and panel.get_node("%NextStage").disabled, "Freeze during fall")
	await scene_changed
	_check(current_scene.get_node("RunTimer").elapsed == 0, "Second restart")
	print("Chapter 05 failures: ", failures)
	quit(1 if failures else 0)
