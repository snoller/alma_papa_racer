shader_type canvas_item;
// Zeigt ein Muster in den gewählten drei Farben (für die Karten)
uniform vec4 f1 : source_color = vec4(1.0);
uniform vec4 f2 : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 f3 : source_color = vec4(1.0, 0.0, 0.0, 1.0);
void fragment() {
	vec3 k = texture(TEXTURE, UV).rgb;
	COLOR = vec4(f1.rgb * k.r + f2.rgb * k.g + f3.rgb * k.b, 1.0);
}
