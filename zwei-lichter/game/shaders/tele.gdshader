shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, .25, .2, 1.0); uniform float prog = 0.0; uniform int shape = 0; uniform float ang = .6; uniform float a = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); float m = 0.0; float e = 0.0; float f = 0.0;
	if (shape == 0) { m = step(d, 1.0); e = smoothstep(.90, .95, d); f = step(d, prog); }
	else if (shape == 1) { float an = abs(atan(p.x, -p.y)); m = step(d, 1.0) * step(an, ang); e = max(smoothstep(.93, .97, d), smoothstep(ang - .05 / max(d, .1), ang, an)); f = step(d, prog); }
	else { m = 1.0; e = max(smoothstep(.88, .95, abs(p.x)), smoothstep(.96, .985, abs(p.y))); f = step(1.0 - UV.y, prog); }
	ALBEDO = col.rgb * (1.0 + e * .5); ALPHA = m * (e * .85 + .16 + f * .26) * a;
}
