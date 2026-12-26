extends Node3D

var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()

func tri(a,b,c,tint):
	st.set_color(tint)
	for p in [a,b,c]: st.add_vertex(p)

func stem(a:Vector3,b:Vector3,r:float,tip:float,tint:Color,n:=8):
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.RIGHT).normalized()
	for i in n:
		var u := side.rotated(axis,TAU*i/n)
		var v := side.rotated(axis,TAU*(i+1)/n)
		var col := tint*rng.randf_range(.81,1.15)
		tri(a+u*r,b+u*tip,b+v*tip,col)
		tri(a+u*r,b+v*tip,a+v*r,col)
		tri(b,b+v*tip,b+u*tip,col)

func build(w):
	rng.seed = 871
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(8):
		for col in range(-6,7):
			var x := col*3.55+1.9+row*.42+rng.randf_range(-.27,.27)
			var z := 96.-row*4.2+rng.randf_range(-.42,.42)
			if absf(x)<2.65 and z>81. and z<90.: continue
			if absf(x)<.78 and z<82.: continue
			var base := Vector3(x,0,z+170.)
			if w.activities.reserved(base): continue
			w.activities.cover(base,false)
			w.block(base+Vector3.UP*2,Vector3(.4,4,.4))
			var root: Vector3 = w.on_ground(base)
			var bark := Color("7a7260").lerp(Color("50473e"),rng.randf())
			# Buttress roots and fine lateral forks follow the slope.
			for side in 5:
				var d:=Vector3.RIGHT.rotated(Vector3.UP,side*1.257+sin(x+z))
				var elbow:Vector3=w.on_ground(base+d*.34)+Vector3.UP*.068
				var tip:Vector3=w.on_ground(base+d*(.8+.16*cos(x+side)))-Vector3.UP*.024
				stem(root+Vector3.UP*.32,elbow,.114,.072,bark*.81,6)
				stem(elbow,tip,.072,.017,bark*.77,5)
				stem(elbow,tip+d.cross(Vector3.UP)*.21,.047,.009,bark*.74,5)
			var top := root+Vector3(rng.randf_range(-.38,.38),rng.randf_range(4.1,5.8),.15)
			stem(root-Vector3.UP*.15,root+Vector3.UP*.52,.34,.19,bark)
			stem(root+Vector3.UP*.52,top,.19,.109,bark,12)
			# Diagonal tapping panel, metal spout and latex bowl.
			var center := root.lerp(top,.166)
			var angle := rng.randf_range(-.96,.96)
			var out := Vector3.BACK.rotated(Vector3.UP,angle)
			var cup := center+out*.266
			stem(cup-Vector3.UP*.089,cup,.065,.132,Color("24201c"))
			stem(cup,cup+Vector3.UP*.006,.101,.101,Color("ede2c5"))
			stem(center+out*.17+Vector3.UP*.13,cup+Vector3.UP*.084,.027,.017,Color("878278"))
			stem(cup+Vector3.UP*.084,cup,.005,.004,Color("f8ebcf"))
			for j in 10:
				var a := center+out.rotated(Vector3.UP,-.17*j)*.188+Vector3.UP*(.13+.042*j)
				var b := center+out.rotated(Vector3.UP,-.17*(j+1))*.188+Vector3.UP*(.172+.042*j)
				stem(a,b,.023,.023,Color("c99c70"),4)
				stem(a+Vector3.UP*.028,b+Vector3.UP*.028,.011,.011,Color("432a21"),4)
			for k in 5:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,k*1.257+row)
				var crown := top+dir*rng.randf_range(.83,1.74)+Vector3.UP*rng.randf_range(.76,2.69)
				stem(top-Vector3.UP*.29,crown,.085,.025,bark,5)
				var green := Color("425327").lerp(Color("8e9c3a"),rng.randf())
				stem(crown-Vector3.UP*.21,crown+Vector3.UP*.45,1.24,.43,green,7)
				for j in 24:
					var radial := dir.rotated(Vector3.UP,j*2.4)
					var start := crown+radial*rng.randf_range(.55,1.22)+Vector3.UP*rng.randf_range(-.19,.26)
					var mid := start+radial*.32
					var edge := radial.cross(Vector3.UP)*.155
					var end := mid+radial*.26-Vector3.UP*.41
					tri(start,mid+edge,end,green*1.18)
					tri(start,end,mid-edge,green*.84)
	var trees := MeshInstance3D.new()
	st.generate_normals()
	trees.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://forest_grain.gdshader")
	mat.set_shader_parameter("woodland",true)
	trees.material_override = mat
	trees.visibility_range_end = 50.
	add_child(trees)
