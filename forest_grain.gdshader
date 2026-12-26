shader_type spatial;
render_mode cull_disabled;
varying vec3 spot;
uniform bool woodland = false;
uniform bool rustle = false;
uniform bool portal = false;
uniform bool soil = false;
uniform bool carved = false;
uniform vec4 stone_tint : source_color = vec4(1.0);
float grain(vec3 p) {
	vec3 q = fract(floor(p)*vec3(0.1031,0.11369,0.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 u=fract(p);
	u=u*u*(3.0-2.0*u);
	vec3 q=vec3(floor(p),0.0);
	return mix(mix(grain(q),grain(q+vec3(1.,0.,0.)),u.x),mix(grain(q+vec3(0.,1.,0.)),grain(q+vec3(1.,1.,0.)),u.x),u.y);
}
void vertex() {
	spot = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	if (rustle) {
		float breeze = sin(1.7*TIME + 0.52*spot.x + 0.61*spot.z);
		float amount = smoothstep(0.08,1.4,VERTEX.y);
		VERTEX.x += amount * 0.033 * breeze;
		VERTEX.y += 0.009 * amount * cos(3.1*TIME+spot.x*1.65);
	}
}
void fragment() {
	if(portal && abs(spot.x)<.745 && spot.z < -256.55 && spot.z > -259.2 && spot.y>.665 && spot.y<2.62) discard;
	if (!soil && !carved) {
		float camera_distance = length(spot-CAMERA_POSITION_WORLD);
		if (camera_distance<2.65 && smoothstep(1.35,2.65,camera_distance)<fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.06711,0.005837))))) discard;
	}
	float weight = 1.0;
	float d = 0.45*grain(spot*24.0)+0.32*grain(spot*9.0)+0.23*grain(spot*3.0);
	ALBEDO = (carved ? stone_tint.rgb : COLOR.rgb)*mix(1.0,0.54+0.94*d,weight);
	ROUGHNESS = mix(1.0,0.64+0.34*d,weight);
	if(weight>0.001){
		vec2 p=spot.xz-spot.y*vec2(1.12,-0.31);
		float fine=grain(spot*67.0);
		float patch=cloud(p*2.6)*0.44+cloud(p*0.93)*0.36+cloud(p*7.2)*0.20;
		float sun=smoothstep(0.58,0.75,patch);
		float under=1.0-smoothstep(0.0,1.8,spot.y);
		float dark = smoothstep(0.025,0.16,COLOR.r-COLOR.g);
		float wet=smoothstep(0.56,0.77,cloud(p*2.0)+fine*0.12)*dark;
		ALBEDO *= mix(1.0,(0.72+0.32*fine+0.20*d)*(0.81+0.24*patch),weight);
		if(woodland && COLOR.r>COLOR.g*.94 && COLOR.b<COLOR.r*.93) {
			float bark=cloud(vec2((spot.x+spot.z*.83)*19.,spot.y*1.7+patch));
			float ridge=cloud(vec2((spot.z-spot.x*.51)*42.,spot.y*4.+patch));
			ALBEDO*=.54+.66*bark+.24*ridge;
			float lichens=smoothstep(.64,.83,patch*.77+.23*ridge+.09*fine);
			ALBEDO=mix(ALBEDO,vec3(.098,.141,.044),lichens*.45);
		}
		if (carved){
			float damp = (1.0-smoothstep(0.15,1.2,spot.y))*0.42+0.55*cloud(spot.xz*1.6+spot.y);
			ALBEDO = mix(ALBEDO,vec3(.069,.099,.025),smoothstep(.62,.96,damp+fine*.18)*.72);
		}
		float cold = 1.0-smoothstep(-10.0,5.0,spot.z);
		ALBEDO *= mix(vec3(1.),vec3(0.79,0.87,0.95),cold);
		EMISSION = ALBEDO*mix(vec3(1.0,0.78,0.32),vec3(.12,.22,.31),cold)*sun*weight*0.66;
		if (rustle && COLOR.g > COLOR.r*0.92) {
			SSS_STRENGTH = 0.15;
			BACKLIGHT = ALBEDO*vec3(.37,.45,.19);
		}
		if(soil){
			// Trail coverage is baked into UV.x, with broken margins and gravel pockets.
			float path = smoothstep(.15,.87,UV.x+.55*(patch-.5)+.24*(fine-.5));
			float grit = cloud(p*12.0);
			float gravel = smoothstep(.64,.81,grit+.14*(fine-.5))*path;
			vec3 moss = mix(vec3(.53,.72,.51),vec3(1.24,1.27,.85),cloud(p*5.));
			vec3 clay = mix(vec3(.72,.58,.51),vec3(1.28,1.19,1.07),grit);
			ALBEDO *= mix(moss,clay,path)*(.68+.34*patch);
			ALBEDO = mix(ALBEDO,vec3(.19,.15,.101)*(.6+fine),gravel*.74);
			AO = .8+.2*grit;
			ALBEDO *= 1.0-0.22*wet*weight;
			EMISSION+=vec3(0.048,0.061,0.07)*wet*weight*pow(fine,3.0)*under;
			ROUGHNESS-=wet*0.45*weight;
		}
	}
}




