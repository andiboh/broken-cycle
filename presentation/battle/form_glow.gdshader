// The look of a dragon form: the same sprite, tinted with the colour of the
// element and drawn with a glowing outline that slowly pulses.
//
// How the outline works: for every transparent pixel next to a visible one,
// we paint the glow colour. So the outline is exactly one texel wide and
// follows the shape of the character, in any pose.
shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.72, 1.0, 0.86, 1.0);
// 0 = normal sprite, 1 = full form look. The battle scene animates it.
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// How much of the element colour is mixed into the sprite itself.
uniform float tint : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float around = texture(TEXTURE, UV + vec2(px.x, 0.0)).a
		+ texture(TEXTURE, UV - vec2(px.x, 0.0)).a
		+ texture(TEXTURE, UV + vec2(0.0, px.y)).a
		+ texture(TEXTURE, UV - vec2(0.0, px.y)).a;
	// A slow pulse between 70% and 100%, so the form feels alive.
	float pulse = 0.85 + 0.15 * sin(TIME * 4.0);
	if (base.a < 0.1 && around > 0.0) {
		COLOR = vec4(glow_color.rgb, strength * pulse);
	} else {
		vec3 tinted = mix(base.rgb, base.rgb * 0.6 + glow_color.rgb * 0.6, tint * strength);
		COLOR = vec4(tinted, base.a) * COLOR;
	}
}
