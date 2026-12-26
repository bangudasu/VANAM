shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float dusk;
uniform float ground_level;
uniform float amount = 0.0;
void vertex() {
	POSITION = vec4(VERTEX.xy,1.0,1.0);
}
void fragment() {
	float depth = texture(depth_tex,SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV,depth)*2.0-1.0;
	#else
	vec3 ndc = vec3(SCREEN_UV*2.0-1.0,depth);
	#endif
	vec4 view = INV_PROJECTION_MATRIX*vec4(ndc,1.0);
	vec3 ray = mat3(INV_VIEW_MATRIX)*(view.xyz/view.w);
	float dist = min(length(ray),44.0);
	vec3 stepdir = normalize(ray);
	float low = 0.0;
	float sun = 0.0;
	// Integrate a low mist bank and slanting breaks in the canopy up to opaque geometry.
	for (int i=0; i<24; i++) {
		float s = dist*(float(i)+0.5)/24.0;
		vec3 p = CAMERA_POSITION_WORLD + s*stepdir;
		float mist = 0.64+0.2*sin(p.x*1.4+TIME*0.23+p.z)+0.15*cos(p.z*1.9-TIME*0.38);
		float band = p.y-ground_level-1.22-0.32*sin(p.x+TIME*0.14);
		low += mist*exp(-band*band*0.7)*smoothstep(4.0,14.0,s);
		vec2 k = vec2(p.x-1.02*p.y,p.z+0.29*p.y)-vec2(0.17,250.9);
		float shaft = exp(-1.15*dot(k,k)) + 0.58*exp(-2.8*dot(k+vec2(-1.36,0.33),k+vec2(-1.36,0.33)));
		vec2 key = vec2(p.x-1.21*p.y,p.z+0.23*p.y)-vec2(-0.46,253.0);
		shaft += (1.05*exp(-1.9*dot(key,key)) + 0.45*exp(-9.0*dot(key+vec2(1.1,0.0),key+vec2(1.1,0.0))))*smoothstep(0.4,2.1,p.y);
		vec2 shaft_uv = vec2(p.x-1.16*p.y,p.z+0.38*p.y);
		float slit = sin(shaft_uv.y*0.83+shaft_uv.x*0.7)+0.45*cos(shaft_uv.x*2.6-shaft_uv.y*0.46);
		shaft += smoothstep(0.78,1.44,slit)*mix(0.43,0.11,dusk)*(1.0-smoothstep(238.0,248.0,p.z));
		sun += smoothstep(2.0,6.5,s)*shaft*mist*smoothstep(0.0,1.0,p.y);
	}
	float fog = 1.0-exp(-mix(0.082,0.113,dusk)*max(0.0,dist-11.5)-low*dist*mix(0.003,0.006,dusk));
	float gold = clamp(sun*dist*0.0085,0.0,0.55);
	vec3 base = mix(vec3(0.64,0.81,0.72),vec3(0.158,0.264,0.32),dusk);
	vec3 light = mix(vec3(1.0,0.87,0.55),vec3(0.39,0.59,0.71),dusk);
	if (!OUTPUT_IS_SRGB) {
		base = pow(base,vec3(2.2));
		light = pow(light,vec3(2.2));
	}
	ALBEDO = mix(base,light,gold/max(fog+gold,0.001));
	ALPHA = amount*clamp(fog+gold,0.0,0.91);
}



