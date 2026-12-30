// The colour of each character, sampled smooth later for the phosphor glow.
layout(binding = 1) uniform sampler2D cells;
void main() {
    vec4 s = texelFetch(cells, ivec2(floor(qt_TexCoord0 * view)), 0);
    fragColor = vec4(tone(s.g) * s.b * s.b, 1.0);
}
