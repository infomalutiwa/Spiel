shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
uniform vec4 c0 : source_color = vec4(1.0, .7, .3, 1.0); uniform vec4 c1 : source_color = vec4(.4, .8, 1.0, 1.0); uniform float power = .5;
void fragment() { float y = abs(UV.y * 2.0 - 1.0); float w = sin(UV.x * 22.0 - TIME * 7.0) * .18; float core = smoothstep(.22, .02, abs(UV.y * 2.0 - 1.0 + w * .6)); float core2 = smoothstep(.20, .02, abs(UV.y * 2.0 - 1.0 - w)); float g = pow(1.0 - y, 2.0); vec3 c = mix(c0.rgb, c1.rgb, UV.x); ALBEDO = mix(c, vec3(1.0), (core + core2) * .55) * (1.0 + power); ALPHA = (g * .35 + core * .8 + core2 * .6) * (.35 + power * .65); }
