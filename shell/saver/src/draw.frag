layout(binding = 1) uniform sampler2D cells;
layout(binding = 2) uniform sampler2D atlas;
layout(binding = 3) uniform sampler2D halo;
layout(binding = 4) uniform sampler2D wall;
void main() {
    vec2 at = qt_TexCoord0 * view, i = floor(at), f = at - i;
    vec4 s = texelFetch(cells, ivec2(i), 0);
    float ink = texture(atlas, vec2((floor(s.r * 64.0) + f.x) / count, f.y)).a;
    // Three strengths, like dim, normal and bold in a terminal
    float level = s.b < 0.22 ? 0.62 : s.b < 0.5 ? 0.84 : 1.08;
    vec2 px = 1.0 / view;
    vec3 soft = texture(halo, qt_TexCoord0).rgb * 0.4;
    for (int k = 0; k < 6; k++) { float a = float(k) * 1.0472; soft += texture(halo, qt_TexCoord0 + vec2(cos(a) * 3.0, sin(a) * 1.5) * px).rgb * 0.1; }
    // The wallpaper is the light of the room
    vec3 room = bg.rgb * 0.8 + texture(wall, qt_TexCoord0).rgb * 0.10;
    vec3 c = room + soft * (0.10 + 0.55 * glow) + tone(s.g) * level * ink;
    c *= 1.0 - scan * 0.35 * step(0.5, fract(gl_FragCoord.y / 3.0) + 0.17);
    c *= 1.0 - 0.45 * pow(length(qt_TexCoord0 - 0.5) * 1.25, 3.0);
    fragColor = vec4(min(c, 1.0), 1.0) * qt_Opacity;
}
