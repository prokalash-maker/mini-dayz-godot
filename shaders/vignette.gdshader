shader_type canvas_item;

uniform vec4 vignette_color : source_color = vec4(0.85, 0.05, 0.05, 0.9);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float softness : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv * vec2(1.15, 0.85)) * 2.0;
	float edge = smoothstep(1.0 - softness, 1.0, dist);
	COLOR = vec4(vignette_color.rgb, edge * vignette_color.a * intensity);
}
