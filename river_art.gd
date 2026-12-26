extends Node3D
var materials:={}
var man:=Node3D.new()
var head:=Node3D.new()
var boat:=Node3D.new()
var paddle:=Node3D.new()
var arms:=[]
var bloom:=Node3D.new()
var swarm:=Node3D.new()
var bees:=[]
var fish:=[]
var lotus:=[]
var grains:=[]
var buzz:=AudioStreamPlayer3D.new()
var splash:=AudioStreamPlayer3D.new()

func part(parent,mesh,p,color,glow=false):
	var n:=MeshInstance3D.new()
	n.position=p
	n.mesh=mesh
	if not materials.has(color):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		m.roughness=.85
		if glow:
			m.emission_enabled=true
			m.emission=Color(color)
			m.emission_energy_multiplier=2.
		materials[color]=m
	n.material_override=materials[color]
	parent.add_child(n)
	return n

func oval(parent,p,size,color,glow=false):
	var s:=SphereMesh.new()
	s.radius=1
	s.height=2
	s.radial_segments=12
	s.rings=6
	var n=part(parent,s,p,color,glow)
	n.scale=size
	return n

func link(n,a,b):
	n.position=(a+b)*.5
	n.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	n.scale.y=a.distance_to(b)

func rod(parent,a,b,r,t,c):
	var s:=CylinderMesh.new()
	s.radial_segments=12
	s.height=1.
	s.bottom_radius=r
	s.top_radius=t
	var n=part(parent,s,a,c)
	link(n,a,b)
	return n

func hoop(parent,y,r,width,color):
	var tor:=TorusMesh.new()
	tor.inner_radius=r-width
	tor.outer_radius=r+width
	tor.rings=40
	tor.ring_segments=6
	return part(parent,tor,Vector3.UP*y,color)

func mesh_part(parent,st,tex=null,emission=0.):
	st.generate_normals()
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo=true
	m.albedo_texture=tex
	m.roughness=.9
	if emission>0.:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var n:=MeshInstance3D.new()
	n.mesh=st.commit()
	n.material_override=m
	parent.add_child(n)
	return n

func build_man():
	add_child(man)
	man.add_child(head)
	head.position=Vector3(0,.92,.03)
	# Fit the front portrait on a tapered low-poly head with separate nose and ears.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings=[[.0,.048,.052,130],[.047,.085,.087,112],[.116,.103,.103,83],[.176,.102,.111,56],[.231,.089,.094,26],[.256,.052,.064,15],[.263,.002,.003,13]]
	for i in range(rings.size()-1):
		for j in 20:
			for k in [0,2,1,1,2,3]:
				var row:Array=rings[i+(k>>1)]
				var a:float=TAU*(j+k%2)/20.
				var p:=Vector3(row[1]*sin(a),row[0],row[2]*cos(a))
				var u:=clampf(199.+p.x*422.,157.,241.)
				var v:float=row[3]
				if cos(a)<-.28:
					u=849.+p.x*350.
					v=clampf(v,22.,115.)
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(u/1672.,v/941.))
				st.add_vertex(p)
	mesh_part(head,st,preload("res://appopan.png"))
	oval(head,Vector3(0,.118,.101),Vector3(.018,.033,.016),"935939")
	for side in [-1,1]:
		oval(head,Vector3(side*.101,.102,0),Vector3(.022,.041,.024),"885034")
		oval(head,Vector3(side*.087,.173,-.034),Vector3(.025,.062,.065),"787370")
	rod(man,Vector3.UP*.78,Vector3(0,.975,.025),.087,.064,"854629")
	rod(man,Vector3.UP*.38,Vector3.UP*.808,.155,.224,"955736").scale.z=.57
	oval(man,Vector3.UP*.805,Vector3(.251,.079,.113),"955736")
	for i in 19:
		var a:=PI*i/18.
		oval(man,Vector3(.113*cos(a),.86-.226*sin(a),.114*sin(a)+.032),Vector3.ONE*.016,"401811")
	oval(man,Vector3(.158,.71,.12),Vector3(.059,.205,.032),"f3ead9")
	oval(man,Vector3(.158,.74,-.095),Vector3(.06,.161,.044),"d8cdb7")
	rod(man,Vector3(.1,.55,.141),Vector3(.214,.55,.141),.009,.009,"c49a45")
	oval(man,Vector3(0,.366,0),Vector3(.219,.145,.179),"ecdcb7")
	for side in [-1,1]:
		var knee:=Vector3(.274*side,.247,.227)
		rod(man,Vector3(.099*side,.34,0),knee,.144,.109,"eee0ba")
		rod(man,knee,Vector3(-.105*side,.148,.363),.11,.067,"ded2aa")
		rod(man,knee,Vector3(-.105*side,.148,.363),.113,.069,"ebd7ab").position.y-=.009
		rod(man,Vector3(-.038*side,.16,.34),Vector3(-.066*side,.154,.354),.079,.077,"c79b36")
		oval(man,Vector3(-.157*side,.116,.373),Vector3(.098,.049,.056),"915538")
		arms.append([rod(man,Vector3.ZERO,Vector3.UP,.065,.044,"975939"),rod(man,Vector3.ZERO,Vector3.UP,.05,.034,"8c4c2a"),oval(man,Vector3.ZERO,Vector3(.041,.055,.039),"995a34")])
	man.add_child(paddle)
	rod(paddle,Vector3.UP*.1,Vector3.DOWN*1.19,.021,.026,"82502a")
	oval(paddle,Vector3.DOWN*1.29,Vector3(.115,.268,.034),"683e22")
	rod(paddle,Vector3(-.072,.09,0),Vector3(.072,.09,0),.025,.025,"a27042")

func pose(t,rowing,watch):
	paddle.visible=rowing
	paddle.position=Vector3(.27,.964,.27)
	paddle.rotation=Vector3(.42*sin(t),0,.76)
	head.rotation.y=.36*sin(t*.33) if not watch else -.19
	head.rotation.x=.08+.095*sin(t*.67)
	for i in 2:
		var side:=1. if i else -1.
		var shoulder:=Vector3(side*.209,.79,0)
		var hand:=Vector3(side*.245,.378,.234)
		if rowing: hand=paddle.transform*(Vector3.DOWN*(.46 if i else .02))
		elif watch and i==1: hand=Vector3(.16,.63+.041*sin(t),.35)
		var elbow:=shoulder.lerp(hand,.5)+Vector3(side*.065,-.067,-.117)
		link(arms[i][0],shoulder,elbow)
		link(arms[i][1],elbow,hand)
		arms[i][2].position=hand

func build_boat():
	add_child(boat)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/40.)
		rod(boat,dir*.78-Vector3.UP*.092,dir*1.093+Vector3.UP*.37,.018,.022,"aa7741")
		for k in [0,1,2,1,3,2]:
			var v:=float(k>>1)
			var angle:float=TAU*(i+k%2)/40.
			st.set_color(Color("493021") if i%3 else Color("593924"))
			st.add_vertex(Vector3.RIGHT.rotated(Vector3.UP,angle)*(.76+.33*v)+Vector3.UP*(-.11+.48*v))
	mesh_part(boat,st)
	oval(boat,Vector3.UP*.045,Vector3(.884,.054,.884),"71492b")
	for i in 10:hoop(boat,.1,.08+i*.08,.009,"af7942")
	for j in 13:hoop(boat,-.083+j*.037,.78+j*.0254,.012,"976036" if j%2 else "654527")
	hoop(boat,.38,1.09,.044,"bd8746")
	hoop(boat,.327,1.06,.024,"31201a")

func build_flower():
	add_child(bloom)
	rod(bloom,Vector3.ZERO,Vector3(.04,.41,0),.019,.012,"407027")
	rod(bloom,Vector3(.04,.41,0),Vector3(0,.8,0),.012,.016,"548934")
	for i in 3:
		var leaf=oval(bloom,Vector3(.026+(-.096 if i%2 else .096),.23+i*.136,0),Vector3(.15,.041,.054),"468b33")
		leaf.rotation.z=-.53 if i%2 else .53
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges=[Vector2(273,246),Vector2(451,188),Vector2(513,205),Vector2(539,17),Vector2(672,96),Vector2(708,166),Vector2(940,128),Vector2(862,244),Vector2(821,298),Vector2(914,338),Vector2(965,465),Vector2(837,454),Vector2(755,465),Vector2(670,418),Vector2(604,461),Vector2(426,534),Vector2(448,373)]
	for i in edges.size():
		for point in [edges[i],edges[(i+1)%edges.size()],Vector2(642,335)]:
			var p:Vector2=(point-Vector2(642,335))*.00079
			st.set_color(Color.WHITE)
			st.set_uv(point/1254.)
			st.add_vertex(Vector3(p.x,-p.y*.67,.04+p.y*.74-p.length()*.31))
	mesh_part(bloom,st,preload("res://bloom.png"),1.32).position.y=.8
	oval(bloom,Vector3(0,.81,.036),Vector3.ONE*.041,"93ffff",true)
	var gl:=OmniLight3D.new()
	gl.light_color=Color("37bcff")
	gl.position.y=.96
	gl.omni_range=2.
	gl.light_energy=1.7
	bloom.add_child(gl)
	add_child(swarm)
	swarm.add_child(buzz)
	var wav:=preload("res://sounds/swarm.wav").duplicate() as AudioStreamWAV
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=int(wav.get_length()*wav.mix_rate)
	buzz.stream=wav
	buzz.unit_size=5.
	buzz.panning_strength=1.7
	for i in 24:
		var bee=oval(swarm,Vector3.ZERO,Vector3(.036,.021,.023),"ffb12b")
		oval(bee,Vector3.ZERO,Vector3(.29,1.05,1.05),"261708")
		oval(bee,Vector3(.51,0,0),Vector3(.54,.94,.94),"1b1309")
		for side in [-1,1]:
			oval(bee,Vector3(0,.78,.73*side),Vector3(.44,.27,1.03),"e6e3b1")
		bees.append(bee)

func build_life():
	add_child(splash)
	splash.stream=preload("res://sounds/paddle.wav")
	splash.volume_db=-9.
	for i in 9:
		var f=oval(self,Vector3.ZERO,Vector3(.073,.074,.207),"c1783c" if i%3 else "678b89")
		oval(f,Vector3(0,.23,-1.),Vector3(.24,.8,.4),"b05e29")
		oval(f,Vector3(0,1.,-.1),Vector3(.19,.43,.44),"9a6735")
		for side in [-1,1]:
			oval(f,Vector3(.57*side,.32,.63),Vector3.ONE*.145,"11100c")
		fish.append(f)
	for i in 18: grains.append(oval(self,Vector3.ZERO,Vector3(.014,.011,.022),"fff0ba"))
	for i in 18:
		var pos:=Vector3(1.52+.19*sin(i*9.),.057,14.-i*1.65+.44*sin(i*1.74))
		var pad=oval(self,pos,Vector3(.34,.012,.28),"547331")
		pad.rotation.y=i
		var flower:=Node3D.new()
		add_child(flower)
		flower.position=pos+Vector3.UP*.035
		oval(flower,Vector3.UP*.05,Vector3(.067,.057,.067),"ffbb44")
		for j in 12:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/12)
			var petal=oval(flower,dir*.094+Vector3.UP*.068,Vector3(.046,.113,.048),"ee6398" if j%2 else "ffc0d4")
			petal.quaternion=Quaternion(Vector3.UP,(dir+Vector3.UP*(1.51 if j%2 else .6)).normalized())
		lotus.append(flower)

