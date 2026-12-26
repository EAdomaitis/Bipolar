shader_type canvas_item;
// The cracks on Kelvin. Red in the picture says when each part opens, spreading from where he was struck.
// Green is the bright middle. tools/build_breaks.py makes the pictures.

uniform float open = 1.0;
// 0 to 1 as frost, heat or flow closes them, from his boots up.
uniform float mend = 0.0;
// How brightly they shine right now.
uniform float glow = 0.0;
uniform vec4 core : source_color = vec4(1.0);
uniform vec4 rim : source_color = vec4(0.3, 0.05, 0.6, 1.0);
uniform vec4 fill : source_color = vec4(1.0);

void fragment() {
	vec4 mark = texture(TEXTURE, UV);
	float ahead = open * 1.15 - mark.r;
	float up = 1.0 - (UV.y / TEXTURE_PIXEL_SIZE.y) / 112.0;
	float line = mend * 1.25 - up;
	vec3 color = mix(rim.rgb, core.rgb, mark.g);
	color = mix(color, vec3(1.0), clamp(glow, 0.0, 1.0) * 0.6);
	// The tip of a spreading crack is white hot, and so is the edge of the light that closes it.
	color = mix(color, vec3(1.0), smoothstep(0.16, 0.0, ahead) * step(open, 0.999));
	color = mix(color, fill.rgb * 1.6, smoothstep(-0.10, 0.0, line));
	COLOR = vec4(color, mark.a * step(0.0, ahead) * (1.0 - smoothstep(0.10, 0.22, line)));
}
