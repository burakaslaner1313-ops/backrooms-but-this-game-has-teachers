shader_type spatial;
// Duvar / zemin / tavan: dünya konumundan kaplanan gerçek dokular (UV ve tanjant gerekmez)
uniform sampler2D doku : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D doku_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float olcek = 2.0;              // bir döşemenin metre boyu
uniform vec3 renk : source_color = vec3(1.0);
uniform vec3 alt_renk : source_color = vec3(1.0);
uniform float alt_h = 0.0;              // >0: duvarın altı farklı renk (okul/hastane boyası)
uniform float kir = 0.6;
uniform float islak = 0.0;              // zeminde su birikintisi oranı
uniform float n_guc = 1.0;
uniform float kat_h = 3.3;
uniform float duvar_h = 3.0;
uniform int quality = 2;
varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.3) * 0.28 + vnoise(p * 4.3 + 1.7) * 0.17;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 n = normalize(wnorm);
	vec2 uv; vec3 t; vec3 b;
	bool duvar = abs(n.y) < 0.5;
	if (!duvar) { uv = wpos.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, -1.0); }
	else if (abs(n.x) > abs(n.z)) { uv = vec2(wpos.z, -wpos.y); t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	else { uv = vec2(wpos.x, -wpos.y); t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
	vec4 d = texture(doku, uv / olcek);
	vec3 c = d.rgb;
	float r = d.a;
	float h = mod(wpos.y + 0.002, kat_h);
	if (alt_h > 0.0 && duvar) {
		float s = smoothstep(-0.006, 0.006, h - alt_h);
		c *= mix(alt_renk, renk, s);
		c *= 1.0 - 0.55 * smoothstep(0.03, 0.02, abs(h - alt_h - 0.03));
		r = mix(r * 0.55, r, s);
	} else { c *= renk; }
	// tekrarı kıran büyük leke değişimi
	float buyuk = fbm(uv * 0.23 + n.xz * 3.1);
	c *= mix(0.72, 1.16, buyuk);
	float yer = 0.0;
	if (quality >= 1 && duvar) {
		// dip ve tavan kiri, aşağı süzülen akıntı
		float g = fbm(uv * vec2(1.7, 0.9));
		float dip = exp(-h * 4.5) * (0.5 + g) + exp(-max(duvar_h - h, 0.0) * 5.0) * 0.55 * g;
		float ak = smoothstep(0.62, 0.85, vnoise(vec2(uv.x * 5.0, uv.y * 0.35))) * smoothstep(0.4, 0.75, buyuk);
		c *= 1.0 - clamp(dip * 0.75 + ak * 0.4, 0.0, 0.85) * kir;
	} else if (n.y > 0.5 && islak > 0.0) {
		yer = smoothstep(1.0 - islak, 1.0 - islak + 0.09, fbm(wpos.xz * 0.42 + 3.7) * 1.25);
		c *= mix(1.0, 0.42, yer);
		r = mix(r, 0.035, yer);
	}
	vec3 nt = texture(doku_n, uv / olcek).xyz * 2.0 - 1.0;
	nt.xy *= n_guc * (1.0 - yer * 0.93);
	vec3 wn = normalize(t * nt.x + b * nt.y + n * max(nt.z, 0.15));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.03, 1.0);
	SPECULAR = mix(0.42, 0.7, yer);
}
