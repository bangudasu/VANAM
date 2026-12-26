shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz);
}
void fragment(){
	vec2 p = 2.*UV-1.;
	float mask = 1.-smoothstep(.20,1.,dot(p,p));
	ALPHA = mask*COLOR.a*.76;
	ALBEDO = vec3(.76,.95,.94);
}
