#language slang 2026
import kitty_custom_shader_types;

static const float INTENSITY = 1.0;

public float4 fragment_main(float4 scene, KittyTextures t, KittyCustomShaderData d) {
    float4 original = t.backbuffer.Sample(t.pos);
    float4 area = d.central_area;
    if (any(t.pos < area.xy) || any(t.pos > area.xy + area.zw)) return original;

    float4 pane = d.active_window_geometry;
    bool active = all(t.pos >= pane.xy) && all(t.pos <= pane.xy + pane.zw);
    float3 base = active ? d.active_window_background.rgb : d.background.rgb;
    float delta = min(length(original.rgb - base), length(original.rgb - base * original.a));
    float paper = 1.0 - smoothstep(0.0015, 0.008, delta);
    if (paper <= 0.0) return original;

    float2 halfPixel = 0.5 / float2(d.viewport_size_pixels);
    float2 samplePos = clamp(t.pos * 0.125, halfPixel, max(halfPixel, 0.125 - halfPixel));
    float density = t.b.Sample(samplePos).r;
    float quiet = smoothstep(0.0, 0.124, density);
    float3 light = scene.rgb * INTENSITY;
    float peak = max(light.r, max(light.g, light.b));
    float exposure = (1.0 - 0.62 * quiet) / (1.0 + 17.0 * peak * quiet);
    float3 result = original.rgb + paper * original.a * light * exposure;
    return float4(saturate(result), original.a);
}
