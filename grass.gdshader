shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 walker;
uniform vec2 clue = vec2(1000.);
varying vec3 tint;
void vertex() {
	vec3 anchor = MODEL_MATRIX[3].xyz;
	vec3 root = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float fade = 1.-smoothstep(11.,19.,distance(CAMERA_POSITION_WORLD,anchor));
	vec2 radial = root.xz-walker.xz;
	float tread = (1.-smoothstep(.1,.54,length(radial)))*(1.-smoothstep(.5,1.5,abs(walker.y-root.y)));
	float bank = smoothstep(.04,.38,length(max(abs(root.xz-clue)-vec2(.26,1.29),0.)));
	float h = UV.y;
	float wind = sin(dot(root.xz,vec2(1.4,.66))+1.86*TIME)+.42*cos(3.31*TIME+root.z*3.7);
	vec2 push = vec2(.034,.013)*wind + radial*.38*tread;
	VERTEX.y+=dot(root.xz-anchor.xz,INSTANCE_CUSTOM.zw)/max(.2,length(MODEL_MATRIX[1].xyz));
	VERTEX.y*=fade*bank*(1.-.68*tread);
	VERTEX.xz+=transpose(mat2(MODEL_MATRIX[0].xz,MODEL_MATRIX[2].xz))*push*h*h*fade;
	float shade = INSTANCE_CUSTOM.x;
	vec3 fresh=mix(vec3(.048,.122,.022),vec3(.28,.405,.067),shade);
	vec3 grass=mix(fresh,vec3(.42,.272,.088),INSTANCE_CUSTOM.y*.77);
	grass=mix(grass,grass*vec3(.32,.66,.93)+vec3(.004,.013,.012),1.-smoothstep(-12.,4.,root.z));
	tint=grass*mix(.33,1.44,h)*COLOR.r;
	if(COLOR.b>.7) tint=mix(tint,vec3(.47,.345,.136),.56);
}
void fragment(){
	ALBEDO=tint*(.87+.13*smoothstep(.0,.4,min(UV.x,1.-UV.x)));
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ROUGHNESS=.95;
	BACKLIGHT=tint*.34;
}
