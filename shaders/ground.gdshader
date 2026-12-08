// Sol infini qui ne se répète pas : herbe et terre mélangées selon un bruit.
// Optimisé : le bruit est PRÉCALCULÉ dans une image (ground_noise.png) au lieu
// d'être recalculé à chaque pixel (c'était ce qui faisait ramer).
shader_type canvas_item;

uniform sampler2D grass_tex : repeat_enable, filter_nearest;
uniform sampler2D dirt_tex : repeat_enable, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float tile_world = 256.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 uv = world / tile_world;
	vec4 n1 = texture(noise_tex, world / 3600.0);          // grandes zones
	vec4 n2 = texture(noise_tex, world / 9000.0 + 0.37);   // très grandes zones
	float detail = texture(noise_tex, world / 420.0).a;    // bord irrégulier

	vec3 g1 = texture(grass_tex, uv).rgb;
	vec3 g2 = texture(grass_tex, vec2(uv.y, -uv.x) + vec2(47.0, 81.0) / 128.0).rgb;
	vec3 grass = mix(g1, g2, step(0.5, n1.g));
	vec3 dirt = texture(dirt_tex, uv).rgb;

	float m = n1.r + 0.12 * (detail - 0.5);
	float d = smoothstep(0.6, 0.64, m);
	vec3 col = mix(grass, dirt, d);
	col *= 1.0 - 0.18 * (smoothstep(0.54, 0.6, m) - d);
	col *= mix(0.8, 1.1, n2.b);
	col = mix(col, col * vec3(1.08, 1.02, 0.82), smoothstep(0.55, 0.85, n2.r));
	COLOR = vec4(col, 1.0);
}
