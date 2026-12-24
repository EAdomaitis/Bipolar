shader_type canvas_item;
// The last touch on the whole picture: bright things bleed light, colors deepen and the corners darken.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float bloom = 0.55;
uniform float threshold = 0.42;
// How hot and how cold the room is, from 0 to 1.
uniform float heat = 0.0;
uniform float cold = 0.0;
uniform vec4 shadow : source_color = vec4(0.1, 0.05, 0.2, 1.0);

vec3 bright(vec2 at, float blur) {
	vec3 color = textureLod(screen, at, blur).rgb;
	float light = max(color.r, max(color.g, color.b));
	return color * smoothstep(threshold, 1.0, light);
}

vec2 spot(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

// Ice crystals: thin lines where the cells of a loose grid meet.
float crystals(vec2 at) {
	vec2 cell = floor(at);
	float near = 9.0;
	float next = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 other = cell + vec2(float(x), float(y));
			float far = length(other + spot(other) - at);
			next = far < near ? near : min(next, far);
			near = min(near, far);
		}
	}
	return 1.0 - smoothstep(0.0, 0.10, next - near);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	if (heat > 0.0) {
		// Hot air wobbles as it rises, most near the ground.
		float wave = sin(uv.y * 70.0 + TIME * 5.0 + sin(uv.x * 11.0 + TIME) * 1.6) + 0.6 * sin(uv.y * 131.0 + TIME * 7.7 + uv.x * 17.0);
		uv.x += wave * 0.00125 * heat * smoothstep(0.05, 0.75, uv.y);
	}
	vec3 color = textureLod(screen, uv, 0.0).rgb;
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
	if (heat > 0.0) {
		color = mix(color, color * vec3(1.16, 0.98, 0.84) + vec3(0.035, 0.008, 0.0), heat * 0.6);
		color += vec3(0.30, 0.08, 0.0) * heat * pow(uv.y, 5.0) * (0.8 + 0.2 * sin(TIME * 1.7));
	}
	if (cold > 0.0) {
		color = mix(color, color * vec3(0.86, 1.0, 1.13) + vec3(0.02, 0.04, 0.06), cold * 0.65);
		// Frost creeps in from the edges of the picture, and a slow sheen slides over it.
		vec2 square = vec2(uv.x * aspect, uv.y);
		vec2 side = min(uv, 1.0 - uv) * vec2(aspect, 1.0);
		float edge = min(side.x, side.y) + 0.03 * sin(square.x * 9.0) * sin(square.y * 11.0 + 1.0);
		float frost = smoothstep(0.17, 0.0, edge) * cold;
		float lines = crystals(square * 13.0) * 0.55 + crystals(square * 29.0 + 4.0) * 0.45;
		float sheen = smoothstep(0.90, 1.0, sin(square.x * 2.2 + square.y * 1.5 - TIME * 0.7));
		color = mix(color, vec3(0.80, 0.94, 1.0), frost * (0.14 + 0.42 * lines + 0.25 * sheen));
		color += vec3(0.05, 0.08, 0.10) * sheen * cold * 0.5;
	}
	float corner = smoothstep(0.45, 1.05, length((SCREEN_UV - 0.5) * vec2(1.25, 1.1)) * 1.25);
	color = mix(color, color * shadow.rgb * 1.6, corner * 0.45);
	COLOR = vec4(color, 1.0);
}
