shader_type canvas_item;
// The sea and islands of the maps. `land` says which squares are land; this rounds them into coasts
// with cliffs, beaches and surf.

uniform sampler2D land : filter_linear, repeat_disable;
uniform sampler2D tops : source_color, filter_linear, repeat_disable;
uniform sampler2D rims : source_color, filter_linear, repeat_disable;
uniform sampler2D cliffs : source_color, filter_linear, repeat_disable;
uniform vec2 grid = vec2(26.0, 13.0);
uniform vec2 origin = vec2(0.0);
uniform vec2 size = vec2(640.0, 360.0);
uniform float tile = 24.0;
uniform vec3 deep : source_color = vec3(0.05, 0.08, 0.22);
uniform vec3 shallow : source_color = vec3(0.12, 0.35, 0.55);
uniform vec3 foam : source_color = vec3(0.75, 0.92, 1.0);
uniform float beat = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

float height(vec2 at) {
	return texture(land, at / grid).r + (noise(at * 1.6) - 0.5) * 0.34 + (noise(at * 5.0 + 9.0) - 0.5) * 0.16;
}

void fragment() {
	vec2 px = floor(UV * size) + 0.5;
	vec2 at = (px - origin) / tile;
	float h = height(at);
	vec2 spot = at / grid;
	float shade = noise(at * 0.35 + vec2(TIME * 0.05, TIME * 0.02));
	vec3 color;
	if (h > 0.5) {
		vec3 top = texture(tops, spot).rgb;
		vec3 rim = texture(rims, spot).rgb;
		float patches = noise(at * 1.3 + 40.0) * 0.65 + noise(at * 4.0) * 0.35;
		color = mix(top * 0.90, top, step(0.42, patches));
		color = mix(color, mix(top, rim, 0.22), step(0.62, patches));
		float tuft = hash(floor(px / 2.0));
		color = mix(color, rim, step(0.972, tuft) * 0.7);
		color = mix(color, top * 0.78, step(tuft, 0.018));
		// Lit along the far shore, darker toward the near cliff.
		color = mix(color, rim, step(height(at - vec2(0.0, 0.13)), 0.5) + 0.55 * step(h, 0.545));
		color *= 1.08 - 0.25 * smoothstep(0.35, 0.75, shade);
	} else {
		float above = 0.0;
		for (int i = 1; i <= 7; i++) {
			if (above == 0.0 && height(at - vec2(0.0, float(i) * 2.0 / tile)) > 0.5) {
				above = float(i);
			}
		}
		// How close the shore is, seen from the water. The cliffs push it down a little.
		float near = max(h, height(at - vec2(0.0, 0.55)));
		float glint = noise(at * vec2(1.6, 4.2) + vec2(TIME * 0.35, TIME * 0.12)) * noise(at * vec2(2.7, 6.0) - vec2(TIME * 0.28, 0.0));
		color = mix(deep, shallow, smoothstep(-0.10, 0.46, near) * 0.85);
		color += shallow * (0.10 * step(0.40, glint) + 0.22 * step(0.55, glint));
		color *= 0.85 + 0.3 * shade;
		float surf = 0.40 + 0.035 * sin(TIME * 1.4 + at.x * 1.7) + (noise(at * 6.0) - 0.5) * 0.06;
		color = mix(color, foam, (step(surf, near) * step(near, surf + 0.055)) * (0.30 + 0.70 * beat));
		float second = 0.20 + 0.03 * sin(TIME * 1.1 + at.x * 2.3 + 1.0) + (noise(at * 5.0 + 3.0) - 0.5) * 0.08;
		color = mix(color, foam, step(second, near) * step(near, second + 0.03) * (0.06 + 0.60 * beat));
		if (above > 0.0) {
			vec3 cliff = texture(cliffs, spot).rgb;
			float strata = step(0.5, noise(vec2(at.x * 9.0, above * 0.9)));
			color = mix(cliff * 0.75, cliff * 1.25, strata) * (1.25 - above * 0.09);
			color = mix(color, foam, step(6.5, above) * 0.55);
		}
	}
	vec2 edge = UV - 0.5;
	color *= 1.0 - dot(edge, edge) * 0.75;
	COLOR = vec4(color, 1.0);
}
