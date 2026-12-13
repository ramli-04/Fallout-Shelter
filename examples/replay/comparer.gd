extends SceneTree
## Hold one local request open without sending it. Compare simulation time.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var sim := preload("res://scripts/simulation_manager.gd").new()
	root.add_child(sim)
	if not sim.load_settings():
		quit(1)
		return
	sim.social_config.llm_agents = 0
	sim.set_meta("driving_ai", false)
	sim.initialize_run()
	sim.ai_bridge.status = "DISCONNECTED"
	sim.start()
	sim.launch_nuke()
	var pending := HTTPRequest.new()
	sim.ai_bridge.add_child(pending)
	sim.ai_bridge.pending["test"] = pending
	var ok := true
	for mode in ["sync", "async"]:
		sim.ai_config.execution_mode = mode
		var before: float = sim.elapsed_seconds
		sim.advance_clock(1.0)
		var delta: float = sim.elapsed_seconds - before
		print("ESSAIM %s +%.2f s" % [mode, delta])
		ok = ok and (is_zero_approx(delta) if mode == "sync" else delta > 0)
	sim.ai_bridge.pending.erase("test")
	pending.queue_free()
	sim.social.close()
	quit(0 if ok else 1)
