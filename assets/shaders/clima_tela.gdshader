shader_type canvas_item;

// Efeito de clima por cima da tela (eventos do andar).
// modo: 1 nevasca, 2 chuva, 3 névoa, 4 brasas, 5 aurora, 6 maré de almas, 7 tremor
uniform int modo = 0;
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;
uniform vec2 proporcao = vec2(1.7778, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * ruido(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// 0 no centro, 1 nas bordas
float borda(vec2 uv) {
	vec2 c = (uv - 0.5) * vec2(proporcao.x / proporcao.y, 1.0);
	return smoothstep(0.35, 1.05, length(c));
}

vec4 nevasca(vec2 uv) {
	vec2 p = uv * proporcao * 6.0;
	float cristais = fbm(p * 1.6 + vec2(0.0, TIME * 0.02));
	float veios = abs(fract(fbm(p * 0.8) * 6.0) - 0.5) * 2.0;
	float b = borda(uv);
	float gelo = smoothstep(0.55, 0.95, b * 0.9 + cristais * 0.35 - (1.0 - intensidade) * 0.6);
	vec3 cor = mix(vec3(0.62, 0.82, 1.0), vec3(0.96, 0.99, 1.0), veios * cristais);
	// flocos grandes passando rente à câmera
	vec2 q = uv * proporcao * 9.0 + vec2(-TIME * 2.2, TIME * 0.9);
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float floco = smoothstep(0.09, 0.0, length(f + (vec2(hash(id), hash(id + 3.1)) - 0.5) * 0.6)) * step(0.7, hash(id + 9.0));
	float a = gelo * 0.7 + floco * 0.6 * intensidade + 0.05 * intensidade;
	return vec4(mix(vec3(0.75, 0.88, 1.0), cor, gelo), clamp(a, 0.0, 0.92) * intensidade);
}

vec4 chuva(vec2 uv) {
	vec3 cor = vec3(0.55, 0.68, 0.8);
	float a = 0.0;
	// riscos caindo em três camadas
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 q = uv * vec2(proporcao.x * (40.0 + fi * 25.0), 2.0 + fi);
		q.y += TIME * (3.5 + fi * 1.3);
		q.x += q.y * 0.08;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float h = hash(id + fi * 17.0);
		float risco = step(0.86, h) * smoothstep(0.5, 0.0, abs(f.x - 0.5)) * smoothstep(0.0, 0.3, f.y) * smoothstep(1.0, 0.7, f.y);
		a += risco * (0.22 - fi * 0.05);
	}
	// gotas paradas na "lente", que escorrem às vezes
	vec2 g = uv * proporcao * 7.0;
	vec2 gid = floor(g);
	float hg = hash(gid);
	float desce = fract(TIME * 0.08 * hg + hg) * step(0.6, hg);
	vec2 gf = fract(g) - vec2(0.5, 0.35 + desce * 0.35);
	float gota = smoothstep(0.12, 0.06, length(gf * vec2(1.0, 0.75))) * step(0.55, hash(gid + 4.2));
	a += gota * 0.22;
	cor = mix(cor, vec3(0.85, 0.93, 1.0), gota);
	a += borda(uv) * 0.25;
	return vec4(cor, clamp(a, 0.0, 0.8) * intensidade);
}

vec4 nevoa(vec2 uv) {
	float n = fbm(uv * proporcao * 2.5 + vec2(TIME * 0.05, TIME * 0.015));
	float b = borda(uv);
	float a = clamp(0.2 + b * 0.7 + (n - 0.5) * 0.5, 0.0, 0.85);
	return vec4(vec3(0.62, 0.66, 0.7), a * intensidade);
}

vec4 brasas(vec2 uv) {
	vec3 cor = vec3(1.0, 0.42, 0.08);
	float b = borda(uv);
	float pisca = 0.85 + 0.15 * sin(TIME * 7.0) * ruido(vec2(TIME * 3.0, 0.0));
	float a = b * 0.45 * pisca;
	vec2 q = uv * proporcao * 14.0 + vec2(sin(TIME * 0.7) * 0.6, TIME * 1.6);
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float centelha = smoothstep(0.06, 0.0, length(f + (vec2(hash(id), hash(id + 1.7)) - 0.5) * 0.7)) * step(0.88, hash(id + 5.0));
	a += centelha * 1.2;
	return vec4(mix(cor, vec3(1.0, 0.85, 0.4), centelha), clamp(a, 0.0, 0.9) * intensidade);
}

vec4 aurora(vec2 uv) {
	float topo = smoothstep(0.65, 0.0, uv.y);
	float onda = sin(uv.x * 7.0 + TIME * 0.6 + fbm(uv * 3.0 + TIME * 0.1) * 4.0) * 0.5 + 0.5;
	vec3 cor = mix(vec3(0.2, 1.0, 0.6), vec3(0.75, 0.35, 1.0), onda);
	float faixas = fbm(vec2(uv.x * 5.0 + TIME * 0.08, uv.y * 1.5));
	return vec4(cor, topo * faixas * 0.55 * intensidade);
}

vec4 almas(vec2 uv) {
	float b = borda(uv);
	vec2 q = uv * proporcao * 8.0 + vec2(0.0, -TIME * 0.6);
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float fagulha = smoothstep(0.1, 0.0, length(f + (vec2(hash(id), hash(id + 2.3)) - 0.5) * 0.6)) * step(0.82, hash(id + 6.0));
	fagulha *= 0.6 + 0.4 * sin(TIME * 4.0 + hash(id) * 6.28);
	vec3 cor = mix(vec3(0.55, 0.3, 1.0), vec3(0.85, 0.75, 1.0), fagulha);
	return vec4(cor, clamp(b * 0.4 + fagulha, 0.0, 0.85) * intensidade);
}

vec4 tremor(vec2 uv) {
	float n = fbm(uv * proporcao * 3.0 + vec2(0.0, TIME * 0.4));
	return vec4(vec3(0.45, 0.38, 0.3), (borda(uv) * 0.45 + n * 0.12) * intensidade);
}

vec4 eclipse(vec2 uv) {
	// coroa escura com um anel fino de luz nos cantos
	float b = borda(uv);
	float anel = smoothstep(0.02, 0.0, abs(b - 0.55)) * 0.5;
	vec3 cor = mix(vec3(0.02, 0.01, 0.03), vec3(1.0, 0.75, 0.4), anel);
	return vec4(cor, clamp(b * 0.85 + anel, 0.0, 0.92) * intensidade);
}

vec4 magnetica(vec2 uv) {
	float b = borda(uv);
	float t = floor(TIME * 9.0);
	vec2 q = uv * proporcao * 3.0;
	float raio = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float y = hash(vec2(t, fi)) * proporcao.x * 3.0;
		float linha = abs(q.x - y - (fbm(vec2(q.y * 3.0, t + fi)) - 0.5) * 1.2);
		raio += smoothstep(0.035, 0.0, linha) * step(0.5, hash(vec2(t, fi + 7.0)));
	}
	vec3 cor = mix(vec3(0.35, 0.3, 1.0), vec3(0.85, 0.9, 1.0), raio);
	return vec4(cor, clamp(b * 0.35 + raio * b, 0.0, 0.85) * intensidade);
}

vec4 cinzas(vec2 uv) {
	float b = borda(uv);
	vec2 q = uv * proporcao * 12.0 + vec2(sin(TIME * 0.3) * 0.8, -TIME * 0.7);
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	float floco = smoothstep(0.07, 0.0, length(f + (vec2(hash(id), hash(id + 1.3)) - 0.5) * 0.7)) * step(0.8, hash(id + 2.0));
	vec3 cor = mix(vec3(0.3, 0.28, 0.27), vec3(0.75, 0.72, 0.7), floco);
	return vec4(cor, clamp(b * 0.55 + floco * 0.8, 0.0, 0.85) * intensidade);
}

vec4 lua_sangue(vec2 uv) {
	float b = borda(uv);
	float pulsa = 0.85 + 0.15 * sin(TIME * 1.7);
	float n = fbm(uv * proporcao * 2.0 + vec2(TIME * 0.03, 0.0));
	return vec4(vec3(0.55, 0.02, 0.04), clamp(b * 0.6 * pulsa + n * 0.1, 0.0, 0.8) * intensidade);
}

void fragment() {
	vec2 uv = UV;
	vec4 c = vec4(0.0);
	if (modo == 1) c = nevasca(uv);
	else if (modo == 2) c = chuva(uv);
	else if (modo == 3) c = nevoa(uv);
	else if (modo == 4) c = brasas(uv);
	else if (modo == 5) c = aurora(uv);
	else if (modo == 6) c = almas(uv);
	else if (modo == 7) c = tremor(uv);
	else if (modo == 8) c = eclipse(uv);
	else if (modo == 9) c = magnetica(uv);
	else if (modo == 10) c = cinzas(uv);
	else if (modo == 11) c = lua_sangue(uv);
	// só nos cantinhos: o meio da tela fica sempre limpo para jogar
	float d = length((uv - 0.5) * 2.0);
	c.a *= smoothstep(0.8, 1.38, d);
	COLOR = c;
}
