shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// characters: COLOR = sRGB albedo * AO (alpha = pattern tile / 255), UV = (kind/8, param), UV2 = pattern coordinates (face: metres from the chin)
// 0 matte 1 metal 2 glow 3 foliage 4 skin 5 crystal 6 cloth 7 hair 8 painted face
global uniform vec4 zl_shadow : source_color;
global uniform vec4 zl_rim : source_color;
uniform sampler2DArray pats : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);        // hair
uniform vec4 tip : source_color = vec4(1.0);         // hair ends
uniform vec4 skin : source_color = vec4(1.0);
uniform vec4 eye1 : source_color = vec4(.2, .4, 1.0, 1.0);
uniform vec4 eye2 : source_color = vec4(.5, .9, 1.0, 1.0);
uniform vec4 acc : source_color = vec4(.9, .4, .5, 1.0);
uniform vec4 met : source_color = vec4(1.0, .75, .35, 1.0);
uniform int eye_shape = 0;
uniform int eye_mode = 0;                            // 0 open 1 closed 2 happy
uniform float open = 1.0;
uniform int mouth = 0;
uniform vec2 gaze = vec2(0.0);
uniform vec2 brow = vec2(0.0);                       // raise, angry(+) / worried(-)
uniform float blush = .5;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 aura : source_color = vec4(0.0);
uniform float glow = 1.0;
uniform float dissolve = 0.0;
uniform float wind = 1.0;
varying flat float kind;
varying flat float tile;
varying vec3 nrm;
varying vec3 opos;

float hash(vec3 p) { p = fract(p * .3183 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec4 cell(vec2 c, vec2 uv, vec2 n) {                 // atlas cell; gradients taken outside so mirrored seams stay clean
	vec2 k = step(vec2(.004), uv) * step(uv, vec2(.996));
	return textureLod(face_tex, (c + clamp(uv, .004, .996)) / n, 0.0) * k.x * k.y;
}
vec4 cellg(vec2 c, vec2 uv, vec2 n, float lod) {
	vec2 k = step(vec2(.004), uv) * step(uv, vec2(.996));
	return textureLod(face_tex, (c + clamp(uv, .004, .996)) / n, lod) * k.x * k.y;
}

void vertex() {
	kind = floor(UV.x * 8.0 + .5);
	tile = floor(COLOR.a * 255.0 + .5);
	opos = VERTEX;
	if (kind == 6.0 && UV.y > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float a = UV.y * wind * .05;
		vec3 o = vec3(sin(TIME * 1.7 + w.x * .6 + w.z * .4), 0.0, cos(TIME * 1.3 + w.z * .7)) * a + vec3(sin(TIME * 5.3 + w.x * 4.0 + w.y * 3.0), 0.0, cos(TIME * 4.7 + w.z * 4.0)) * a * .22;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz;
	}
	nrm = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = pow(COLOR.rgb, vec3(1.82)) * .97 + .012;
}

vec3 paint_face(vec3 c, vec2 p) {
	float ax = abs(p.x), lod = clamp(log2(length(fwidth(p)) / .072 * 512.0) - .3, 0.0, 6.0);
	vec3 warm = c * vec3(1.0, .60, .56);
	c = mix(c, warm, blush * .75 * exp(-pow((ax - .049) / .017, 2.0) - pow((p.y - .064) / .0095, 2.0)));
	c = mix(c, warm, .80 * exp(-pow(ax / .0042, 2.0) - pow((p.y - .0545) / .0016, 2.0)));                                 // under the nose
	c = mix(c, c * vec3(1.0, .72, .68), .55 * smoothstep(.150, .172, p.y));                                                // shade below the fringe
	c = mix(c, warm, .30 * exp(-pow((ax - .037) / .026, 2.0) - pow((p.y - .121) / .006, 2.0)));                            // eyelid tint
	// eyes
	vec2 e = vec2((ax - .0378) / .0720 + .5, .5 - (p.y - .0955) / .0640); float row = float(eye_shape);
	float op = eye_mode == 0 ? clamp(open, 0.0, 1.0) : 0.0;
	if (op > .28) {
		vec2 q = vec2(e.x, (e.y - .66) / mix(.30, 1.0, op) + .66);
		vec4 wh = cellg(vec2(1.0, row), q, vec2(4.0), lod);
		vec3 ec = wh.rgb * vec3(.97, .97, 1.0);
		vec2 g = vec2(gaze.x * sign(p.x), -gaze.y);
		vec2 iq = (e - vec2(.480, .462) - g) / vec2(.790, .800) + .5;
		vec4 ir = cellg(vec2(0.0, 3.0), iq, vec2(4.0), lod);
		float v = clamp(dot(ir.rgb / max(ir.a, .01), vec3(.3333)), 0.0, 1.0);
		vec3 ic = mix(eye1.rgb * .14 * smoothstep(0.0, .1, v), eye1.rgb * .92, smoothstep(.04, .36, v)); ic = mix(ic, eye2.rgb * 1.10, smoothstep(.36, 1.0, v));
		ic += eye2.rgb * .25 * smoothstep(.35, .05, abs(length((iq - vec2(.5, .74)) * vec2(1.5, 2.6)) - .12)) * step(.5, iq.y);
		ec = mix(ec, ic * mix(vec3(1.0), wh.rgb, .75), ir.a);
		vec2 hq = vec2((p.x > 0.0 ? iq.x : 1.0 - iq.x), iq.y); vec4 hi = cellg(vec2(1.0, 3.0), hq, vec2(4.0), lod); ec = mix(ec, vec3(1.25), hi.a);
		c = mix(c, ec, wh.a);
		vec4 li = cellg(vec2(0.0, row), q, vec2(4.0), lod); c = mix(c, li.rgb, li.a);
	} else { vec4 li = cellg(vec2(eye_mode == 2 ? 3.0 : 2.0, row), e, vec2(4.0), lod); c = mix(c, li.rgb, li.a); }
	// brows
	vec2 b = vec2(ax - .0385, p.y - .1390 - brow.x); float an = -brow.y; b = mat2(vec2(cos(an), -sin(an)), vec2(sin(an), cos(an))) * b;
	vec2 bu = vec2(b.x / .0600 + .5, clamp(.5 - b.y / .0200, 0.0, 1.0)); float inb = step(abs(b.y), .0100);
	float bt = cellg(vec2(2.0, 3.0), vec2(bu.x, (bu.y + row) * .3333), vec2(4.0), lod).a * inb; c = mix(c, tint.rgb * vec3(.42, .36, .40) + .01, bt * .92);
	// mouth
	vec2 m = vec2(p.x / .0480 + .5, .5 - (p.y - .0310) / .0480); float ml = clamp(log2(length(fwidth(p)) / .048 * 128.0) - .5, 0.0, 4.0);
	vec4 mt = cellg(vec2(12.0 + float(mouth % 4), 12.0 + float(mouth / 4)), m, vec2(16.0), ml); c = mix(c, mt.rgb, mt.a);
	return c;
}

void fragment() {
	vec3 n = normalize(NORMAL); float ndv = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; float hemi = dot(n, up) * .5 + .5;
	vec3 c = COLOR.rgb; float metal = kind == 1.0 ? 1.0 : 0.0; vec3 extra = vec3(0.0);
	if (dissolve > 0.0) {
		float d = vnoise(opos * 9.0) - dissolve * 1.15;
		if (d < 0.0) discard;
		if (d < .09) extra = aura.rgb * 3.0 + vec3(1.0, .7, .4);
	}
	if (kind == 7.0) {
		vec4 t = texture(pats, vec3(UV2, 47.0)); float k = clamp(UV.y, 0.0, 1.0); c *= mix(tint.rgb, tip.rgb, smoothstep(.45, 1.0, k + (t.r - .5) * .25));
		c *= mix(vec3(.56, .52, .66), vec3(1.06), smoothstep(.25, .95, t.g));
		vec3 hv = normalize(VIEW + up * .42); float ring = dot(n, hv) + (t.r - .5) * .085;                                 // painted halo
		float a = smoothstep(.905, .930, ring) * (1.0 - smoothstep(.962, .985, ring)); extra += (c * 1.0 + .10) * a * .62 * (1.0 - smoothstep(.35, .75, k));
	} else if (kind == 8.0) c = paint_face(c * skin.rgb, UV2);
	else if (kind == 4.0) c *= skin.rgb;
	if (tile > 0.0 && kind != 7.0 && kind != 8.0) {
		vec3 t = texture(pats, vec3(UV2, tile - 1.0)).rgb; c *= mix(vec3(.30, .26, .40), vec3(1.0), smoothstep(0.0, 1.0, t.g)); c = mix(c, acc.rgb * mix(.6, 1.0, t.g), t.b * (1.0 - t.r)); c = mix(c, met.rgb * mix(.5, 1.0, t.g), t.r); metal = max(metal, t.r);
	}
	vec3 sh = mix(zl_shadow.rgb, vec3(dot(zl_shadow.rgb, vec3(.3333))), .25) * (.96 + .36 * hemi);
	if (kind == 4.0 || kind == 8.0) sh = mix(sh, vec3(.90, .60, .58) * (.55 + .65 * dot(zl_shadow.rgb, vec3(.3333))), .62);
	if (kind == 2.0) {
		ALBEDO = vec3(0.0); EMISSION = c * (.95 + UV.y * .75) * (.9 + .15 * sin(TIME * 2.6 + opos.y * 5.0)) * glow;
	} else {
		ALBEDO = c * .56; EMISSION = c * sh * .92;
		if (metal > .01) {                                                                                                  // painted metal: dark core, light bands
			float h = dot(n, normalize(up + VIEW * .35 + vec3(.25, 0.0, 0.0))); float b = smoothstep(.10, .20, h) * .45 + smoothstep(.72, .78, h) * .55 - smoothstep(.0, -.35, h) * .15;
			vec3 mc = c * (.50 + .75 * b) + vec3(1.0, .95, .85) * smoothstep(.90, .93, h) * .38; EMISSION = mix(EMISSION, mc * (.35 + .75 * sh), metal); ALBEDO = mix(ALBEDO, c * .38, metal);
		}
		if (kind == 5.0) { float f = vnoise(opos * 60.0 + VIEW * 2.0); EMISSION += c * .35 + c * smoothstep(.55, .62, f) * .4 + pow(1.0 - ndv, 2.5) * .5 * (c + .2) + smoothstep(.93, .95, dot(n, normalize(up + VIEW))) * .7; }
		float rim = smoothstep(.60, .72, 1.0 - ndv) * smoothstep(.30, .80, hemi); EMISSION += zl_rim.rgb * rim * (.05 + .40 * c) * (kind == 8.0 ? .35 : 1.0);
		if (kind == 6.0) EMISSION += c * pow(1.0 - ndv, 3.0) * .22;
	}
	EMISSION += extra + aura.rgb * aura.a * (.10 + pow(1.0 - ndv, 2.0) * 1.2);
	EMISSION = mix(EMISSION, flash.rgb, flash.a); ALBEDO *= 1.0 - flash.a; NORMAL = n;
}

void light() {
	float ndl = dot(NORMAL, LIGHT), l;
	bool sk = kind == 4.0 || kind == 8.0; vec3 lc = sk ? mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(.3333))), .55) * .92 : LIGHT_COLOR;
	if (LIGHT_IS_DIRECTIONAL) {
		float at = smoothstep(.2, .7, ATTENUATION); if (kind == 8.0) at = mix(1.0, at, .0);
		float w = sk ? .10 : .055; l = (smoothstep(-.02, w, ndl) * .86 + smoothstep(.30, .95, ndl) * .14) * at;
		if (sk) SPECULAR_LIGHT += vec3(.16, .035, .02) * (smoothstep(-.10, .03, ndl) - smoothstep(.03, .22, ndl)) * at * lc / PI;                 // light bleeding at the edge of the shadow
	} else l = smoothstep(-.1, .35, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += l * lc / PI;
	if (kind == 1.0 || kind == 5.0) SPECULAR_LIGHT += smoothstep(.94, .965, dot(NORMAL, normalize(LIGHT + VIEW))) * l * LIGHT_COLOR / PI * (.35 + ALBEDO) * .9;
}
