shader_type canvas_item;
render_mode blend_add;
// Light shafts from the sky's light, and mist that drifts low between the scenery and the level.

uniform vec2 light = vec2(0.3, 0.3);
uniform vec4 ray_color : source_color = vec4(1.0);
uniform vec4 mist_color : source_color = vec4(1.0);
uniform float rays = 0.22;
uniform float mist = 0.20;
uniform float scroll = 0.0;
uniform vec2 size = vec2(640.0, 360.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec2 at = floor(UV * size) + 0.5;
	vec2 out_from = at - light * size;
	float far = length(out_from);
	float angle = atan(out_from.y, out_from.x);
	float beam = noise(vec2(angle * 7.0 + 20.0, TIME * 0.10)) * noise(vec2(angle * 17.0 + 60.0, 5.0 - TIME * 0.16));
	beam = smoothstep(0.22, 0.75, beam) * smoothstep(20.0, 90.0, far) * exp(-far / 300.0);
	vec2 drift = vec2(at.x + scroll, at.y * 2.6) * 0.012;
	float cloud = noise(drift + vec2(TIME * 0.10, 0.0)) * 0.6 + noise(drift * 2.3 - vec2(TIME * 0.14, 3.0)) * 0.4;
	cloud = smoothstep(0.35, 0.85, cloud) * smoothstep(0.30, 0.78, UV.y);
	COLOR = vec4(ray_color.rgb * beam * rays + mist_color.rgb * cloud * mist, 1.0);
}
