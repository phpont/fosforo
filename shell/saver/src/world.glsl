#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float seed;
    float wet;
    float shape;
    vec2 view;
};

// A scene never picks a colour, only a tone of the palette.
const float LINE = 0.0, DIM = 1.0, ACCENT = 2.0, ACCENT2 = 3.0, ACCENT3 = 4.0, INK = 5.0, ALERT = 6.0, WARN = 7.0;
const float PI = 3.14159265;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float noise(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
               mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= 0.5; } return s; }
float fbm(vec3 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }

// light, tone
struct Hit { float l; float c; };
void over(inout Hit h, float l, float c) { if (l > h.l) h = Hit(l, c); }

Hit stars(vec3 d, float amount) {
    vec3 a = abs(d);
    vec2 p = a.z > a.x && a.z > a.y ? d.xy / d.z + 9.0 * sign(d.z) : a.x > a.y ? d.yz / d.x + 29.0 * sign(d.x) : d.xz / d.y + 49.0 * sign(d.y);
    p *= 26.0;
    vec2 i = floor(p), f = fract(p) - 0.5;
    float r = hash(i);
    if (r > amount) return Hit(0.0, DIM);
    vec2 o = (vec2(hash(i + 3.7), hash(i + 9.1)) - 0.5) * 0.7;
    float big = hash(i + 5.5), tw = 0.75 + 0.25 * sin(time * (0.6 + big * 2.0) + r * 900.0);
    float l = smoothstep(0.16 + 0.1 * big, 0.0, length(f - o)) * (0.25 + 0.75 * big * big) * tw;
    return Hit(l, big > 0.85 ? INK : big > 0.6 ? ACCENT3 : DIM);
}
vec2 screen() { return (qt_TexCoord0 - 0.5) * vec2(shape, -1.0); }
void put(Hit h) { fragColor = vec4(clamp(h.l, 0.0, 1.0), (h.c + 0.5) / 8.0, 0.0, 1.0); }
