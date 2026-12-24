shader_type canvas_item;
// Fades decorations toward the air behind them, so they read as background and not as things to use.

uniform vec3 air = vec3(0.3, 0.25, 0.45);
uniform float fade : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, air, fade);
}
