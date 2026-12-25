shader_type canvas_item;
// The glass tube of the temperature bar, and what flows in it. Everything is worked out on whole pixels.
// Violet always turns in the middle. Ice or fire runs out from it to wherever Kelvin's marker is.

// Where the marker is, in pixels from the middle.
uniform float marker = 0.0;
// How close he is to dying, from 0 to 1. The filling boils or freezes white.
uniform float danger = 0.0;
// 1 once he is out: ice or fire takes the whole tube.
uniform float taken = 0.0;
// A bright wave after a change: how far along it is, and how strong.
uniform float wave_at = 0.0;
uniform float wave = 0.0;
uniform float half_long = 87.0;
uniform float half_high = 6.0;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Four flat tones, like the rest of the art.
vec3 tone(float n, vec3 deep, vec3 low, vec3 high, vec3 top) {
	return n < 0.34 ? deep : n < 0.56 ? low : n < 0.74 ? high : top;
}

void fragment() {
	vec2 p = floor(place) + 0.5;
	float side = marker < 0.0 ? -1.0 : 1.0;
	float out_x = p.x * side;
	float reach = max(abs(marker), taken * (half_long + 3.0));
	float ripple = noise(vec2(p.y * 0.4 + 7.0, TIME * 5.0)) * 5.0 - 2.5;

	// Empty glass, faintly tinted by what waits at each end, with dust adrift in it.
	float far = clamp(abs(p.x) / half_long, 0.0, 1.0);
	vec3 tint = p.x < 0.0 ? vec3(0.10, 0.34, 0.62) : vec3(0.62, 0.20, 0.06);
	vec3 color = mix(vec3(0.05, 0.03, 0.12), tint, 0.10 + far * 0.34);
	float dust = noise(vec2(p.x * 0.35 + TIME * (p.x < 0.0 ? 1.6 : -1.6), p.y * 0.9));
	color += tint * step(0.80, dust) * 0.7;

	// Ice or fire, streaming outward.
	// Once he is out it floods back past the middle to the other end.
	float flood = -half_long * smoothstep(0.0, 1.0, taken) + ripple * step(0.01, taken);
	if (out_x > flood && out_x < reach + ripple && reach > 6.0) {
		float speed = side < 0.0 ? 2.2 : 4.6;
		vec2 along = vec2(out_x * 0.085 + 20.0 - TIME * speed * (0.6 + danger), p.y * 0.30);
		float n = noise(along) * 0.62 + noise(along * 2.3 + 11.0) * 0.38;
		if (side > 0.0) {
			n += (p.y / half_high) * 0.16; // Fire is hottest low down, and licks upward.
		} else {
			n = max(n, step(0.86, noise(vec2(out_x * 0.5 + p.y * 0.55 - TIME * 1.5, p.y * 0.55 - out_x * 0.12))) * 0.9); // Slanting crystals.
		}
		n += danger * 0.20 + 0.25 * smoothstep(reach - 12.0, reach, out_x);
		color = side < 0.0
				? tone(n, vec3(0.07, 0.29, 0.78), vec3(0.16, 0.56, 1.0), vec3(0.45, 0.85, 1.0), vec3(0.93, 1.0, 1.0))
				: tone(n, vec3(0.70, 0.10, 0.05), vec3(1.0, 0.33, 0.06), vec3(1.0, 0.68, 0.16), vec3(1.0, 0.97, 0.75));
	}

	// Flow, turning in the middle. It gathers when he is there and thins out as he leaves.
	float pool = mix(26.0, 11.0, clamp(abs(marker) / 40.0, 0.0, 1.0)) * (1.0 - taken);
	float edge = noise(vec2(p.y * 0.35 - TIME * 1.3, TIME * 1.1 + side)) * 9.0 - 4.5;
	if (abs(p.x) < pool + edge) {
		float turn = noise(vec2(p.x * 0.10 + sin(TIME * 1.4 + p.y * 0.5) * 0.8, p.y * 0.32 - TIME * 1.2)) * 0.65
				+ noise(vec2(p.x * 0.22 - TIME * 1.7, p.y * 0.45 + 5.0)) * 0.35;
		turn += 0.14 * (1.0 - abs(p.x) / max(pool, 1.0));
		color = tone(turn, vec3(0.34, 0.09, 0.66), vec3(0.62, 0.24, 0.98), vec3(0.84, 0.52, 1.0), vec3(0.98, 0.90, 1.0));
	}

	// The wave that runs along the tube after a change.
	color += vec3(1.0, 0.96, 0.9) * wave * smoothstep(16.0, 0.0, abs(p.x - wave_at)) * 0.9;

	// Glass: a dark rim, a long shine near the top, shade at the bottom.
	float high = abs(p.y);
	if (high > half_high - 1.0) {
		color = vec3(0.03, 0.02, 0.08);
	} else if (high > half_high - 2.0) {
		color = mix(color * 0.55, p.x < 0.0 ? vec3(0.45, 0.75, 1.0) : vec3(1.0, 0.72, 0.45), p.y < 0.0 ? 0.55 : 0.22);
	} else if (p.y < -half_high + 3.5) {
		color = mix(color, vec3(1.0), step(0.3, fract(p.x / 46.0 + 0.1)) * 0.42);
	}
	COLOR = vec4(min(color, vec3(1.0)), high > half_high ? 0.0 : 0.96);
}
