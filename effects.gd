extends Node3D

# The river and pond are separated by 75 metres and never share a visible vista.
const SURFACE := 1 << 19
var reflection := SubViewport.new()
var eye := Camera3D.new()
var rng := RandomNumberGenerator.new()
var stones: Array[Vector3] = []
var pond: MeshInstance3D
var river: MeshInstance3D
var spray := []

func setup(w):
	process_priority = 60
	w.env.ssao_enabled = true
	w.env.ssao_radius = 1.05
	w.env.ssao_intensity = 1.38
	w.env.ssao_detail = .55
	w.sun.light_angular_distance = .74
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	w.mist.layers = SURFACE
	reflection.size = Vector2i(640,360)
	reflection.render_target_update_mode = SubViewport.UPDATE_DISABLED
	reflection.disable_3d = false
	reflection.use_occlusion_culling = false
	add_child(reflection)
	eye.cull_mask &= ~SURFACE
	reflection.add_child(eye)
	eye.environment = w.env
	eye.current = true
	rng.seed = 887
	rapids()
	var noise := FastNoiseLite.new()
	noise.frequency = .045
	noise.fractal_octaves = 5
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var turbulent := NoiseTexture2D.new()
	turbulent.width = 256
	turbulent.height = 256
	turbulent.noise = noise
	turbulent.seamless = true
	var detail = flecks()
	var cache := {}
	for mesh in w.find_children("*","MeshInstance3D",true,false):
		var mat = mesh.material_override
		if mat is ShaderMaterial:
			if mat.shader == preload("res://river.gdshader") or mat.shader == preload("res://pond.gdshader"):
				mesh.layers = SURFACE
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mat.set_shader_parameter("mirror",reflection.get_texture())
				mat.set_shader_parameter("turbulence",turbulent)
				if mat.shader == preload("res://river.gdshader"):
					river = mesh
					mat.set_shader_parameter("current_map",flow_field())
				else:
					pond = mesh
			continue
		if not mesh.mesh: continue
		var organic: bool = w.avatar.is_ancestor_of(mesh) or w.dog.is_ancestor_of(mesh) or w.habitat.is_ancestor_of(mesh) or w.encounter.is_ancestor_of(mesh) or mesh.find_parent("SpottedOwl") != null
		for i in mesh.mesh.get_surface_count():
			var src = mesh.get_active_material(i)
			if not src is StandardMaterial3D: continue
			var key = src.get_instance_id()*2+int(organic)
			if not cache.has(key):
				# Retain imported maps, vertex colours, alpha modes and lamp emission.
				var m := src.duplicate() as StandardMaterial3D
				m.detail_enabled = true
				m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
				m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				m.detail_albedo = detail
				m.uv2_triplanar = true
				m.uv2_scale = Vector3.ONE*(2.2 if organic else .74)
				if organic:
					m.subsurf_scatter_enabled = true
					m.subsurf_scatter_strength = .095
					if m.albedo_texture:
						m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						m.roughness=.82
						m.metallic_specular=.26
				cache[key] = m
			if mat: mesh.material_override = cache[key]
			else: mesh.set_surface_override_material(i,cache[key])

func flecks():
	var tile := Image.create(128,128,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = .089
	for y in 128:
		for x in 128:
			var d := .86+.12*noise.get_noise_2d(x,y)+rng.randf_range(-.07,.07)
			tile.set_pixel(x,y,Color(d,d,d,.44))
	tile.generate_mipmaps()
	return ImageTexture.create_from_image(tile)

func rapids():
	# Variable-radius Poisson disk rejection. Keep the central swimming channel free.
	for i in 180:
		var x := rng.randf_range(-21,21)
		if absf(x)<4.5: continue
		var p := Vector3(x,rng.randf_range(-15.95,15.95),rng.randf_range(.26,.72))
		var ok := true
		for other in stones:
			if Vector2(p.x-other.x,p.y-other.y).length() < p.z+other.z+1.23:
				ok = false
				break
		if not ok: continue
		stones.append(p)
		var rock := MeshInstance3D.new()
		add_child(rock)
		rock.position = Vector3(x,.015,p.y)
		rock.mesh = boulder(p.z,stones.size())
		rock.rotation = Vector3(rng.randf_range(-.32,.32),rng.randf()*TAU,rng.randf_range(-.27,.27))
		var stone := ShaderMaterial.new()
		stone.shader = preload("res://forest_grain.gdshader")
		stone.set_shader_parameter("carved",true)
		stone.set_shader_parameter("stone_tint",Color("504f42").lerp(Color("303933"),rng.randf()))
		rock.material_override = stone
		if p.z>.38: splash(p)
		if stones.size()>=26: break

static func boulder(radius: float, index: int):
	var random := RandomNumberGenerator.new()
	random.seed = index+453
	var height := random.randf_range(.36,.78)*radius
	var points := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 3:
		for i in 8:
			var a := TAU*i/8.+random.randf_range(-.13,.13)
			var r: float = radius*[1.13,.88,.46][ring]*random.randf_range(.81,1.15)
			var y: float = height*([-1.,.36,.87][ring]+random.randf_range(-.17,.17))
			points.append(Vector3(cos(a)*r+.16*y,y,sin(a)*r*.89))
	points.append(Vector3(radius*.18,height,0.))
	for i in 8:
		var j := (i+1)%8
		for k in [0,8]:
			for idx in [i,j,i+8,j,j+8,i+8]:
				st.add_vertex(points[k+idx])
		for idx in [i+16,j+16,24]:
			st.add_vertex(points[idx])
	st.generate_normals()
	return st.commit()

func splash(p: Vector3):
	var drops := CPUParticles3D.new()
	drops.position = Vector3(p.x-.96*p.z,.084,p.y)
	drops.layers = SURFACE
	drops.amount = 46
	drops.lifetime = .54
	drops.preprocess = .54
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(.045,.014,p.z*.53)
	drops.direction = Vector3(-.26,1,0)
	drops.spread = 46.
	drops.gravity = Vector3(2.,-10.,0.)
	drops.initial_velocity_min = 1.
	drops.initial_velocity_max = 2.85
	drops.scale_amount_min = .32
	drops.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(.025,.038)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://droplet.gdshader")
	quad.material = mat
	drops.mesh = quad
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)
	spray.append(drops)

func flow_field():
	# RG encodes signed current, B stores impact foam and downstream wake.
	var field := Image.create(512,96,false,Image.FORMAT_RGB8)
	field.fill(Color(.84,.5,0))
	for p in stones:
		for y in range(maxi(0,int((p.y+18.-p.z*2.5)*(96./36.))),mini(96,ceili((p.y+18.+p.z*2.5)*(96./36.)))):
			for x in range(maxi(0,int((p.x+25.-p.z*2.5)*10.24)),mini(512,ceili((p.x+25.+p.z*5.)*10.24))):
				var v := (Vector2((x+.5)/10.24-25.,(y+.5)*36./96.-18.)-Vector2(p.x,p.y))/p.z
				var bend := 1.-smoothstep(.8,2.4,v.length())
				var crest := 1.-smoothstep(.04,.5,absf(v.length()-.94))
				var wake := (1.-smoothstep(.2,1.,absf(v.y)))*smoothstep(.3,1.,v.x)*(1.-smoothstep(1.,4.8,v.x))
				var old := field.get_pixel(x,y)
				field.set_pixel(x,y,Color(old.r-.28*bend,old.g+.42*bend*clampf(v.y*1.6,-1.,1.),maxf(old.b,maxf(crest,.7*wake))))
	return ImageTexture.create_from_image(field)

func _process(_dt):
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var t := cam.get_camera_transform()
	var p := t.origin
	var near_river := absf(p.z)<50.
	for drops in spray:
		drops.visible = near_river and drops.position.distance_squared_to(p)<625.
	if not near_river and p.distance_to(pond.global_position)>32.:
		reflection.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var surface := river if near_river else pond
	reflection.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	eye.fov = cam.fov
	eye.near = cam.near
	eye.far = minf(68.,cam.far)
	p.y = 2.*surface.global_position.y-p.y
	eye.look_at_from_position(p,p-t.basis.z.bounce(Vector3.UP),-t.basis.y.bounce(Vector3.UP))

