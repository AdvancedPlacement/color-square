shader_type canvas_item;

group_uniforms sparkle;
uniform float sparkle_intensity : hint_range(0.0, 2.0) = 1.0;
uniform float sparkle_density : hint_range(0.0, 1.0) = 0.35;
uniform float sparkle_speed : hint_range(0.0, 10.0) = 2.5;

uniform float tile_saturation : hint_range(0.0, 1.0) = 0.8;
uniform float tile_brightness : hint_range(0.0, 1.5) = 0.75;

group_uniforms shine;
uniform float shine_intensity : hint_range(0.0, 1.0) = 0.35;
uniform float shine_speed : hint_range(0.0, 2.0) = 0.35;
uniform float shine_spacing : hint_range(50.0, 500.0) = 160.0;

group_uniforms gloss;
uniform float gloss_intensity : hint_range(0.0, 1.0) = 0.25;
uniform vec2 atlas_tile_size = vec2(32.0, 32.0);

varying vec2 world_pos;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	
	float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(grey), COLOR.rgb, tile_saturation) * tile_brightness;
	vec2 pixel = floor(world_pos);

	// Gloss: highlight in upper left
	vec2 local = mod(floor(UV / TEXTURE_PIXEL_SIZE), atlas_tile_size);
	vec2 offset = (local - vec2(12.0, 12.0)) / vec2(7.0, 4.0);
	float gloss = (1.0 - smoothstep(0.3, 1.0, length(offset))) * gloss_intensity;

	// Shine: diagonal band that sweeps across the whole map
	float phase = fract((pixel.x + pixel.y * 1.5) / shine_spacing - TIME * shine_speed);
	float shine = (1.0 - smoothstep(0.0, 0.12, abs(phase - 0.5))) * shine_intensity;

	// Sparkles: stars
	vec2 block = floor(pixel / 9.0);
	vec2 center = 2.0 + floor(vec2(hash(block + 1.7), hash(block + 8.3)) * 5.0);
	vec2 d = abs(pixel - block * 9.0 - center);
	float twinkle = pow(max(sin(TIME * sparkle_speed + hash(block + 4.1) * TAU), 0.0), 8.0);
	float star = 0.0;
	if (max(d.x, d.y) < 0.5) {
		star = 1.0;
	} else if (min(d.x, d.y) < 0.5 && max(d.x, d.y) < 2.5) {
		star = 0.5 * twinkle;  
	}
	star *= twinkle * step(hash(block), sparkle_density) * sparkle_intensity;

	COLOR.rgb += vec3(gloss + shine + star);
}
