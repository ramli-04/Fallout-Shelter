extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var council = load("res://scenes/council.tscn").instantiate()
	root.add_child(council)
	await process_frame
	assert(council.SIDE == 20)
	assert(council.ELDERS.size() == 3)
	var panel = council.get_node("Checklist")
	assert(panel.days == 0 and panel.rows.size() == 8)
	for i in panel.rows.size():
		panel.rows[i].button_pressed = true
		if i == 3: assert(panel.days == 14)
	assert(panel.days == 22)
	for row in panel.rows: row.button_pressed = false
	assert(panel.days == 0)
	print("PASS council room and defense checklist")
	quit()
