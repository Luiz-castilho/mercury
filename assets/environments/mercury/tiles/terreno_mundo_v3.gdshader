shader_type canvas_item;
// Terreno v3: contorno vem do atlas; a rocha e a borda clara do topo são lidas
// em coordenadas do MUNDO, então continuam de um tile para o outro sem emenda.
// Use no TileMapLayer com Texture Filter = Nearest.

uniform sampler2D mask_atlas : filter_nearest; // R = rocha, G = faixa do topo, B = sombra / posição na faixa
uniform sampler2D rock_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D lip_tex : repeat_enable, filter_linear;
uniform vec2 rock_size = vec2(242.0, 144.0); // px de mundo por repetição da rocha
uniform float lip_period = 784.0;           // px de mundo por repetição da borda

varying vec2 world_pos;
varying vec4 modulate_color;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	modulate_color = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 m = texture(mask_atlas, UV);
	float shade = m.g > 0.5 ? 1.0 : m.b;
	vec3 rock = texture(rock_tex, world_pos / rock_size).rgb * shade;
	vec3 col = mix(base.rgb, rock, m.r);
	vec4 lip = texture(lip_tex, vec2(world_pos.x / lip_period, clamp(m.b, 0.02, 0.98)));
	col = mix(col, lip.rgb, lip.a * m.g);
	COLOR = vec4(col, base.a) * modulate_color;
}
