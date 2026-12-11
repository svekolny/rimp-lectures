shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_strength = 0.55;
uniform float grain_amount = 0.012;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;

	// мягкая виньетка
	vec2 d = uv - vec2(0.5);
	float dist = length(d * vec2(1.0, 0.85));
	col *= 1.0 - smoothstep(0.32, 0.95, dist) * vignette_strength;

	// очень слабое зерно, чтобы не было «пластикового» кадра
	float grain = fract(sin(dot(uv * vec2(1731.0, 977.0), vec2(12.9898, 78.233))) * 43758.5453);
	col += (grain - 0.5) * grain_amount;

	COLOR = vec4(col, 1.0);
}
