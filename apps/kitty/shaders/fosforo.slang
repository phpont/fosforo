#language slang 2026
// Soft phosphor bloom and faint scanlines. Keeps text sharp and alpha intact.
import kitty_custom_shader_types;

static const float GLOW = 0.12f;
static const float SCAN = 0.10f;

static const float3 taps[16] = {
    float3(1, 0, 1), float3(-1, 0, 1), float3(0, 1, 1), float3(0, -1, 1),
    float3(2, 1, .6), float3(-2, 1, .6), float3(2, -1, .6), float3(-2, -1, .6),
    float3(1, 3, .4), float3(-1, 3, .4), float3(1, -3, .4), float3(-1, -3, .4),
    float3(4, 0, .3), float3(-4, 0, .3), float3(3, 4, .2), float3(-3, -4, .2)
};

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 px = 1.0f / float2(d.viewport_size_pixels);
    float3 base = d.background.rgb;
    float3 glow = float3(0.0f);
    [ForceUnroll]
    for (int i = 0; i < 16; i++) {
        float4 s = t.backbuffer.Sample(t.pos + taps[i].xy * px * 1.6f);
        glow += max(s.rgb - base * s.a - 0.04f, float3(0.0f)) * taps[i].z;
    }
    // Solid blocks do not bloom, so dark text on them stays readable.
    float fill = max(glow.r, max(glow.g, glow.b)) / 9.0f;
    glow *= GLOW * 0.32f * (1.0f - smoothstep(0.32f, 0.5f, fill));
    float peak = max(glow.r, max(glow.g, glow.b));
    float row = floor(t.pos.y * float(d.viewport_size_pixels.y));
    float dark = 1.0f - SCAN * step(2.0f, fmod(row, 3.0f));
    float a = saturate(color.a + peak * 0.8f);
    return float4(min((color.rgb + glow) * dark, float3(a)), a);
}
