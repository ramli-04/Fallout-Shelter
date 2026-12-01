extends SceneTree
const Sprites=preload("res://scripts/three_d/building_sprites.gd")
const Art=preload("res://scripts/three_d/reference_sprite_catalog.gd")
func _initialize() -> void:
	var checks:=0
	var assets := preload("res://scripts/three_d/assets_one.gd")
	for kind in assets.catalog.sprites:
		if not assets.catalog.sprites[kind].has("opening_height_px"): continue
		var result := Sprites.registration(kind)
		assert(Sprites.texture("sheet:%s:0" % kind).resource_path.begins_with("res://Assets 1/"))
		# The calibrated contact centre projects onto parcel centre at 30 degrees.
		var contact_y: float=result.height*.47-result.ground_depth*.5
		assert(absf(result.anchor*cos(deg_to_rad(30))-contact_y)<.0001)
		assert(result.height>0 and result.ground_depth>0); checks+=3
	var roads=preload("res://scripts/three_d/reference_road_tiles.gd")
	assert(roads.material(2).get_shader_parameter("sheet")!=null)
	assert(roads.material(4).get_shader_parameter("sheet")!=null)
	print("Sprite registration: %d checks, road axes passed"%checks); quit()
