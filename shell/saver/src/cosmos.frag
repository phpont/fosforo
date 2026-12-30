// A black hole that bends the light behind it, or a galaxy. The seed decides.
Hit nebula(vec3 d) {
    Hit h = stars(d, 0.20);
    float n = fbm(d * 2.4 + seed), m = fbm(d * 5.0 - seed);
    over(h, smoothstep(0.46, 0.80, n) * (0.18 + 0.30 * m), n > 0.62 ? ACCENT2 : LINE);
    return h;
}
Hit hole(vec2 uv) {
    float a = time * 0.035 + seed, lean = 0.10 + 0.13 * (0.5 + 0.5 * sin(time * 0.045 + seed)), far = 17.0 + 3.5 * sin(time * 0.03);
    vec3 ro = far * vec3(sin(a) * cos(lean), sin(lean), cos(a) * cos(lean));
    vec3 f = normalize(-ro), r = normalize(cross(f, vec3(0.28, 1, 0))), u = cross(r, f);
    vec3 v = normalize(f * 1.25 + (uv.x + 0.0) * r + uv.y * u), p = ro;
    vec3 L = cross(p, v);
    float bend = dot(L, L), light = 0.0, thick = 1.0, tone = ACCENT, top = 0.0;
    for (int i = 0; i < 150; i++) {
        float q = dot(p, p), dist = sqrt(q);
        if (dist < 1.0) { return Hit(light, tone); }
        if (dist > far + 6.0) break;
        float dt = clamp(dist * 0.09, 0.05, 1.2);
        dt = min(dt, max(0.05, abs(p.y / (abs(v.y) + 1e-3)) * 0.6 + 0.03));
        v += -1.5 * bend * p / (q * q * dist) * dt;
        vec3 n = p + v * dt;
        if (n.y * p.y < 0.0) {
            vec3 c = mix(p, n, p.y / (p.y - n.y));
            float R = length(c.xz);
            if (R > 2.5 && R < 10.5) {
                float w = atan(c.z, c.x), spin = time * 2.6 / pow(R, 1.5);
                // Streaks wound by the orbit: inside turns faster
                float s = fbm(vec3(cos(w + spin), sin(w + spin), 0.0) * 1.6 + vec3(0.0, 0.0, R * 2.6));
                float rings = 0.55 + 0.45 * sin(R * 5.0 + s * 5.0);
                float body = smoothstep(2.5, 3.1, R) * smoothstep(10.5, 5.5, R) * (0.35 + 0.9 * s * rings);
                float beam = 1.0 + 0.50 * dot(normalize(vec3(c.z, 0.0, -c.x)), normalize(-v)) * sqrt(3.0 / R);
                float l = body * beam * beam * (1.5 - R * 0.07);
                light += l * thick;
                if (l * thick > top) { top = l * thick; tone = l > 1.35 ? INK : R < 4.3 ? ACCENT3 : R < 7.2 ? ACCENT : ACCENT2; }
                thick *= 1.0 - clamp(body * 1.1, 0.0, 0.85);
            }
        }
        p = n;
    }
    Hit h = Hit(light * 0.80, tone), b = nebula(normalize(v));
    over(h, b.l * thick, b.c);
    return h;
}
Hit galaxy(vec2 uv) {
    vec3 ro = vec3(0, 0, -5.2), rd = normalize(vec3(uv, 1.25));
    mat2 tilt = rot(1.02 + 0.10 * sin(time * 0.04)), lean = rot(0.42);
    rd.xy = lean * rd.xy;
    rd.yz = tilt * rd.yz; ro.yz = tilt * ro.yz;
    Hit h = nebula(rd);
    h.l *= 0.8;
    float t = -ro.y / rd.y;
    if (t > 0.0) {
        vec3 p = ro + rd * t;
        float R = length(p.xz), w = atan(p.z, p.x), turn = time * 0.05;
        if (R < 4.2) {
            float arm = 0.5 + 0.5 * cos(2.0 * (w + turn) - 5.2 * log(R + 0.16) + seed);
            vec2 q = rot(-turn - 1.1 / (R + 0.5)) * p.xz;
            float dust = fbm(q * 3.1 + seed), grain = hash(floor(q * 34.0));
            float disk = exp(-R * 0.72) * smoothstep(4.2, 2.4, R);
            float l = disk * (0.22 + 1.7 * arm * arm * smoothstep(0.22, 0.75, dust));
            float c = R < 0.8 ? ACCENT3 : arm > 0.72 ? ACCENT : ACCENT2;
            if (l < 0.12) c = LINE;
            if (grain > 0.972 && arm > 0.35) { l = max(l, (0.35 + 0.6 * hash(q)) * disk * 2.2); c = INK; }
            over(h, l, c);
        }
    }
    vec3 q = ro + rd * max(0.0, dot(-ro, rd));
    float core = exp(-dot(q * vec3(1, 1.7, 1), q * vec3(1, 1.7, 1)) * 5.5);
    over(h, core * 1.15, core > 0.62 ? INK : ACCENT3);
    return h;
}
void main() { put(fract(seed * 0.37) < 0.62 ? hole(screen()) : galaxy(screen())); }
