extends Node3D
var w
var covers := {}
var hidden := false
var crouch := false
var reading := false
var readout := Label.new()
var paper := preload("res://gazette.gd").new()
const RUNAWAY := preload("res://sounds/jerin/animation_1.mp3")
const NEWSPAPER := preload("res://sounds/jerin/animation_2.mp3")
const KIRNNO := [preload("res://sounds/jerin/call_1.mp3"),preload("res://sounds/jerin/call_2.mp3")]
var voice := AudioStreamPlayer.new()
var opening_spoken := false
var paper_spoken := false
var echo := AudioStreamPlayer3D.new()
var sound := AudioStreamPlayer3D.new()
var response := -1.
var cooldown := 0.
var calls := 0
var echoing := false
var bottle := Node3D.new()
var light := OmniLight3D.new()
var taken := false
var caught := 0
var flies := []
var close_up := Camera3D.new()
var tracks := Node3D.new()
var printed := false
var reveal := -1.
var projectile := MeshInstance3D.new()
var velocity := Vector3.ZERO
var throw_delay := 0.
var impact := Vector3(0,0,10)
var notice := ""
var duration := 0.
var time := 0.
const SHED := Vector3(-5.9,0,252.6)
const JAR := Vector3(1.36,0,-19.75)

func reserved(p:Vector3):
	return (absf(p.x-SHED.x)<3.45 and absf(p.z-SHED.z)<3.) or (absf(p.z)<22.6 and absf(p.x)<5.) or (p.x>2. and p.x<10. and p.z>18. and p.z<23.) or p.distance_to(Vector3(9,0,24))<3.6

func cover(p:Vector3,bush:bool):
	var key := Vector2i(floori(p.x/4.),floori(p.z/4.))
	if not covers.has(key): covers[key]=[]
	covers[key].append(Vector3(p.x,1. if bush else 0.,p.z))

func setup():
	process_priority=20
	var hud := CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	hud.add_child(readout)
	readout.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	readout.offset_top = -79
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	readout.add_theme_font_size_override("font_size",20)
	readout.add_theme_constant_override("outline_size",6)
	readout.add_theme_color_override("font_outline_color",Color("0b1719"))
	readout.add_theme_color_override("font_color",Color("fff0c2"))
	hud.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voice)
	add_child(echo)
	add_child(sound)
	echo.stream = preload("res://sounds/jerin/false_call.mp3")
	echo.unit_size = 8.
	echo.volume_db = -2.
	sound.unit_size = 6.
	add_child(projectile)
	projectile.mesh = sphere(.084)
	projectile.scale.y = .69
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("665949")
	projectile.material_override = m
	build_shed()
	build_pool()
	add_child(tracks)
	add_child(close_up)
	close_up.environment=w.env
	close_up.fov=49.

func sphere(r):
	var m := SphereMesh.new()
	m.radius=r
	m.height=2*r
	m.radial_segments=9
	m.rings=4
	return m

func speak(clip:AudioStream, gain_db:float=0.):
	voice.stream=clip
	voice.volume_db=gain_db
	if not w.muted and AudioServer.get_driver_name()!="Dummy": voice.play()

func runaway():
	if opening_spoken: return
	opening_spoken=true
	speak(RUNAWAY)

func silence():
	voice.stop()
	echo.stop()
	sound.stop()
	w.bark.stop()

func clear():
	reading=false
	read(false)
	opening_spoken=false
	paper_spoken=false
	silence()
	response=-1.
	cooldown=0.
	calls=0
	hidden=false
	crouch=false
	taken=false
	caught=0
	light.visible=false
	if bottle.get_parent()!=self: bottle.reparent(self,false)
	bottle.show()
	bottle.position=JAR+Vector3.UP*.64
	bottle.rotation=Vector3.ZERO
	for fly in flies: fly.show()
	printed=false
	reveal=-1.
	tracks.hide()
	w.camera.current=true
	w.camera.rotation.x=0.
	projectile.hide()
	throw_delay=0.
	duration=0.
	readout.text=""
	impact.z=10.
	w.water_material.set_shader_parameter("impact",impact)
	w.arm.spring_length=w.FOLLOW_DISTANCE
	w.player.get_child(0).shape.height=1.3
	w.player.get_child(0).position.y=.65

func read(on:bool):
	if on:
		silence()
		response=-1.
		cooldown=0.
		duration=0.
	elif reading and not paper_spoken:
		paper_spoken=true
		speak(NEWSPAPER,2.)
		cooldown=NEWSPAPER.get_length()+.1
	reading=on
	readout.visible=not on
	paper.visible=on
	w.jump_requested=false
	w.animator.speed_scale=0. if on else 1.

func message(s:String,t:=1.8):
	notice=s
	duration=t

func handle(event):
	if reading: return true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Q:
				if cooldown<=0. and response<0. and not voice.playing and not echo.playing:
					calls+=1
					echoing=w.ferry.false_reply()
					var line:AudioStream=KIRNNO[(calls-1)%KIRNNO.size()]
					speak(line,-1.5 if line==KIRNNO[0] else 0.)
					response=line.get_length()+.32
					cooldown=response+.65
					message("Kirnno!",line.get_length())
			KEY_E:
				interact()
			KEY_F:
				throw_stone()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		throw_stone()
	return false

func response_due(dt):
	cooldown-=dt
	if response<0.: return false
	response=maxf(0.,response-dt)
	if response>0. or voice.playing: return false
	response=-1.
	if echoing:
		cooldown=echo.stream.get_length()+.28
		echo.position=w.player.position+w.pivot.basis.z*9.+Vector3.UP*1.6
		if not w.muted and AudioServer.get_driver_name()!="Dummy": echo.play()
		message("... my own call?",1.6)
		return false
	return true

func interact():
	var pos:Vector3=w.player.position
	if pos.distance_to(SHED)<2.05:
		read(true)
	elif not taken and pos.distance_to(JAR)<2.35:
		taken=true
		message("Bottle taken    /    E   Catch a firefly")
	elif taken:
		var n=near_fly()
		if n!=null:
			n.hide()
			caught+=1
			message("Fireflies   %d / 6"%caught,1.1)

func near_fly():
	if caught>=6: return null
	for f in flies:
		if f.visible and f.position.distance_to(w.player.position+Vector3.UP*.8)<1.75: return f
	return null

func before(dt):
	time+=dt
	duration-=dt
	throw_delay-=dt
	crouch=Input.is_key_pressed(KEY_CTRL) and not w.airborne and not w.swimming
	var collider:CollisionShape3D=w.player.get_child(0)
	collider.shape.height=.91 if crouch else 1.3
	collider.position.y=collider.shape.height*.5
	hidden=false
	if crouch:
		var p:Vector3=w.player.position
		var key := Vector2i(floori(p.x/4.),floori(p.z/4.))
		var threat:Vector3=w.encounter.figure.position if w.encounter.figure.visible else p-w.pivot.basis.z*6.
		for x in range(-1,2):
			for z in range(-1,2):
				for pt in covers.get(key+Vector2i(x,z),[]):
					var v := Vector3(pt.x-p.x,0,pt.z-p.z)
					if (pt.y>0. and v.length()<1.15) or (pt.y==0. and v.length()<1.55 and v.normalized().dot(p.direction_to(threat))>.53):
						hidden=true
						break
	toss(dt)

func after(dt):
	var p:Vector3=w.player.position
	if crouch and not w.swimming:
		w.avatar.position.y=-.29
		w.pivot.position.y=.91
	if not printed and p.z<22. and p.z>17.:
		footprints(p)
	if reveal>=0.:
		reveal+=dt
		for i in tracks.get_child_count():
			var pad:=tracks.get_child(i)
			pad.scale=Vector3.ONE*maxf(.001,smoothstep(i*.18,i*.18+.19,reveal))
		if reveal>1.86:
			reveal=-1.
			w.camera.current=true
		else:
			var focus:Vector3=tracks.get_child(0).position+Vector3(.13,0,-.85-.43*reveal)
			close_up.look_at_from_position(focus+Vector3(.65,2.12,1.23),focus)
			close_up.current=true

	animate_pool(p)
	var text := ""
	if p.distance_to(SHED)<2.05: text="E   Read the newspaper"
	elif p.distance_to(SHED)<11.: text="Abandoned tapper's shed   /   Look inside"
	if not taken and p.distance_to(JAR)<2.35: text="E   Take the glass bottle"
	elif not taken and p.distance_to(JAR)<11.: text="A bottle glints among the fireflies"
	elif not taken and p.z< -18. and p.z> -26.: text="Fireflies along the bank ... near the middle of the river"
	elif taken and near_fly()!=null: text="E   Catch firefly     %d / 6"%caught
	if crouch: text="Hidden" if hidden else "Crouching    /    Find a bush or get behind a trunk"
	if duration>0.: text=notice
	if hidden: text="Hidden"
	if taken and caught>0 and not light.visible: text="The fireflies have gone dark"
	readout.text=text if w.hint.visible else ""

func throw_stone():
	if throw_delay>0. or w.swimming or projectile.visible: return
	var d:Vector3=-w.camera.global_basis.z
	projectile.position=w.player.position+Vector3.UP*(.74 if crouch else 1.07)+w.pivot.basis.x*.26+d*.36
	velocity=d*9.7+Vector3.UP*3.85
	projectile.show()
	throw_delay=1.05

func toss(dt):
	if impact.z<2.:
		impact.z+=dt
		w.water_material.set_shader_parameter("impact",impact)
	if not projectile.visible:return
	var a:=projectile.position
	velocity.y-=15.*dt
	var b:Vector3=a+velocity*dt
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,[w.player.get_rid()]))
	var water:=absf(b.z)<18. and b.y<=.05
	projectile.position=b
	if not water and hit.is_empty() and b.y> -2.:return
	projectile.hide()
	if not hit.is_empty(): b=hit.position
	if water:
		impact=Vector3(b.x,b.z,0)
		w.water_material.set_shader_parameter("impact",impact)
	sound.position=b
	sound.stream=preload("res://sounds/paddle.wav") if water else preload("res://sounds/plank.wav")
	sound.pitch_scale=1.32
	if not w.muted and AudioServer.get_driver_name()!="Dummy": sound.play()
	w.ferry.distract(b)
	w.encounter.distract(b)
	if w.encounter.distraction>0.: message("He heard the stone",1.3)

func footprints(p:Vector3):
	printed=true
	tracks.show()
	for child in tracks.get_children(): child.free()
	reveal=0.
	var start := Vector3(clampf(p.x,-21.,21.),.021,20.45)
	for i in 6:
		var print_node:=Node3D.new()
		tracks.add_child(print_node)
		print_node.position=start+Vector3(.13 if i%2 else -.13,0,-i*.443)
		print_node.rotation.y=.17 if i%2 else -.13
		var heel=w.shape(print_node,sphere(.093),Vector3.ZERO,"30211a")
		heel.scale=Vector3(1,.14,.84)
		for j in 4:
			var toe=w.shape(print_node,sphere(.037),Vector3((j-1.5)*.066,0,-.13+.031*absf(j-1.5)),"38241b")
			toe.scale=Vector3(.82,.26,1.34)
		var mud:=MeshInstance3D.new()
		var patch:=PlaneMesh.new()
		patch.size=Vector2(.82,.92)
		mud.mesh=patch
		var earth:=ShaderMaterial.new()
		earth.shader=preload("res://mud.gdshader")
		mud.material_override=earth
		mud.position.y=-.009
		print_node.add_child(mud)
	message("Paw prints ... the tracks end here.",2.5)

func build_pool():
	for i in 5:
		w.cone(JAR+Vector3.UP*(.644+i*.003),.309-.052*i,.309-.052*i,.008,"937252" if i%2 else "70543a")
	var log=w.cone(JAR+Vector3.UP*.32,.37,.32,.64,"503a25")
	log.rotation.y=.24
	log.mesh.radial_segments=13
	var bark:=ShaderMaterial.new()
	bark.shader=preload("res://forest_grain.gdshader")
	bark.set_shader_parameter("carved",true)
	bark.set_shader_parameter("stone_tint",Color("61432a"))
	log.material_override=bark
	for i in 13:
		var angle:=TAU*i/13.
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,angle)
		var rib=w.cone(JAR+dir*.345+Vector3.UP*.297,.069,.027,.59,"513521")
		rib.material_override=bark
		rib.rotation=Vector3(0,angle,.075)
		if i%2==0:
			var root=w.cone(JAR+dir*.43+Vector3.UP*.094,.136,.046,.48,"392c20")
			root.rotation=Vector3(0,angle,.78)
			root.material_override=bark
	w.block(JAR+Vector3.UP*.32,Vector3(.54,.64,.54))
	add_child(bottle)
	var glass:=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.68,.94,.95,.35)
	glass.roughness=.14
	for data in [[.09,.09,.21,.105],[.09,.046,.046,.233],[.045,.045,.06,.286]]:
		var mesh:=CylinderMesh.new()
		mesh.bottom_radius=data[0]
		mesh.top_radius=data[1]
		mesh.height=data[2]
		mesh.radial_segments=10
		var part:=MeshInstance3D.new()
		part.mesh=mesh
		part.material_override=glass
		part.position.y=data[3]
		bottle.add_child(part)
	w.box(bottle,Vector3.UP*.316,Vector3(.083,.041,.083),"83603a")
	bottle.add_child(light)
	light.position.y=.14
	light.light_color=Color("d9fb6a")
	light.omni_range=5.
	for i in 6:
		var mote=w.shape(light,sphere(.016),Vector3(.05*sin(i*2.4),-.087+i*.029,.04*cos(i*2.4)),"eaff56",true)
		mote.name="Mote"+str(i)
	for i in 32:
		flies.append(w.shape(self,sphere(.025),Vector3.ZERO,"edf96a",true))

func animate_pool(p:Vector3):
	if absf(p.z-JAR.z)<38.:
		for i in flies.size():
			var a:=time*.55+i*2.4
			var radius:=.49+.55*(i%6)
			flies[i].position=JAR+Vector3(radius*cos(a),.88+.49*sin(i+time*1.7),radius*.75*sin(a))
			flies[i].scale=Vector3.ONE*(.8+.43*sin(time*3.+i))
	bottle.visible=not taken or not w.swimming
	if not taken:return
	var dark:bool=w.encounter.figure.visible and p.distance_to(w.encounter.figure.position)<9.
	light.visible=caught>0 and not dark and not w.swimming
	light.light_energy=0.52+caught*.26+.08*sin(time*4.)
	for i in 6:
		light.get_child(i).visible=i<caught
		light.get_child(i).position.x=.047*sin(i*2.4+time)

func build_shed():
	for i in 22:
		var x:=(-1. if i%2 else 1.)*(1.8+.14*(i%10))
		var pos:=SHED+Vector3(x,.0,2.4+.37*sin(i*4.))
		var leaves:=MeshInstance3D.new()
		leaves.mesh=w.woods.mesh_bank["Fern" if i%3 else "Shrub"]
		leaves.material_override=w.woods.foliage
		leaves.position=pos
		leaves.rotation.y=i*2.37
		leaves.scale=Vector3.ONE*(.57+.24*sin(i*2.4))
		add_child(leaves)
	var hut:=Node3D.new()
	add_child(hut)
	hut.position=SHED
	var finishes:={}
	var brick:=["723f2b","90523a","825237","6e4231","875435"]
	for wall in 3:
		var side:=Node3D.new()
		hut.add_child(side)
		side.rotation.y=[0.,PI*.5,-PI*.5][wall]
		var length:=5.4 if wall==0 else 4.1
		var depth:=2.05 if wall==0 else 2.7
		var pos:=Vector3(0,1.24,-depth)
		w.box(side,pos,Vector3(length,.0+2.48,.22),"35291e")
		w.block(side.to_global(pos),Vector3(length,2.48,.22) if wall==0 else Vector3(.22,2.48,length))
		for row in 13:
			var width:=length/10.
			for i in 10:
				var x:float=(i-4.5+.29*(row%2))*width
				var tint:String=brick[(row*17+i*7+row*i)%5]
				if not finishes.has(tint):
					var surface:=ShaderMaterial.new()
					surface.shader=preload("res://forest_grain.gdshader")
					surface.set_shader_parameter("carved",true)
					surface.set_shader_parameter("stone_tint",Color(tint))
					finishes[tint]=surface
				var block=w.box(side,Vector3(x,.097+.19*row,-depth),Vector3(width-.012,.18,.245+.014*sin(11.*i+row)),tint)
				block.material_override=finishes[tint]
	for i in 27:
		var beam=w.box(hut,Vector3(-3.02+i*.23,2.36,2.43),Vector3(.102,.134,.47),"402a1c")
		beam.rotation.x=.32
		if i%4==0:
			var strand=.24+.37*absf(sin(i*4.3))
			w.box(hut,Vector3(-3.02+i*.23,2.3-strand*.5,2.58),Vector3(.021,strand,.019),"3d4520")
	for x in [-2.55,-1.17,1.17,2.55]:
		var post:=Vector3(x,1.26,1.96)
		w.box(hut,post,Vector3(.29,2.52,.31),"764732")
		w.block(SHED+post,Vector3(.29,2.52,.31))
		for y in [.14,2.32]:w.box(hut,Vector3(x,y,1.96),Vector3(.4,.28,.42),"544430")
	w.box(hut,Vector3(0,.01,0),Vector3(5.54,.058,4.36),"514632")
	w.box(hut,Vector3(0,2.46,0),Vector3(6.31,.17,5.18),"372418")
	var roof:=SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 4:
		var basis:=Basis(Vector3.UP,PI*.5*side)
		for row in 10:
			var v:=row*.1
			var width:=3.26 if side%2==0 else 2.72
			var depth:=2.72 if side%2==0 else 3.26
			var count:=ceili(27.*(1.-v))
			for j in count:
				var col:=Color(["59372b","784430","523225","684134","484126"][(row*13+j*7+side+j*row)%5])
				for k in [0,1,2,2,1,3]:
					var t:=v+(.113 if k>1 else 0.)
					var x:float=((j+(k%2)*.97)*2./count-1.)*width
					roof.set_color(col)
					roof.add_vertex(basis*Vector3(x*(1.-t),2.46+1.69*t+.034*(k%2),depth*(1.-t)))
	roof.generate_normals()
	var tiles:=MeshInstance3D.new()
	tiles.mesh=roof.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://forest_grain.gdshader")
	tiles.material_override=mat
	hut.add_child(tiles)
	for x in [-.84,.84]:
		w.box(hut,Vector3(x,.38,-.36),Vector3(.11,.76,.72),"252f24")
	w.box(hut,Vector3(0,.77,-.36),Vector3(2.04,.085,.85),"775038")
	w.block(SHED+Vector3(0,.41,-.36),Vector3(2.04,.82,.85))
	w.box(hut,Vector3(0,.83,-.36),Vector3(.69,.027,.56),"e0c998")
	for i in 9:
		w.box(hut,Vector3(0,.85,-.55+i*.048),Vector3(.55,.006,.014 if i!=1 else .038),"76221a" if i==1 else "243e30")
	var lamp:=OmniLight3D.new()
	hut.add_child(lamp)
	lamp.position=Vector3(0,1.74,.58)
	lamp.light_color=Color("ffdc97")
	lamp.light_energy=1.18
	lamp.omni_range=3.6



# Blend the crouch and throwing pose after the normal animation has advanced.
func _process(_dt):
	if w.intro or w.complete or w.swimming or reading: return
	if crouch:
		w.rotate_bone("Spine",.39)
		for suffix in [".L",".R"]:
			w.rotate_bone("Thigh"+suffix,-.99+(.19 if suffix==".L" else -.19)*sin(time*9.)*signf(w.player.velocity.length()))
			w.rotate_bone("Shin"+suffix,1.82)
	if throw_delay>.62:
		w.rotate_bone("Arm.R",-1.5-(throw_delay-.62)*2.5)

	if taken: bottle.global_position=(w.rig.global_transform*w.rig.get_bone_global_pose(w.rig.find_bone("Forearm.L")))*Vector3(0,.23,0)-Vector3.UP*.30-w.avatar.basis.x*.068
