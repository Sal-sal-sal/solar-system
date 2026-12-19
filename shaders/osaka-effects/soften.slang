#language slang 2026
import kitty_custom_shader_types;

// Smooth the text mask while it is still at 1/8 resolution.
// The bilinear taps cover adjacent texels to bridge gaps inside a line.
public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 pixel = 1.0 / float2(d.viewport_size_pixels);
    float2 center = t.pos * t.viewport.zw;
    float2 lower = 0.5 * pixel;
    float2 upper = max(lower, t.viewport.zw - lower);
    float density = 0.0;
    for (int row = -2; row <= 2; ++row) {
        for (int col = -2; col <= 2; ++col) {
            float2 offset = float2(col, row) * 1.5 * pixel;
            float weight = float((3 - abs(col)) * (3 - abs(row)));
            density += weight * t.a.Sample(clamp(center + offset, lower, upper)).r;
        }
    }
    return float4(density / 81.0, 0.0, 0.0, 1.0);
}
