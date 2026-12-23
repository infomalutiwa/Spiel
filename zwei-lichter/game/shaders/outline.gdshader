shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = 0.0045;
uniform float dissolve = 0.0;
varying flat float kind;
void vertex() {
	kind = floor(UV.x * 8.0 + .5);
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	float w = (kind == 3.0 || kind == 2.0) ? 0.0 : width * clamp(-p.z * .16, .4, 2.0);
	p.xyz += n * w;
	POSITION = PROJECTION_MATRIX * p;
	if (kind == 3.0 || kind == 2.0) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2)) * vec3(.20, .15, .24);
}
void fragment() { if (dissolve > 0.05) discard; ALBEDO = COLOR.rgb; }
