#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float amount;
    float sweep;
    float radius;
    vec2 size;
    vec4 tint;
} u;
void main() {
    vec2 p = qt_TexCoord0 * u.size;
    vec2 q = abs(p - 0.5 * u.size) - 0.5 * u.size + u.radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - u.radius;
    float inside = 1.0 - smoothstep(-1.0, 0.0, d);
    float dark = 0.34 * u.amount * step(2.0, mod(floor(p.y), 3.0));
    vec2 c = qt_TexCoord0 - 0.5;
    dark += dot(c, c) * 0.22 * u.amount;
    float band = u.sweep < 1.0 ? exp(-pow((qt_TexCoord0.y - u.sweep * 1.2) * 16.0, 2.0)) * (1.0 - u.sweep) : 0.0;
    vec3 light = u.tint.rgb * band * 0.35;
    fragColor = vec4(light, dark + band * 0.1) * inside * u.qt_Opacity;
}
