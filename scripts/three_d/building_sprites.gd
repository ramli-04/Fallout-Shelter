extends RefCounted
## The supplied sprite sheet defines visual scale independently of collision parcels.
const Map = preload("res://scripts/city_map.gd")
const Art = preload("res://scripts/three_d/reference_sprite_catalog.gd")
const AssetsOne = preload("res://scripts/three_d/assets_one.gd")
const HOUSE_ART := ["grid_house", "grid_cottage", "grid_townhouse", "grid_residential_brick"]
const CIVIC_ART := {"fire": "new_fire", "police": "new_police", "medical": "grid_medical",
	"school": "grid_townhouse", "office": "grid_office"}
const PITCH_COSINE := 0.8660254
static var materials: Dictionary = {}
static var shared_shader: Shader

static func registration(kind: String) -> Dictionary:
	var record: Dictionary = AssetsOne.catalog.sprites[kind]
	var region: Rect2 = Art.REGIONS[kind]
	# Vertical openings are foreshortened in the sheet's 30-degree projection.
	var metres_per_pixel: float = float(record.opening_height_m) * PITCH_COSINE / float(record.opening_height_px)
	var width := region.size.x * metres_per_pixel
	var height := region.size.y * metres_per_pixel
	var ground_depth: float = width * float(record.ground_depth_ratio)
	var anchor := (height * .47 - ground_depth * .5) / PITCH_COSINE
	return {"width": width, "height": height, "anchor": anchor, "ground_depth": ground_depth}

static func texture(key: String) -> Texture2D:
	var kind := key.get_slice(":", 1)
	return Art.atlas(kind)

static func info(recipe: Dictionary, index: int) -> Dictionary:
	var district: String = Map.lot_districts[index]
	var kind := "apartment"
	if recipe.roof or district == "GROVE" or (district == "RESIDENTIAL" and recipe.height <= 6):
		kind = "house"
	elif recipe.chimneys or district == "INDUSTRIAL":
		kind = "industrial"
	elif district == "DOWNTOWN" and index % 3 == 0:
		kind = "office"
	for poi in Map.pois:
		if poi.footprint == Map.lots[index]:
			kind = {"Fire Station": "fire", "Police Station": "police", "Medical Station": "medical",
				"School": "school", "Bank": "office"}.get(poi.kind, kind)
			break
	var sprite_kind: String = CIVIC_ART.get(kind, "grid_apartment")
	if kind == "house":
		sprite_kind = HOUSE_ART[index % HOUSE_ART.size()]
	elif kind == "industrial":
		sprite_kind = "grid_residential_brick"
	if index < Map.building_data.size() and Map.building_data[index].has("garage_id"):
		sprite_kind = "grid_cottage"
	var placement := registration(sprite_kind)
	var facing := posmod(roundi(Map.lot_angles[index] / (PI * .5)), 4)
	placement.merge({"kind": kind, "key": "sheet:%s:%d" % [sprite_kind, facing], "offset": Vector2.ZERO})
	return placement

static func material(key: String) -> ShaderMaterial:
	if materials.has(key):
		return materials[key]
	if shared_shader == null:
		shared_shader = Shader.new()
		shared_shader.code = shader_source()
	var result := ShaderMaterial.new()
	result.shader = shared_shader
	var artwork := texture(key)
	var region: Rect2 = Art.REGIONS[key.get_slice(":", 1)]
	var size := Vector2(artwork.get_size())
	result.set_shader_parameter("artwork", artwork)
	result.set_shader_parameter("uv_region", Vector4(region.position.x / size.x, region.position.y / size.y,
		region.size.x / size.x, region.size.y / size.y))
	result.set_shader_parameter("mirror", mirrored(key))
	materials[key] = result
	return result

static func mirrored(key: String) -> bool:
	return key.get_slice(":", 1) not in ["new_police", "new_fire", "grid_medical"] and int(key.get_slice(":", 2)) in [1, 2]

static func shader_source() -> String:
	return """shader_type spatial;
render_mode unshaded,cull_disabled,depth_prepass_alpha;
uniform sampler2D artwork : source_color,filter_linear_mipmap,repeat_disable;
uniform float opacity=1.0;
uniform vec4 uv_region=vec4(0.0,0.0,1.0,1.0);
uniform bool mirror=false;
varying float sprite_depth;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
 MODELVIEW_MATRIX[0]*=length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX[1]*=length(MODEL_MATRIX[1].xyz);
 // Sort the flat artwork at the near edge of its reserved footprint.
 // Centre depth lets the ground in front of the centre erase the sprite base.
 vec4 sort_position=MODELVIEW_MATRIX[3];
 sort_position.z+=abs(VERTEX.x)*length(MODEL_MATRIX[0].xyz)*0.9;
 vec4 clip=PROJECTION_MATRIX*sort_position;
 sprite_depth=clip.z/clip.w;
}
void fragment(){
 vec2 uv=vec2(mirror?1.0-UV.x:UV.x,UV.y);
 vec4 c=texture(artwork,uv_region.xy+uv*uv_region.zw);
 if(c.a<0.1)discard;
 ALBEDO=c.rgb;
 ALPHA=c.a*opacity;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 DEPTH=sprite_depth*0.5+0.5;
#else
 DEPTH=sprite_depth;
#endif
}
"""
static func build(parent: Node3D,recipe: Dictionary,index: int) -> Node3D:
	var data:=info(recipe,index); var root:=Node3D.new(); root.name="BuildingSprite"; root.set_meta("architecture_type",data.kind); parent.add_child(root)
	var node:=MeshInstance3D.new(); var quad:=QuadMesh.new(); quad.size=Vector2(data.width,data.height); node.mesh=quad; root.position=parent.basis.inverse()*Vector3(data.offset.x,0,data.offset.y); node.position.y=data.anchor; node.material_override=material(data.key); node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.extra_cull_margin=data.height; root.add_child(node); return root

static func visual_door(recipe: Dictionary,index: int) -> Vector2:
	var data:=info(recipe,index)
	var kind: String = data.key.get_slice(":", 1)
	var uv := AssetsOne.vector(AssetsOne.catalog.sprites[kind].threshold)
	if mirrored(data.key): uv.x=1-uv.x
	var ground_center: float=.97-float(data.ground_depth)/(2*float(data.height))
	var screen_x: float=(uv.x-.5)*float(data.width)
	var screen_down: float=(uv.y-ground_center)*float(data.height)
	var offset:=Vector2(screen_x+screen_down/.5,-screen_x+screen_down/.5)/sqrt(2.0)
	return Map.lots[index].get_center()+(offset+data.offset)/.1
