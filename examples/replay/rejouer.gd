extends SceneTree
## Offline smoke test for the submitted recording.
const Manager = preload("res://scripts/simulation_manager.gd")
const Dashboard = preload("res://scripts/social_dashboard.gd")
const FILE := "res://examples/replay/alerte.jsonl"

func _initialize() -> void:
	run.call_deferred()

func fail(message: String) -> void:
	printerr(message)
	quit(1)

func run() -> void:
	var sim := Manager.new()
	root.add_child(sim)
	if not sim.load_settings():
		fail("Configuration invalide"); return
	sim.social_config.llm_agents = 0
	sim.set_meta("driving_ai", false)
	sim.initialize_run()
	if sim.social == null:
		fail("Population indisponible"); return
	sim.ai_bridge.status = "DISCONNECTED"
	var dashboard := Dashboard.new()
	root.add_child(dashboard)
	dashboard.setup(sim, func(): pass)
	await dashboard._replay(FILE)
	if not sim.social.replaying or sim.social.replay_frames.size() != 12:
		fail(dashboard.feedback.text); return
	var previous := -1.0
	for index in range(sim.social.replay_frames.size()):
		sim.social.apply_replay_frame(index)
		if sim.running or sim.elapsed_seconds <= previous or sim.agents.size() != 100:
			fail("Etat invalide %d" % index); return
		if not sim.ai_bridge.pending.is_empty() or not sim.ai_bridge.shelter_pending.is_empty():
			fail("Requete en attente"); return
		previous = sim.elapsed_seconds
		print("t=%.1f  alertes=%d  publications=%d  accidents=%d" % [previous, sim.social.counters.alerts_delivered, sim.social.counters.posts, sim.social.counters.accidents])
	if not is_equal_approx(previous, 11.8) or sim.social.counters.alerts_delivered != 79 or sim.social.counters.accidents != 1:
		fail("Bilan inattendu"); return
	print("OK - 12 instantanes, 100 agents, horloge suspendue, aucune requete en attente")
	sim.social.close()
	quit()
