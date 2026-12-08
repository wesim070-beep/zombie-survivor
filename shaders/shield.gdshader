// Bulle d'énergie : verre bleuté, motif hexagonal qui défile, bord lumineux, reflet.
shader_type canvas_item;

uniform float strength = 1.0;   // 0 -> 1 : apparition
uniform float flash = 0.0;      // éclair quand elle bloque un coup

float hex(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.732))), p.x);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float edge = 1.0 - smoothstep(0.96, 1.0, r);          // bord adouci
	float rim = pow(smoothstep(0.35, 1.0, r), 2.0);       // bord plus lumineux (effet de bulle)

	// Motif hexagonal qui défile doucement
	vec2 q = p * 5.0 + vec2(0.0, TIME * 0.5);
	vec2 h = vec2(1.0, 1.732);
	vec2 a = mod(q, h) - h * 0.5;
	vec2 b = mod(q - h * 0.5, h) - h * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	float lines = smoothstep(0.40, 0.47, hex(g)) * rim;

	// Vague d'énergie qui parcourt la bulle
	float wave = smoothstep(0.08, 0.0, abs(fract(TIME * 0.35) * 2.4 - 1.2 - p.y)) * 0.35;

	// Reflet en haut à gauche
	float shine = smoothstep(0.32, 0.0, length(p - vec2(-0.38, -0.5)));

	vec3 col = mix(vec3(0.25, 0.62, 1.0), vec3(0.75, 0.92, 1.0), rim);
	float alpha = 0.06 + rim * 0.5 + lines * 0.35 + wave * rim + shine * 0.45;
	alpha *= 0.88 + 0.12 * sin(TIME * 3.0);
	col += shine * 0.4 + flash;
	COLOR = vec4(col, clamp(alpha + flash * 0.6, 0.0, 1.0) * strength * edge);
}
