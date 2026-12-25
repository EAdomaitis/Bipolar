shader_type canvas_item;
render_mode blend_premul_alpha;
// Red in the vertex color carries age, from 0 to 1. The picture is fuel: as a lick ages,
// thin parts burn out first and the rest cools from white through yellow and orange to deep red.

uniform vec3 ember = vec3(0.55, 0.06, 0.04);
uniform vec3 low = vec3(1.0, 0.36, 0.06);
uniform vec3 high = vec3(1.0, 0.80, 0.28);
uniform vec3 core = vec3(1.0, 0.97, 0.82);

varying float age;

void vertex() {
	age = COLOR.r;
}

void fragment() {
	float fuel = texture(TEXTURE, UV).a;
	float heat = fuel * (1.45 - age * 0.35) - age * 0.72;
	float cover = smoothstep(0.03, 0.42, heat);
	float warm = clamp(heat * 1.15 - age * 0.25, 0.0, 1.0);
	vec3 color = mix(ember, low, smoothstep(0.0, 0.32, warm));
	color = mix(color, high, smoothstep(0.28, 0.62, warm));
	color = mix(color, core, smoothstep(0.62, 0.98, warm));
	COLOR = vec4(color * cover * 0.9, cover * 0.5);
}
