shader_type canvas_item;
render_mode blend_add;
// Живой свет в воде главного экрана: бегущие блики на воде и качающиеся лучи солнца/луны сверху.
// Чем глубже, тем слабее. rect_size — размер прямоугольника в пикселях, чтобы узор не тянулся.

uniform vec4 tint : source_color = vec4(0.62, 0.85, 1.0, 1.0);
uniform vec2 rect_size = vec2(720.0, 2000.0);
uniform float strength = 0.62;

vec2 h2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Сетка бликов: светлые жилки там, где две ближайшие точки почти на равном расстоянии.
float web(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = h2(i + g);
			o = 0.5 + 0.42 * sin(t + 6.2831 * o);
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 px = UV * rect_size;
	float t = TIME;
	vec2 p = px / vec2(74.0, 40.0);
	float c1 = 1.0 - smoothstep(0.0, 0.08, web(p, t * 0.8));
	float c2 = 1.0 - smoothstep(0.0, 0.11, web(p * 0.62 + vec2(3.1, 1.7), t * 0.55 + 2.0));
	float caust = (c1 * 0.75 + c2 * 0.45) * exp(-px.y / 340.0);
	float sx = px.x + px.y * 0.3;
	float sh = smoothstep(0.55, 1.0, sin(sx * 0.017 + t * 0.33)) * 0.6
		+ smoothstep(0.62, 1.0, sin(sx * 0.029 - t * 0.21 + 1.3)) * 0.45
		+ smoothstep(0.7, 1.0, sin(sx * 0.047 + t * 0.15 + 4.0)) * 0.3;
	sh *= exp(-px.y / 560.0) * smoothstep(0.0, 30.0, px.y);
	float a = caust * strength + sh * 0.24;
	COLOR = vec4(tint.rgb * a, a);
}
