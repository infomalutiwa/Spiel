shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// sculpted characters (blender/scan.py): painted albedo with folds, normal map, COLOR = skin / hair / cloth
global uniform vec4 zl_shadow : source_color;
global uniform vec4 zl_rim : source_color;
uniform sampler2D alb : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float face = 0.0;
uniform vec4 eyeL = vec4(.256, .434, .129, .103);   // eye boxes on the face sheet: centre, half size
uniform vec4 eyeR = vec4(.754, .421, .142, .101);
uniform float open = 1.0;
uniform int eye_mode = 0;
uniform float lift = 1.0;
uniform float glow = 1.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float dissolve = 0.0;
varying vec3 opos;
varying vec3 mat;
varying float bump;
float hash(vec3 p) { p = fract(p * .3183 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { opos = VERTEX; mat = COLOR.rgb; bump = COLOR.a; }
vec3 lid(vec3 c, vec2 uv, vec4 e, float op) {        // the upper lashes slide down, skin follows
	vec2 q = (uv - e.xy) / e.zw; if (abs(q.x) > 1.0 || abs(q.y) > 1.6) return c;
	float arc = sqrt(max(0.0, 1.0 - q.x * q.x)), s = (1.0 - op) * 1.30 * arc, lash = -.78 * arc - .22 + .62;
	float y = q.y; if (y > lash + s) return c;
	float src = y - s; vec3 sk = textureLod(alb, vec2(.5, .60), 5.0).rgb * mix(vec3(1.0), vec3(.96, .86, .84), smoothstep(-1.3, .4, q.y) * (1.0 - .4 * abs(q.x)));
	if (src < -1.0 * arc - .12) return mix(c, sk, smoothstep(0.0, .15, s) * smoothstep(-1.55, -.95, y) * smoothstep(1.0, .86, abs(q.x)));
	vec3 l = textureLod(alb, vec2(uv.x, e.y + src * e.w), 0.0).rgb; float dk = smoothstep(.62, .30, dot(l, vec3(.3333))); return mix(c, mix(sk, l, dk), smoothstep(0.0, .15, s) * smoothstep(1.0, .86, abs(q.x)));
}
void fragment() {
	vec3 c = texture(alb, UV).rgb; NORMAL_MAP = texture(nor, UV).rgb; NORMAL_MAP_DEPTH = mix(.8, .35, face) * step(.99, bump);
	vec3 n = normalize(NORMAL), up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; float ndv = clamp(dot(n, VIEW), 0.0, 1.0), hemi = dot(n, up) * .5 + .5; vec3 extra = vec3(0.0);
	if (dissolve > 0.0) { float d = vnoise(opos * 9.0) - dissolve * 1.15; if (d < 0.0) discard; if (d < .09) extra = aura.rgb * 3.0 + vec3(1.0, .7, .4); }
	if (face > .5) { float op = eye_mode == 0 ? clamp(open, 0.0, 1.0) : 0.0; if (op < .98) { c = lid(c, UV, eyeL, op); c = lid(c, UV, eyeR, op); } }
	c = pow(c, vec3(1.32)); c = mix(vec3(dot(c, vec3(.3, .55, .15))), c, mix(1.0, .80, max(mat.r, face)));
	float sk = max(mat.r, face), hr = mat.g; c *= mix(vec3(1.0), vec3(.86, .855, .885), mat.b * step(face, .5)); c *= mix(1.0, .95, hr);
	vec3 zs = pow(zl_shadow.rgb, vec3(.50)); vec3 sh = mix(zs, dot(zs, vec3(.3333)) * vec3(1.14, 1.0, 1.12), .55) * (1.02 + .30 * hemi); sh = mix(sh, vec3(1.02, .84, .81) * (.50 + .62 * dot(zs, vec3(.3333))), sk * .6);
	ALBEDO = c * .32; EMISSION = c * mix(vec3(1.0), c / (max(c.r, max(c.g, c.b)) + .02), .22) * sh * .75 * lift;
	float an = 1.0 - abs(dot(n, normalize(up * .75 + VIEW * .8))); EMISSION += c * hr * smoothstep(.16, .02, an) * .16;      // soft sheen on the hair
	float rim = smoothstep(.55, .85, 1.0 - ndv) * smoothstep(.30, .85, hemi); EMISSION += zl_rim.rgb * rim * (.02 + .20 * c);
	EMISSION += extra + aura.rgb * aura.a * (.10 + pow(1.0 - ndv, 2.0) * 1.2); EMISSION = mix(EMISSION, flash.rgb, flash.a); ALBEDO *= 1.0 - flash.a;
}
void light() {
	float sk = max(mat.r, face), ndl = dot(NORMAL, LIGHT), l; vec3 lc = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(.3333))), sk * .5);
	if (LIGHT_IS_DIRECTIONAL) {
		float at = mix(1.0, smoothstep(.1, .9, ATTENUATION), face > .5 ? .12 : mix(.42, .26, max(mat.r, mat.g)));
		l = (smoothstep(-.18, .34, ndl) * .70 + clamp(ndl, 0.0, 1.0) * .30) * at;
		SPECULAR_LIGHT += vec3(.09, .025, .018) * sk * (smoothstep(-.22, .04, ndl) - smoothstep(.04, .36, ndl)) * at * lc / PI;
		vec3 h = normalize(LIGHT + VIEW); SPECULAR_LIGHT += (mat.g * .06 * smoothstep(.80, .97, dot(NORMAL, h)) + mat.b * .05 * smoothstep(.75, 1.0, dot(NORMAL, h))) * at * lc / PI;
	} else l = smoothstep(-.1, .35, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += l * lc / PI;
}
