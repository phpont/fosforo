// Jump, arrive, fly low over the place, leave. Every world is different.
const float TRIP = 84.0;
float world, kind;

float land(vec2 p) {
    p = rot(0.6) * p + world * 31.7;
    p += 0.45 * vec2(sin(p.y * 1.1), cos(p.x * 0.9));
    if (kind < 0.5) { float a = fbm(p * 0.42), r = 1.0 - abs(2.0 * noise(p * 0.55 + 4.0) - 1.0); return max(0.0, (r * r * 0.9 + a * 1.1 - 0.62) * 1.75); }
    if (kind < 1.5) { float w = p.x * 1.3 + fbm(p * 0.5) * 5.0; float s = abs(fract(w * 0.32) - 0.5) * 2.0; return 0.22 + 0.62 * s * s * noise(p * 0.24 + 2.0) + 0.05 * fbm(p * 2.0); }
    if (kind < 2.5) { float a = smoothstep(0.36, 0.66, fbm(p * 0.5)) * 1.65; float s = floor(a * 4.0); return (s + smoothstep(0.7, 1.0, fract(a * 4.0))) / 4.0 + 0.05 * noise(p * 2.0); }
    return max(0.0, (fbm(p * 0.62) - 0.52) * 3.4);
}
bool sea() { return kind < 0.5 || kind > 2.5; }

Hit globe(vec3 ro, vec3 rd, vec3 c, float R, vec3 sun, float s, bool ring, bool towns) {
    Hit h = Hit(-1.0, DIM);
    vec3 o = ro - c;
    float b = dot(o, rd), q = b * b - dot(o, o) + R * R, t = 1e5;
    if (q > 0.0) {
        t = -b - sqrt(q);
        if (t > 0.0) {
            vec3 n = (o + rd * t) / R, m = n;
            m.xz = rot(time * 0.05) * m.xz;
            float day = max(0.0, dot(n, sun)), rim = pow(1.0 - max(0.0, -dot(n, rd)), 3.0);
            float k = mod(s, 3.0), v;
            if (k < 1.0) v = 0.55 + 0.45 * sin(m.y * 13.0 + fbm(m * vec3(2, 7, 2) + s) * 5.0);
            else v = smoothstep(0.40, 0.62, fbm(m * 2.6 + s));
            float cap = smoothstep(0.80, 0.90, abs(m.y));
            h = Hit(0.05 + day * (0.28 + 0.62 * max(v, cap)) + rim * 0.35 * (day + 0.15), cap > 0.5 ? INK : v > 0.5 ? ACCENT : ACCENT2);
            if (towns && day < 0.05 && v > 0.5 && hash(floor(m * 26.0)) > 0.90) h = Hit(0.5, WARN);
        } else t = 1e5;
    }
    if (ring) {
        vec3 u = normalize(vec3(0.32, 1.0, -0.22));
        float k = -dot(o, u) / dot(rd, u);
        if (k > 0.0 && k < t) {
            vec3 p = o + rd * k;
            float r = length(p) / R;
            if (r > 1.35 && r < 2.35) {
                float g = 0.5 + 0.5 * sin(r * 34.0 + sin(r * 11.0) * 3.0);
                float dark = length(cross(p, sun)) < R && dot(p, sun) < 0.0 ? 0.12 : 1.0;
                float l = (0.16 + 0.6 * g) * dark * smoothstep(1.35, 1.42, r) * smoothstep(2.35, 2.25, r) * step(0.06, abs(r - 1.95));
                if (l > 0.06) h = Hit(max(l, h.l * 0.35), g > 0.5 ? ACCENT3 : DIM);
            }
        }
    }
    return h;
}

Hit warp(vec2 uv, float t, float power) {
    Hit h = Hit(0.0, DIM);
    float a = atan(uv.y, uv.x), r = length(uv) + 1e-3;
    for (int i = 0; i < 3; i++) {
        float k = float(i), n = 130.0 + 70.0 * k, w = floor((a / (2.0 * PI) + 0.5) * n), s = hash(vec2(w, k + world));
        float z = fract(s * 9.0 - t * (0.35 + 0.5 * s)), at = 0.05 / (z + 0.03), len = at * (0.10 + 1.1 * power);
        float x = abs(fract((a / (2.0 * PI) + 0.5) * n) - 0.5) * r / n * 6.0;
        if (r > at && r < at + len && x < 0.0035 + 0.003 * at && s > 0.25)
            over(h, (0.35 + 0.65 * (1.0 - (r - at) / len)) * smoothstep(1.0, 0.5, z), s > 0.8 ? INK : s > 0.55 ? ACCENT3 : s > 0.4 ? ACCENT : ACCENT2);
    }
    over(h, power * 0.5 * exp(-r * 9.0), INK);
    return h;
}

Hit arrive(vec2 uv, float t) {
    float k = t / 20.0, e = 1.0 - pow(1.0 - k, 2.4);
    vec3 rd = normalize(vec3(uv, 1.2)), sun = normalize(vec3(-0.75, 0.45, -0.55));
    rd.xz = rot(0.16 * sin(t * 0.12)) * rd.xz;
    vec3 c = vec3(1.5 - 1.3 * k, -0.25 + 0.1 * k, mix(24.0, 2.5, e));
    Hit h = stars(rd, 0.24);
    float cloud = fbm(rd * 3.0 + world);
    over(h, smoothstep(0.5, 0.85, cloud) * 0.3, LINE);
    float turn = t * 0.07 + world;
    vec3 mo = c + vec3(cos(turn) * 3.1, 0.55 + 0.3 * sin(turn), sin(turn) * 3.1);
    Hit p = globe(vec3(0), rd, c, 1.0, sun, world, hash(world + 2.0) > 0.35, true), m = globe(vec3(0), rd, mo, 0.24, sun, world + 1.0, false, false);
    if (mo.z < c.z) { if (p.l >= 0.0) h = p; if (m.l >= 0.0) h = m; }
    else { if (m.l >= 0.0) h = m; if (p.l >= 0.0) h = p; }
    return h;
}

Hit heavens(vec3 rd, vec3 sun) {
    Hit h = stars(rd, 0.16);
    h.l *= smoothstep(0.02, 0.35, rd.y);
    float glow = 0.30 * exp(-max(rd.y, 0.0) * 9.0);
    over(h, glow, kind == 1.0 ? ACCENT : LINE);
    float c = fbm(vec2(rd.x / (rd.y + 0.16) + world, 1.6 / (rd.y + 0.16) + time * 0.02));
    over(h, smoothstep(0.55, 0.85, c) * 0.34 * smoothstep(0.02, 0.18, rd.y), DIM);
    float s = dot(rd, sun);
    over(h, smoothstep(0.9972, 0.9980, s) + 0.32 * pow(max(s, 0.0), 90.0), s > 0.9972 ? INK : ACCENT3);
    vec3 at = normalize(vec3(hash(world + 6.0) * 0.9 - 0.65, 0.27, 1.0)) * 10.0;
    vec3 key = normalize(vec3(-0.8, 0.5, -0.6));
    Hit p = globe(vec3(0), rd, at, 1.9 + hash(world), key, world + 5.0, hash(world + 3.0) > 0.4, false);
    if (p.l >= 0.0) h = Hit(max(p.l * smoothstep(-0.02, 0.22, rd.y), glow), p.l > 0.12 ? p.c : LINE);
    vec3 b = normalize(vec3(0.75 - hash(world + 9.0) * 0.4, 0.42, 1.0)) * 10.0;
    p = globe(vec3(0), rd, b, 0.42, key, world + 1.0, false, false);
    if (p.l >= 0.0) h = p;
    return h;
}

Hit fly(vec2 uv, float t) {
    float z = t * 0.85, x = 1.6 * sin(t * 0.07);
    // Look ahead so the camera climbs before the mountain
    float floor_ = 0.0;
    for (int i = 0; i < 7; i++) floor_ += land(vec2(1.6 * sin((t + float(i) * 0.5 - 0.6) * 0.07), z + float(i) * 0.42 - 0.5));
    float drop = 5.0 * pow(1.0 - clamp(t / 7.0, 0.0, 1.0), 3.0), rise = 6.0 * pow(clamp((t - 44.0) / 8.0, 0.0, 1.0), 2.0);
    vec3 ro = vec3(x, floor_ / 7.0 + (kind == 2.0 ? 1.15 : 0.72) + drop + rise, z), rd = normalize(vec3(uv, 1.15));
    float roll = 0.22 * cos(t * 0.07);
    rd.xy = rot(roll * 0.5) * rd.xy;
    rd.yz = rot(-0.05 - 0.07 * drop + 0.09 * rise) * rd.yz;
    rd.xz = rot(-roll * 0.55) * rd.xz;
    vec3 sun = normalize(vec3(-0.55, 0.34, 1.0));
    float d = 0.05, was = 0.05, gap = 1.0;
    bool hit = false;
    for (int i = 0; i < 96; i++) {
        vec3 p = ro + rd * d;
        if (p.y > 2.6 && rd.y > 0.0) break;
        gap = p.y - land(p.xz);
        if (gap < 0.002 * d) { hit = true; break; }
        was = d;
        d += max(0.012 * d, gap * 0.45);
        if (d > 26.0) break;
    }
    if (!hit) return heavens(rd, sun);
    for (int i = 0; i < 5; i++) { float m = (was + d) * 0.5; vec3 p = ro + rd * m; if (p.y < land(p.xz)) d = m; else was = m; }
    vec3 p = ro + rd * d;
    float h0 = land(p.xz), e = 0.012 + 0.004 * d;
    Hit h;
    if (sea() && h0 < 0.012) {
        vec3 n = normalize(vec3((noise(p.xz * vec2(9, 16) + time * vec2(0.3, 0.9)) - 0.5) * 0.16, 1.0, (noise(p.xz * vec2(8, 14) - time * 0.7) - 0.5) * 0.16));
        Hit s = heavens(reflect(rd, n), sun);
        h = Hit(0.05 + s.l * 0.62, s.c);
        float foam = smoothstep(0.10, 0.0, land(p.xz + 0.05) + land(p.xz - 0.05)) ;
        if (land(p.xz + vec2(0.10, 0.0)) + land(p.xz - vec2(0.10, 0.0)) > 0.015) over(h, 0.42 + 0.2 * sin(time * 1.5 + p.x * 8.0), INK);
    } else {
        vec3 n = normalize(vec3(h0 - land(p.xz + vec2(e, 0)), e, h0 - land(p.xz + vec2(0, e))));
        float day = max(0.0, dot(n, normalize(vec3(-0.85, 0.42, -0.10))));
        float l = 0.05 + pow(day, 0.8) * 1.0;
        float c = kind < 0.5 ? (h0 > 1.05 ? INK : h0 > 0.5 ? ACCENT : ACCENT2) : kind < 1.5 ? (day > 0.55 ? ACCENT3 : ACCENT) : kind < 2.5 ? (n.y > 0.8 ? ACCENT : ACCENT2) : (h0 > 0.35 ? ACCENT : ACCENT3);
        // Rock grain, and strata on the walls
        float near = smoothstep(9.0, 2.0, d);
        l *= mix(1.0, 0.62 + 0.75 * fbm(p.xz * 7.0), near);
        if (n.y < 0.75) l *= mix(1.0, 0.55 + 0.6 * noise(vec2(p.y * 26.0, p.x + p.z)), near);
        // Contour lines, like an old map
        float w = abs(fract(h0 * 9.0) - 0.5);
        if (kind < 2.5 && kind > 1.5) l += 0.16 * step(0.40, w) * smoothstep(7.0, 2.0, d);
        // Somebody lives here
        vec2 g = floor(p.xz * 6.0), v = fract(p.xz * 6.0) - 0.5;
        if (hash(g + world) > 0.975 && n.y > 0.7 && length(v) < 0.10 + 0.02 * d && d < 11.0) { l = 0.8; c = WARN; }
        h = Hit(l, c);
        if (l < 0.13) h.c = LINE;
    }
    float haze = 1.0 - exp(-d * d * 0.0045);
    h.l = mix(h.l, 0.25, haze);
    if (haze > 0.72) h.c = kind == 1.0 ? ACCENT : LINE;
    return h;
}

void main() {
    vec2 uv = screen(), g = floor(qt_TexCoord0 * view / vec2(2.0, 3.0));
    float at = time + seed * TRIP, t = mod(at, TRIP);
    world = mod(floor(at / TRIP) + floor(seed * 13.0), 97.0);
    kind = floor(hash(world + 0.5) * 4.0);
    // Scenes dissolve into each other character by character
    float r = hash(g) * 1.6;
    Hit h;
    if (t < 10.0 - r) h = warp(uv, t, smoothstep(0.0, 2.5, t) * smoothstep(10.0, 7.5, t));
    else if (t < 30.0 - r) h = arrive(uv, t - 8.4);
    else if (t < TRIP - r) h = fly(uv, t - 28.4);
    else { world += 1.0; h = warp(uv, t - TRIP, 0.0); }
    put(h);
}
