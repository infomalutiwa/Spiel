shader_type spatial;
// light made solid: splinters, halo and wings of an ascended hero
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, .85, .5, 1.0);
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float a = COLOR.a; float w = .86 + .14 * sin(TIME * 2.2 - length(p) * 9.0);
	ALBEDO = mix(col.rgb * mix(.80, 1.25, a), vec3(1.0, .98, .94), smoothstep(.62, .95, a) * .85); ALPHA = clamp(a * 1.15 * w, 0.0, 1.0); FOG = vec4(0.0);
}
