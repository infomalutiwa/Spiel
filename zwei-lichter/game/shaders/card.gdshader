shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform vec4 tint : source_color = vec4(1.0); uniform vec4 hor : source_color = vec4(1.0); uniform float haze = .3;
void fragment() { vec4 t = texture(tex, UV); ALBEDO = mix(t.rgb * tint.rgb, hor.rgb, haze + .3 * UV.y); ALPHA = t.a * smoothstep(1.0, .7, UV.y); }
