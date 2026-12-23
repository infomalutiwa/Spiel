shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// one material for everything: COLOR = sRGB albedo with baked AO, UV = (kind/8, param)
// 0 matte 1 metal 2 glow 3 foliage 4 skin 5 crystal 6 cloth 7 hair
global uniform vec4 zl_shadow : source_color;
global uniform vec4 zl_rim : source_color;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float glow = 1.0;
uniform float dissolve = 0.0;
uniform float wind = 1.0;
varying flat float kind;
varying vec3 nrm;
varying vec3 opos;

float hash(vec3 p) { p = fract(p * .3183 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	kind = floor(UV.x * 8.0 + .5);
	opos = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if ((kind == 3.0 || kind == 6.0) && UV.y > 0.0) {
		float a = UV.y * wind * (kind == 3.0 ? .10 : .06);
		vec3 o = vec3(sin(TIME * 1.7 + w.x * .6 + w.z * .4), .35 * sin(TIME * 2.9 + w.x * 1.7), cos(TIME * 1.3 + w.z * .7)) * a;
		o += vec3(sin(TIME * 5.3 + w.x * 4.0 + w.y * 3.0), 0.0, cos(TIME * 4.7 + w.z * 4.0)) * a * .22;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz;
	}
	nrm = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = pow(COLOR.rgb, vec3(1.75)) * .97 + .012;
}

void fragment() {
	vec3 c = COLOR.rgb * tint.rgb;
	vec3 n = kind == 3.0 ? normalize(nrm) : NORMAL;
	NORMAL = n;
	float ndv = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float hemi = dot(n, up) * .5 + .5;
	if (dissolve > 0.0) {
		float d = vnoise(opos * 7.0) - dissolve * 1.15;
		if (d < -.0) discard;
		if (d < .09) { EMISSION = aura.rgb * 3.0 + vec3(1.0, .7, .4); }
	}
	if (kind == 2.0) {
		ALBEDO = vec3(0.0);
		float p = .9 + .18 * sin(TIME * 2.6 + opos.y * 5.0);
		EMISSION += c * (.95 + UV.y * .75) * p * glow;
	} else {
		ALBEDO = c;
		vec3 amb = c * zl_shadow.rgb * (.72 + .5 * hemi);
		if (kind == 4.0) amb = c * mix(zl_shadow.rgb, vec3(.86, .56, .60), .55);
		if (kind == 5.0) amb += c * .30 + zl_rim.rgb * pow(1.0 - ndv, 2.0) * .55 + c * smoothstep(.55, .6, vnoise(opos * 9.0 + VIEW * 2.5)) * .25;
		if (kind == 1.0) { float b = smoothstep(.62, .70, fract(dot(n, vec3(.35, .9, .2)) * 1.6 + .2)); amb += c * b * .28; }
		EMISSION += amb;
		if (kind != 3.0) EMISSION += zl_rim.rgb * smoothstep(.62, .76, 1.0 - ndv) * smoothstep(.35, .85, hemi) * (.22 + .5 * c);
	}
	EMISSION += aura.rgb * aura.a * (.12 + pow(1.0 - ndv, 2.0) * 1.3);
	EMISSION = mix(EMISSION, flash.rgb, flash.a); ALBEDO *= 1.0 - flash.a;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float l;
	if (LIGHT_IS_DIRECTIONAL) l = (smoothstep(.0, .07, ndl) * .82 + smoothstep(.35, .95, ndl) * .18) * smoothstep(.25, .6, ATTENUATION);
	else l = smoothstep(-.1, .35, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += l * LIGHT_COLOR / PI;
	if (kind == 1.0 || kind == 5.0) SPECULAR_LIGHT += smoothstep(.93, .96, dot(NORMAL, normalize(LIGHT + VIEW))) * l * LIGHT_COLOR / PI * (.35 + ALBEDO) * .9;
	if (kind == 7.0) { float h = dot(NORMAL, normalize(LIGHT + VIEW + vec3(0.0, .25, 0.0))); SPECULAR_LIGHT += smoothstep(.90, .94, h) * l * LIGHT_COLOR / PI * (ALBEDO + .10) * .5; }
}
