extends "res://river_art.gd"

enum Phase { APPROACH, REVEAL, MEET, TALK, SEARCH, RETURN, BOARD, RIDE, WARNING, DONE }
const BANK:=Vector3(-1.3,0,19.24)
const START:=Vector3(0,.04,16.84)
const END:=Vector3(0,.04,-16.84)
const FLOWER:=Vector3(9,0,24)
const DURATION:=41.
var phase:=Phase.APPROACH
var w
var cam:=Camera3D.new()
var text:=Label.new()
var age:=0.
var clock:=0.
var lure:=0.
var away:=Vector3.ZERO
var alarm:=0.
var feed:=0.
var touch:=0.
var collected:=false
var picked:=0
var yaw:=0.
var pitch:=.43
var last_splash:=0.
var entry:=Vector3.ZERO
var reply_count:=0

func setup(world):
	w=world
	process_priority=25
	build_man()
	build_boat()
	build_flower()
	build_life()
	add_child(cam)
	cam.environment=w.env
	var hud:=CanvasLayer.new()
	hud.layer=4
	add_child(hud)
	hud.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	text.offset_top=-122
	text.offset_bottom=-22
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",21)
	text.add_theme_constant_override("outline_size",7)
	text.add_theme_color_override("font_outline_color",Color("101719"))
	text.add_theme_color_override("font_color",Color("fff1c4"))
	w.block(BANK+Vector3.UP*.5,Vector3(.65,1.,.52))
	# Shallow margins remain accessible on both sides of the channel.
	for side in [-1,1]:
		w.block(Vector3(0,2,side*16.74),Vector3(50,9,.25),2)

func reset():
	phase=Phase.APPROACH
	age=0.
	lure=0.
	alarm=0.
	feed=0.
	touch=0.
	yaw=0.
	pitch=.43
	picked=0
	reply_count=0
	collected=false
	text.text=""
	boat.position=START
	man.position=BANK
	man.rotation=Vector3.ZERO
	pose(0.,false,false)
	bloom.position=w.on_ground(FLOWER)
	bloom.show()
	swarm.position=bloom.position+Vector3.UP*.88
	swarm.show()
	buzz.stop()
	splash.stop()
	for n in lotus:n.show()
	for f in fish+grains:f.hide()
	w.player.collision_mask=3
	w.water_material.set_shader_parameter("swimmer",Vector3.ZERO)

func completed():
	return phase==Phase.DONE

func false_reply():
	if not completed():return false
	reply_count+=1
	return reply_count%5==3

func locked():
	return phase in [Phase.REVEAL,Phase.TALK,Phase.BOARD,Phase.RIDE,Phase.WARNING]

func change(next):
	phase=next
	age=0.
	text.text=""
	w.jump_requested=false
	w.activities.readout.text=""
	if locked():
		w.player.velocity=Vector3.ZERO
		w.avatar.position=Vector3.ZERO
		w.animator.play("Idle")
		cam.current=true
	else:w.camera.current=true

func handle(e):
	if phase==Phase.RIDE and e is InputEventMouseMotion:
		yaw-=e.relative.x*.004
		pitch=clampf(pitch+e.relative.y*.003,.19,1.17)
	if e is InputEventMouseButton and e.pressed and locked():Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_Q and phase==Phase.RIDE:
			w.activities.handle(e)
		if e.keycode==KEY_E:
			if phase==Phase.MEET and w.player.position.distance_to(BANK)<2.6:
				change(Phase.TALK)
				return true
			if phase==Phase.SEARCH and w.player.position.distance_to(bloom.position)<1.85:
				if safe():
					bloom.hide()
					collected=true
					change(Phase.RETURN)
				else:w.activities.message("Too many bees! Throw a stone away from the flower.")
				return true
			if phase==Phase.RETURN and w.player.position.distance_to(BANK)<2.6:
				entry=w.player.position
				change(Phase.BOARD)
				return true
			if phase==Phase.RIDE and feed<=0.:
				feed=3.6
				ripple(boat.position+Vector3(-1.5,0,.25))
		if phase==Phase.RIDE and e.keycode==KEY_F:
			var flower=near_lotus()
			if flower!=null:
				flower.hide()
				picked+=1
				ripple(flower.position)
	if locked():w.jump_requested=false
	return locked()

func near_lotus():
	for n in lotus:
		if n.visible and absf(n.position.z-boat.position.z)<1.1:return n
	return null

func safe():
	return lure>0. and swarm.position.distance_to(bloom.position)>2.45

func distract(point:Vector3):
	if phase!=Phase.SEARCH:return
	var distance:=Vector2(point.x-FLOWER.x,point.z-FLOWER.z).length()
	if distance>2.7 and distance<15.:
		away=point+Vector3.UP*.72
		lure=10.
		alarm=0.
		w.activities.message("The swarm is moving. Pick the flower!",1.5)

func bees_tick(dt):
	if phase>=Phase.RETURN:
		buzz.stop()
		swarm.hide()
		return
	lure=maxf(0.,lure-dt)
	alarm=maxf(0.,alarm-dt)
	var goal:=bloom.position+Vector3.UP*.88
	if lure>0.:goal=away
	elif phase==Phase.SEARCH and w.player.position.distance_to(bloom.position)<1.82:
		alarm=.38
		goal=w.player.position+Vector3.UP
		w.activities.message("Back away! Throw a stone to draw them off.",.6)
	swarm.position=swarm.position.move_toward(goal,dt*7.)
	if phase==Phase.SEARCH and not buzz.playing and AudioServer.get_driver_name()!="Dummy":buzz.play()
	buzz.volume_db=-80. if w.muted else -4.
	if w.player.position.distance_to(bloom.position)>42.:return
	for i in bees.size():
		var a:=clock*(2.3+.38*(i%6))+i*2.4
		bees[i].position=Vector3(cos(a)*(.33+.11*(i%5)),.27*sin(a*1.6+i),.42*sin(a))
		bees[i].rotation.y=-a-PI*.5

func ripple(p:Vector3):
	w.activities.impact=Vector3(p.x,p.z,0)
	splash.position=p
	if not w.muted and AudioServer.get_driver_name()!="Dummy":splash.play()

func tick(dt):
	clock+=dt
	age+=dt
	text.text=""
	if completed():return false
	if w.muted:splash.stop()
	bees_tick(dt)
	var p:Vector3=w.player.position
	boat.position.y=.045+.019*sin(clock*2.)
	boat.rotation.z=.018*sin(clock*1.7)
	pose(clock*2.65,phase==Phase.RIDE,phase in [Phase.TALK,Phase.WARNING])
	if phase==Phase.APPROACH and w.activities.printed and w.activities.reveal<0.:
		change(Phase.REVEAL)
	if not locked():
		if phase in [Phase.MEET,Phase.RETURN]:
			if p.distance_to(BANK)<2.6:
				text.text="E    Give Appopan the flower and board" if collected else "E    Ask Appopan for a crossing"
			elif p.z<34.:text.text="Bring the flower back to Appopan" if collected else "Speak to the boatman by the river"
		elif phase==Phase.SEARCH:
			text.text="Follow the buzzing to the blue flower"
			if safe():
				text.text="E    Pluck the flower" if p.distance_to(bloom.position)<1.85 else "Reach the flower before the bees return"
			elif p.distance_to(bloom.position)<8.:text.text="Aim away from the flower     /     F    Throw stone"
		if w.activities.duration>0. or not w.hint.visible:text.text=""
		return false
	w.hint.text=""
	w.activities.readout.text=""
	w.jump_requested=false
	cam.fov=48.
	match phase:
		Phase.REVEAL:
			var k:=smoothstep(0.,3.65,age)
			cam.look_at_from_position(BANK+Vector3(4.4-k*2.,1.8-.62*k,3.1-k),BANK+Vector3(1.3-k*.8,.56,-1.+k*.68))
			if age>3.85:change(Phase.MEET)
		Phase.TALK:
			cam.look_at_from_position(BANK+Vector3(-.89 if p.x-BANK.x>.54 else .89,1.14,1.78),BANK+Vector3(0,.8,0))
			text.text="Jerin    “Appopa, please take me across. Kirnno ran into the forest!”"
			if age>3.:text.text="Appopan    “And what will you give me in return?”"
			if age>5.6:text.text="Appopan    “Bring me the blue flower. Listen for the bees.\nThrow a stone away from the flower to draw them off.”"
			if age>10.:change(Phase.SEARCH)
		Phase.BOARD:
			var k:=smoothstep(.8,3.25,age)
			text.text="Appopan    “You found it. Come, sit down carefully.”"
			man.position=BANK.lerp(START+Vector3(0,.09,-.52),k)+Vector3.UP*.51*sin(PI*k)
			var u:=smoothstep(1.4,4.,age)
			w.player.position=entry.lerp(START+Vector3(-.39,.06,.41),u)+Vector3.UP*.64*sin(PI*u)
			w.avatar.rotation.y=0.
			cam.look_at_from_position(Vector3(3.2,1.95,20.5),Vector3(-.43,.64,17.8))
			if age>4.:
				w.animator.stop()
				w.rig.reset_bone_poses()
				change(Phase.RIDE)
		Phase.RIDE:
			var t:=clampf(age/DURATION,0.,1.)
			boat.position.z=lerpf(START.z,END.z,t)
			seat()
			var orbit:=Vector3(0,0,3.32).rotated(Vector3.RIGHT,-pitch).rotated(Vector3.UP,yaw)
			cam.look_at_from_position(boat.position+Vector3.UP*.54+orbit,boat.position+Vector3.UP*.49)
			text.text="E    Feed fish       Hold Z    Touch water       Mouse    Look       Lotus  %d"%picked
			if near_lotus()!=null:text.text+="\nF    Pluck pink lotus"
			w.activities.toss(dt)
			play_water(dt)
			if t>=1.:
				w.water_material.set_shader_parameter("swimmer",Vector3.ZERO)
				touch=0.
				feed=0.
				for grain in grains:grain.hide()
				change(Phase.WARNING)
		Phase.WARNING:
			seat()
			cam.look_at_from_position(man.position+Vector3(1.07,1.15,1.88-.42*smoothstep(0.,6.,age)),man.position+Vector3(0,.86,0))
			text.text="Appopan    “Listen carefully, child. When you call out ...”" if age<3. else "Appopan    “The voice that answers may not be Kirnno’s.”"
			if age>6.7:
				w.player.position=Vector3(0,.06,-19.36)
				w.pivot.rotation.y=0.
				w.arm.rotation.x=-.16
				w.rig.reset_bone_poses()
				w.avatar.position=Vector3.ZERO
				w.animator.play("Idle")
				w.last_call=Vector3.ZERO
				w.encounter.wait=4.
				for n in grains+fish:n.hide()
				change(Phase.DONE)
	return true

func seat():
	man.position=boat.position+Vector3(0,.09,-.52)
	w.player.position=boat.position+Vector3(-.43-.35*touch,.045+.12*touch,.44-.14*touch)
	
func _process(_dt):
	if phase!=Phase.RIDE and phase!=Phase.WARNING:return
	w.avatar.position.y=-.28
	for suffix in [".L",".R"]:
		w.rotate_bone("Thigh"+suffix,-1.42)
		w.rotate_bone("Shin"+suffix,1.6)
	w.rotate_bone("Spine",.19+touch*.67,-touch*.92)
	w.rotate_bone("Arm.L",-.32,touch*1.03)
	w.rotate_bone("Arm.R",-1.5 if feed>3.1 else -.5)

func play_water(dt):
	feed=maxf(0.,feed-dt)
	touch=move_toward(touch,1. if Input.is_key_pressed(KEY_Z) else 0.,dt*3.)
	var point:=boat.position+Vector3(-1.33,0,.3)
	w.water_material.set_shader_parameter("swimmer",Vector3(point.x,point.z,touch))
	if clock-last_splash>2.36:
		last_splash=clock
		ripple(boat.position+Vector3(1.22,0,-.3))
	for i in fish.size():
		var f=fish[i]
		f.show()
		var a:=clock*1.9+i*2.4
		var radius:=lerpf(1.08,.41,smoothstep(0.,1.,feed))
		f.position=boat.position+Vector3(-1.42-radius*(.7+.48*cos(a)),-.052+.046*sin(a*2.)+.039*minf(1.,feed),.23+radius*sin(a))
		f.rotation.y=atan2(.48*sin(a),cos(a))
	for i in grains.size():
		var g=grains[i]
		g.visible=feed>.32
		var k:=clampf((3.6-feed)*1.75,0.,1.)
		g.position=boat.position+Vector3(-.72-k*(.97+.31*sin(i*3.)),.029+.63*(1.-k)+.23*sin(PI*k),.33+.44*k*cos(i*2.4))

