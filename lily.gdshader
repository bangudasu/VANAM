shader_type spatial;
render_mode cull_disabled;
uniform vec4 pigment : source_color;
void fragment(){
	vec2 p = UV*2.-1.;
	float a = atan(p.y,p.x+.0001);
	float r = length(p);
	float edge = .95+.025*cos(13.*a)+.014*sin(27.*a);
	float notch = abs(a)+.06*(1.-r);
	ALPHA = step(r,edge)*step(.18,notch);
	ALPHA_SCISSOR_THRESHOLD = .5;
	float veins = pow(.5+.5*cos(15.*a+r*2.),12.);
	ALBEDO = pigment.rgb*(.72+.38*r+veins*.24+.12*sin(r*41.+a*7.));
	SSS_STRENGTH = .18;
	ROUGHNESS = .43;
}
