#language slang 2026
import kitty_custom_shader_types;

static const float TAU = 6.283185307;
static const float SUN_RADIUS = 0.044;
static const float2 ORIGIN = float2(0.59, 0.48);

float hash_cell(float2 cell) {
    float3 p = frac(cell.xyx * float3(0.1031, 0.11369, 0.13787));
    p += dot(p, p.yzx + 19.19);
    return frac((p.x + p.y) * p.z);
}

float turbulence(float2 point) {
    float2 i = floor(point);
    float2 f = frac(point);
    float2 w = f * f * (3.0 - 2.0 * f);
    float a = lerp(hash_cell(i), hash_cell(i + float2(1, 0)), w.x);
    float b = lerp(hash_cell(i + float2(0, 1)), hash_cell(i + 1.0), w.x);
    return lerp(a, b, w.y);
}

float3 photosphere(float2 uv, float2 drift, float r) {
    float normal = sqrt(saturate(1.0 - r * r));
    float2 globe = uv * (1.6 - 0.6 * normal);
    float cells = turbulence(globe * 6.0 + 1.3 * drift);
    float eddies = turbulence(globe * 14.0 - drift.yx + cells * 2.5);
    float grain = turbulence(globe * 31.0 + 2.0 * drift + eddies);
    float fire = 0.37 * cells + 0.36 * eddies + 0.27 * grain;
    float heat = smoothstep(0.20, 0.94, fire * 0.80 + normal * 0.30);
    float3 disk = lerp(float3(0.91, 0.155, 0.010), float3(1.24, 0.96, 0.50), heat);
    return disk + float3(0.16, 0.29, 0.19) * smoothstep(0.92, 1.0, r);
}

float3 radiance(float2 uv, float2 drift, float r) {
    float height = max(0.0, r - 1.0);
    float2 radial = uv / max(r, 0.0001);
    float folds = turbulence(radial * 9.0 + drift * 0.75 + height);
    float plumes = turbulence(radial * 28.0 + folds * 1.5 - drift);
    float filaments = turbulence(radial * 47.0 + drift.yx * 2.0);
    float corona = exp(-height * (3.9 - folds * 2.2)) * (0.40 + plumes + 0.6 * filaments);
    float edge = exp(-height * (17.0 - plumes * 9.0));
    return float3(0.31, 0.080, 0.008) * corona + float3(0.42, 0.180, 0.042) * edge;
}

public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 area = d.central_area;
    float2 size = max(float2(d.viewport_size_pixels) * area.zw, float2(1.0));
    float2 uv = (t.pos - area.xy) / max(area.zw, float2(0.0001));
    float unit = min(1.40 * size.y, 0.78 * size.x);
    float2 position = (uv - ORIGIN) * size / (unit * SUN_RADIUS);
    float r = length(position);
    float3 light = color.rgb + float3(0.097, 0.029, 0.0045) * exp(-0.117 * r * r);
    light += float3(0.029, 0.010, 0.002) * exp(-0.017 * r * r);
    if (r < 4.8) {
        float phase = d.wrapped_time(24u) * (TAU / 24.0);
        float2 drift = float2(cos(phase), sin(phase));
        light += radiance(position, drift, r);
        float pixel = 1.0 / (unit * SUN_RADIUS);
        if (r < 1.0 + pixel) {
            float edge = smoothstep(1.0 - pixel, 1.0 + pixel, r);
            light = lerp(photosphere(position, drift, r), light, edge);
        }
    }
    return float4(light, 1.0);
}
