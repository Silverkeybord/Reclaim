shader_type spatial;
render_mode unshaded;

uniform vec4 outline_color : source_color = vec4(0.0, 1.0, 0.0, 1.0);
uniform float glow_intensity : hint_range(1.0, 20.0) = 5.0;


void fragment() {
	// Multiply the color by the intensity to pass the HDR threshold for the WorldEnvironment Glow
	ALBEDO = outline_color.rgb * glow_intensity;
	ALPHA = outline_color.a;
}
