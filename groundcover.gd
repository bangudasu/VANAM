extends Node3D
# Ground cover is visual only. Its random stream never changes navigation or wildlife.
const TILE := 9
var rng := RandomNumberGenerator.new()
var material := ShaderMaterial.new()
var w

func point(st:SurfaceTool, pos:Vector3, uv:Vector2, n:Vector3, shade:float, seed_head:=false):
	st.set_uv(uv)
	st.set_normal(n)
	st.set_color(Color(shade,0,1. if seed_head else 0.))
	st.add_vertex(pos)

func tuft():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996+rng.randf_range(-.32,.32))
		var out := dir.cross(Vector3.UP)
		var base := dir*rng.randf_range(.0,.24)-Vector3.UP*.022
		var h := rng.randf_range(.135,.33)
		var bend := dir*rng.randf_range(.056,.21)
		var width := out*rng.randf_range(.009,.021)
		var mid := base+Vector3.UP*h*.68+bend*.28
		var tip := base+Vector3.UP*h+bend
		var normal := (Vector3.UP+dir*.54).normalized()
		var shade := rng.randf_range(.54,1.)
		var index := i*5
		point(st,base-width,Vector2.ZERO,normal,shade)
		point(st,base+width,Vector2.RIGHT,normal,shade)
		point(st,mid-width*.68,Vector2(0,.6),normal,shade)
		point(st,mid+width*.68,Vector2(1,.6),normal,shade)
		point(st,tip,Vector2(.5,1),normal,shade)
		for j in [0,1,2,2,1,3,2,3,4]:st.add_index(index+j)
	# Occasional slender flower spikes.
	if rng.randf()<.43:
		var tip := Vector3(.065,.425,.05)
		for j in 2:
			var edge := Vector3.RIGHT if j else Vector3.BACK
			var k := 125+6*j
			point(st,-edge*.004,Vector2.ZERO,Vector3.UP,.74)
			point(st,edge*.004,Vector2.RIGHT,Vector3.UP,.74)
			point(st,tip,Vector2(.5,.9),Vector3.UP,.94)
			point(st,tip-edge*.012-Vector3.UP*.028,Vector2(.1,.86),Vector3.UP,.9,true)
			point(st,tip+edge*.012-Vector3.UP*.028,Vector2(.9,.86),Vector3.UP,.9,true)
			point(st,tip+Vector3(.024,.067,.01),Vector2(.5,1),Vector3.UP,1.,true)
			for m in 6:st.add_index(k+m)
	# Far tufts keep the same blade tips with a single triangle per blade.
	var simple:=PackedInt32Array()
	for i in 25:
		simple.append_array(PackedInt32Array([5*i,5*i+1,5*i+4]))
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{.026:simple})
	return mesh

func build(world):
	w=world
	rng.seed=642
	material.shader=preload("res://grass.gdshader")
	var shapes:=[tuft(),tuft(),tuft(),tuft(),tuft()]
	var noise:=FastNoiseLite.new()
	noise.frequency=.32
	noise.seed=9325
	noise.fractal_octaves=3
	
	for row in range(-30,30):
		for col in range(-3,3):
			var origin:=Vector3(col*TILE,0,row*TILE)
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_custom_data=true
			mm.mesh=shapes[rng.randi_range(0,shapes.size()-1)]
			mm.instance_count=23*23
			var used:=0
			for i in 23*23:
				var x:=origin.x+(float(i%23)+rng.randf())*TILE/23.
				var z:=origin.z+(floorf(i/23.)+rng.randf())*TILE/23.
				if absf(x)>24.8 or absf(z)<18.15:continue
				if absf(x+5.9)<2.91 and absf(z-252.6)<2.33:continue
				if absf(x+12.)<3.14 and absf(z+249.)<4.16:continue
				if absf(x)<3.68 and absf(z+259.)<4.32:continue
				var patch:=smoothstep(-.45,.52,noise.get_noise_2d(x,z))
				if rng.randf()>.55+.45*patch:continue
				var size:=rng.randf_range(.59,1.13)*(.55+.89*patch)
				var yard:=maxf(absf(x)*.56,absf(z-255.6)*.55)
				size*=lerpf(.37,1.,smoothstep(.75,2.15,yard))
				if z< -243.:size*=lerpf(.26,1.,smoothstep(1.4,5.,absf(x)))
				if absf(z)<22.:size*=.46+.38*smoothstep(1.,5.,absf(x))
				var width:=rng.randf_range(.76,1.31)
				var b:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(width,size,width))
				var pos:=Vector3(x,w.elevation(x,z)-.006,z)
				mm.set_instance_transform(used,Transform3D(b,pos-origin))
				var dx:float=w.elevation(x+.5,z)-w.elevation(x-.5,z)
				var dz:float=w.elevation(x,z+.5)-w.elevation(x,z-.5)
				mm.set_instance_custom_data(used,Color(clampf(.19+patch*.48+rng.randf_range(-.22,.28),0.,1.),pow(rng.randf(),10.),dx,dz))
				used+=1
			if used==0: continue
			
			mm.visible_instance_count=used
			var tile:=MultiMeshInstance3D.new()
			tile.position=origin
			tile.multimesh=mm
			tile.material_override=material
			tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tile.visibility_range_end=26.
			# Give the culler a local bound even for partially filled tiles.
			tile.custom_aabb=AABB(Vector3(-.7,-.62,-.7),Vector3(TILE+1.4,6.,TILE+1.4))
			add_child(tile)

func _process(_dt):
	material.set_shader_parameter("walker",w.player.position)
	var clue:=Vector2(1000.,1000.)
	if w.activities.printed:
		clue=Vector2(w.activities.tracks.get_child(0).position.x+.13,19.35)
	material.set_shader_parameter("clue",clue)

