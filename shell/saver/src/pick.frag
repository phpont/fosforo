// One pixel per character. Flat areas use the ramp of the planet, edges the glyph that looks most like the six samples.
layout(binding = 1) uniform sampler2D world;
void main() {
    ivec2 c = ivec2(floor(qt_TexCoord0 * view)) * ivec2(2, 3);
    vec3 l, r;
    // The world goes quiet in the corner where the clock is.
    float calm = mix(0.05, 1.0, smoothstep(0.75, 1.5, length(vec2(float(c.x) / 2.0, view.y - float(c.y) / 3.0) / vec2(40.0, 12.0))));
    float top = 0.0, low = 1.0, tone = 0.0;
    for (int y = 0; y < 3; y++) for (int x = 0; x < 2; x++) {
        vec4 s = texelFetch(world, c + ivec2(x, y), 0);
        s.r *= calm;
        if (x == 0) l[y] = s.r; else r[y] = s.r;
        low = min(low, s.r);
        if (s.r > top) { top = s.r; tone = s.g; }
    }
    float sum = dot(l + r, vec3(1.0)) / 6.0;
    // Exaggerate the differences inside the cell, that is what makes edges crisp.
    float m = max(top, 1e-3);
    l = pow(l / m, vec3(1.7)) * m;
    r = pow(r / m, vec3(1.7)) * m;
    int best = 0;
    float near = 1e5;
    if (top - low < 0.10 + 0.22 * top) best = int(clamp(sum * 9.6 + hash(vec2(c)) * 0.9 - 0.25, 0.0, 9.0));
    else for (int i = 0; i < COUNT; i++) {
        vec3 a = l - LEFT[i], b = r - RIGHT[i];
        float d = dot(a, a) + dot(b, b);
        if (d < near) { near = d; best = i; }
    }
    fragColor = vec4((float(best) + 0.5) / 64.0, tone, max(sum, top * 0.75), 1.0);
}
