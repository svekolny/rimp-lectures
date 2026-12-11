shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 internal_resolution = vec2(384.0, 216.0);
uniform float color_levels = 19.0;
uniform float dither_strength = 1.0;
uniform float aberration = 0.0018;
uniform float scanline_strength = 0.16;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// лёгкая «бочка» старого кинескопа
	vec2 cc = uv * 2.0 - 1.0;
	cc *= 1.0 + 0.055 * dot(cc, cc);
	uv = cc * 0.5 + 0.5;

	// подёргивание строк, как у магнитной ленты
	float line = floor(uv.y * internal_resolution.y * 0.5);
	float jitter = (hash12(vec2(line, floor(TIME * 18.0))) - 0.5) * 0.0016;
	uv.x += jitter;

	// пикселизация до внутреннего разрешения
	vec2 px = floor(uv * internal_resolution) / internal_resolution;

	// хроматическая аберрация
	vec3 col;
	col.r = texture(screen_tex, px + vec2(aberration, 0.0)).r;
	col.g = texture(screen_tex, px).g;
	col.b = texture(screen_tex, px - vec2(aberration, 0.0)).b;

	// тяжёлая виньетка
	vec2 d = px - vec2(0.5);
	float dist = length(d * vec2(1.0, 0.92));
	col *= 1.0 - smoothstep(0.30, 0.90, dist) * 0.60;

	// зелёный фосфор в тенях
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col * vec3(0.80, 1.07, 0.88), col, smoothstep(0.04, 0.42, luma));

	// дизеринг + 4 бита на канал
	float dither = (hash12(px * internal_resolution + TIME) - 0.5) * dither_strength;
	col = floor(col * color_levels + dither + 0.5) / color_levels;

	// скан-линии
	float scan = step(0.5, fract(px.y * internal_resolution.y * 0.5));
	col *= mix(1.0 - scanline_strength, 1.0, scan);

	// зерно ленты
	col += (hash12(px * 1731.0 + TIME * 60.0) - 0.5) * 0.032;

	// бегущая полоса трекинга ленты
	float band = smoothstep(0.035, 0.0, abs(uv.y - fract(TIME * 0.06)));
	col = mix(col, col * 1.25, band * 0.35);

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
