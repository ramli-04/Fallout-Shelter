extends Control
## Cheap overview of actual generated geometry. Hidden S5 is omitted.
const Map=preload("res://scripts/city_map.gd")
var overlays: Dictionary = {}

func set_overlay(layer: String, visible_value: bool) -> void:
	overlays[layer] = visible_value
	queue_redraw()

func _ready() -> void:
	custom_minimum_size=Vector2(275,170)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("252e2b"))
	if Map.graph==null: return
	var scale_value:=minf((size.x-12)/Map.MAP_SIZE.x,(size.y-12)/Map.MAP_SIZE.y)
	var offset:=(size-Map.MAP_SIZE*scale_value)*.5
	var grid = Map.tile_grid
	if grid != null and grid.dimensions != Vector2i.ZERO:
		for layer in ["Logical grid", "Chunk boundaries"]:
			if not overlays.get(layer, false): continue
			var stride: int = 1 if layer == "Logical grid" else grid.chunk_tiles
			var tint := Color(0.8, 1.0, 0.9, .12 if stride == 1 else .65)
			for x in range(0, grid.dimensions.x + 1, stride):
				var a := offset + Vector2(x * grid.tile_size * scale_value, 0)
				draw_line(a, a + Vector2(0, Map.MAP_SIZE.y * scale_value), tint)
			for y in range(0, grid.dimensions.y + 1, stride):
				var a := offset + Vector2(0, y * grid.tile_size * scale_value)
				draw_line(a, a + Vector2(Map.MAP_SIZE.x * scale_value, 0), tint)
	if overlays.get("Building footprints", false):
		for lot in Map.lots:
			draw_rect(Rect2(lot.position * scale_value + offset, lot.size * scale_value), Color("cb9367"))
	for edge in Map.roads:
		var points:=PackedVector2Array()
		for p in edge.points: points.append(p*scale_value+offset)
		draw_polyline(points,Color("a9a18c") if not edge.get("elevated",false) else Color("c2a366"),1.0)
	for id in Map.sites:
		if id=="S5": continue
		draw_circle(Map.sites[id]*scale_value+offset,3,Color("69c6a1"))
