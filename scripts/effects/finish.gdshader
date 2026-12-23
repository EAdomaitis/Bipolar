shader_type canvas_item;
// The last touch on the whole picture: bright things bleed light, colors deepen and the corners darken.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float bloom = 0.55;
uniform float threshold = 0.42;
uniform vec4 shadow : source_color = vec4(0.1, 0.05, 0.2, 1.0);

vec3 bright(vec2 at, float blur) {
	vec3 color = textureLod(screen, at, blur).rgb;
	float light = max(color.r, max(color.g, color.b));
	return color * smoothstep(threshold, 1.0, light);
}

void fragment() {
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec2 texel = SCREEN_PIXEL_SIZE;
	vec3 glow = vec3(0.0);
	for (int level = 2; level < 6; level++) {
		float blur = float(level);
		vec2 reach = texel * exp2(blur) * 0.75;
		glow += bright(SCREEN_UV + reach * vec2(1.0, 0.4), blur) + bright(SCREEN_UV + reach * vec2(-0.4, 1.0), blur)
				+ bright(SCREEN_UV + reach * vec2(-1.0, -0.4), blur) + bright(SCREEN_UV + reach * vec2(0.4, -1.0), blur);
	}
	glow *= bloom / 16.0;
	color = 1.0 - (1.0 - color) * (1.0 - clamp(glow, 0.0, 1.0));
	// A little more contrast and color.
	color = mix(color, color * color * (3.0 - 2.0 * color), 0.22);
	color = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, 1.10);
	float corner = smoothstep(0.45, 1.05, length((SCREEN_UV - 0.5) * vec2(1.25, 1.1)) * 1.25);
	color = mix(color, color * shadow.rgb * 1.6, corner * 0.45);
	COLOR = vec4(color, 1.0);
}
