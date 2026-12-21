extends SceneTree
const Escort = preload("res://scripts/child_escort.gd")
const Social = preload("res://scripts/social_simulation.gd")
const Grid = preload("res://scripts/generation/settlement_grid.gd")

func _initialize():
	call_deferred("run")

func run():
	var child := {"id":"c","father_id":"f","mother_id":"m","relationships":{"b":"sibling","s":"sibling"},"position":Vector2.ZERO}
	var stranger := {"id":"x","age":40,"occupation":"School staff","position":Vector2.ZERO}
	var sister := {"id":"s","age":20,"gender":"female","position":Vector2.ZERO}
	var brother := {"id":"b","age":15,"gender":"male","position":Vector2.ONE}
	var police := {"id":"p","age":35,"role":"Authority","position":Vector2.ZERO}
	var father := {"id":"f","age":38,"position":Vector2(4,0)}
	var mother := {"id":"m","age":36,"position":Vector2.ONE}
	assert(Escort.choose(child,[stranger,sister])=="")
	assert(Escort.choose(child,[police,stranger])=="p")
	assert(Escort.choose(child,[police,brother])=="b")
	assert(Escort.choose(child,[brother,mother,police,father])=="f")
	father.state = "infected"
	assert(Escort.choose(child,[brother,mother,police,father])=="m")
	var scene = load("res://scenes/temperate_floor.tscn").instantiate()
	scene.map_seed = 42
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var sim = scene.outbreak
	sim.set_physics_process(false)
	sim.start()
	assert(sim.horde.size()==36)
	var kids = sim.residents.filter(func(a):return a.age<18)
	assert(kids.size()==10)
	for kid in kids:
		assert(sim.residents.filter(func(a):return a.id==kid.father_id).size()==1)
	for frame in 900:
		sim._physics_process(1.0/30.0)
		if frame%15 == 0:
			for a in sim.residents:
				if a.age<18 and a.state=="following":
					var target=sim.residents.filter(func(p):return p.id==a.supervisor)[0]
					assert(Escort.rank(a,target)>=0)
				if a.state not in ["driving","escaped","passenger"]:
					assert(scene.grid.can_walk(Vector2i(a.position)))
	var states := {}
	for a in sim.residents:
		states[a.state] = states.get(a.state,0)+1
	print(states," driver ",sim.driver.position)
	assert(sim.driver.state=="escaped")
	assert(states.get("hidden",0)>0)
	assert(kids.all(func(k):return k.state in ["hidden","infected"]))
	scene.generate(77)
	assert(not scene.outbreak.running and scene.outbreak.horde.is_empty())
	print("PASS outbreak")
	quit()
