shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec4 top : source_color = vec4(.25, .5, .9, 1.0); uniform vec4 mid : source_color = vec4(.55, .8, .97, 1.0); uniform vec4 hor : source_color = vec4(.9, .96, 1.0, 1.0); uniform vec4 sunc : source_color = vec4(1.0, .95, .8, 1.0);
uniform vec3 sun = vec3(.4, .5, .6); uniform float night = 0.0;
varying vec3 d;
float h3(vec3 p) { p = fract(p * .3183 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { d = VERTEX; POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 0.0)).xyz, 1.0); POSITION.z = -POSITION.w * .99999; }
void fragment() {
	vec3 v = normalize(d); float y = v.y; vec3 c = mix(hor.rgb, mid.rgb, smoothstep(-.02, .22, y)); c = mix(c, top.rgb, smoothstep(.18, .85, y));
	float s = max(dot(v, normalize(sun)), 0.0); c += sunc.rgb * (pow(s, 6.0) * .16 + pow(s, 60.0) * .30 + smoothstep(.9985, .9991, s) * .9);
	float m = max(dot(v, normalize(vec3(-sun.x, .55, -sun.z))), 0.0); c += vec3(.9, .93, 1.0) * night * (smoothstep(.9978, .9984, m) * .9 + pow(m, 80.0) * .25);
	vec3 q = v * 90.0; vec3 i = floor(q); float r = h3(i); float st = step(.985, r) * smoothstep(.42, .1, length(fract(q) - .5)); c += st * night * (.6 + .4 * sin(TIME * 2.0 + r * 900.0)) * smoothstep(0.0, .2, y);
	float band = exp(-pow((v.x * .6 + v.y * .7 - .35) * 3.2, 2.0)); c += night * band * vec3(.10, .08, .20) * (.6 + .8 * h3(floor(v * 40.0)) * .3);
	ALBEDO = c;
}
