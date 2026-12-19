#language slang 2026
import kitty_custom_shader_types;

static const float TAU = 6.283185307;

float random_value(float2 cell) {
    float3 p = frac(cell.xyx * float3(0.1031, 0.11369, 0.13787));
    p += dot(p, p.yzx + 19.19);
    return frac((p.x + p.y) * p.z);
}

float cloud_noise(float2 point) {
    float2 i = floor(point);
    float2 f = frac(point);
    float2 w = f * f * (3.0 - 2.0 * f);
    float a = lerp(random_value(i), random_value(i + float2(1, 0)), w.x);
    float b = lerp(random_value(i + float2(0, 1)), random_value(i + 1.0), w.x);
    return lerp(a, b, w.y);
}

float3 star_layer(float2 grid, float pitch, float phase, bool bright) {
    float2 cell = floor(grid);
    float seed = random_value(cell + 31.3);
    float2 offset = float2(random_value(cell + 11.1), random_value(cell - 3.2));
    float2 delta = (frac(grid) - lerp(0.10, 0.90, offset)) * pitch;
    float radius = lerp(0.55, 1.28, seed) * (bright ? 1.55 : 1.0);
    float power = seed * seed * seed;
    float twinkle = 0.80 + 0.20 * cos(phase + TAU * offset.x);
    float3 tint = lerp(float3(0.44, 0.81, 1.0), float3(1.0, 0.69, 0.38), offset.y * offset.y);
    float r2 = dot(delta, delta) / (radius * radius);
    float glow = exp(-r2) + 0.115 * exp(-0.09 * r2);
    if (bright && seed > 0.71) {
        float2 rays = abs(delta) / radius;
        glow += 0.46 * exp(-min(rays.x, rays.y) * 2.6 - max(rays.x, rays.y) * 0.43);
    }
    return tint * glow * power * twinkle;
}

float3 star_dust(float2 point, float phase) {
    float2 drift = 0.18 * float2(cos(phase), sin(phase));
    float2 p = float2(point.x, point.y - point.x * 0.54);
    float curve = 0.36 * sin(3.1 * point.x + 0.5) - 0.12;
    p.y += curve;
    float2 field = p * float2(3.8, 7.8) + drift;
    float large = cloud_noise(field);
    float medium = cloud_noise(field * 2.3 + 2.0 * large);
    float fine = cloud_noise(field * 5.2 - medium);
    float dust = 0.54 * large + 0.30 * medium + 0.16 * fine;
    float strip = p.y + 0.13 * (dust - 0.5);
    float ribbon = exp(-19.0 * strip * strip);
    float3 emission = lerp(float3(0.006, 0.095, 0.093), float3(0.051, 0.046, 0.158), large);
    float veil = ribbon * dust * dust * (0.5 + 0.5 * medium);
    return emission * veil + float3(0.0, 0.008, 0.016) * ribbon;
}

public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 area = d.central_area;
    float2 uv = (t.pos - area.xy) / max(area.zw, float2(0.0001));
    float2 size = max(float2(d.viewport_size_pixels) * area.zw, float2(1.0));
    float2 point = (uv - float2(0.57, 0.48)) * size / size.y;
    float phase = d.wrapped_time(120u) * (TAU / 120.0);
    float2 pos = uv * size;
    float3 stars = star_layer(pos / 27.0, 27.0, phase * 13.0, false) * 0.36;
    stars += star_layer(pos / 117.0 + 0.39, 117.0, phase * 9.0, true) * 0.75;
    float weight = lerp(0.32, 1.0, smoothstep(0.0, 0.57, uv.x));
    return float4((stars + star_dust(point, phase)) * weight, 1.0);
}
