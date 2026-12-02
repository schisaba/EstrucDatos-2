// Pixela la imagen y apaga sus colores (estética de la noche).
shader_type canvas_item;

uniform float bloques = 56.0;      // Cuántos "píxeles grandes" a lo ancho
uniform float niveles = 7.0;       // Niveles de color (posterizado)
uniform float apagado = 0.35;      // 0 = colores originales, 1 = gris
uniform vec4 tinte : source_color = vec4(0.93, 0.95, 0.85, 1.0);

void fragment() {
	vec2 uv = (floor(UV * bloques) + 0.5) / bloques;
	vec4 c = texture(TEXTURE, uv);
	c.rgb = floor(c.rgb * niveles + 0.5) / niveles;
	float gris = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(c.rgb, vec3(gris), apagado) * tinte.rgb;
	COLOR = c * COLOR;
}
