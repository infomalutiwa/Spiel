shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
uniform vec4 col : source_color = vec4(1.0); uniform float t = 0.0; uniform float a = 1.0;
void fragment() { float h = UV.x; float head = smoothstep(t * 1.5 - .75, t * 1.5 - .05, h) * step(h, t * 1.5 + .02); float e = pow(UV.y, 2.2); float s = .7 + .3 * sin(UV.y * 40.0 + h * 6.0); ALBEDO = mix(col.rgb, vec3(1.0), pow(UV.y, 6.0) * .8) * 1.3; ALPHA = head * (e * s + smoothstep(.90, .97, UV.y)) * (1.0 - smoothstep(.7, 1.0, t)) * a; }
