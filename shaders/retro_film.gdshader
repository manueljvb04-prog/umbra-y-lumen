shader_type canvas_item;
// Película antigua: grano, viñeta, sepia, parpadeo, rayas y motas.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float flicker : hint_range(0.0, 1.0) = 1.0; // 0: sin parpadeo, rayas ni motas
uniform float drama : hint_range(0.0, 1.0) = 0.0; // oscurece durante los supers

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float ft = floor(TIME * 18.0) * flicker;
	vec2 uv = SCREEN_UV;
	uv.y += (hash(vec2(ft, 3.0)) - 0.5) * 0.0010 * strength * flicker;
	float off = 0.0007 * strength;
	vec3 col = vec3(texture(screen, uv + vec2(off, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(off, 0.0)).b);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 sepia = lum * vec3(1.08, 0.97, 0.80);
	col = mix(col, sepia, 0.20 * strength);
	// Contraste con negros algo levantados, como un positivo gastado
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.28 * strength);
	col = col * 0.97 + vec3(0.018, 0.012, 0.015);
	vec2 q = SCREEN_UV - 0.5;
	float vig = smoothstep(0.42, 1.02, length(q * vec2(1.12, 1.0)) * 1.18);
	col *= 1.0 - vig * 0.72 * strength;
	col *= 1.0 - drama * (0.30 + 0.45 * smoothstep(0.1, 0.7, length(q)));
	float g = hash(floor(FRAGCOORD.xy) + ft * 7.13);
	col += (g - 0.5) * 0.045 * strength;
	col *= 1.0 + (hash(vec2(ft, 9.0)) - 0.5) * 0.035 * strength * flicker;
	// Raya vertical esporádica
	float sx = hash(vec2(floor(ft / 5.0), 1.0));
	float on = step(0.72, hash(vec2(floor(ft / 5.0), 2.0)));
	col += on * smoothstep(0.0012, 0.0, abs(SCREEN_UV.x - sx)) * 0.10 * strength * flicker;
	// Motas de polvo
	for (int i = 0; i < 3; i++) {
		vec2 p = vec2(hash(vec2(ft, float(i) + 11.0)), hash(vec2(ft, float(i) + 23.0)));
		float r = 0.0012 + 0.003 * hash(vec2(ft, float(i) + 31.0));
		float d = length((SCREEN_UV - p) * vec2(1.78, 1.0));
		col = mix(col, vec3(0.08), step(0.55, hash(vec2(ft, float(i) + 41.0))) * smoothstep(r, r * 0.6, d) * 0.6 * strength * flicker);
	}
	COLOR = vec4(col, 1.0);
}
