extends RefCounted
## User-supplied isometric artwork, prepared with imagegen. Rendering only.
const AssetsOne=preload("res://scripts/three_d/assets_one.gd")
const STREETS="res://assets/reference_city/streets.png"
static var REGIONS={
	"lamp":Rect2(21,949,48,105), "stop":Rect2(233,955,44,96),
	"yield":Rect2(301,956,44,95), "street_sign":Rect2(363,952,62,100),
	"hydrant":Rect2(445,961,46,79), "bench":Rect2(145,1084,81,86),
	"wood_fence":Rect2(588,954,100,105), "iron_fence":Rect2(684,954,87,105),
	"hedge":Rect2(588,1068,102,108), "brick_wall":Rect2(858,955,94,102),
	"utility_pole":Rect2(77,950,75,110),"mailbox":Rect2(510,957,53,98),
	"bin":Rect2(10,1090,57,90),"recycling":Rect2(77,1090,61,94),
	"bus_stop":Rect2(233,1071,97,115),"manhole":Rect2(333,1103,57,47),
	"drain":Rect2(394,1094,68,66),"bollard":Rect2(475,1085,37,87),
	"bike_rack":Rect2(521,1092,48,85),"chain_fence":Rect2(690,954,77,104),
	"white_fence":Rect2(770,955,84,104),"gate":Rect2(693,1084,77,94),
	"accessible_paving":Rect2(967,1082,111,82),"loading_paving":Rect2(1080,1082,118,82),
	"road_damaged":Rect2(987,650,158,102),"road_pothole":Rect2(1154,650,157,102),
	"stone_wall":Rect2(772,1074,89,105),"concrete_wall":Rect2(865,1074,86,105)
}.merged(extra_regions()).merged(street_regions(), true)
static var textures: Dictionary={}
static var collection: Dictionary={}
static func street_regions() -> Dictionary:
	var result := {}
	for kind in AssetsOne.catalog.sprites:
		var rect: Array = AssetsOne.catalog.sprites[kind].region
		result[kind] = Rect2(rect[0], rect[1], rect[2], rect[3])
	return result

static func extra_regions() -> Dictionary:
	var result: Dictionary={}
	var source: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://resources/reference_collection.json"))
	for kind in source.assets:
		var r: Array=source.assets[kind].region
		result[kind]=Rect2(r[0],r[1],r[2],r[3])
	return result
static func load_collection() -> void:
	if not collection.is_empty(): return
	collection=JSON.parse_string(FileAccess.get_file_as_string("res://resources/reference_collection.json"))

static var materials: Dictionary={}
static var road_materials: Dictionary={}

static func road_material(kind: String,color: Color) -> Material:
	if kind.begins_with("ramp_edge"): return AssetsOne.surface("gravel")
	if kind == "curb": return AssetsOne.surface("brick")
	if kind == "alley": return AssetsOne.surface("dirt")
	if kind == "asphalt": return AssetsOne.surface("asphalt")
	if kind in ["highway","highway_elevated"] or kind.begins_with("ramp"): return preload("res://scripts/three_d/road_ground_art.gd").plain_asphalt_material()
	if kind in ["sidewalk","wide_sidewalk","curb"]: return preload("res://scripts/three_d/road_ground_art.gd").paving_material(kind=="wide_sidewalk")
	if kind not in ["asphalt","sidewalk","wide_sidewalk","curb","highway_elevated"] and not kind.begins_with("ramp"):
		return preload("res://scripts/three_d/geometry.gd").material(color)
	if road_materials.has(kind): return road_materials[kind]
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform bool pavement = false;
uniform bool wide_paving=false;
varying vec2 ground;
void vertex(){ ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
 vec2 tile=fract(ground/(pavement?(wide_paving?6.0:3.0):2.0));
 // Unproject the reference's paving diamond into a square on the road mesh.
 vec2 pixel=pavement ? vec2(100.0+(tile.x-tile.y)*68.0,800.0+(tile.x+tile.y)*33.0)
                     : vec2(50.0,690.0)+tile*vec2(12.0,12.0);
 if(wide_paving) pixel=vec2(746.0+(tile.x-tile.y)*60.0,797.0+(tile.x+tile.y)*33.0);
 vec3 detail=textureLod(sheet,pixel/vec2(1312.0,1199.0),0.0).rgb;
 ALBEDO=detail;
 ROUGHNESS=0.97;
}
"""
	var result:=ShaderMaterial.new(); result.shader=shader
	result.set_shader_parameter("sheet",atlas("lamp")); result.set_shader_parameter("pavement",kind in ["sidewalk","wide_sidewalk","curb"])
	result.set_shader_parameter("wide_paving",kind=="wide_sidewalk")
	road_materials[kind]=result
	return result

static func atlas(kind: String) -> Texture2D:
	if AssetsOne.catalog.sprites.has(kind):
		var path: String = AssetsOne.catalog.sprites[kind].path
		if not textures.has(path): textures[path] = load(path)
		return textures[path]
	load_collection()
	if kind.begins_with("new_"):
		var file: String=collection.atlas
		if not textures.has(file): textures[file]=load(file)
		return textures[file]
	if not textures.has(STREETS): textures[STREETS]=load(STREETS)
	return textures[STREETS]

static func cutout_mode(kind: String) -> int:
	if AssetsOne.catalog.sprites.has(kind): return 0
	return {"new_tree5":5}.get(kind,0)

static func material(kind: String) -> ShaderMaterial:
	if materials.has(kind): return materials[kind]
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 region;
uniform float opacity = 1.0;
uniform bool fire_crop = false;
uniform int signal_state = -1;
uniform int cutout_mask=0;
uniform bool flip_x=false;
void vertex() {
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
 MODELVIEW_MATRIX[0] *= length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX[1] *= length(MODEL_MATRIX[1].xyz);
 MODELVIEW_MATRIX[2] *= length(MODEL_MATRIX[2].xyz);

}
void fragment() {
 if (fire_crop && UV.y > 0.90 && UV.x < 0.44) discard;
 vec2 art_uv=vec2(flip_x?1.0-UV.x:UV.x,UV.y);
 if(cutout_mask==1 && art_uv.x<.11 && art_uv.y<.68)discard;
 if(cutout_mask==2 && ((art_uv.x>.75 && art_uv.y>.86)||(art_uv.x>.8 && art_uv.y<.025)))discard;
 if(cutout_mask==3 && art_uv.x>.88 && art_uv.y>.70)discard;
 if(cutout_mask==4 && art_uv.y<.13 && (art_uv.x<.47 || art_uv.x>.52))discard;
 if(cutout_mask==4 && art_uv.x>.968 && art_uv.y>.68)discard;
 if(cutout_mask==5 && art_uv.x>.61 && art_uv.y>.9)discard;
 vec4 pixel=texture(sheet,region.xy+art_uv*region.zw);
 if(pixel.a<0.15) discard;
 if(signal_state>=0){
  vec2 centers[3]=vec2[3](vec2(.29,.228),vec2(.29,.326),vec2(.29,.424));
  vec3 colors[3]=vec3[3](vec3(1.0,.12,.06),vec3(1.0,.55,.04),vec3(.10,.83,.29));
  for(int i=0;i<3;i++){
   float lens=1.0-smoothstep(.70,1.0,length((art_uv-centers[i])/vec2(.13,.029)));
   pixel.rgb=mix(pixel.rgb,i==signal_state?colors[i]:pixel.rgb*.24,lens*.85);
  }
 }
 ALBEDO=pixel.rgb; ALPHA=pixel.a*opacity;
}
"""
	var result:=ShaderMaterial.new(); result.shader=shader
	var texture:=atlas(kind); var r: Rect2=REGIONS[kind]; var s:=Vector2(texture.get_size())
	result.set_shader_parameter("sheet",texture)
	result.set_shader_parameter("region",Vector4(r.position.x/s.x,r.position.y/s.y,r.size.x/s.x,r.size.y/s.y))
	result.set_shader_parameter("opacity",1.0); result.set_shader_parameter("fire_crop",kind=="fire")
	result.set_shader_parameter("cutout_mask",cutout_mode(kind))
	materials[kind]=result
	return result

static func sprite(parent: Node3D,kind: String,width: float,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	load_collection()
	var node:=MeshInstance3D.new(); node.name="Artwork_"+kind
	var r: Rect2=REGIONS[kind]; var h: float=width*r.size.y/r.size.x
	var quad:=QuadMesh.new(); quad.size=Vector2(width,h)
	# Centre is raised in billboard space so the bottom edge meets the anchor.
	quad.center_offset=Vector3(0,h*.5,0); node.mesh=quad
	node.material_override=material(kind); node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=h; node.set_meta("reference_asset",kind); parent.add_child(node)
	return node

static var ground_materials: Dictionary={}
static func ground_decal(parent: Node3D,kind: String,size: Vector2,at: Vector3,heading: float=0.0) -> void:
	if not ground_materials.has(kind):
		var shader:=Shader.new(); shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D sheet : source_color,filter_linear_mipmap,repeat_disable;
uniform vec4 region;
void fragment(){vec2 uv=vec2(.5+(UV.x-UV.y)*.45,.06+(UV.x+UV.y)*.44); vec4 c=textureLod(sheet,region.xy+uv*region.zw,0.0); if(c.a<.8)discard; ALBEDO=c.rgb;}
"""
		var material:=ShaderMaterial.new(); material.shader=shader; var rect: Rect2=REGIONS[kind]; var texture_size:=Vector2(atlas(kind).get_size())
		material.set_shader_parameter("sheet",atlas(kind)); material.set_shader_parameter("region",Vector4(rect.position.x/texture_size.x,rect.position.y/texture_size.y,rect.size.x/texture_size.x,rect.size.y/texture_size.y)); ground_materials[kind]=material
	var node:=MeshInstance3D.new(); node.name="GroundArtwork_"+kind; var plane:=PlaneMesh.new(); plane.size=size; node.mesh=plane; node.material_override=ground_materials[kind]; node.position=at; node.rotation.y=-heading; node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(node)

static func fence_sprite(parent: Node3D,kind: String,width: float,at: Vector3,direction: Vector2) -> void:
	var node:=sprite(parent,kind,width,at)
	if absf(direction.x)>absf(direction.y):
		var key: String="flipped:"+kind
		if not materials.has(key):
			materials[key]=material(kind).duplicate(); materials[key].set_shader_parameter("flip_x",true)
		node.material_override=materials[key]
