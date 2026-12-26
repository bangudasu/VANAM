shader_type spatial;
render_mode cull_disabled;
varying vec2 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float noise(vec2 p){
	vec3 a=fract(vec3(floor(p).xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	float n=.48*noise(world*13.)+.32*noise(world*33.)+.2*noise(world*81.);
	float edge=length((UV-.5)*2.)+.59*(n-.5);
	ALPHA=1.-smoothstep(.45,.98,edge);
	ALBEDO=mix(vec3(.046,.018,.008),vec3(.21,.101,.034),n);
	ROUGHNESS=.48+n*.45;
}
