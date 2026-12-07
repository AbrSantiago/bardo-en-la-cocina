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

uniform vec4 outline_color : source_color = vec4(0.16, 0.10, 0.08, 0.55);
// Diferencia relativa de profundidad a partir de la cual hay borde.
uniform float depth_threshold = 0.06;
// 1 - dot(normal, normal vecina) a partir del cual hay borde (0.5 ~ 60 grados).
uniform float normal_threshold = 0.65;
// Grosor en píxeles enteros (1 = línea fina). Desde 4K se duplica solo.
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

	// Píxeles enteros: con desplazamientos fraccionarios la línea sale borrosa.
	float width = floor(base_width * max(1.0, VIEWPORT_SIZE.y / 1800.0));
	vec2 px = width / VIEWPORT_SIZE;

	// Silueta: vecino MÁS lejos en cualquiera de las 4 direcciones (la línea queda
	// solo del lado del objeto cercano, 1 px).
	vec2 offsets[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	float depth_edge = 0.0;
	for (int i = 0; i < 4; i++) {
		float neighbor_depth = linear_depth(uv + offsets[i], INV_PROJECTION_MATRIX);
		depth_edge = max(depth_edge, (neighbor_depth - center_depth) / center_depth);
	}

	// Aristas internas: solo vecinos de la derecha y de abajo, para que el cambio de
	// normal no se marque de los dos lados (si no, la línea sale el doble de gruesa).
	float normal_edge = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 sample_uv = uv + (i == 0 ? vec2(px.x, 0.0) : vec2(0.0, px.y));
		if (linear_depth(sample_uv, INV_PROJECTION_MATRIX) < far_cutoff) {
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
