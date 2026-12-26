extends Node3D
# Render shared Blender meshes in local groups so the far trail can be culled.
var rng := RandomNumberGenerator.new()
var tiles := {}
var world
var mesh_bank := {}
var foliage := ShaderMaterial.new()

func initialize(scene):
	world = scene
	rng.seed = 5307
	var library := preload("res://forest_library.glb").instantiate()
	for part in library.find_children("*","MeshInstance3D",true,false):
		mesh_bank[String(part.name)] = part.mesh
	library.free()
	foliage.shader = preload("res://forest_grain.gdshader")
	foliage.set_shader_parameter("woodland",true)

func choose(types: Array):
	return types[rng.randi_range(0,types.size()-1)]

func put(kind: String, point: Vector3, size: float):
	if kind != "Grass" and (point.distance_to(Vector3(2.25,0,246.35))<1.65 or point.distance_to(Vector3(-1.9,0,136.8))<1.85):
		rng.randf()
		return
	if world.activities.reserved(point): return
	if kind=="Shrub" and size>.88: world.activities.cover(point,true)
	if kind == "Grass": size *= 0.65
	if kind == "Fig": size *= 0.83
	if kind == "Banana": size *= 0.92
	var key := Vector2i(floori(point.x/20),floori(point.z/18))
	if not tiles.has(key): tiles[key] = {}
	if not tiles[key].has(kind): tiles[key][kind] = []
	var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*size)
	tiles[key][kind].append(Transform3D(basis,world.on_ground(point)))

func tree_at(p: Vector3, height: float):
	var kind: String
	if p.z<0:
		kind = choose(["Crook","Strangler","Snag","Crook","Strangler","Snag","WildJack"])
	else:
		kind = choose(["WildJack","Fig","Fig","Areca","WildJack","Coconut"])
	if p.z>70. and p.z<220. and sin(p.z*.042)>.52: kind = choose(["Areca","Coconut","WildJack"])
	if p.z< -100. and cos(p.z*.037)>.45: kind = choose(["Snag","Crook","Snag"])
	put(kind,p,clampf(height/7.3,0.74,1.4))

func forbidden(p: Vector3) -> bool:
	if absf(p.z)<18.55 or (p.z>238 and (absf(p.x)<3.3 or rng.randf()<.7)): return true
	if p.z< -244.4 and p.z> -253.5 and p.x< -8.25 and p.x> -15.55: return true
	return p.z< -250.8 and p.z> -263 and p.x> -5.4 and p.x<7.8

func populate():
	for p in [Vector3(-2,0,-22),Vector3(-4,0,-53),Vector3(-3,0,-74),Vector3(9,0,-80)]:
		put("Strangler",p,1.65)
		world.block(p+Vector3.UP*4,Vector3(1.32,8,1.32))
	for p in [Vector3(18,0,24),Vector3(-11,0,29),Vector3(-8,0,23),Vector3(-3,0,45),Vector3(-14,0,56),Vector3(12,0,31)]:
		if not world.near_route(p,3.1): put("Coconut",p,1.03)
	# Extend the tree line beyond the walkable banks and behind the temple.
	for i in range(410):
		var p := Vector3(rng.randf_range(-33,33),0,rng.randf_range(-280,-264))
		if i>65: p=Vector3(choose([-1,1])*rng.randf_range(24,34),0,rng.randf_range(-265,257))
		if absf(p.z)>18.7: tree_at(p,rng.randf_range(6.0,11.5))
	for i in range(6760):
		var p := Vector3(rng.randf_range(-23,23),0,rng.randf_range(-266,264))
		if world.activities.reserved(p) or forbidden(p) or world.near_route(p,2.45): continue
		var dark := p.z<0
		var kind: String = choose(["Ginger","Fern","Shrub","Stone","Grass","Shrub","Fungi"] if dark else ["Fern","Shrub","Ginger","Shrub","Stone","Grass","Ixora"])
		if p.z<235 and i%9==0 and not world.near_route(p,3.6):
			kind = choose(["Crook","Snag","Bamboo"] if dark else ["Banana","Bamboo","Areca"])
			if kind in ["Crook","Snag","Areca"]:
				world.block(p+Vector3.UP*2.5,Vector3(0.55,5,0.55))
		put(kind,p,rng.randf_range(0.63,1.45))
	for i in range(5720):
		var p := Vector3(rng.randf_range(-23,23),.022,rng.randf_range(-266,266))
		if absf(p.z)<18.4 or (p.z< -244 and absf(p.x)<16): continue
		if p.z>250 and absf(p.x)<2.3: continue
		put(choose(["Grass","Litter","Litter","Fern","Grass"]),p,rng.randf_range(.34,.9))
	var moving := foliage.duplicate() as ShaderMaterial
	moving.set_shader_parameter("rustle",true)
	for tile in tiles.values():
		for kind in tile:
			var items: Array = tile[kind]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh_bank[kind]
			mm.instance_count = items.size()
			for i in range(items.size()): mm.set_instance_transform(i,items[i])
			var patch := MultiMeshInstance3D.new()
			patch.multimesh = mm
			patch.material_override = moving if kind in ["Grass","Ixora","Fern","Banana","Shrub","Ginger","Coconut"] else foliage
			patch.visibility_range_end = 48.0
			if kind in ["Litter","Grass","Fungi","Fern","Ginger"]:
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				patch.visibility_range_end = 29.0
			add_child(patch)
	tiles.clear()

# Abandoned roadside lamp niches. A few still burn on the approach to the shrine.
func old_lamps():
	var markers := [Vector3(4.2,0,-244),Vector3(-6.1,0,-246)]
	for i in range(markers.size()):
		var p: Vector3 = markers[i]
		if world.near_route(p,1.78): continue
		var foot: Node3D = world.joint(self,world.on_ground(p))
		foot.rotation.y = rng.randf_range(-0.2,0.2)
		foot.rotation.z = rng.randf_range(-0.15,0.15)
		world.block(p+Vector3.UP*0.69,Vector3(0.48,1.49,0.48))
		for y in range(3):
			world.box(foot,Vector3.UP*(0.065+y*0.13),Vector3(0.96-y*0.17,0.16,0.83-y*0.13),"43483b")
		world.box(foot,Vector3.UP*0.68,Vector3(0.37,0.68,0.37),"4a4742")
		world.box(foot,Vector3.UP*1.04,Vector3(0.66,0.12,0.66),"615e51")
		for x in [-0.225,0.225]:
			for z in [-0.225,0.225]:
				world.box(foot,Vector3(x,1.31,z),Vector3(0.078,0.48,0.078),"54493e")
		for y in range(4):
			world.box(foot,Vector3.UP*(1.59+y*0.084),Vector3(0.82-y*0.18,0.096,0.82-y*0.18),"274f3d" if y%2 else "373632")
		if i in [0,3,5,7,10]: continue
		var ember := SphereMesh.new()
		ember.radius=0.047
		ember.height=0.17
		world.shape(foot,ember,Vector3.UP*1.21,"ff832f",true)
		var light := OmniLight3D.new()
		light.position=Vector3.UP*1.26
		light.light_color=Color("ff792b")
		light.omni_range=3.7
		light.light_energy=1.37
		foot.add_child(light)
		var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(light,"light_energy",0.82,rng.randf_range(0.11,0.28))
		pulse.tween_property(light,"light_energy",1.49,rng.randf_range(0.16,0.46))
		pulse.tween_property(light,"light_energy",1.28,0.16)
