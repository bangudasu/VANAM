extends Node3D

# The local origin is the centre of the shrine. The front faces the river (+Z).
var world
var rng := RandomNumberGenerator.new()
var lamps := []
var weathered := {}
var clock := 0.0

var owl_head: Node3D

func build(scene):
	world = scene
	rng.seed = 209
	position = Vector3(0,0,-259)
	shrine()
	pond()
	roots()
	make_owl()

func stone(p: Vector3, size: Vector3, tint: String, solid=false):
	if solid: world.block(p+position,size)
	var piece = world.box(self,p,size,tint)
	if not weathered.has(tint):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://forest_grain.gdshader")
		surface.set_shader_parameter("carved",true)
		surface.set_shader_parameter("stone_tint",Color(tint))
		weathered[tint] = surface
	piece.material_override = weathered[tint]
	return piece

func rod(a: Vector3,b: Vector3,r: float,tip: float,tint: String,glow=false):
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.bottom_radius = r
	mesh.top_radius = tip
	mesh.height = a.distance_to(b)
	var part = world.shape(self,mesh,(a+b)*0.5,tint,glow)
	part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return part

func shrine():
	var shrine_mesh := preload("res://root_temple.glb").instantiate()
	add_child(shrine_mesh)
	var sky := OmniLight3D.new()
	sky.position = Vector3(1.55,6.5,4.36)
	sky.light_color = Color("b6cbd5")
	sky.light_energy = 5.0
	sky.omni_range = 8.9
	add_child(sky)
	var texture := ShaderMaterial.new()
	texture.shader = preload("res://forest_grain.gdshader")
	for part in shrine_mesh.find_children("*","MeshInstance3D",true,false):
		part.material_override = texture
	texture.set_shader_parameter("portal",true)
	for side in [-1,1]:
		world.block(position+Vector3(side*1.94,1.52,0),Vector3(2.38,3.04,4.64))
		stone(Vector3(side*.82,1.62,1.08),Vector3(.14,2.04,2.48),"443326")
	world.block(position+Vector3(0,1.55,-.48),Vector3(1.5,3.,1.36))
	world.block(position+Vector3(0,.33,0),Vector3(6.86,.66,5.55))
	stone(Vector3(0,1.6,.05),Vector3(1.53,2.,.15),"301c16")
	stone(Vector3(0,2.75,1.21),Vector3(1.62,.22,2.4),"34251a")
	oil_lamp(Vector3(.37,.66,.48))
	world.block(position+Vector3(0,3.19,0),Vector3(8.25,0.15,6.88))
	for signum in [-1,1]:
		world.block(position+Vector3(signum*1.54,1.61,2.72),Vector3(0.65,3.12,0.66))
		oil_lamp(Vector3(signum*2.42,0,5.4))
	# A continuous collision ramp follows the four visible steps.
	var stairs := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	var ramp := ConvexPolygonShape3D.new()
	var verts := PackedVector3Array()
	for x in [-1.54,1.54]:
		verts.append(Vector3(x,-.08,4.29))
		verts.append(Vector3(x,.0,4.29))
		verts.append(Vector3(x,.68,2.79))
		verts.append(Vector3(x,-.08,2.58))
		verts.append(Vector3(x,.68,2.58))
	ramp.points = verts
	hit.shape = ramp
	stairs.add_child(hit)
	add_child(stairs)

func oil_lamp(p: Vector3):
	rod(p,p+Vector3.UP*0.13,0.31,0.19,"896133")
	rod(p+Vector3.UP*0.13,p+Vector3.UP*1.04,0.09,0.058,"b48846")
	rod(p+Vector3.UP*0.94,p+Vector3.UP*1.09,0.07,0.35,"bd8733")
	for i in range(5):
		var wick := p+Vector3.UP*1.09+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5)*0.25
		rod(wick,wick+Vector3.UP*0.135,0.046,0.002,"ffb832",true)
	var light := OmniLight3D.new()
	light.position = p+Vector3.UP*1.3
	light.light_color = Color("ff9848")
	light.omni_range = 6.0
	add_child(light)
	lamps.append(light)

func pond():
	var center := Vector3(-12,0.047,10)
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6,8)
	water.mesh = plane
	water.position = center
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://pond.gdshader")
	water.material_override = mat
	add_child(water)
	world.block(position+center+Vector3.UP,Vector3(6,3,8),2)
	for i in range(10):
		for row in range(3):
			var p := center+Vector3(2.25+0.32*row,0.04+0.105*row,i*0.8-3.6)
			stone(p,Vector3(0.34,0.14+row*0.08,0.78),"656657" if rng.randf()>0.33 else "505a38")
		stone(center+Vector3(-3,0.1,i*0.8-3.6),Vector3(0.5,0.34,0.78),"4e543e")
	for side in [-1,1]:
		for i in range(8):
			stone(center+Vector3(-2.63+0.75*i,0.1,side*4),Vector3(0.73,0.26,0.43),"505747")
	for i in range(23):
		var pad := center+Vector3(rng.randf_range(-2.6,1.63),0.012+i*0.0009,rng.randf_range(-3.5,3.5))
		var radius := rng.randf_range(0.12,0.31)
		var card := PlaneMesh.new()
		card.size = Vector2.ONE*radius*2.
		var leaf := MeshInstance3D.new()
		leaf.mesh = card
		leaf.position = pad+Vector3.UP*.014
		leaf.rotation.y = i*2.4
		var mask := ShaderMaterial.new()
		mask.shader = preload("res://lily.gdshader")
		mask.set_shader_parameter("pigment",Color("648342" if i%2 else "456346"))
		leaf.material_override = mask
		add_child(leaf)
		if i%5==0:
			for k in range(7):
				var offset := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/7)*0.11
				rod(pad+Vector3.UP*0.04,pad+offset+Vector3.UP*0.125,0.049,0.006,"efcbd0")
			rod(pad,pad+Vector3.UP*0.1,0.034,0.036,"ffd266")
	var moon := OmniLight3D.new()
	moon.position = center+Vector3(0,2.7,0)
	moon.light_color = Color("90c8df")
	moon.light_energy = 1.25
	moon.omni_range = 6.4
	add_child(moon)

func roots():
	# Keep the walking line beneath the arch clear, including a running jump.
	var path := [Vector3(6.2,0,0),Vector3(5.8,2.4,0.7),Vector3(6.4,3.9,2.8),Vector3(6.6,3.45,5.9),Vector3(7.1,2.2,7.4),Vector3(7.4,0,8.1)]
	for j in range(3):
		for i in range(1,path.size()):
			var shift := Vector3(j*0.24,j*0.23,0)
			rod(path[i-1]+shift,path[i]+shift,0.46-j*0.09,0.4-j*0.09,"49322a" if j==0 else "362924")
	for i in range(16):
		var a := Vector3(6.25+rng.randf()*0.5,3.65,rng.randf_range(2.45,5.9))
		rod(a,a+Vector3.DOWN*rng.randf_range(0.35,1.12),0.039,0.008,"424d2d")
	for start in [Vector3(-5.85,0,0),Vector3(7.4,0,8.1),Vector3(-14.85,0,5)]:
		for i in range(8):
			var end := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
			rod(start+Vector3.UP*1.6,start+end*1.5,0.24,0.11,"443329")
			rod(start+end*1.5,start+end*2.3,0.11,0.022,"443329")

func make_owl():
	var perch := Vector3(-7.9,2.26,5.55)
	rod(Vector3(-5.95,1.5,0),perch,0.21,0.085,"4d362b")
	var owl := preload("res://owl.glb").instantiate() as Node3D
	add_child(owl)
	owl.name = "SpottedOwl"
	owl.position = perch+Vector3(0.03,0.077,-0.085)
	owl.rotation.y = PI+0.68
	owl_head = owl.get_node("Head")

func _process(dt):
	clock += dt
	for i in range(lamps.size()):
		lamps[i].light_energy = 3.2+0.17*sin(13*clock+i)+0.09*sin(26.2*clock+i*3)

	owl_head.rotation.y = 0.63*tanh(sin(clock*0.69)*4.0)


