shader_type canvas_item;
// Силуэт босса на горизонте: всё тело одним тёмным цветом, а глаза горят узкими зрачками
// и изредка моргают. Где глаза у каждого босса, задаёт сцена меню.
uniform vec4 body : source_color = vec4(0.16, 0.12, 0.33, 1.0);
uniform vec4 eye : source_color = vec4(1.0, 0.23, 0.42, 1.0);
uniform vec2 eye_a = vec2(0.4, 0.5);
uniform vec2 eye_b = vec2(0.6, 0.5);
uniform float eye_r = 0.035;

vec2 eye_light(vec2 uv, vec2 at, float open) {
	vec2 d = (uv - at) / vec2(eye_r * 0.72, eye_r * max(open, 0.08));
	float dist = length(d);
	float core = smoothstep(1.0, 0.7, dist);
	float slit = smoothstep(0.26, 0.12, abs(d.x)) * smoothstep(0.95, 0.7, abs(d.y));
	float glow = exp(-dist * dist * 0.22) * 0.55 * open;
	return vec2(core * (1.0 - slit * 0.85), glow);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// Моргание: раз в несколько секунд веки на миг смыкаются.
	float blink = smoothstep(0.0, 0.06, abs(fract(TIME * 0.19) - 0.5) * 2.0 - 0.02);
	float open = blink * (0.92 + 0.08 * sin(TIME * 1.7));
	vec2 a = eye_light(UV, eye_a, open);
	vec2 b = eye_light(UV, eye_b, open);
	float core = max(a.x, b.x);
	float glow = max(a.y, b.y);
	vec3 col = mix(body.rgb, eye.rgb + vec3(0.45) * core, core) + eye.rgb * glow;
	COLOR = vec4(col, max(c.a * body.a, glow * 0.8));
}
