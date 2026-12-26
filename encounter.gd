extends Node3D

var figure: Node3D = preload("res://chaththan.glb").instantiate()
var w
var rattle := AudioStreamPlayer.new()
var rim := OmniLight3D.new()
var wait := 0.
var age := 0.
var count := 0
var forward := Vector3.FORWARD
var across := Vector3.RIGHT
var center := Vector3.ZERO

func configure(scene):
	w = scene
	add_child(figure)
	figure.add_child(rim)
	rim.position = Vector3(.4,1.28,.76)
	rim.light_color = Color("df906c")
	rim.light_energy = .85
	rim.omni_range = 2.
	add_child(rattle)
	rattle.stream = preload("res://sounds/rattle.wav")
	clear()

var distraction := 0.
var target := Vector3.ZERO

func distract(point:Vector3):
	if figure.visible and figure.position.distance_to(point)<19.:
		target = point
		distraction = 2.7

func clear():
	distraction = 0.
	figure.hide()
	rattle.stop()
	wait = .65
	count = 0
	age = 0.

func tick(dt):
	rattle.volume_db = -80. if w.muted else -7.
	var p: Vector3 = w.player.position
	if w.night<.9999 or absf(p.z)<7. or p.z< -253.:
		figure.hide()
		return
	if distraction>0. and figure.visible:
		distraction -= dt
		var next := figure.position.move_toward(target,dt*5.6)
		figure.position = w.on_ground(Vector3(next.x,0,next.z))
		var diff := target-figure.position
		figure.rotation.y = atan2(diff.x,diff.z)
		if distraction<=0.:
			figure.hide()
			wait = 13.
		return
	if w.activities.hidden:
		figure.hide()
		wait = maxf(wait,3.)
		return
	if not figure.visible:
		distraction = 0.
		wait -= dt
		if wait>0.: return
		count += 1
		age = 0.
		forward = -w.pivot.global_basis.z
		across = w.pivot.global_basis.x * (1. if count%4<2 else -1.)
		center = p+forward*4.5
		figure.show()
		rattle.pitch_scale = .84 if count%2==1 else 1.17
		if not w.muted and AudioServer.get_driver_name()!="Dummy": rattle.play()
	age += dt
	var rush := count%2==0
	var pos := center+across*(age*9.-6. if age<1.4 else 1.8*sin(age*2.2))
	var look := across
	if rush:
		pos = p+forward*lerpf(4.8,.95,smoothstep(.15,.68,age))+across*.38
		look = -forward
	if age>=1.4 and not rush:
		pos = center+forward*1.4+across*(6.6-2.45*(age-1.4))
		look = p-pos
	figure.position = w.on_ground(Vector3(pos.x,0,pos.z))
	figure.rotation.y = atan2(look.x,look.z)
	figure.get_node("Head").rotation.z = .29 if rush else sin(age*16.)*.12
	figure.get_node("Body").position.y = .389+.046*sin(age*39.)
	for suffix in ["L","R"]:
		var swing := sin(age*19.)*(1. if suffix=="L" else -1.)
		figure.get_node("Arm"+suffix).rotation.x = .62*swing
		figure.get_node("Leg"+suffix).rotation.x = -.47*swing
	if age>(2.8 if rush else 4.6):
		figure.hide()
		wait = 4.3 if count==1 else 10.+4.*absf(sin(count*4.))
