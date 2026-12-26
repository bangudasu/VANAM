uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform sampler2D current_map : repeat_disable, filter_linear;
uniform vec3 swimmer;
uniform vec3 impact = vec3(0.,0.,10.);
varying vec2 pos;

void vertex(){
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

vec2 ripples(vec2 p) {
	return vec2(texture(turbulence,p).r,texture(turbulence,p.yx*1.82+.28).r)-.5;
}

void fragment(){
#ifdef STILL
	vec2 waves = ripples(pos*.38+TIME*.018)*.32;
	float foam = 0.;
	vec3 deep = vec3(.012,.056,.055);
#else
	vec3 field = texture(current_map,pos/vec2(50.,36.)+.5).rgb;
	vec2 flow = field.rg*2.-1.;
	vec2 p = pos*vec2(.25,.57);
	float phase = fract(TIME*.43);
	// Crossfade two offset cycles so advection never visibly resets.
	vec2 waves = mix(ripples(p-flow*phase),ripples(p-flow*fract(phase+.5)),abs(phase*2.-1.));
	float broken = texture(turbulence,pos*.98-flow*phase).r;
	broken = mix(broken,texture(turbulence,pos*.98-flow*fract(phase+.5)).r,abs(phase*2.-1.));
	float foam = smoothstep(.33,1.05,field.b*(.28+.73*broken+waves.x*.71+waves.y*.61));
	vec2 delta = pos-swimmer.xy;
	float dist = length(delta);
	float ring = sin(dist*23.-TIME*10.+waves.y)*swimmer.z*(1.-smoothstep(.22,1.44,dist));
	waves += delta/max(.05,dist)*ring*.39;
	foam = max(foam,smoothstep(.64,1.2,ring+broken*.48)*.52);
	vec3 deep = mix(vec3(.012,.073,.063),vec3(.063,.21,.15),abs(waves.x)*2.);
#endif
	#ifndef STILL
	float r = length(pos-impact.xy);
	float wake = (1.-smoothstep(.25,1.55,impact.z))*(1.-smoothstep(.0,.25,abs(r-impact.z*1.25)));
	foam = max(foam,wake*.84);
	waves += vec2(wake*.34);
#endif
	vec2 coord = vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec2 offset = waves*vec2(.041,.089);
	vec3 reflection = texture(mirror,clamp(coord+offset,.002,.998)).rgb;
	vec3 normal = normalize(vec3(waves.x*.35,1.,waves.y*.48));
	NORMAL = mat3(VIEW_MATRIX)*normal;
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float fraction = (.29+.58*grazing)*(1.-foam);
	ALBEDO = mix(deep,vec3(.38,.58,.51),foam)*(1.-fraction);
	EMISSION = reflection*fraction*(1.-smoothstep(21.,32.,length(VERTEX))) + foam*vec3(.09,.13,.13);
	ROUGHNESS = .22+.56*foam;
	SPECULAR = .26;
}
