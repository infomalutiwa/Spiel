shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
global uniform vec4 zl_shadow : source_color;
global uniform vec4 zl_rim : source_color;
uniform vec4 g0 : source_color; uniform vec4 g1 : source_color; uniform vec4 path : source_color; uniform vec4 rock : source_color; uniform vec4 rock2 : source_color; uniform vec4 acc : source_color;
uniform float ice = 0.0;
uniform vec3 wave = vec3(0.0, 0.0, -1.0);
varying vec3 wp;
float h2(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 x) { vec2 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = n2(wp.xz * .22) * .6 + n2(wp.xz * .9) * .3 + n2(wp.xz * 3.7) * .1;
	vec3 c = mix(g0.rgb, g1.rgb, smoothstep(.38, .42, n) * .55 + smoothstep(.56, .60, n) * .45);
	float d = n2(wp.xz * 7.0); c *= .94 + .10 * step(.62, d);
	float p = smoothstep(.45, .55, COLOR.r + (n - .5) * .5 + (d - .5) * .12); c = mix(c, path.rgb * (.93 + .1 * step(.55, n2(wp.xz * 2.6))), p);
	float strata = n2(vec2(wp.y * 1.1 + n * 1.5, (wp.x + wp.z) * .12)); vec3 rc = mix(rock2.rgb, rock.rgb, smoothstep(.35, .5, strata) * .7 + .3 * n2(wp.xz * .8 + wp.y * 1.7));
	float r = smoothstep(.45, .55, COLOR.g + (n - .5) * .3); c = mix(c, rc, r);
	c = mix(c, vec3(.75, .9, 1.0), ice * (1.0 - r) * .7);
	float w = abs(distance(wp.xz, wave.xy) - wave.z); if (wave.z > 0.0) c += vec3(1.0, .85, .5) * smoothstep(1.6, .0, w);
	c *= mix(.62, 1.0, COLOR.b) * .60;
	ALBEDO = c; vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; EMISSION = c * zl_shadow.rgb * (.72 + .5 * (dot(NORMAL, up) * .5 + .5));
	EMISSION += zl_rim.rgb * smoothstep(.70, .82, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * r * .12;
}
void light() { float ndl = dot(NORMAL, LIGHT); if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += (smoothstep(.0, .10, ndl) * .8 + smoothstep(.4, .95, ndl) * .2) * smoothstep(.25, .6, ATTENUATION) * LIGHT_COLOR / PI; else DIFFUSE_LIGHT += smoothstep(-.1, .5, ndl) * ATTENUATION * LIGHT_COLOR / PI; }
