shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// ink lines in a dark shade of the material; thinner on the face and for small parts
uniform float width = 0.0022;
uniform float dissolve = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 skin : source_color = vec4(1.0);
void vertex() {
	float kind = floor(UV.x * 8.0 + .5); vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec3 n = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	bool sk = kind == 4.0 || kind == 8.0; float w = width * clamp(-p.z * .22, .28, 2.2) * (sk ? .75 : kind == 1.0 ? .8 : 1.0);
	p.xyz += n * w; POSITION = PROJECTION_MATRIX * p;
	if (kind == 2.0 || dissolve > .05) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	vec3 c = pow(COLOR.rgb, vec3(2.0)); if (kind == 7.0) c *= tint.rgb; if (sk) c *= skin.rgb;
	COLOR.rgb = sk ? c * vec3(.42, .16, .15) : (c * c * .6 + c * .12) * vec3(.62, .45, .60) + vec3(.006, .003, .010);
}
void fragment() { ALBEDO = COLOR.rgb; }
