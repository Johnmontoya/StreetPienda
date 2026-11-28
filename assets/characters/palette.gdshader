shader_type canvas_item;

uniform vec4 original_accent : source_color;
uniform vec4 new_accent : source_color;
uniform bool silhouette = false;

void fragment() {
	vec4 pixel = COLOR;
	float shade = max(max(pixel.r, pixel.g), pixel.b);
	float accent_match = 1.0 - smoothstep(0.18, 0.3, distance(pixel.rgb, original_accent.rgb));
	float white_mix = clamp((shade - max(max(original_accent.r, original_accent.g), original_accent.b)) * 2.0, 0.0, 0.5);
	vec3 palette = mix(new_accent.rgb, vec3(1.0), white_mix);
	vec3 outfit = mix(pixel.rgb, palette, accent_match);
	COLOR = vec4(silhouette ? vec3(0.22, 0.20, 0.29) : outfit, pixel.a);
}
