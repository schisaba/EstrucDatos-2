// Difumina los bordes laterales y superior del retrato para que el personaje
// se funda con el fondo de la escena de diálogo (sin un cuadro duro).
shader_type canvas_item;

uniform float borde = 0.14;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lados = smoothstep(0.0, borde, UV.x) * smoothstep(0.0, borde, 1.0 - UV.x);
	float arriba = smoothstep(0.0, borde, UV.y);
	c.a *= lados * arriba;
	COLOR = c * COLOR;
}
