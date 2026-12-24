extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func run() -> void:
	var app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	check(app.top_bar.visible, "preparation shows dashboard")
	await app._start_map_view()
	await process_frame
	check(app.manager.running and not app.top_bar.visible, "running hides dashboard")
	check(app.rail.offset_top == app.drawer.offset_top, "rail and drawer aligned")
	app.manager.launch_nuke()
	await process_frame
	var widget = app.alert_widget
	widget.set_process(false)
	widget._process(0)
	check(not app.top_bar.visible and widget.text.text == "Sirens activated.", "warning")
	widget._reset()
	app.manager.social_notice.emit("police.task_state", "unit", {"state":"DISPATCHED"})
	check(widget.visible and widget.text.text == "Police dispatched.", "dispatch notice")
	widget.active = true
	widget._process(4.9)
	check(widget.visible, "visible before timeout")
	widget._process(0.11)
	check(not widget.visible, "hidden after five seconds")
	app.manager.social_notice.emit("social.post_created", "A019", {})
	check(widget.visible and widget.text.text == "A019 shared a post.", "post notice")
	app.manager.run_initialized.emit()
	check(not widget.visible and widget.pending.is_empty(), "reset clears notices")
	print("HUD failures: ", failures)
	quit(1 if failures else 0)
