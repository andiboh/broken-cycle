// The picture already on the screen, redrawn in blocks that grow with
// `progress` while it zooms in and darkens. See battle_transition.gd.
shader_type canvas_item;

uniform sampler2D screen_picture : hint_screen_texture, repeat_disable, filter_nearest;
// 0 = the map as it is, 1 = black.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// How much white covers the picture.
uniform float flash : hint_range(0.0, 1.0) = 0.0;

const float BIGGEST_BLOCK = 40.0;

void fragment() {
	vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
	float block = floor(mix(1.0, BIGGEST_BLOCK, progress));
	vec2 pixel = (floor(SCREEN_UV * screen_size / block) + 0.5) * block;
	vec2 uv = pixel / screen_size;
	// Zoom towards the middle, where the player usually is.
	uv = mix(uv, vec2(0.5), progress * 0.35);
	vec3 picture = texture(screen_picture, uv).rgb;
	picture = mix(picture, vec3(1.0), flash);
	// It stays bright while it breaks up, then goes dark at the end.
	picture *= 1.0 - smoothstep(0.45, 1.0, progress);
	COLOR = vec4(picture, 1.0);
}
