#language slang 2026
import kitty_custom_shader_types;

// Each output texel covers 8x8 display pixels. Sample the centers of
// 2x2 blocks so even thin strokes contribute to the coverage estimate.
public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 pane = d.active_window_geometry;
    bool active = all(t.pos >= pane.xy) && all(t.pos <= pane.xy + pane.zw);
    float3 base = active ? d.active_window_background.rgb : d.background.rgb;
    float2 pixel = 1.0 / float2(d.viewport_size_pixels);
    float ink = 0.0;
    for (int row = 0; row < 4; ++row) {
        for (int col = 0; col < 4; ++col) {
            float2 delta = float2(2 * col - 3, 2 * row - 3) * pixel;
            float4 sampleColor = t.backbuffer.Sample(t.pos + delta);
            float3 diff = min(abs(sampleColor.rgb - base), abs(sampleColor.rgb - base * sampleColor.a));
            ink += smoothstep(0.005, 0.055, max(diff.x, max(diff.y, diff.z)));
        }
    }
    return float4(ink / 16.0, 0.0, 0.0, 1.0);
}
