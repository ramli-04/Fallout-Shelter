extends Node2D
const SIDE := 20
const UNIT := 40
const WOOD := preload("res://assets/terrain/decoded/WoodFloor.png")
const WALL := preload("res://assets/terrain/decoded/Wall_Atlas_Planks.png")
const SOIL := preload("res://assets/terrain/decoded/RoughHewnRock.png")
const DOOR := preload("res://assets/terrain/map_layers/door.png")
const PROPS := preload("res://assets/terrain/objects/placeables.png")
const ELDERS := [
	["Aldric",preload("res://assets/people/elder_aldric.png"),Vector2(0,-155)],
	["Sela",preload("res://assets/people/elder_sela.png"),Vector2(-147,66)],
	["Omar",preload("res://assets/people/elder_omar.png"),Vector2(147,66)]
]
var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/objects/regions.json"))
var room: Node2D
var lights: ColorRect

func _ready() -> void:
	if "--horde" in OS.get_cmdline_user_args() or "--village" in OS.get_cmdline_user_args():
		get_tree().call_deferred("change_scene_to_file","res://scenes/temperate_floor.tscn")
		return
	get_window().title = "BEFORE ZERO   |   Village Council"
	room = Node2D.new()
	add_child(room)
	room.draw.connect(_interior)
	for elder in ELDERS:
		var npc := Sprite2D.new()
		npc.name = elder[0]
		npc.texture = elder[1]
		npc.position = elder[2]
		npc.scale = Vector2.ONE * 0.8
		room.add_child(npc)
	lights = ColorRect.new()
	lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lights.position = -Vector2.ONE*440
	lights.size = Vector2.ONE*880
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/terrain/council_light.gdshader")
	lights.material = material
	room.add_child(lights)
	move_child($Checklist,-1)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var view := get_viewport_rect().size
	var factor := minf(1.0, minf((view.y-56)/650.0,view.x/1060.0))
	$Checklist.scale = Vector2.ONE * factor
	$Checklist.position = Vector2(view.x - (360+30)*factor,30*factor)
	var space := view.x - 400*factor
	room.scale = Vector2.ONE * minf((space-48)/880.0,(view.y-64)/880.0)
	room.position = Vector2(space*0.5,view.y*0.5).round()
	queue_redraw()

func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,view),Color("#151810"))
	for x in range(0,int(view.x),512):
		for y in range(0,int(view.y),512):
			draw_texture_rect(SOIL,Rect2(x,y,512,512),false,Color("#322d22"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 835
	for i in int(view.x*view.y/2600):
		var pos := Vector2(rng.randf()*view.x,rng.randf()*view.y)
		_prop(self,["TreeOakA","BushA","GrassA","RockLowA","TreePineA"][i%5],pos,rng.randf_range(35,110),Color("#565442"))
	draw_rect(Rect2(Vector2.ZERO,view),Color("#0b1011a8"))

func _prop(layer: Node2D, key: String, point: Vector2, extent: float, color := Color.WHITE) -> void:
	var region: Array = regions[key]
	var source := Rect2(region[0],region[1],region[2],region[3])
	var size := source.size * extent/maxf(source.size.x,source.size.y)
	layer.draw_texture_rect_region(PROPS,Rect2(point-size*0.5+Vector2(3,5),size),source,Color("#12090277"))
	layer.draw_texture_rect_region(PROPS,Rect2(point-size*0.5,size),source,color)

func _interior() -> void:
	room.draw_rect(Rect2(-447,-438,894,897),Color("#080605b0"))
	room.draw_texture_rect(WOOD,Rect2(-400,-400,800,800),false,Color("#a56840"))
	for y in range(-11,11):
		for x in range(-11,11):
			if x not in [-11,10] and y not in [-11,10]: continue
			var mask := 0
			if x in [-11,10]:
				if y > -11: mask |= 1
				if y < 10: mask |= 4
			if y in [-11,10]:
				if x < 10: mask |= 2
				if x > -11: mask |= 8
			var tile := Rect2(x*UNIT,y*UNIT,UNIT,UNIT)
			var source := Rect2(8+80*(mask%4),248-80*(mask>>2),64,64)
			if y==10 and x in [-1,0]:
				room.draw_texture_rect(DOOR,tile,false,Color("#dbad77"))
			else: room.draw_texture_rect_region(WALL,tile,source,Color("#9b653d"))
	_rug()
	for side in [-1,1]:
		for y in [-320,325]:
			var pot := Vector2(side*340,y)
			_prop(room,"PlantPot",pot,64,Color("#c37e49"))
			_prop(room,"BushA",pot-Vector2(0,15),67,Color("#a9c792"))
		_prop(room,"Bookcase_south",Vector2(side*174,-345),142,Color("#c38757"))
		for i in 5:
			_prop(room,"Textbook_Vertical_south",Vector2(side*174-36+i*17,-343),26,[Color("#8ca6a0"),Color("#d6ab61"),Color("#922f2c")][i%3])
		_prop(room,"Bookcase_east",Vector2(side*364,72),122,Color("#ab7446"))
		for y in [-208,207]:
			_prop(room,"TorchLamp",Vector2(side*349,y),72)
		_prop(room,"FermentingBarrel_north",Vector2(side*245,336),61)
		_prop(room,"CrateA",Vector2(side*189,345),52)
	_prop(room,"Dresser_south",Vector2(0,-349),118,Color("#b58c61"))
	_prop(room,"SculptureSmallBustA",Vector2(0,-356),67,Color("#e0c489"))
	for elder in ELDERS:
		_prop(room,"Armchair_south",elder[2]+Vector2(0,7),90,Color("#944536"))
	_table()

func _rug() -> void:
	room.draw_rect(Rect2(-238,-225,476,450),Color("#27170f"))
	room.draw_rect(Rect2(-235,-222,470,444),Color("#304641"))
	for inset in [0,6,18,22]:
		room.draw_rect(Rect2(-228,-215,456,430).grow(-inset),Color("#ad8752"),false,2)
	for i in range(-8,9):
		for side in [-1,1]:
			var p := Vector2(i*25,side*203)
			room.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-4),p+Vector2(5,0),p+Vector2(0,4)]),Color("#d5ac65"))
	for side in [-1,1]:
		for i in range(-25,26):
			room.draw_line(Vector2(i*9,side*222),Vector2(i*9,side*230),Color("#caa666"),3)

func _table() -> void:
	room.draw_circle(Vector2(3,14),130,Color("#170c0aaa"),true,-1,true)
	room.draw_circle(Vector2(0,6),126,Color("#1c0e09"),true,-1,true)
	room.draw_circle(Vector2.ZERO,124,Color("#643218"),true,-1,true)
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 128:
		var p := Vector2.from_angle(TAU*i/128)*116
		points.append(p)
		uv.append(Vector2(0.5,0.5)+p.rotated(PI/2)/420)
	room.draw_polygon(points,PackedColorArray([Color("#bd8150")]),uv,WOOD)
	for radius in [118,102]:
		room.draw_arc(Vector2.ZERO,radius,0,TAU,128,Color("#e4b16a"),2.0,true)
	for i in 20:
		room.draw_circle(Vector2.from_angle(TAU*i/20)*110,2.4,Color("#ffce81"))
	_prop(room,"Textbook_Open_north",Vector2(-5,0),94,Color("#efc486"))
	_prop(room,"Textbook",Vector2(21,63),37,Color("#a14f31"))
	for angle in [-PI/2,PI/6,5*PI/6]:
		_prop(room,"Tea_a",Vector2.from_angle(angle)*78,29)
