shader_type canvas_item;
// Портрет героя без своих слоёв (Смотритель, Механик): дыхание, лёгкое покачивание и пульс неона.
uniform float locked = 0.0;
const float W = 6.2831853;

void fragment() {
	vec2 u = UV;
	float ph = TIME / 3.0 * W;
	float up = smoothstep(0.92, 0.2, u.y);
	u.x -= 0.0028 * sin(ph) * up;
	u.y += 0.0034 * sin(ph) * smoothstep(0.62, 0.3, u.y);
	u.x -= 0.0020 * sin(ph + 1.2) * smoothstep(0.34, 0.2, u.y);
	vec4 tx = texture(TEXTURE, u);
	vec3 c = tx.rgb;
	float pul = 0.10 * sin(ph) + 0.12 * pow(max(0.0, sin(ph - u.y * 5.0 + u.x * 2.0)), 8.0);
	c += c * pul * 1.2;
	float lum = dot(c, vec3(0.33));
	c = mix(c, vec3(0.16, 0.18, 0.26) * (0.25 + lum * 0.9), locked);
	COLOR = vec4(c, tx.a);
}
