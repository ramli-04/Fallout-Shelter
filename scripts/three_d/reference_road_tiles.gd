extends RefCounted
const Map=preload("res://scripts/city_map.gd")
const C=preload("res://scripts/three_d/world_coordinates.gd")
static var materials: Dictionary={}
const NODE_TILES=["intersection_4way","intersection_alt_1","intersection_alt_2","intersection_alt_3","junction_T_N","junction_T_E","junction_T_S","junction_T_W","corner_NE","corner_NW","corner_SE","corner_SW","dead_end","dead_end_crosswalk","cul_de_sac","roundabout_garden","roundabout_lawn","roundabout_fountain"]
static func material(lanes: int) -> Material:
	if lanes == -1: return preload("res://scripts/three_d/road_ground_art.gd").plain_asphalt_material()
	if materials.has(lanes): return materials[lanes]
	var assets := preload("res://scripts/three_d/assets_one.gd")
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D sheet : source_color,filter_linear_mipmap,repeat_disable;
uniform int lanes;
uniform int node_tiles[18];
uniform int node_turns[18];

vec4 road_tile(int id, vec2 uv) {
	vec2 p=vec2(float(id%5)*320.0+160.0,float(id/5)*192.0+19.0);
	vec2 inset=.055+.89*clamp(uv,vec2(0.0),vec2(1.0));
	p+=vec2(145.0,77.0)*inset.x+vec2(-145.0,77.0)*inset.y;
	return texture(sheet,p/vec2(1600.0,768.0));
}
void fragment(){
	vec2 uv=vec2(clamp(UV.x,0.0,1.0),fract(UV.y));
	int tile=lanes>=4?5:4;
	if(UV2.x>.5 && lanes!=-2){
		int index=clamp(int(UV2.x+.1)-1,0,17);
		tile=node_tiles[index];
		uv=clamp(UV,vec2(0.0),vec2(1.0));
		int turns=node_turns[index];
		if(turns==1)uv=vec2(uv.y,1.0-uv.x);
		if(turns==2)uv=1.0-uv;
		if(turns==3)uv=vec2(1.0-uv.y,uv.x);
	}
	vec4 color=road_tile(tile,uv);
	if(lanes==-2){
		color=road_tile(0,vec2(fract(UV.x*3.0),fract(UV.y*2.0)));
		float divider=1.0-smoothstep(.015,.033,abs(fract(UV.x*6.0)-.5));
		float bays=smoothstep(.56,.59,UV.y)*(1.0-smoothstep(.95,.98,UV.y));
		color.rgb=mix(color.rgb,vec3(.53),divider*bays);
	}
	if(color.a<.85)color=road_tile(0,.22+.56*uv);
	ALBEDO=color.rgb; ROUGHNESS=1.0;
}
"""
	var result := ShaderMaterial.new()
	result.shader = shader
	result.set_shader_parameter("sheet", assets.roads())
	result.set_shader_parameter("lanes", lanes)
	result.set_shader_parameter("node_tiles", PackedInt32Array([18,10,18,10,17,17,17,17,15,15,16,16,0,8,13,14,14,14]))
	result.set_shader_parameter("node_turns", PackedInt32Array([0,0,0,0,1,2,3,0,0,3,1,2,0,0,0,0,0,0]))
	materials[lanes] = result
	return result
static func conforming_surface(parent: Node3D,vertices: PackedVector3Array) -> void:
	var groups: Dictionary={}
	for i in range(0,vertices.size(),3):
		var center: Vector2=C.to_simulation((vertices[i]+vertices[i+1]+vertices[i+2])/3)
		var nearest: Dictionary=Map.nearest_edge(center)
		var road: Dictionary=nearest.edge; var lanes:=int(road.lanes)
		if lanes==4 and road.kind=="arterial" and int(road.from)%3==0: lanes=5
		var a: Vector2=road.points[nearest.segment]; var b: Vector2=road.points[nearest.segment+1]
		var tangent: Vector2=(b-a).normalized(); var normal:=tangent.orthogonal(); var width:=float(road.width)
		var parking: Dictionary={}
		for lot in Map.parking_lots:
			if Geometry2D.is_point_in_polygon(center,lot.polygon): parking=lot; lanes=-1; break
		var plain:=0.0; var junction_center:=Vector2.ZERO
		for id in [road.from,road.to]:
			var connections: PackedInt64Array=Map.graph.get_point_connections(id)
			var node: Vector2=Map.graph.get_point_position(id)
			if center.distance_to(node)>width*1.1+25: continue
			if connections.size()>=4: plain=1+posmod(int(id),4)
			elif connections.size()==3:
				var mask:=0
				for connection in connections:
					var direction: Vector2=Map.graph.get_point_position(connection)-node
					mask|=(1 if direction.x>0 else 2) if absf(direction.x)>absf(direction.y) else (4 if direction.y>0 else 8)
				plain=5+({8:0,1:1,4:2,2:3}.get(15^mask,0))
			elif connections.size()==1: plain=13+posmod(int(id),2)
			elif connections.size()==2:
				var first: Vector2=(Map.graph.get_point_position(connections[0])-node).normalized()
				var second: Vector2=(Map.graph.get_point_position(connections[1])-node).normalized()
				if absf(first.dot(second))<.5: plain=9+posmod(int(id),4)
			if plain>0: junction_center=node
		if Geometry2D.is_point_in_polygon(center,Map.grove.bulb): plain=15; junction_center=Map.grove.center
		for roundabout in Map.roundabout_data:
			var round_center:=Map._v2(roundabout.center)
			if center.distance_to(round_center)<float(roundabout.radius)*1.25: plain=16+posmod(int(road.from),3); junction_center=round_center
		if not parking.is_empty(): plain=0.0
		if not groups.has(lanes):
			var surface:=SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES); groups[lanes]=surface
		var surface: SurfaceTool=groups[lanes]
		for j in range(3):
			var point: Vector2=C.to_simulation(vertices[i+j]); var offset: Vector2=point-a
			var uv:=Vector2(.5+offset.dot(normal)/width,offset.dot(tangent)/width)
			if plain>0:
				uv=Vector2(.5,.5)+(point-junction_center)/(width*2.6)
			if not parking.is_empty():
				var relative: Vector2=point-parking.polygon[0]
				uv=Vector2(relative.dot(parking.tangent)/230,relative.dot(parking.normal)/150)
			surface.set_uv(uv); surface.set_uv2(Vector2(plain,0)); surface.add_vertex(vertices[i+j])
	for lanes in groups:
		var node:=MeshInstance3D.new(); node.name="ReferenceRoadArtwork"; node.mesh=groups[lanes].commit(); node.material_override=material(lanes); node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(node)

static func paving_surface(parent: Node3D,vertices: PackedVector3Array) -> void:
	var groups: Dictionary={}
	for i in range(0,vertices.size(),3):
		var point: Vector2=C.to_simulation((vertices[i]+vertices[i+1]+vertices[i+2])/3)
		var nearest: Dictionary=Map.nearest_edge(point)
		var key: String="wide_sidewalk" if float(nearest.edge.sidewalk)>=70 else "sidewalk"
		if not groups.has(key):
			var surface:=SurfaceTool.new(); surface.begin(Mesh.PRIMITIVE_TRIANGLES); groups[key]=surface
		var road: Dictionary=nearest.edge
		var start: Vector2=road.points[nearest.segment]; var direction: Vector2=(road.points[nearest.segment+1]-start).normalized(); var normal:=direction.orthogonal()
		for j in range(3):
			var position: Vector2=C.to_simulation(vertices[i+j]); var delta: Vector2=position-start
			var side: float=(absf(delta.dot(normal))-float(road.width)*.5)/maxf(float(road.sidewalk),1)
			groups[key].set_uv(Vector2(side,delta.dot(direction)/(80.0 if key=="wide_sidewalk" else 40.0))); groups[key].add_vertex(vertices[i+j])
	for key in groups:
		var node:=MeshInstance3D.new(); node.name="ReferencePaving_"+key; groups[key].generate_normals(); node.mesh=groups[key].commit(); node.material_override=preload("res://scripts/three_d/reference_sprite_catalog.gd").road_material(key,Color.WHITE); parent.add_child(node)
