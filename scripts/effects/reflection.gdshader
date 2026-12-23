shader_type canvas_item;
// Mirrors what is above a surface into it. UV.y is how far below the surface a point is, in game pixels.
// The drawing color carries the settings: red is strength, green is ripple, blue is depth / 100.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
/** Screen pixels for each game pixel. */
uniform float zoom = 2.0;
uniform vec4 sheen : source_color = vec4(1.0);

varying vec3 look;
varying vec2 place;

void vertex() {
	look = COLOR.rgb;
	place = VERTEX;
}

void fragment() {
	float depth = look.b * 100.0;
	float down = floor(UV.y * 2.0) * 0.5 + 0.25;
	float part = clamp(down / depth, 0.0, 1.0);
	// Rows slide sideways, more the deeper they are.
	float wave = sin(down * 1.1 - TIME * 2.6) + sin(down * 0.43 + TIME * 1.7 + place.x * 0.02);
	vec2 from = SCREEN_UV;
	from.y -= down * 2.0 * zoom * SCREEN_PIXEL_SIZE.y;
	from.x += round(wave * look.g * (0.4 + part * 2.0) * 2.0) * 0.5 * zoom * SCREEN_PIXEL_SIZE.x;
	vec3 mirrored = texture(screen, from).rgb;
	float light = dot(mirrored, vec3(0.3, 0.6, 0.1));
	// The very edge stays clear, so the place to stand is always sharp.
	float fade = step(2.0, UV.y) * pow(1.0 - part, 1.5) * smoothstep(0.0, 0.05, from.y);
	// A slow glint travels along the surface.
	float glint = pow(max(sin((place.x + down * 0.8) * 0.018 - TIME * 0.5), 0.0), 24.0) * (1.0 - part);
	// Bright things show more than dark ones, as on polished stone.
	COLOR = vec4(mirrored * 1.1 + sheen.rgb * glint * 0.35, clamp(look.r * fade * (0.55 + light * 1.1) + glint * 0.10 * step(2.0, UV.y), 0.0, 1.0));
}
