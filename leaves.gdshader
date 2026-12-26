shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.65 + dot(p.xz, vec2(0.49,0.66)));
	float flutter = sin(TIME * 3.4 - 1.4*p.z + p.x);
	float tip = length(VERTEX.xz);
	VERTEX.y += (0.052 * gust + 0.023 * flutter) * tip;
	VERTEX.x += 0.038 * tip * gust;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.88;
}
