shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
uniform vec4 col : source_color = vec4(1.0); uniform float a = 1.0; uniform float rim = 0.0; uniform float flow = 0.0;
void fragment() { float n = abs(dot(NORMAL, VIEW)); float k = mix(n * n, pow(1.0 - n, 1.5), rim); if (flow > 0.0) k *= .6 + .4 * sin(UV.y * 30.0 - TIME * 14.0 * flow); ALBEDO = col.rgb * (.8 + n * .7); ALPHA = clamp(k, 0.0, 1.0) * a; }
