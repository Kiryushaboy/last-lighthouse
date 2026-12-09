shader_type canvas_item;
render_mode blend_add;
// Ударная волна: светящееся кольцо, расходится от сундука.
uniform vec2 center = vec2(0.5, 0.55);
uniform float aspect = 0.5625;
uniform float radius = 0.0;
uniform float width = 0.03;
uniform vec4 color : source_color = vec4(1.0);

void fragment() {
	vec2 p = (UV - center) * vec2(aspect, 1.0);
	float d = abs(length(p) - radius);
	float v = smoothstep(width, 0.0, d) * 0.9 + smoothstep(width * 4.0, 0.0, d) * 0.35;
	COLOR = vec4(color.rgb * v * color.a, 1.0);
}
