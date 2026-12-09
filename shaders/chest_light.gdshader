shader_type canvas_item;
render_mode blend_add;
// Свет сундука на весь экран: лучи вокруг, столб света вверх из сундука и мягкое сияние.
uniform vec2 center = vec2(0.5, 0.55);   // где сундук, в долях экрана
uniform float aspect = 0.5625;           // ширина / высота экрана
uniform vec4 color : source_color = vec4(0.3, 0.85, 1.0, 1.0);
uniform float rays = 0.0;
uniform float column = 0.0;
uniform float glow = 0.0;
uniform float spin = 0.0;                // угол поворота лучей, крутит скрипт

void fragment() {
	vec2 p = (UV - center) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x) + spin;
	float rv = pow(0.5 + 0.5 * sin(a * 12.0), 10.0) * 0.8 + pow(0.5 + 0.5 * sin(a * 7.0 - spin * 2.3 + 1.3), 14.0) * 0.6
			+ pow(0.5 + 0.5 * sin(a * 23.0 + spin * 1.7), 18.0) * 0.35;
	float ray_v = rays * rv * exp(-r * 2.4) * smoothstep(0.02, 0.12, r);
	float up = max(-p.y, 0.0);
	float w = 0.07 + up * 0.22;
	float flick = 0.85 + 0.15 * sin(TIME * 23.0 + up * 30.0);
	float col_v = column * smoothstep(w, 0.0, abs(p.x)) * smoothstep(0.0, 0.03, up) * exp(-up * 1.4) * flick;
	col_v += column * 0.6 * smoothstep(w * 0.25, 0.0, abs(p.x)) * smoothstep(0.0, 0.02, up) * exp(-up * 2.0);
	float g = glow * exp(-r * r * 14.0);
	float v = ray_v + col_v + g;
	vec3 c = mix(color.rgb, vec3(1.0), clamp(col_v * 0.5 + g * 0.3, 0.0, 0.7));
	COLOR = vec4(c * v, 1.0);
}
