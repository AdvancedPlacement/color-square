shader_type canvas_item;

uniform vec3 purple : source_color = vec3(0.09, 0.02, 0.15);
uniform vec3 dark_blue : source_color = vec3(0.01, 0.03, 0.15);
uniform float shift_speed : hint_range(0.0, 2.0) = 0.25;
uniform float star_amount : hint_range(0.0, 1.0) = 0.3;
uniform float twinkle_speed : hint_range(0.0, 5.0) = 1.5;
uniform float pixel_size : hint_range(1.0, 6.0, 1.0) = 3.0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 pixel = floor(FRAGCOORD.xy / pixel_size);
	vec3 color = mix(purple, dark_blue, 0.5 + 0.5 * sin(TIME * shift_speed));

	vec2 block = floor(pixel / 16.0);
	vec2 star = floor(vec2(hash(block + 1.7), hash(block + 8.3)) * 16.0);
	if (pixel - block * 16.0 == star && hash(block) < star_amount) {
		float twinkle = 0.5 + 0.5 * sin(TIME * twinkle_speed + hash(block + 4.1) * TAU);
		color += vec3(0.2 + 0.6 * twinkle);
	}

	COLOR = vec4(color, 1.0);
}
