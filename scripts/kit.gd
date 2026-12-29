extends RefCounted
## Carga de mallas y texturas propias (carpeta assets, generadas por tools/) y shaders compartidos.
const LAYERS := ["grass", "dirt", "litter", "concrete", "plaster", "bark", "rock", "wood", "clay", "fabric"]
const COMMON := """
global uniform sampler2D fog_map : filter_linear, repeat_disable;
global uniform vec3 g_cam; global uniform vec3 g_f1; global uniform vec3 g_f2; global uniform float g_near; global uniform vec4 g_piv;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }
float seg(vec3 p, vec3 f) { vec3 d = f - g_cam; float t = dot(p - g_cam, d) / dot(d, d); return (t < 0.0 || t > 0.96) ? 99.0 : length(p - g_cam - d * t); }
vec3 war_fog(vec3 c, vec3 wp) { vec2 uv = wp.xz / vec2(42.0, 36.0); if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return c;
	float v = texture(fog_map, uv).r; float g = dot(c, vec3(0.3, 0.6, 0.1)); return mix(mix(vec3(g), c, 0.5) * vec3(0.40, 0.47, 0.54), c, smoothstep(0.0, 1.0, v)); }
// follaje entre la cámara y la zona de juego: trama ordenada, queda un 14 % visible
bool canopy(vec3 wp, vec2 fc) { vec3 d = wp - g_cam; if (g_piv.w <= 0.0 || d.y >= -0.01 || wp.y < g_piv.y + 1.5) return false;
	vec2 hit = g_cam.xz + d.xz * (g_piv.y - g_cam.y) / d.y; float k = mix(0.0, 1.0, smoothstep(g_piv.w * 0.8, g_piv.w * 1.1, distance(hit, g_piv.xz)));
	ivec2 q = ivec2(fc) & ivec2(3); int b = ((q.x ^ q.y) & 1) * 8 + (q.y & 1) * 4 + (((q.x >> 1) ^ (q.y >> 1)) & 1) * 2 + ((q.y >> 1) & 1); return (float(b) + 0.5) / 16.0 > k; }
bool cutaway(vec3 wp, vec2 fc) { float d = min(seg(wp, g_f1), seg(wp, g_f2)); float k = min(smoothstep(1.3, 2.4, d) + 0.05, smoothstep(g_near, g_near + 2.0, distance(wp, g_cam))); return k < 1.0 && hash(vec3(floor(fc), 1.0)) > k; }
"""
const SURF := """shader_type spatial;
//COMMON
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 p1 = vec3(0.020, 0.024, 0.016); uniform vec3 p2 = vec3(0.040, 0.066, 0.030); uniform vec3 p3 = vec3(0.092, 0.122, 0.052); uniform vec3 p4 = vec3(0.205, 0.19, 0.105);
uniform vec3 vest : source_color = vec3(0.29, 0.31, 0.21); uniform vec4 paint : source_color = vec4(0.0);
uniform float world_tex = 0.0; uniform float fade = 0.0; uniform float rim = 0.0; uniform vec3 rim_col : source_color = vec3(1.0);
varying vec3 rp; varying vec3 wp; varying vec3 ln; varying vec4 vc; varying flat float mid;
vec3 lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
void vertex() { rp = vec3(UV, UV2.x); mid = UV2.y; vc = CUSTOM0; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; ln = NORMAL; if (world_tex > 0.5) { rp = wp; ln = normalize(mat3(MODEL_MATRIX) * NORMAL); } }
vec4 tri(sampler2DArray t, vec3 p, vec3 w, float l) { return texture(t, vec3(p.zy, l)) * w.x + texture(t, vec3(p.xz, l)) * w.y + texture(t, vec3(p.xy, l)) * w.z; }
void fragment() {
	if (fade > 0.5 && (cutaway(wp, FRAGCOORD.xy) || fade > 1.5 && canopy(wp, FRAGCOORD.xy))) discard;
	int m = int(mid + 0.5); vec3 c = lin(vc.rgb); float ao = vc.a; float r = 0.85; float mt = 0.0; float sp = 0.4; float bump = 0.0; float l = 9.0; float sc = 9.0; float tint = 1.0;
	vec3 w = pow(abs(ln) + 0.001, vec3(5.0)); w /= w.x + w.y + w.z;
	if (m == 1) { vec3 q = floor(rp * 78.0); float n = vn(q * 0.105 + 3.0) * 0.72 + vn(q * 0.29) * 0.34;
		c = n < 0.37 ? p1 : (n < 0.50 ? p2 : (n < 0.64 ? p3 : p4)); }
	if (m == 16) { c = vest * (0.35 + vc.r * 1.3); m = 0; }
	if (paint.a > 0.0 && (m >= 3 && m <= 6)) c = mix(c, paint.rgb * (0.5 + vn(rp * 40.0) * 0.6), paint.a * (m == 6 ? 0.6 : 0.85));
	if (m == 0 || m == 1) { bump = 0.5; sc = 11.0; r = 0.93; sp = 0.2; }
	else if (m == 2) { float n = vn(rp * 95.0); c *= 0.9 + 0.2 * vn(rp * 22.0); c = mix(vec3(dot(c, vec3(0.33))), c, 0.86); c = mix(c, c * vec3(1.1, 0.9, 0.86), smoothstep(0.45, 0.8, vn(rp * 34.0 + 9.0)) * 0.4); r = 0.52 + 0.16 * n; sp = 0.4; }
	else if (m == 3) { mt = 0.75; float n = vn(rp * 60.0) * vn(rp * 210.0); r = 0.36 + 0.3 * n; c = mix(c, vec3(0.16, 0.155, 0.145), smoothstep(0.5, 0.85, n) * 0.3); sp = 0.5; }
	else if (m == 4) { r = 0.62 + 0.2 * vn(rp * 70.0); c = mix(c, vec3(0.16, 0.115, 0.07), smoothstep(0.35, 0.0, rp.y) * 0.45 * vn(rp * 26.0)); }
	else if (m == 5) { float n = vn(rp * 7.0) * 0.6 + vn(rp * 31.0) * 0.4; r = 0.38 + 0.3 * n; c = mix(c, vec3(0.14, 0.10, 0.065), smoothstep(0.5, 0.85, n) * 0.35); sp = 0.5; }
	else if (m == 6) { l = 7.0; sc = 0.9; bump = 0.7; tint = 1.75; }
	else if (m == 7) { r = 0.06; mt = 0.25; sp = 0.7; }
	else if (m == 8) { sc = 5.0; bump = 0.9; c *= 0.82 + 0.3 * step(0.5, fract(rp.y * 60.0)); }
	else if (m == 9) { l = 6.0; sc = 0.75; bump = 1.1; tint = 2.1; }
	else if (m == 10) { sc = 2.6; bump = 1.0; r = 0.95; }
	else if (m == 11) { l = 4.0; sc = 0.4; bump = 0.7; tint = 1.35; }
	else if (m == 12) { l = 5.0; sc = 0.8; bump = 1.1; tint = 1.9; }
	else if (m == 13) { r = 0.42 + 0.3 * vn(rp * vec3(260.0, 24.0, 260.0)); c *= 0.7 + 0.7 * vn(rp * vec3(300.0, 30.0, 300.0)); sp = 0.6; }
	else if (m == 14) { float q = length(vec2(abs(rp.x) - 0.0305, rp.y - 1.7150)); c = q < 0.0033 ? vec3(0.004) : (q < 0.0074 ? vec3(0.075, 0.034, 0.014) * (0.6 + q * 90.0) : vec3(0.50, 0.46, 0.42)); r = 0.12; sp = 0.5; ao = 0.75; }
	else if (m == 15) { l = 8.0; sc = 0.7; bump = 0.7; tint = 1.9; }
	if (bump > 0.0) {
		vec3 p = rp * sc; if (m == 12) p = p.yxz * vec3(1.0, 1.0, 1.0);
		vec4 a = tri(ta, p, w, l);
		if (m == 6 || m == 9 || m == 12) { vec3 b = mix(vec3(dot(a.rgb, vec3(0.33))), a.rgb, 0.72); c = b * mix(vec3(1.0), c * tint, 0.7); } else if (l < 8.5) c = a.rgb * c * tint; else c *= a.rgb * 1.15;
		vec4 nx = texture(tn, vec3(p.zy, l)); vec4 ny = texture(tn, vec3(p.xz, l)); vec4 nz = texture(tn, vec3(p.xy, l));
		vec3 d = w.x * vec3(0.0, nx.y - 0.5, nx.x - 0.5) + w.y * vec3(ny.x - 0.5, 0.0, ny.y - 0.5) + w.z * vec3(nz.x - 0.5, nz.y - 0.5, 0.0);
		mat3 mv = mat3(VIEW_MATRIX) * (world_tex > 0.5 ? mat3(1.0) : mat3(MODEL_MATRIX));
		NORMAL = normalize(NORMAL + normalize(mv[0]) * d.x * bump * 2.0 + normalize(mv[1]) * d.y * bump * 2.0 + normalize(mv[2]) * d.z * bump * 2.0);
		vec4 o = nx * w.x + ny * w.y + nz * w.z; if (l < 8.5) r = o.z; ao *= mix(1.0, o.w, 0.8);
	}
	ALBEDO = war_fog(c * mix(0.55, 1.0, ao), wp); ROUGHNESS = r; METALLIC = mt; SPECULAR = sp; AO = ao; AO_LIGHT_AFFECT = 0.25;
	if (rim > 0.0) EMISSION = rim_col * rim * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
}"""
## Personas: piel (0), tela (1), pelo (2) y ojos o calzado (3). CUSTOM1 lleva las coordenadas de textura.
const MAN := """shader_type spatial;
render_mode cull_MODE;
//COMMON
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tex2 : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : filter_linear_mipmap_anisotropic, hint_normal;
uniform int kind = 0; uniform float tone = 0.0; uniform vec3 c1 : source_color = vec3(1.0); uniform vec3 c2 : source_color = vec3(1.0); uniform float camo = 0.0; uniform float face = 0.0; uniform float stub = 0.0; uniform float top = 9.0;
uniform vec3 p1 = vec3(0.020, 0.024, 0.016); uniform vec3 p2 = vec3(0.040, 0.066, 0.030); uniform vec3 p3 = vec3(0.092, 0.122, 0.052); uniform vec3 p4 = vec3(0.205, 0.19, 0.105);
uniform float rim = 0.07; uniform vec3 rim_col : source_color = vec3(0.85, 0.92, 1.0);
uniform sampler2D orm : filter_linear_mipmap_anisotropic; uniform vec3 vestc : source_color = vec3(0.0); uniform vec3 skinc = vec3(0.4, 0.22, 0.14); uniform float dye = 0.0; uniform vec4 band : source_color = vec4(0.0); uniform float clip_y = 0.0; uniform float must = 0.0;
varying vec3 rp; varying vec3 wp; varying vec2 tc; varying float up; varying float sk; varying float bd;
void vertex() { rp = vec3(UV, UV2.x); tc = CUSTOM1.xy; up = CUSTOM0.r; sk = CUSTOM0.g; bd = CUSTOM0.b; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float smooth_mid(float l) { return smoothstep(0.08, 0.15, l); }
vec3 pat(vec3 p) { vec3 q = floor(p * 78.0); float n = vn(q * 0.105 + 3.0) * 0.72 + vn(q * 0.29) * 0.34; return n < 0.37 ? p1 : (n < 0.50 ? p2 : (n < 0.64 ? p3 : p4)); }
void fragment() {
	vec4 t = texture(tex, tc); vec3 c = t.rgb; ROUGHNESS = 0.85; SPECULAR = 0.25;
	if (kind == 0) {
		c = pow(max(t.rgb, vec3(0.002)), vec3(1.0 - tone)) * pow(texture(tex2, tc).rgb + 0.002, vec3(tone)) * mix(vec3(0.60, 0.44, 0.34), vec3(0.95), tone);
		if (stub > 0.0) { float a = smoothstep(1.676, 1.660, rp.y + abs(rp.x) * -0.12) * smoothstep(1.575, 1.595, rp.y) * smoothstep(-0.02, 0.02, rp.z) * (1.0 - smoothstep(1.0, 0.75, length(vec2(rp.x / 0.029, (rp.y - 1.6515) / 0.0125)))); c = mix(c, c1 * 0.8 + c * 0.12, a * (0.45 + 0.4 * vn(rp * 420.0))); } c = mix(c, p1 * 1.3, smoothstep(1.555, 1.54, rp.y) * smoothstep(-0.01, -0.03, rp.z)); float oil = vn(rp * 140.0); if (must > 0.0) { vec2 m = vec2(abs(rp.x), rp.y - 1.6585 + abs(rp.x) * abs(rp.x) * 7.0); float a = smoothstep(0.036, 0.028, m.x) * smoothstep(0.0085, 0.0045, abs(m.y)) * smoothstep(0.05, 0.07, rp.z); c = mix(c, c1 * (0.4 + 0.9 * vn(vec3(rp.x * 900.0, rp.y * 160.0, 1.0))), a * 0.92); } ROUGHNESS = 0.50 + 0.16 * oil; SPECULAR = 0.42; BACKLIGHT = c * vec3(0.16, 0.05, 0.03);
		if (face > 0.0 && rp.y > 1.55) { float n = vn(vec3(rp.x * 26.0 + rp.y * 22.0, rp.y * 34.0, 4.0)); c = mix(c, n < 0.42 ? p1 * 1.2 : (n < 0.6 ? p2 * 1.3 : c), face * 0.82); ROUGHNESS = 0.8; } }
	else if (kind == 1) { float l = t.r * 1.25; vec3 q = up > 0.5 ? c1 : c2; if (camo > 0.5) q = pat(rp); c = q * (0.12 + l * l * 0.95); ROUGHNESS = 0.92; SPECULAR = 0.15; }
	else if (kind == 2) { if (t.a < 0.4 || rp.y > top - max(rp.z, 0.0) * -0.05) discard; c = c1 * (0.25 + t.r * 1.9); ROUGHNESS = 0.55; SPECULAR = 0.35; }
	else if (kind == 4) { if (rp.y < clip_y) discard; float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)); vec3 u = dye > 1.5 ? mix(mix(p1, p2, smoothstep(0.02, 0.07, l)), mix(p3, p4, smoothstep(0.16, 0.34, l)), smooth_mid(l)) * (0.55 + l * 2.6) : c1 * (0.25 + l * 5.0);   // tela teñida: conserva los pliegues escaneados
		if (dye > 2.5) { u = pat(rp * 1.7) * (0.30 + l * 3.6); }
		c = dye > 0.5 ? u : t.rgb * c1; if (rp.y < 0.19) c = mix(c, vec3(0.035, 0.03, 0.022) * (0.5 + l * 4.0), 0.75 * step(0.5, dye)); c = mix(c, vestc * (0.25 + l * 5.0), smoothstep(0.35, 0.65, up) * step(0.001, vestc.r + vestc.g)); if (band.a > 0.0) { vec2 bx = vec2(rp.z, (rp.x - 0.195) * 0.643 - (rp.y - 1.5) * 0.766 - 0.165); bool cross_ = band.a < 0.9 && max(abs(bx.x), abs(bx.y)) < 0.021 && min(abs(bx.x), abs(bx.y)) < 0.007; c = mix(c, (cross_ ? vec3(0.45, 0.01, 0.01) : band.rgb) * (0.4 + l * 3.0), smoothstep(0.45, 0.55, bd) * step(abs(bx.y), 0.032)); } float sm = smoothstep(0.4, 0.6, sk); c = mix(c, skinc * (0.35 + l * 2.2), sm);
		vec3 r = texture(orm, tc).rgb; ROUGHNESS = mix(clamp(r.g, 0.45, 1.0), 0.55, sm); METALLIC = r.b * 0.6; SPECULAR = 0.3; }
	else { if (t.a < 0.5) discard; ROUGHNESS = 0.18 + 0.4 * step(0.5, face); SPECULAR = 0.5; }
	if (kind == 1 || kind == 4) { vec3 d1 = dFdx(VERTEX), d2 = dFdy(VERTEX); vec2 u1 = dFdx(tc), u2 = dFdy(tc); vec3 a = cross(d2, NORMAL), b = cross(NORMAL, d1); vec3 T = a * u1.x + b * u2.x; vec3 B = a * u1.y + b * u2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
		vec2 m = texture(nrm, tc).xy * 2.0 - 1.0; NORMAL = normalize(NORMAL + (T * k * m.x - B * k * m.y) * 1.1); }
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float far = step(0.001, g_piv.w);      // en la vista táctica las figuras se aclaran y se perfilan para no perderse en el monte
	ALBEDO = war_fog(c * (1.0 + (kind == 0 ? 0.35 : 1.5) * far), wp); if (rim > 0.0) EMISSION = rim_col * rim * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5 - 0.6 * far) * (1.0 + 1.1 * far);
}"""
## Modelos escaneados de Poly Haven: color, normal y (oclusión, rugosidad, metal).
const SCAN := """shader_type spatial;
render_mode cull_MODE;
//COMMON
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tn : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D tr : filter_linear_mipmap; uniform float leaf = 0.0; uniform vec3 tint = vec3(1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (leaf > 0.5) VERTEX.xz += vec2(sin(TIME * 1.4 + wp.x * 2.0), cos(TIME * 1.1 + wp.z * 2.0)) * 0.03 * max(VERTEX.y, 0.0); }
void fragment() { vec4 a = texture(ta, UV); if (leaf > 0.5 && (a.a < 0.4 || !IN_SHADOW_PASS && cutaway(wp, FRAGCOORD.xy))) discard; vec3 r = texture(tr, UV).rgb; vec3 c = a.rgb * tint;
	ALBEDO = war_fog(c * mix(0.6, 1.0, r.r), wp); NORMAL_MAP = texture(tn, UV).xyz; ROUGHNESS = r.g; METALLIC = r.b * 0.8; AO = r.r; AO_LIGHT_AFFECT = 0.25; if (leaf > 0.5) { BACKLIGHT = c * vec3(0.6, 0.7, 0.3); METALLIC = 0.0; ROUGHNESS = max(r.g, 0.5); SPECULAR = 0.3; } }"""
const TERRAIN := """shader_type spatial;
//COMMON
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0); uniform float damp = 0.0;
varying vec3 wp; varying vec4 wt; varying vec3 wn;
void vertex() { wp = VERTEX; wt = CUSTOM0; wn = NORMAL; }
void lay(float l, vec2 uv, float w, inout vec3 c, inout vec4 n, inout float best, inout float sum) { if (w < 0.01) return;
	vec4 a = texture(ta, vec3(uv, l)); vec4 a2 = texture(ta, vec3(uv.yx * 0.37 + 0.3, l)); float k = w * (0.25 + a.a) ; k = pow(k, 5.0); c += mix(a.rgb, a2.rgb, 0.35) * k; n += texture(tn, vec3(uv, l)) * k; sum += k; }
void fragment() {
	vec2 uv = wp.xz * 0.36; float sl = 1.0 - wn.y; float bank = smoothstep(0.10, 0.34, sl) ; float far = smoothstep(40.0, 90.0, distance(wp.xz, vec2(21.0, 18.0)));
	float wet = smoothstep(0.02, -0.28, wp.y); float mac = vn(wp * 0.22) * 0.6 + vn(wp * 0.9) * 0.4;
	float dirt = max(max(wt.r, bank * 1.3 * (1.0 - far)), wet); float lit = max(wt.b, smoothstep(0.62, 0.8, mac) * 0.55 * (1.0 - wt.r)) ; float gr = max(0.0, 1.0 - max(max(wt.r, wt.g), max(wt.a, dirt)) - lit * 0.75);
	vec3 c = vec3(0.0); vec4 n = vec4(0.0); float b = 0.0; float s = 0.0001;
	lay(0.0, uv, gr, c, n, b, s); lay(2.0, uv * 1.1, lit, c, n, b, s); lay(3.0, uv * 0.7, wt.g, c, n, b, s); lay(8.0, uv * 1.4, wt.a, c, n, b, s);
	if (bank > 0.1 && wt.g + wt.a < 0.5) { vec2 q = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; lay(1.0, q * 0.5, dirt, c, n, b, s); } else lay(1.0, uv, dirt, c, n, b, s);
	c /= s; n /= s;
	c *= 0.72 + 0.5 * mac; c = mix(c, vec3(0.055, 0.085, 0.03) * (0.6 + 0.9 * vn(wp * 0.35)), far); c = mix(c, c * vec3(0.55, 0.5, 0.45), wet);
	if (wt.a > 0.6) { vec2 t = fract(wp.xz / 0.375); float j = step(0.03, t.x) * step(0.03, t.y); c *= mix(0.45, 0.92 + 0.2 * hash(vec3(floor(wp.xz / 0.375), 2.0)), j); }
	NORMAL = normalize(NORMAL + (mat3(VIEW_MATRIX) * vec3(n.x - 0.5, 0.0, n.y - 0.5)) * 1.7 * (1.0 - far));
	c *= mix(tint, vec3(1.0), clamp(wt.r + wt.g, 0.0, 1.0)) * (1.0 - damp * 0.35); float pud = damp * smoothstep(0.55, 0.75, mac) * max(wt.r, 0.35);
	ALBEDO = war_fog(c, wp); ROUGHNESS = mix(mix(n.z, 0.35, wet * 0.7), 0.12, pud); AO = n.w; AO_LIGHT_AFFECT = 0.3; SPECULAR = 0.3;
}"""
const LEAF := """shader_type spatial;
render_mode cull_disabled, diffuse_burley;
//COMMON
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform float sway = 1.0; uniform float fade = 1.0; uniform float cut = 0.42;
varying vec3 wp; varying vec4 vc; varying float hue;
void vertex() { vc = CUSTOM0; vec3 o = MODEL_MATRIX[3].xyz; hue = hash(floor(o * 7.0)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME; float g = sin(t * 0.9 + o.x * 0.25 + o.z * 0.2) * 0.5 + 0.5; float h = max(VERTEX.y - 0.2, 0.0);
	VERTEX.xz += vec2(sin(t * 1.1 + o.x), cos(t * 0.9 + o.z)) * 0.012 * h * (0.5 + g) * sway; VERTEX += NORMAL * sin(t * 3.1 + wp.x * 3.0 + wp.y * 2.0 + wp.z * 2.6) * 0.022 * (0.3 + g) * sway * min(h, 1.0); }
void fragment() { vec4 a = texture(tex, UV, -0.9); if (a.a < cut) discard; if (fade > 0.5 && !IN_SHADOW_PASS && (canopy(wp, FRAGCOORD.xy) || cutaway(wp, FRAGCOORD.xy))) discard;
	vec3 c = a.rgb * vc.rgb * 2.0 * mix(vec3(0.86, 0.95, 0.85), vec3(1.16, 1.06, 0.85), hue); if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = war_fog(c * mix(0.35, 1.0, vc.a), wp); ROUGHNESS = 0.62; SPECULAR = 0.3; AO = vc.a; AO_LIGHT_AFFECT = 0.45; BACKLIGHT = c * vec3(0.75, 0.85, 0.35) * vc.a; }"""
const GRASS := """shader_type spatial;
render_mode cull_disabled;
//COMMON
uniform vec3 tint = vec3(1.0);
varying vec3 wp; varying float h; varying vec4 ic;
void vertex() { ic = INSTANCE_CUSTOM; h = UV.y; vec3 o = MODEL_MATRIX[3].xyz; float g = sin(TIME * 1.3 + o.x * 0.5 + o.z * 0.35) * 0.5 + 0.5; VERTEX.xz += vec2(0.09, 0.05) * h * h * (g + 0.35 * sin(TIME * 4.0 + o.x * 5.0 + o.z * 4.0)); NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 c = mix(vec3(0.022, 0.040, 0.010), mix(vec3(0.13, 0.20, 0.040), vec3(0.30, 0.27, 0.085), ic.r), h) * (0.75 + 0.5 * ic.g) * tint; if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = war_fog(c, wp); ROUGHNESS = 0.7; SPECULAR = 0.25; AO = 0.35 + 0.65 * h; AO_LIGHT_AFFECT = 0.4; BACKLIGHT = c * 0.7; }"""
const WATER := """shader_type spatial;
render_mode blend_mix, depth_draw_always, specular_disabled;
//COMMON
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture; uniform sampler2D wn : repeat_enable, filter_linear_mipmap;
varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec2 u = wp.xz * 0.22; float t = TIME * 0.055; vec2 n = texture(wn, u + vec2(t * 0.3, t)).xy + texture(wn, u * 2.3 + vec2(-t * 0.4, t * 1.5)).xy - 1.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz * 0.42);
	float z = texture(dep, SCREEN_UV).r; vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float d = clamp(VERTEX.z - p.z / max(p.w, 1e-5), 0.0, 50.0);
	vec3 b = clamp(textureLod(scr, SCREEN_UV + n * 0.022 * min(d, 1.0), 0.0).rgb, vec3(0.0), vec3(1.0)); float k = 1.0 - exp(-d * 1.5); float foam = smoothstep(0.22, 0.0, d + n.x * 0.16) * 0.55 + smoothstep(0.72, 0.95, n.x + n.y + 0.38) * 0.1;
	vec3 deep = vec3(0.030, 0.056, 0.036); ALBEDO = war_fog(mix(deep, vec3(0.55, 0.56, 0.5), foam), wp) * max(k, foam); EMISSION = b * (1.0 - k) * (1.0 - foam) * vec3(0.8, 0.86, 0.72); ROUGHNESS = 0.22 + foam * 0.5; SPECULAR = 0.4; }"""

static var ready := false
static var meshes := {}
static var texs := {}
static var shaders := {}
static var ta: Texture2DArray
static var tn: Texture2DArray

static func globals(fog: Texture2D) -> void:
	if not ready:
		ready = true
		RenderingServer.global_shader_parameter_add("fog_map", RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, fog)
		for k in ["g_cam", "g_f1", "g_f2"]: RenderingServer.global_shader_parameter_add(k, RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0, -99, 0))
		RenderingServer.global_shader_parameter_add("g_piv", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
		RenderingServer.global_shader_parameter_add("g_near", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	else: RenderingServer.global_shader_parameter_set("fog_map", fog)
	if ta == null:
		var a: Array[Image] = []; var n: Array[Image] = []
		for l in LAYERS: a.append(image(l + "_a")); n.append(image(l + "_n"))
		ta = Texture2DArray.new(); ta.create_from_images(a); tn = Texture2DArray.new(); tn.create_from_images(n)

static func image(n: String) -> Image:
	var i := Image.new(); i.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/%s.dat" % n)); i.convert(Image.FORMAT_RGBA8); i.generate_mipmaps(); return i

static func shader(n: String, src: String) -> Shader:
	if not shaders.has(n): var s := Shader.new(); s.code = src.replace("//COMMON", COMMON); shaders[n] = s
	return shaders[n]

static func surf(p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader("surf", SURF); m.set_shader_parameter("ta", ta); m.set_shader_parameter("tn", tn)
	for k in p: m.set_shader_parameter(k, p[k])
	return m
static func terrain() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader("terrain", TERRAIN); m.set_shader_parameter("ta", ta); m.set_shader_parameter("tn", tn); return m
static func leaf(tex: String, sway := 1.0) -> ShaderMaterial:
	if not texs.has(tex): texs[tex] = ImageTexture.create_from_image(image(tex))
	var m := ShaderMaterial.new(); m.shader = shader("leaf", LEAF); m.set_shader_parameter("tex", texs[tex]); m.set_shader_parameter("sway", sway); return m
static func man(kind: int, p := {}) -> ShaderMaterial:
	var two := kind == 2; var m := ShaderMaterial.new(); m.shader = shader("man%s" % two, MAN.replace("cull_MODE", "cull_disabled" if two else "cull_back")); m.set_shader_parameter("kind", kind)
	for k in p: m.set_shader_parameter(k, load("res://assets/" + ("" if "/" in p[k] else "gente/") + p[k]) if p[k] is String else p[k])
	return m
## Piezas de un modelo escaneado: [malla, posición, material]. `join` conserva el conjunto; si no, cada variante queda centrada en su base.
static var scans := {}
static func scan(n: String, only := "", join := true, leaf := false) -> Array:
	var key := n + only
	if not scans.has(key):
		var out := []; var root: Node = load("res://assets/ph/%s/%s.gltf" % [n, n]).instantiate(); var box := AABB(); var mats := {}
		for q in root.find_children("*", "MeshInstance3D", true, false):
			if only and not String(q.name).contains(only): continue
			var x: Transform3D = q.transform; var p: Node = q.get_parent()
			while p != root and p is Node3D: x = p.transform * x; p = p.get_parent()
			var b: AABB = x * q.mesh.get_aabb(); box = b if out.is_empty() else box.merge(b)
			var sm: BaseMaterial3D = q.mesh.surface_get_material(0)
			if not mats.has(sm):
				var m := ShaderMaterial.new(); m.shader = shader("scan%s" % leaf, SCAN.replace("cull_MODE", "cull_disabled" if leaf else "cull_back")); m.set_shader_parameter("leaf", float(leaf)); m.set_shader_parameter("ta", sm.albedo_texture); m.set_shader_parameter("tn", sm.normal_texture); m.set_shader_parameter("tr", sm.roughness_texture); mats[sm] = m
			out.append([q.mesh, x if join else Transform3D(Basis(), -Vector3(b.get_center().x, b.position.y, b.get_center().z)) * x, mats[sm]])
		if join: for o in out: o[1] = Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z)) * o[1]
		root.free(); scans[key] = out
	return scans[key]
static func plain(n: String, src: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = shader(n, src); return m

const FMT := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
static func surface(v: PackedVector3Array, n: PackedVector3Array, c: PackedByteArray, uv: PackedVector2Array, uv2: PackedVector2Array, ix = null, bones = null, w = null, tc = null) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_CUSTOM0] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = ix; a[Mesh.ARRAY_BONES] = bones; a[Mesh.ARRAY_WEIGHTS] = w; a[Mesh.ARRAY_CUSTOM1] = tc
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FMT if tc == null else FMT | Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT); return m

static func mesh(name: String) -> ArrayMesh:
	if meshes.has(name): return meshes[name]
	var f := FileAccess.open("res://assets/%s.msh" % name, FileAccess.READ)
	var nv := f.get_32(); var nf := f.get_32(); var sk := f.get_32()
	var v := f.get_buffer(nv * 12).to_vector3_array(); var n := f.get_buffer(nv * 12).to_vector3_array(); var c := f.get_buffer(nv * 4)
	var uv := f.get_buffer(nv * 8).to_vector2_array(); var uv2 := f.get_buffer(nv * 8).to_vector2_array(); var ix := f.get_buffer(nf * 12).to_int32_array()
	var b = null; var w = null
	if sk & 1: b = f.get_buffer(nv * 16).to_int32_array(); w = f.get_buffer(nv * 16).to_float32_array()
	var tc = f.get_buffer(nv * 8).to_float32_array() if sk & 2 else null
	if sk & 1 and not sk & 4:                                    # piezas hechas para el esqueleto antiguo de 13 huesos
		var to := [0, 4 if "/cara" in name else 3, 5, 7, 8, 11, 12, 14, 15, 16, 18, 19, 20]; for i in b.size(): b[i] = to[b[i]]
	meshes[name] = surface(v, n, c, uv, uv2, ix, b, w, tc); return meshes[name]
