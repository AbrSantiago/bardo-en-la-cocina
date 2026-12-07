// Contorno estilo dibujo animado, por post-proceso.
// Se dibuja en un quad que cubre la pantalla (OutlineOverlay) y busca bordes
// comparando cada píxel con sus vecinos:
//   - salto de profundidad -> silueta de un objeto sobre otro (o sobre el fondo)
//   - cambio fuerte de normal -> aristas marcadas dentro del mismo objeto
// Lo transparente (fuego, partículas, carteles) no escribe profundidad: no lleva contorno.
// Requiere el renderer Forward+ (por hint_normal_roughness_texture).
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest, repeat_disable;

uniform vec4 outline_color : source_color = vec4(0.11, 0.07, 0.06, 0.85);
// Diferencia relativa de profundidad a partir de la cual hay borde.
uniform float depth_threshold = 0.035;
// 1 - dot(normal, normal vecina) a partir del cual hay borde (0.5 ~ 60 grados).
uniform float normal_threshold = 0.5;
// Grosor en píxeles a 720p; escala con la resolución.
uniform float base_width = 1.0;
// Más allá de esta distancia es fondo (no se dibuja contorno sobre el fondo).
uniform float far_cutoff = 500.0;

void vertex() {
	// El quad (2x2) cubre toda la pantalla, pegado al plano cercano.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_tex, uv).r;
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

vec3 view_normal(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float center_depth = linear_depth(uv, INV_PROJECTION_MATRIX);
	if (center_depth > far_cutoff) {
		discard;
	}
	vec3 center_normal = view_normal(uv);

	float width = base_width * max(1.0, VIEWPORT_SIZE.y / 720.0);
	vec2 px = width / VIEWPORT_SIZE;
	vec2 offsets[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));

	float depth_edge = 0.0;
	float normal_edge = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 sample_uv = uv + offsets[i];
		float neighbor_depth = linear_depth(sample_uv, INV_PROJECTION_MATRIX);
		// Solo cuenta si el vecino está MÁS lejos: la línea queda del lado del objeto cercano.
		depth_edge = max(depth_edge, (neighbor_depth - center_depth) / center_depth);
		if (neighbor_depth < far_cutoff) {
			normal_edge = max(normal_edge, 1.0 - dot(center_normal, view_normal(sample_uv)));
		}
	}

	float edge = max(step(depth_threshold, depth_edge), step(normal_threshold, normal_edge));
	if (edge <= 0.0) {
		discard;
	}
	ALBEDO = outline_color.rgb;
	ALPHA = outline_color.a;
}
