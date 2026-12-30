// A rainy avenue that never ends. Buildings live in a grid, one ray walks it cell by cell.
const float ROAD = 1.5;

float tall(vec2 id) {
    float n = hash(id + seed), side = min(abs(id.x), 7.0);
    return n > 0.86 ? 2.0 + 2.4 * hash(id + 2.0) : 0.5 + n * 1.2 + side * 0.12;
}
// Slab test. Returns the distance and which face was hit.
float box(vec3 ro, vec3 rd, vec3 a, vec3 b, out vec3 n) {
    vec3 t0 = (a - ro) / rd, t1 = (b - ro) / rd, lo = min(t0, t1), hi = max(t0, t1);
    float e = max(max(lo.x, lo.y), lo.z), x = min(min(hi.x, hi.y), hi.z);
    if (e > x || e < 0.0) return -1.0;
    n = -sign(rd) * step(lo.yzx, lo.xyz) * step(lo.zxy, lo.xyz);
    return e;
}
// HOTEL, RAMEN, BEBOP, SUSHI in 3x5 pixels
const int LETTERS[14] = int[14](23533, 31599, 29842, 31207, 18727, 27565, 11245, 24557, 27501, 27566, 27556, 14478, 23407, 29847);
const int WORDS[20] = int[20](0, 1, 2, 3, 4, 5, 6, 7, 3, 8, 9, 3, 9, 1, 10, 11, 12, 11, 0, 13);

Hit facade(vec2 id, vec3 p, vec3 n, float d, float h) {
    float b = hash(id * 1.7 + seed + 3.0);
    if (n.y > 0.5) return Hit(0.10, LINE);
    bool east = abs(n.x) > 0.5;
    float u = east ? p.z : p.x, side = east ? 1.0 : 0.55;
    vec2 q = vec2(u * (7.0 + floor(b * 3.0)), p.y * (8.0 + floor(b * 5.0)));
    vec2 w = floor(q), f = fract(q);
    float r = hash(w + id * 17.0 + (east ? 0.0 : 5.0));
    // Somebody goes to bed, somebody gets home
    float life = hash(vec2(r * 91.0, floor(time * 0.05 + r * 7.0)));
    float lit = step(0.66 - 0.2 * b, life);
    // Far away a window is smaller than a character, so it fades into the average of the wall.
    float detail = smoothstep(4.6, 2.0, d);
    vec2 k = step(vec2(0.18, 0.25), f) * step(f, vec2(0.82, 0.80));
    float wall = (0.09 + 0.10 * hash(id + 6.0)) * (east ? 1.25 : 0.7);
    float far = 0.30 * step(0.55, hash(floor(q * 0.5) + id * 3.0)) * side;
    float glass = k.x * k.y * lit * (0.45 + 0.5 * r) * (east ? 1.0 : 0.8);
    float l = max(wall, mix(far, glass, detail));
    float c = b < 0.4 ? ACCENT3 : b < 0.72 ? ACCENT : b < 0.86 ? INK : ACCENT2;
    if (l <= wall + 0.01) c = LINE;
    // Corners catch the light, that is what makes it a building
    vec2 c0 = vec2(id.x, id.y + 0.5);
    float rim = abs(abs(east ? p.z - c0.y : p.x - c0.x) - (0.5 - 0.06 - 0.05 * hash(id + 8.0)));
    if (rim < 0.008 + 0.0035 * d && d < 14.0) { l = 0.40 * side + 0.08; c = DIM; }
    if (h - p.y < 0.03) { l = 0.45 * side; c = DIM; }
    return Hit(l, c);
}

// Neon hanging over the sidewalk, facing whoever drives by.
Hit neon(vec3 ro, vec3 rd, float cell, float far, inout float d) {
    Hit best = Hit(0.0, LINE);
    float z = cell + 0.32, t = (z - ro.z) / rd.z;
    if (t < 0.0 || t > far) return best;
    vec3 p = ro + rd * t;
    for (int s = 0; s < 2; s++) {
        float side = s == 0 ? -1.0 : 1.0;
        if (side * p.x < 0.0) continue;
        float r = hash(vec2(cell, side * 3.0 + seed));
        if (r > 0.62) continue;
        float r2 = hash(vec2(cell * 1.3, side + seed)), wide = 0.17, high = wide * 5.0 * 1.25;
        vec2 q = vec2((p.x - side * 1.56) * -side, p.y - 0.25 - r2 * 0.5);
        if (side > 0.0) q.x = wide + 0.04 - q.x;
        q.x -= 0.02;
        if (q.x < -0.02 || q.x > wide + 0.02 || q.y < -0.02 || q.y > high + 0.02) continue;
        float tone = r2 < 0.45 ? ACCENT2 : r2 < 0.8 ? ACCENT : WARN;
        float buzz = r < 0.12 ? step(0.25, hash(floor(time * 9.0) + cell)) * 0.7 + 0.3 : 1.0;
        float l = 0.16;
        bool edge = q.x < 0.0 || q.x > wide || q.y < 0.0 || q.y > high;
        if (edge) l = 0.55;
        else {
            float row = (high - q.y) / (high / 5.0);
            int n = int(row), word = int(r * 71.0) % 4;
            vec2 g = vec2(q.x / wide, fract(row));
            g = (g - vec2(0.14, 0.1)) / vec2(0.72, 0.8);
            if (g.x > 0.0 && g.x < 1.0 && g.y > 0.0 && g.y < 1.0) {
                int bit = 14 - (int(g.y * 5.0) * 3 + int(g.x * 3.0));
                if (((LETTERS[WORDS[word * 5 + n]] >> bit) & 1) == 1) l = 1.0;
            }
        }
        over(best, l * buzz * exp(-t * 0.05), tone);
        d = t;
    }
    return best;
}

Hit trace(vec3 ro, vec3 rd, int steps, out float dist) {
    vec2 id = floor(ro.xz + vec2(0.5, 0.0)), st = sign(rd.xz), inv = 1.0 / abs(rd.xz);
    vec2 next = ((id + max(st, 0.0)) - (ro.xz + vec2(0.5, 0.0))) * st * inv;
    Hit h = Hit(0.0, LINE);
    dist = 1e5;
    float ground = rd.y < 0.0 ? -ro.y / rd.y : 1e5;
    for (int i = 0; i < steps; i++) {
        float limit = min(next.x, next.y);
        if (abs(id.x) < ROAD) {
            float d = 1e5;
            Hit s = abs(id.x) < 0.5 ? Hit(0.0, LINE) : neon(ro, rd, id.y, ground, d);
            if (s.l > 0.0 && d < limit + 0.01) { dist = d; return s; }
        } else {
            float H = tall(id), keep = 0.5 - 0.06 - 0.05 * hash(id + 8.0);
            vec2 c = vec2(id.x, id.y + 0.5);
            vec3 n, m;
            float a = box(ro, rd, vec3(c.x - keep, 0.0, c.y - keep), vec3(c.x + keep, H, c.y + keep), n);
            float s = H * (1.12 + 0.35 * hash(id + 4.0)), w = keep * 0.62;
            float b = H > 1.0 ? box(ro, rd, vec3(c.x - w, H, c.y - w), vec3(c.x + w, s, c.y + w), m) : -1.0;
            if (b > 0.0 && (a < 0.0 || b < a)) { a = b; n = m; H = s; }
            if (a > 0.0 && a < ground) {
                dist = a;
                h = facade(id, ro + rd * a, n, a, H);
                break;
            }
            // Mast with a warning light
            if (H > 2.4) {
                vec3 q = vec3(c.x, 0.0, c.y) - ro;
                float t = dot(q.xz, rd.xz) / dot(rd.xz, rd.xz), y = ro.y + rd.y * t, off = length(ro.xz + rd.xz * t - c);
                if (t > 0.0 && off < 0.012 + 0.0025 * t && y > s && y < s + 0.45) {
                    dist = t;
                    return y > s + 0.4 ? Hit(0.5 + 0.5 * step(0.5, fract(time * 0.5 + hash(id))), ALERT) : Hit(0.3, DIM);
                }
            }
        }
        if (limit > ground || limit > 46.0) break;
        if (next.x < next.y) { next.x += inv.x; id.x += st.x; } else { next.y += inv.y; id.y += st.y; }
    }
    if (dist > ground) dist = ground;
    return h;
}

Hit sky(vec3 rd) {
    Hit h = stars(rd, 0.10);
    h.l *= smoothstep(0.05, 0.4, rd.y) * 0.8;
    // The moon waits at the end of the avenue
    vec2 m = rd.xy / rd.z - vec2(0.05, 0.27);
    float r = length(m) / 0.20;
    if (r < 1.0 && rd.z > 0.0) {
        float z = sqrt(1.0 - r * r), pit = fbm(m * 14.0 + seed);
        h = Hit(0.34 + 0.5 * z * smoothstep(0.25, 0.75, pit + 0.12), ACCENT3);
    } else if (rd.z > 0.0) over(h, 0.22 * exp(-(r - 1.0) * 3.2), ACCENT);
    float cloud = fbm(vec2(rd.x / (rd.y + 0.25) * 2.0 + time * 0.012, 3.0 / (rd.y + 0.25)));
    over(h, smoothstep(0.42, 0.85, cloud) * 0.34 * smoothstep(0.0, 0.2, rd.y), LINE);
    return h;
}

// Lights on the road and in the air. Points, so they never vanish between characters.
void traffic(inout Hit h, vec3 ro, vec3 rd, float dist, float gain) {
    for (int i = 0; i < 18; i++) {
        float k = float(i), r = hash(k * 3.7 + seed), way = mod(k, 2.0) * 2.0 - 1.0;
        bool fly = i > 11;
        float pace = (fly ? 0.9 : 0.55) + r * 0.5, span = 26.0;
        float z = ro.z + mod(k * 7.31 + r * 9.0 + way * time * pace - ro.z, span) - 2.0;
        vec3 p = vec3(way * (fly ? 0.3 + 0.6 * r : r > 0.5 ? 0.24 : 0.80), fly ? 1.0 + 1.6 * hash(k + 4.0) : 0.06, z);
        for (int j = -1; j < 2; j += 2) {
            vec3 q = p + vec3(float(j) * 0.07, 0.0, 0.0) - ro;
            float t = dot(q, rd);
            if (t < 0.2 || t > dist) continue;
            float off = length(q - rd * t), size = 0.010 + 0.0035 * t;
            float l = size * size / (off * off + size * size * 0.35) * exp(-t * 0.05);
            if (l > 0.12) over(h, min(1.0, l) * gain, way < 0.0 ? INK : ALERT);
        }
    }
}

void main() {
    vec2 uv = screen();
    float go = time * 0.42;
    float up = 0.5 + 0.5 * sin(time * 0.055 + seed - 1.2);
    vec3 ro = vec3(0.35 * sin(time * 0.09), 0.45 + 1.9 * up, go);
    vec3 rd = normalize(vec3(uv, 1.15));
    rd.yz = rot(0.12 - 0.30 * up) * rd.yz;
    rd.xz = rot(0.10 * sin(time * 0.07)) * rd.xz;
    rd.xy = rot(0.03 * sin(time * 0.09)) * rd.xy;
    rd += 1e-5;

    float d, pour = clamp(wet, 0.0, 1.0);
    Hit h = trace(ro, rd, 52, d);
    float haze = 1.0 - exp(-d * d * 0.012);
    if (d > 9e4) h = sky(rd);
    else if (h.l == 0.0) {
        vec3 p = ro + rd * d;
        // Wet asphalt: the same city upside down, broken by ripples
        float rip = (noise(vec2(p.x * 26.0, p.z * 9.0) + time * vec2(0.4, 2.2) * pour) - 0.5) * (0.05 + 0.10 * pour);
        vec3 rr = normalize(vec3(rd.x + rip, -rd.y, rd.z));
        float e;
        Hit m = trace(vec3(p.x, 0.001, p.z), rr, 18, e);
        if (e > 9e4) { m = sky(rr); e = 5.0; }
        traffic(m, vec3(p.x, 0.001, p.z), rr, 40.0, 0.9);
        h = Hit(m.l * (0.62 + 0.25 * pour) * exp(-e * 0.05) + 0.05, m.c);
        float walk = abs(abs(p.x) - 1.38);
        if (walk < 0.012 + d * 0.002) over(h, 0.30, DIM);
        if (abs(abs(p.x) - 0.45) < 0.012 + d * 0.0015 && fract(p.z * 1.4) < 0.45) over(h, 0.55 * exp(-d * 0.1), DIM);
        h.l *= 1.0 - haze * 0.7;
    } else h.l = mix(h.l, 0.20, haze);
    if (d < 9e4 && haze > 0.75 && h.l < 0.30) h.c = LINE;
    traffic(h, ro, rd, d, 1.0);

    // Rain, in screen columns
    if (pour > 0.05) {
        vec2 g = floor(qt_TexCoord0 * view / vec2(2.0, 3.0));
        for (int i = 0; i < 2; i++) {
            float k = float(i), x = g.x + floor(g.y * 0.25) + k * 57.0, r = hash(vec2(x, 7.0 + k));
            float y = fract(g.y / view.y * 3.0 * (0.8 + 0.6 * r) - time * (1.1 + 0.7 * r) + r * 13.0);
            if (hash(vec2(x, 3.0 + k)) < 0.20 * pour && y > 0.90) over(h, 0.20 + 0.18 * r, DIM);
        }
    }
    put(h);
}
