extends Node3D

var ferry := preload("res://ferry.gd").new()
var activities := preload("res://activities.gd").new()
var woods := preload('res://woodland.gd').new()
var encounter := preload("res://encounter.gd").new()
var mist := MeshInstance3D.new()
var haze := ShaderMaterial.new()
var player := CharacterBody3D.new()
var pivot := Node3D.new()
var arm := SpringArm3D.new()
const FOLLOW_DISTANCE := 2.65
const FOLLOW_HEIGHT := 1.14
const FOLLOW_FOV := 52.0
var camera := Camera3D.new()
var avatar := Node3D.new()
var pup: Node3D
var dog_phase := 0.0
var stride := 0.0
var controls_time := 0.0
var dog := Node3D.new()
var animator: AnimationPlayer
var sun := DirectionalLight3D.new()
var env := Environment.new()
var hint := Label.new()
var jump_requested := false
var airborne := false
var landing := 0.0
var habitat := Node3D.new()
var flyers := []
var grazers := []
var wildlife_clock := 0.0
var ambience := []
var muted := false
var step_delay := 0.0

var night := 0.0
var intro := true
var complete := false
var swimming := false
var elapsed := 0.0
var ball: MeshInstance3D
var bark := AudioStreamPlayer3D.new()
var calls := [preload("res://sounds/call0.wav"),preload("res://sounds/call1.wav"),preload("res://sounds/call2.wav")]
var call_number := 0
var rig: Skeleton3D
var end_card := ColorRect.new()
var stroke := 0.0
var wet := 0.0
var water_material: ShaderMaterial
var dusk_clock := 0.0
var last_call := Vector3.ZERO
var materials := {}

func shape(parent, mesh, pos, color, glow=false):
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = on_ground(pos) if parent == self else pos
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		if glow:
			mat.emission_enabled = true
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 2.0
		materials[color] = mat
	obj.material_override = materials[color]
	parent.add_child(obj)
	return obj

func block(pos, size, mask=1):
	var body := StaticBody3D.new()
	body.collision_layer = mask
	var hit := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	hit.shape = bounds
	body.add_child(hit)
	body.position = on_ground(pos)
	add_child(body)

func box(parent,pos,size,color,solid=false):
	var mesh := BoxMesh.new()
	mesh.size = size
	if solid:
		block(pos,size)
	return shape(parent,mesh,pos,color)

func cone(pos,r1,r2,height,color):
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = r1
	mesh.top_radius = r2
	mesh.height = height
	mesh.radial_segments = 7
	return shape(self,mesh,pos,color)

# Fade the hills at the river, temple courtyard and spawn clearing.
func elevation(x: float, z: float) -> float:
	var fade := smoothstep(26.,39.,absf(z)) * (1.0-smoothstep(222.0,236.0,-z)) * (1.0-smoothstep(239.0,250.0,z))
	var ridge := 0.96+0.61*sin(z*0.19)+0.47*sin(x*0.26+z*0.092)
	return -1.65*(1.-smoothstep(14.,18.,absf(z)))+fade*(ridge+0.16*cos(x*0.42-z*0.31)+1.55*smoothstep(15.0,24.0,absf(x)))

func on_ground(p: Vector3) -> Vector3:
	return p+Vector3.UP*elevation(p.x,p.z)

func landscape():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.27
	noise.seed = 892
	for row in range(1081):
		var z := row*0.5-270.0
		for col in range(101):
			var x := col*0.5-25.0
			var n := noise.get_noise_2d(x,z)
			var forest := smoothstep(-10.0,10.0,z)
			var moss := Color("274837").lerp(Color("69813c"),forest)
			var mud := Color("936857").lerp(Color("bc8150"),forest)
			var opening := smoothstep(-6.0,6.0,z)
			mud = mud.lerp(Color("a1502c"),opening)
			moss = moss.lerp(Color("506d29"),opening)
			var dirt := smoothstep(.18,.72,n)*.73
			var tint := moss.lerp(mud,dirt)*(1.0+n*0.31)
			tint.a = 1.0
			st.set_uv(Vector2(dirt,forest))
			st.set_color(tint)
			st.add_vertex(Vector3(x,elevation(x,z),z))
			if row>0 and col>0:
				var k := row*101+col
				for idx in [k-102,k-101,k,k-102,k,k-1]:
					st.add_index(idx)
	st.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	var soil := ShaderMaterial.new()
	soil.shader = preload("res://forest_grain.gdshader")
	soil.set_shader_parameter("soil",true)
	ground.layers = 1 << 19
	ground.material_override = soil
	add_child(ground)
	ground.create_trimesh_collision()

func river():
	var plane := PlaneMesh.new()
	plane.size = Vector2(100,36)
	plane.subdivide_width = 144
	plane.subdivide_depth = 48
	var stream := MeshInstance3D.new()
	stream.mesh = plane
	stream.position.y = 0.04
	var water := ShaderMaterial.new()
	water.shader = preload("res://river.gdshader")
	stream.material_override = water
	water_material = water
	add_child(stream)
	var rng := RandomNumberGenerator.new()
	rng.seed = 417
	for side in [-1,1]:
		for i in range(66):
			var x := rng.randf_range(-24,24)
			if absf(x)<2.6: continue
			var r := rng.randf_range(0.18,0.68)
			var stone = cone(Vector3(x,0.035,side*rng.randf_range(17.65,18.25)),r,r*0.63,r*0.86,"65634d")
			stone.rotation.z = rng.randf_range(-0.36,0.36)
			stone.mesh=preload("res://effects.gd").boulder(r,i+side*77)
			var coating:=ShaderMaterial.new()
			coating.shader=preload("res://forest_grain.gdshader")
			coating.set_shader_parameter("carved",true)
			coating.set_shader_parameter("stone_tint",Color("637346") if i%3==0 else Color("545344"))
			stone.material_override=coating


func terrain():
	landscape()
	for z in [-267,267]:
		block(Vector3(0,2,z),Vector3(50,10,1),2)
	for x in [-23,23]:
		block(Vector3(x,2,0),Vector3(1,12,540),2)
	river()
	var temple := preload("res://temple.gd").new()
	add_child(temple)
	temple.build(self)

func near_route(pos: Vector3, margin: float) -> bool:
	# Preserve small gaps between trunks, without clearing a strip of vegetation.
	return absf(pos.x)<minf(.88,margin) or (pos.z< -248 and absf(pos.x)<2.0)

func grove():
	for i in range(2310):
		var pos := Vector3(randf_range(-26,26),0,randf_range(-271,271))
		if activities.reserved(pos): continue
		if abs(pos.z)<19 or pos.distance_to(Vector3(-1.9,0,136.8))<2. or (pos.z < -235 and pos.x > -16 and pos.x < 18):
			continue
		if not near_route(pos,3.6):
			tree(pos.x,pos.z)
	for pt in [Vector2(-3,-74),Vector2(2,-73),Vector2(10,-76),Vector2(10,-70),Vector2(-12,-70),Vector2(-6,-89),Vector2(8,-91),Vector2(4,-95)]:
		tree(pt.x,pt.y-170.)
	for i in range(2090):
		var pos := Vector3(randf_range(-21,21),0,randf_range(-265,265))
		if abs(pos.z)<19 or pos.z < -244 or near_route(pos,1.75):
			continue
		woods.put("Grass",pos,randf_range(0.4,0.95))
	# Bamboo beside the western bend, followed by a sunny patch of flowers.
	for i in range(16):
		var base := Vector3(randf_range(-16,-13),0,randf_range(54,61))
		var stalk = cone(base+Vector3.UP*2.5,0.095,0.065,5,"84a23c")
		stalk.rotation.z = randf_range(-0.13,0.13)
		cone(base+Vector3.UP*5,0.8,0.1,2.2,"81a632")
	for i in range(28):
		var base := Vector3(randf_range(-2,2),0,randf_range(49,53))
		if not near_route(base,1.7): woods.put("Ixora",base,randf_range(0.48,0.84))
	for center in [Vector3(-8,0,-40),Vector3(13,0,-35)]:
		for i in range(4):
			var pos: Vector3 = center + Vector3(0,0,i*0.65)
			var stone = box(self,pos,Vector3(0.75,randf_range(1.3,3.4),0.58),"535c4b",true)
			stone.rotation.z = randf_range(-0.17,0.17)

func tree(x,z):
	if z>235.: return
	var ht := randf_range(5,10)
	activities.cover(Vector3(x,0,z),false)
	woods.tree_at(Vector3(x,0,z),ht)
	block(Vector3(x,ht/2,z),Vector3(0.76,ht,0.76))
	for i in range(2):
		randf_range(2.1,3.7)
		[0,1,2].pick_random()

func actors():
	add_child(player)
	player.collision_mask = 3
	player.floor_snap_length = 0.24
	player.floor_constant_speed = true
	var hit := CollisionShape3D.new()
	hit.shape = CapsuleShape3D.new()
	hit.shape.radius = 0.26
	hit.shape.height = 1.3
	hit.position.y = 0.65
	player.add_child(hit)
	player.add_child(avatar)
	var jerin := preload("res://jerin.glb").instantiate()
	avatar.add_child(jerin)
	# Blender front (-Y) becomes +Z, while this controller faces -Z.
	jerin.rotation.y = PI
	animator = jerin.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for clip in ["Idle","Walk","Run"]:
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animator.play("Idle")
	player.add_child(pivot)
	pivot.position.y = FOLLOW_HEIGHT
	pivot.add_child(arm)
	arm.spring_length = FOLLOW_DISTANCE
	arm.add_excluded_object(player.get_rid())
	arm.add_child(camera)
	camera.current = true
	add_child(dog)
	pup = preload("res://village_dog.glb").instantiate()
	dog.add_child(pup)
	rig = jerin.find_children("*","Skeleton3D",true,false)[0]
	add_child(bark)
	bark.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	bark.panning_strength = 1.65
	bark.max_polyphony = 2
	var toy := SphereMesh.new()
	toy.radius = .094
	toy.height = .188
	toy.radial_segments = 10
	toy.rings = 5
	ball = shape(self,toy,Vector3(0,.1,85),"ad4322")
	pup.scale = Vector3.ONE

func guide_pose(dt, moving):
	stride = move_toward(stride,1.0 if moving else 0.0,dt*7.0)
	dog_phase += dt*16.0*stride
	var swing := sin(dog_phase)*0.68*stride
	pup.get_node("ForeL").rotation.x = swing
	pup.get_node("ForeR").rotation.x = -swing
	pup.get_node("HindL").rotation.x = -swing
	pup.get_node("HindR").rotation.x = swing
	pup.position.y = 0.008*sin(wildlife_clock*3.1)-0.022*stride*cos(2.0*dog_phase)
	pup.get_node("Curl").rotation.z = 0.24*sin(wildlife_clock*6.3)
	pup.get_node("Head").rotation.z = .08*sin(wildlife_clock*2.)

func reset():
	ferry.reset()
	activities.clear()
	encounter.clear()
	intro = true
	complete = false
	end_card.hide()
	end_card.modulate.a = 0.
	night = 0.
	elapsed = 0.
	dusk_clock = 0.
	controls_time = 0.
	call_number = 0
	last_call = Vector3.ZERO
	pivot.position.y = FOLLOW_HEIGHT
	jump_requested = false
	airborne = false
	swimming = false
	landing = 0.
	wet = 0.
	water_material.set_shader_parameter("swimmer",Vector3.ZERO)
	stroke = 0.
	bark.stop()
	ambience[3].stop()
	avatar.transform = Transform3D.IDENTITY
	rig.reset_bone_poses()
	animator.play("Idle")
	player.position = Vector3(0,.02,256)
	player.velocity = Vector3.ZERO
	pivot.rotation.y = 0
	arm.rotation.x = -.13
	camera.h_offset = 0.
	if camera.get_parent()!=self: camera.reparent(self,false)
	dog.show()
	ball.show()
	guide_pose(1.,false)
	opening_scene(0.)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func call_dog(p:Vector3):
	bark.position = p+Vector3.UP*.54
	bark.stream = calls[call_number%3]
	bark.pitch_scale = [1.0,.94,1.06,.89,1.03][call_number%5]
	call_number += 1
	if not muted and AudioServer.get_driver_name() != "Dummy": bark.play()

func opening_scene(dt):
	var t := elapsed
	if t>=10.5:
		begin_search()
		return
	hint.text = "Space   Skip" if t<3 else ""
	var center := Vector3(0,0,255.6)
	var phase := minf(t,4.8)*TAU/4.8
	var dir := Vector3(cos(phase),0,sin(phase))
	player.position = center-dir*.86
	player.position.y = .02
	var start := center+dir*1.19
	var run := clampf((t-6.65)/3.85,0.,1.)
	dog.position = on_ground(start.lerp(Vector3(0,0,236),run))
	if run>0.:
		activities.runaway()
		dog.position.x += .38*sin(run*TAU)
	var play := t<4.8
	var tangent := Vector3(-dir.z,0,dir.x)
	var facing := -tangent if play else player.position.direction_to(dog.position)
	avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(-facing.x,-facing.z),minf(1.,dt*10.))
	var clip := "Run" if play else "Idle"
	if animator.current_animation!=clip: animator.play(clip,.14,.76)
	guide_pose(dt,play or run>0.)
	var aim := tangent if play else -dir
	aim = aim.lerp(Vector3.FORWARD,smoothstep(5.35,5.75,t))
	dog.rotation.y = atan2(-aim.x,-aim.z)
	pup.get_node("Head").rotation.z += .33*smoothstep(5.2,5.7,t)*(1.-smoothstep(6.,6.6,t))
	ball.position = center+dir*1.14+tangent*.77*(1.-smoothstep(4.2,4.8,t))
	ball.position.y = .098+.115*absf(sin(phase*4.))

	var eye := Vector3(.55,1.32,259.8).lerp(Vector3(-.73,1.03,258.98),smoothstep(0.,5.,t))
	var focus := center+Vector3.UP*.56
	if t>4.9:
		var blend := smoothstep(4.9,5.65,t)
		eye = eye.lerp(Vector3(-.34,.81,257.15),blend)
		focus = focus.lerp(start+Vector3.UP*.47,blend)
	var pull := smoothstep(6.45,9.65,t)
	var back := arm.basis.z
	var shoulder := shoulder_offset(FOLLOW_DISTANCE+back.y*(FOLLOW_HEIGHT-.86))
	var end_eye := player.position+Vector3(shoulder,FOLLOW_HEIGHT,0.)+back*FOLLOW_DISTANCE
	camera.look_at_from_position(eye.lerp(end_eye,pull),focus.lerp(end_eye-back*4.,pull))
	camera.fov = lerpf(43.,FOLLOW_FOV,pull)

# The camera looks parallel to the walking direction. One third of the
# half-width at chest depth moves Jerin from the centre to the left third.
func shoulder_offset(depth:float) -> float:
	var size := get_viewport().get_visible_rect().size
	return maxf(0.,depth)*tan(deg_to_rad(FOLLOW_FOV*.5))*size.aspect()/3.

func _process(_dt):
	if intro: return
	var chest := player.global_position+Vector3.UP*(.63 if activities.crouch else .86+wet*.09)
	var depth := camera.global_basis.z.dot(camera.global_position-chest)
	camera.h_offset = shoulder_offset(depth)

func begin_search():
	activities.voice.stop()
	intro = false
	dog.hide()
	ball.hide()
	bark.stop()
	camera.reparent(arm,false)
	camera.transform = Transform3D(Basis.IDENTITY,Vector3.BACK*FOLLOW_DISTANCE)
	camera.fov = FOLLOW_FOV
	player.position = Vector3(-.86,.02,255.6)
	avatar.rotation.y = 0.
	animator.play("Idle",.12)
	hint.text = ""
	jump_requested = false

func finish():
	complete = true
	player.velocity = Vector3.ZERO
	animator.play("Idle",.14)
	bark.stop()
	activities.clear()
	encounter.clear()
	hint.text = ""
	end_card.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE



func misty_clearing():
	var rubber := preload("res://rubber.gd").new()
	add_child(rubber)
	rubber.build(self)
	var cover := QuadMesh.new()
	cover.size = Vector2(2,2)
	mist.mesh = cover
	mist.extra_cull_margin = 100.0
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.shader = preload("res://mist.gdshader")
	haze.render_priority = 50
	mist.material_override = haze
	camera.add_child(mist)

func _ready():
	seed(81)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_density = 0.019
	camera.environment = env
	sun.rotation_degrees = Vector3(-42,-33,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48.0
	sun.shadow_normal_bias = 0.75
	add_child(sun)
	add_child(activities)
	activities.w = self
	terrain()
	add_child(woods)
	woods.initialize(self)
	grove()
	understory()
	wildlife()
	actors()
	misty_clearing()
	add_child(encounter)
	encounter.configure(self)
	activities.setup()
	add_child(ferry)
	ferry.setup(self)
	if DisplayServer.get_name() != "headless":
		var effects := preload("res://effects.gd").new()
		add_child(effects)
		effects.setup(self)
		var carpet := preload("res://groundcover.gd").new()
		add_child(carpet)
		carpet.build(self)
	reset()
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(hint)
	hint.position = Vector2(30,24)
	hint.add_theme_font_size_override("font_size",16)
	hint.add_theme_constant_override("outline_size",4)
	hint.add_theme_color_override("font_outline_color",Color("152520"))
	hud.add_child(end_card)
	end_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_card.color = Color("081314")
	var title := Label.new()
	end_card.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",26)
	title.add_theme_color_override("font_color",Color("eadbb5"))
	title.text = "V A N A M   /   01\n\nLevel complete\n\nR   Replay"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			reset()
			return
		if activities.reading and event.keycode in [KEY_E,KEY_ESCAPE]:
			activities.read(false)
			return
		if event.keycode == KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.keycode == KEY_M:
			muted = not muted
			if muted: activities.silence()
		if event.keycode == KEY_H: hint.visible = not hint.visible
		if activities.reading: return
		if intro and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			begin_search()
			return
		if event.keycode == KEY_SPACE and not swimming: jump_requested = true
	if intro or complete: return
	if ferry.handle(event): return
	if activities.handle(event): return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pivot.rotation.y -= event.relative.x*0.003
		arm.rotation.x = clampf(arm.rotation.x-event.relative.y*0.003,-1.1,0.3)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(dt):
	if complete:
		end_card.modulate.a = minf(1.,end_card.modulate.a+dt*.82)
		for source in ambience: source.volume_db = maxf(-80.,source.volume_db-dt*42.)
		return
	if activities.reading: return
	elapsed += dt
	animate_habitat(dt)
	lighting(dt)
	if intro:
		opening_scene(dt)
		return
	if activities.response_due(dt): answer()
	if ferry.tick(dt):return
	var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if activities.reveal>=0.:
		move=Vector3.ZERO
		jump_requested=false
	move = pivot.basis*move.normalized()
	if ferry.alarm>0.:
		move=ferry.bloom.position.direction_to(player.position).slide(Vector3.UP).normalized()
	activities.before(dt)
	var speed := 1.38 if activities.crouch else 5.6 if Input.is_key_pressed(KEY_SHIFT) else 3.1
	landing = maxf(0.0,landing-dt)
	var vertical := player.velocity.y
	var depth := .04-elevation(player.position.x,player.position.z)
	swimming = absf(player.position.z)<18. and depth>.79 and player.position.y<-.68
	if swimming:
		speed = 1.72
		vertical = (-.82-player.position.y)*8.
		airborne = false
		landing = 0.
	elif jump_requested and not activities.crouch and player.is_on_floor() and not airborne:
		vertical = 5.4
		airborne = true
		landing = 0.0
		animator.stop()
		animator.play("Jump",0.055)
	else:
		vertical -= 18.0*dt
	jump_requested = false
	player.velocity = move*speed + Vector3.UP*vertical
	player.move_and_slide()
	if airborne and player.is_on_floor():
		airborne = false
		landing = 0.19
		animator.seek(0.6,true)
	elif airborne and animator.current_animation_position > 0.58:
		animator.seek(0.58,true)
	if move.length()>0:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(-move.x,-move.z),dt*12)
	var clip := "Idle"
	if player.get_real_velocity().slide(Vector3.UP).length() > 0.1:
		clip = "Run" if speed > 4.0 else "Walk"
	if swimming:
		if animator.is_playing(): animator.stop()
		swim_pose(dt,move.length())
	elif not airborne and landing <= 0.0 and animator.current_animation != clip:
		rig.reset_bone_poses()
		animator.play(clip,0.13,1.0 if clip == "Idle" else 1.35)
	wet = move_toward(wet,1. if swimming else 0.,dt*4.)
	avatar.rotation.x = -wet*.93
	avatar.position.y = wet*(.35+.028*sin(stroke*2.))
	avatar.position = avatar.basis.z.slide(Vector3.UP).normalized()*wet*.56 + Vector3.UP*avatar.position.y
	pivot.position.y = FOLLOW_HEIGHT+wet*.32
	if wet>0. or absf(player.position.z)<19.:
		water_material.set_shader_parameter("swimmer",Vector3(player.position.x,player.position.z,wet))
	var p := player.position
	if absf(p.x)<.69 and p.z< -257.12 and p.z> -258.75 and p.y>.56:
		finish()
		return
	if ferry.completed(): encounter.tick(dt)
	activities.after(dt)
	controls_time += dt
	hint.text = ""
	if not ferry.locked() and (controls_time<8. or Input.mouse_mode==Input.MOUSE_MODE_VISIBLE):
		hint.text="Q   Call Kirnno     E   Interact     Ctrl   Crouch     F   Throw     WASD   Move     Shift   Run     Space   Jump"

func answer():
	var p:=player.position
	if not ferry.completed():
		var z := p.z-12.
		call_dog(on_ground(Vector3(2.*sin(z*.09),0,z if z>18. else -23.)))
	elif ferry.completed():
		var z := maxf(-258.,p.z-12.)
		var target := Vector3(3.5*sin(z*.092)*smoothstep(0.,18.,z+252.),0,z)
		if absf(z)<19.: target.z = -21.
		if p.z< -252. and (absf(p.x)>1. or p.z< -258.75): target = Vector3(0,0,-254.)
		if last_call == Vector3.ZERO or p.z-last_call.z<5. or p.distance_to(last_call)>24. or p.z< -250.:
			last_call = on_ground(target)
		call_dog(last_call)

func rotate_bone(bone:String,angle:float,spread:=0.):
	var i := rig.find_bone(bone)
	var rest := rig.get_bone_global_rest(i).basis.orthonormalized()
	var delta := Basis(Vector3.RIGHT,angle)*Basis(Vector3.BACK,spread)
	rig.set_bone_pose_rotation(i,(rig.get_bone_rest(i).basis.orthonormalized()*rest.inverse()*delta*rest).get_rotation_quaternion())

func swim_pose(dt:float,speed:float):
	stroke += dt*(2.65+speed*3.15)
	rig.reset_bone_poses()
	rotate_bone("Head",.75)
	for side in [-1,1]:
		var suffix := ".L" if side==1 else ".R"
		rotate_bone("Arm"+suffix,-1.58-.59*cos(stroke),side*(.31+.42*sin(stroke)))
		rotate_bone("Forearm"+suffix,-.23-.23*sin(stroke))
		rotate_bone("Thigh"+suffix,side*.32*sin(stroke*2.))
		rotate_bone("Shin"+suffix,.35+side*.29*cos(stroke*2.))

func lighting(dt):
	# Three minutes at rest. A fast crossing advances sunset gradually as well.
	var progress := clampf((255.-player.position.z)/447.,0.,1.)
	dusk_clock = move_toward(dusk_clock,maxf(dusk_clock,progress),dt*.011)
	night = smoothstep(0.,1.,maxf(elapsed/180.,dusk_clock))

	var twilight := night
	var direction := player.position.direction_to(bark.position)
	var facing := direction.dot(-pivot.global_basis.z)
	var distance := player.position.distance_to(bark.position)
	bark.volume_db = -80. if muted else clampf(-6.+facing*4.-(distance-10.)*.29,-15.,-1.)


	env.background_color = Color("e7e2c3").lerp(Color("192639"),twilight)
	haze.set_shader_parameter("amount",1.0)
	haze.set_shader_parameter("dusk",twilight)
	haze.set_shader_parameter("ground_level",elevation(player.position.x,player.position.z))
	env.fog_light_color = Color("c0d9be").lerp(Color("436176"),twilight)
	sun.rotation_degrees.y = lerpf(118.0,54.0,twilight)
	env.ambient_light_color = Color("fff6da").lerp(Color("91aec5"),twilight)
	env.ambient_light_energy = lerpf(0.47,0.43,twilight)
	sun.light_energy = lerpf(1.48,0.48,twilight)
	sun.light_color = Color("ffe2ad").lerp(Color("ff9c61"),smoothstep(.0,.55,twilight)).lerp(Color("94c9ff"),smoothstep(.55,1.,twilight))
	sun.rotation_degrees.x = lerpf(-44.0,-31.0,twilight)
	env.fog_density = lerpf(0.005,0.009,twilight)
	env.fog_sun_scatter = 0.26

func understory():
	# Keep the clearing layout independent of the randomized forest.
	for base in [Vector3(-4,0,60),Vector3(3,0,50),Vector3(12,0,33),Vector3(-6,0,32),Vector3(14,0,29),Vector3(-14,0,23)]:
		woods.put("Coconut",base,1.04)
		block(base+Vector3.UP*1.5,Vector3(0.42,3,0.42))
	woods.populate()
	woods.old_lamps()
	var spark := SphereMesh.new()
	spark.radius = 0.027
	spark.height = 0.054
	spark.radial_segments = 6
	spark.rings = 3
	for i in range(48):
		var p := Vector3(randf_range(-15,-8),randf_range(0.32,1.9),randf_range(-253,-245))
		var bug = shape(self,spark,p,"e6f87a",true)
		var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		var span := randf_range(1.2,3.0)
		tween.tween_property(bug,"position",p+Vector3(0.38,0.36,-0.25),span)
		tween.tween_property(bug,"position",p,span)

func forest_sounds():
	for sample in [preload("res://sounds/canopy.wav"),preload("res://sounds/dusk.wav"),preload("res://sounds/stream.wav"),preload("res://sounds/paddle.wav")]:
		var source := AudioStreamPlayer.new()
		var wav := sample.duplicate() as AudioStreamWAV
		source.stream = wav
		source.volume_db = -80.0
		add_child(source)
		if ambience.size()<3:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = int(wav.get_length()*wav.mix_rate)
			if AudioServer.get_driver_name() != "Dummy": source.play()
		ambience.append(source)

func soundscape(dt):
	var distance := absf(player.position.z)
	var river_volume := 1.0-smoothstep(17.,38.,distance)
	var levels := [(1.0-night)*0.29,night*0.34,river_volume*0.52,0.41]
	for i in range(4):
		ambience[i].volume_db = -80.0 if muted else linear_to_db(maxf(0.0001,levels[i]))
	step_delay -= dt
	var speed := player.get_real_velocity().slide(Vector3.UP).length()
	if distance<17.8 and speed>0.4 and step_delay<=0.0:
		ambience[3].pitch_scale = 0.95+0.09*sin(wildlife_clock*12)
		if AudioServer.get_driver_name() != "Dummy": ambience[3].play()
		step_delay = .54 if swimming else .32

func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var piece := Node3D.new()
	parent.add_child(piece)
	piece.position = pos
	return piece

func wildlife():
	add_child(habitat)
	forest_sounds()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for center in [Vector3(-2,0,251),Vector3(-8,0,201),Vector3(-2,0,162),Vector3(7,0,109),Vector3(5,0,22),Vector3(-3,0,9)]:
		for i in range(5):
			var origin := on_ground(center+Vector3(rng.randf_range(-1.2,1.2),rng.randf_range(0.72,1.45),rng.randf_range(-1,1)))
			var insect := joint(habitat,origin)
			var wings := []
			var color = ["ffb638","65c7e8","ffe9ac","f97933","ffe78f"][i]
			box(insect,Vector3.ZERO,Vector3(0.018,0.018,0.09),"281e19")
			for side in [-1,1]:
				var wing := joint(insect,Vector3.ZERO)
				wings.append(wing)
				box(wing,Vector3(side*0.049,0,-0.02),Vector3(0.095,0.009,0.082),color).rotation.y = side*0.26
				box(wing,Vector3(side*0.031,0,0.037),Vector3(0.056,0.009,0.044),color)
			flyers.append([insect,origin,wings,rng.randf_range(0,TAU),false])
	for i in range(6):
		var origin := Vector3(0,3.0+i*0.24, [244,190,120,58,0,-3][i])
		origin = on_ground(origin)
		var bird := joint(habitat,origin)
		var wings := []
		box(bird,Vector3.ZERO,Vector3(0.14,0.14,0.32),"166879")
		box(bird,Vector3(0,0.08,-0.12),Vector3(0.14,0.13,0.15),"75452d")
		box(bird,Vector3(0,0.055,-0.24),Vector3(0.045,0.035,0.14),"eb7635")
		box(bird,Vector3(0,-0.025,-0.15),Vector3(0.12,0.1,0.07),"ece1be")
		box(bird,Vector3(0,0.02,0.2),Vector3(0.11,0.04,0.21),"123b47")
		for side in [-1,1]:
			var wing := joint(bird,Vector3.ZERO)
			wings.append(wing)
			box(wing,Vector3(0.18*side,0,0),Vector3(0.32,0.045,0.145),"1d93a8")
			box(wing,Vector3(0.36*side,0,0.04),Vector3(0.15,0.03,0.1),"163342")
		flyers.append([bird,origin,wings,i*1.7,true])
	var cattle := [preload("res://cow1.glb"),preload("res://cow2.glb")]
	var spots := [Vector3(2.25,0,246.35),Vector3(-1.9,0,136.8)]
	for i in range(2):
		var cow := cattle[i].instantiate() as Node3D
		habitat.add_child(cow)
		cow.name = "Cow"+str(i+1)
		cow.position = on_ground(spots[i])
		cow.rotation.y = 1.64 if i==0 else -2.33
		var facing := -cow.basis.z
		var a := cow.position+facing*0.46
		var b := cow.position-facing*0.46
		cow.rotate_object_local(Vector3.RIGHT,atan2(elevation(a.x,a.z)-elevation(b.x,b.z),0.92))
		grazers.append(cow.get_node("Neck"))

func animate_habitat(dt):
	wildlife_clock += dt
	for data in flyers:
		var node: Node3D = data[0]
		var center: Vector3 = data[1]
		var bird: bool = data[4]
		node.visible = absf(player.position.z-center.z)<30.0
		if not node.visible: continue
		var t: float = wildlife_clock*(0.62 if bird else 1.1)+data[3]
		var rx := 8.2 if bird else 0.98
		var rz := 2.3 if bird else 0.58
		node.position = center+Vector3(rx*cos(t),0.32*sin(t*2.0),rz*sin(t))
		node.rotation.y = atan2(rx*sin(t),-rz*cos(t))
		var flap := 0.28+0.85*sin(t*32.0)
		data[2][0].rotation.z = -flap
		data[2][1].rotation.z = flap
	for i in range(grazers.size()):
		grazers[i].rotation.x = -0.67-0.68*sin(wildlife_clock*0.76+i*2.2)
		grazers[i].get_parent().get_node("Tail").rotation.z = 0.21*sin(2.2*wildlife_clock+i)
	soundscape(dt)










