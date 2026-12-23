shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 lit : source_color = vec4(1.0); uniform vec4 dark : source_color = vec4(.62, .75, .92, 1.0); uniform vec4 hor : source_color = vec4(.9, .96, 1.0, 1.0);
varying vec3 wp;
float h2(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 x) { vec2 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return (1.0 - abs(n2(p) * 2.0 - 1.0)) * .55 + (1.0 - abs(n2(p * 2.3 + 7.0) * 2.0 - 1.0)) * .28 + n2(p * 5.1) * .17; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * .013 + vec2(TIME * .006, TIME * .003); float a = fb(p); float b = fb(p + vec2(.05, .07)); float l = clamp((a - b) * 5.0 + .5, 0.0, 1.0);
	vec3 c = mix(dark.rgb, lit.rgb, smoothstep(.30, .72, a) * .6 + smoothstep(.42, .60, l) * .4); float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz); ALBEDO = mix(c, hor.rgb, smoothstep(120.0, 620.0, dist));
}
