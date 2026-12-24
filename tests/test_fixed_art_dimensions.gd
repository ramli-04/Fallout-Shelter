extends SceneTree
func _initialize() -> void:
	var buildings=preload("res://scripts/three_d/building_sprites.gd")
	var art=preload("res://scripts/three_d/assets_one.gd")
	var vehicles=preload("res://scripts/three_d/runtime_model_catalog.gd")
	var checks:=0
	for kind in art.catalog.sprites:
		var record: Dictionary = art.catalog.sprites[kind]
		if not record.has("opening_height_px"): continue
		var placement := buildings.registration(kind)
		var opening_height: float = placement.height / float(record.region[3]) * float(record.opening_height_px)
		assert(is_equal_approx(opening_height / buildings.PITCH_COSINE, float(record.opening_height_m)))
		checks += 1
	var paths: Dictionary={}
	for model in preload("res://scripts/vehicle_catalog.gd").TYPES:
		var path: String=vehicles.vehicle_path(model,"Civilian")
		var dimensions: Vector3=vehicles.vehicle_dimensions(model)
		if not path.is_empty():
			if paths.has(path): assert(paths[path]==dimensions)
			paths[path]=dimensions
		var small=preload("res://scripts/three_d/vehicle_3d.gd").new()
		var large=preload("res://scripts/three_d/vehicle_3d.gd").new()
		small.configure({"model":model,"length":10,"width":8,"body_height":.5})
		large.configure({"model":model,"length":100,"width":40,"body_height":6})
		assert(Vector3(small.width,small.height,small.length)==Vector3(large.width,large.height,large.length)); checks+=1
		small.free(); large.free()
	assert(preload("res://scripts/three_d/grass_material.gd").material().get_shader_parameter("metres")==float(art.catalog.surfaces.grass.metres)); checks+=1
	print("Fixed artwork dimensions: %d checks passed"%checks); quit()
