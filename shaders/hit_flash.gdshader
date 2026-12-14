shader_type canvas_item;
// Вспышка при попадании: белеет только сам моб (плотные точки рисунка).
// Раньше кадр просто умножался на 3: слабое свечение вокруг моба тоже белело и на телефоне
// проступало квадратом по границе кадра листа. Прозрачность здесь не меняется.
// TEXTURE читаем прямо в fragment() (см. neon_outline.gdshader).
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float body = smoothstep(0.45, 0.9, c.a);
	COLOR = vec4(mix(c.rgb, vec3(1.0), 0.65 * body), c.a);
}
