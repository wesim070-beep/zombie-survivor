// Verre dépoli façon Apple : floute ce qu'il y a derrière, teinte, coins arrondis,
// liseré lumineux en haut (la lumière qui accroche la matière).
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.07, 0.08, 0.10, 0.55);
uniform float blur = 6.0;          // rayon du flou en pixels
uniform float radius = 18.0;       // arrondi des coins en pixels
uniform vec2 size = vec2(100.0, 100.0);
uniform vec4 border_color : source_color = vec4(1.0, 1.0, 1.0, 0.22);

float rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	float alpha = COLOR.a;
	vec2 p = (UV - 0.5) * size;
	float d = rounded_box(p, size * 0.5, min(radius, min(size.x, size.y) * 0.5));
	float shape = 1.0 - smoothstep(-0.75, 0.75, d);

	// Flou : 16 échantillons en disque
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 2.39996;
		float rr = sqrt(float(i) + 0.5) / 4.0 * blur;
		acc += textureLod(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * rr * SCREEN_PIXEL_SIZE, 1.5).rgb;
	}
	vec3 col = acc / 16.0;
	col = mix(col, tint.rgb, tint.a);

	// Liseré : plus lumineux en haut, presque invisible en bas
	float edge = 1.0 - smoothstep(0.0, 1.5, abs(d + 0.75));
	float light = mix(1.0, 0.25, UV.y);
	col = mix(col, border_color.rgb, edge * border_color.a * light);

	COLOR = vec4(col, shape * alpha);
}
