shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled, shadows_disabled;
global uniform vec4 zl_shadow : source_color;
uniform vec4 g0 : source_color; uniform vec4 g1 : source_color;
uniform vec3 pl = vec3(0.0); uniform vec3 pl2 = vec3(0.0);
varying vec3 c; varying float f;
float h2(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 x) { vec2 i = floor(x), f_ = fract(x); f_ = f_ * f_ * (3.0 - 2.0 * f_); return mix(mix(h2(i), h2(i + vec2(1, 0)), f_.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f_.x), f_.y); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float t = UV.y;
	float n = n2(o.xz * .22) * .6 + n2(o.xz * .9) * .3 + n2(o.xz * 3.7) * .1; vec3 b = mix(g0.rgb, g1.rgb, smoothstep(.38, .42, n) * .55 + smoothstep(.56, .60, n) * .45);
	c = mix(b * .56, mix(b, g1.rgb, .5) * .68, t); f = 1.0;
	float gust = n2(o.xz * .09 - vec2(TIME * .55, TIME * .3)); vec3 off = vec3(gust * .55 - .1 + sin(TIME * 2.3 + o.x) * .06, 0.0, gust * .3 + cos(TIME * 1.9 + o.z) * .06) * t * t;
	for (int i = 0; i < 2; i++) { vec3 q = i == 0 ? pl : pl2; vec2 d = o.xz - q.xz; float l = length(d); off.xz += normalize(d + .001) * smoothstep(1.1, .2, l) * .5 * t; off.y -= smoothstep(1.0, .2, l) * .25 * t; }
	float dist = distance(o, CAMERA_POSITION_WORLD); float k = smoothstep(62.0, 40.0, dist); w = o + (w - o) * k + off * k; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; c += gust * gust * .05 * t;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ALBEDO = c; EMISSION = c * zl_shadow.rgb * 1.15; }
void light() { DIFFUSE_LIGHT += smoothstep(.0, .2, dot(NORMAL, LIGHT)) * smoothstep(.25, .6, ATTENUATION) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION); }
