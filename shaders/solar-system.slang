#language slang 2026
import kitty_custom_shader_types;

static const float TAU = 6.283185307;
static const bool SEPARATE_COMPOSITOR = false;
static const float TILT = 0.59;
static const float2 AXIS = float2(0.96377, 0.26673);
static const float2 ORIGIN = float2(0.59, 0.48);

// Orbital radius, body radius, initial longitude and revolutions per 360 s.
static const float4 PLANETS[8] = {
    float4(0.101, 0.010,  0.77, 17.0),
    float4(0.143, 0.016, -1.85, 12.0),
    float4(0.187, 0.021,  2.42,  9.0),
    float4(0.226, 0.013,  0.21,  7.0),
    float4(0.307, 0.040, -0.86,  5.0),
    float4(0.375, 0.031,  1.40,  3.0),
    float4(0.438, 0.022, -2.52,  2.0),
    float4(0.491, 0.020,  0.61,  1.0)
};
static const float3 SURFACE[8] = {
    float3(0.40, 0.32, 0.26), float3(0.77, 0.42, 0.11),
    float3(0.02, 0.18, 0.54), float3(0.64, 0.11, 0.04),
    float3(0.78, 0.44, 0.26), float3(0.68, 0.45, 0.25),
    float3(0.11, 0.53, 0.58), float3(0.08, 0.23, 0.69)
};

float random_cell(float2 p) {
    float3 q = frac(p.xyx * float3(0.1073, 0.11369, 0.13787));
    q += dot(q, q.yzx + 33.33);
    return frac((q.x + q.y) * q.z);
}

float cloud_noise(float2 point) {
    float2 i = floor(point);
    float2 f = frac(point);
    float2 w = f * f * (3.0 - 2.0 * f);
    float a = lerp(random_cell(i), random_cell(i + float2(1, 0)), w.x);
    float b = lerp(random_cell(i + float2(0, 1)), random_cell(i + 1.0), w.x);
    return lerp(a, b, w.y);
}

float3 albedo(int id, float3 n, float phase) {
    float2 sphere = n.xy * (1.38 - n.z * 0.38);
    float2 drift = float2(sin(phase * 8.0), cos(phase * 8.0));
    float terrain = cloud_noise(sphere * 4.2 + drift);
    float clouds = cloud_noise(sphere * 9.0 + 1.75 * terrain + drift.yx);
    if (id == 2) {
        float land = smoothstep(0.50, 0.61, terrain * 0.74 + clouds * 0.26);
        float3 earth = lerp(SURFACE[2], float3(0.11, 0.42, 0.17), land);
        float ice = smoothstep(0.69, 0.87, abs(n.y));
        return lerp(earth, float3(0.69, 0.85, 0.92), max(ice, smoothstep(0.61, 0.85, clouds)));
    }
    if (id == 4 || id == 5) {
        float lat = n.y + 0.08 * n.x - 0.08 * n.z + 0.046 * terrain + 0.022 * clouds;
        float bands = 0.55 + 0.22 * sin(17.0 * lat) + 0.12 * sin(40.0 * lat) + 0.09 * sin(77.0 * lat);
        float3 gas = lerp(SURFACE[id] * float3(0.64, 0.40, 0.26), float3(0.90, 0.76, 0.54), bands);
        if (id == 5) return lerp(gas, SURFACE[5], 0.61);
        float2 vortex = (n.xy - float2(-0.28 + 0.42 * drift.x, -0.30)) / float2(0.26, 0.124);
        return lerp(gas, float3(0.70, 0.14, 0.037), 1.0 - smoothstep(0.65, 1.12, length(vortex)));
    }
    float stripes = sin(24.0 * n.y + terrain * 1.5);
    float detail = id >= 6 ? 0.93 + stripes * 0.07 : 0.64 + 0.43 * terrain + 0.20 * clouds;
    return SURFACE[id] * detail;
}

float3 lit_body(int id, float2 offset, float3 sun, float phase) {
    float z = sqrt(saturate(1.0 - dot(offset, offset)));
    float3 normal = float3(offset, z);
    float daylight = saturate(dot(normal, sun));
    float limb = pow(1.0 - z, 2.4);
    float3 light = albedo(id, normal, phase) * (0.074 + daylight * 1.22);
    float3 atmosphere = id == 2 ? float3(0.07, 0.34, 0.95) : SURFACE[id] * 0.45;
    return light + atmosphere * (0.08 + daylight) * limb;
}

float3 lunar_disk(float3 sky, float2 q, float3 sun, float phase, float pixel) {
    float2 center = 1.78 * float2(cos(phase * 33.0), 0.79 * sin(phase * 33.0));
    float2 delta = q - center;
    float r = length(delta);
    if (r > 0.24 + pixel) return sky;
    float coverage = 1.0 - smoothstep(0.24 - pixel, 0.24 + pixel, r);
    float2 xy = delta / 0.24;
    float3 normal = float3(xy, sqrt(saturate(1.0 - dot(xy, xy))));
    float daylight = 0.12 + 0.88 * saturate(dot(normal, sun));
    return lerp(sky, float3(0.63, 0.67, 0.75) * daylight, coverage);
}

float3 saturn_rings(float3 behind, float2 q, float3 sun, float pixel) {
    float2 plane = float2(q.x + 0.13 * q.y, q.y - 0.13 * q.x);
    float r = length(plane * float2(1.0, 2.75));
    if (r > 2.12 || r < 1.17) return behind;
    float ring = smoothstep(1.17, 1.32, r) * (1.0 - smoothstep(2.01, 2.12, r));
    float gap = smoothstep(0.02, 0.075, abs(r - 1.77));
    float shade = 0.64 + 0.15 * sin(r * 38.0) + 0.08 * sin(r * 81.0);
    float visibility = plane.y < 0.0 ? 1.0 : smoothstep(1.0 - pixel, 1.0 + pixel, length(q));
    float shadow = smoothstep(-1.42, -0.72, dot(q, sun.xy));
    float3 dust = float3(0.72, 0.49, 0.24) * shade * (0.45 + 0.55 * shadow);
    return lerp(behind, dust, visibility * ring * (0.16 + 0.84 * gap));
}

float3 asteroid_belt(float2 plane, float phase, float pixel) {
    float r = length(plane);
    if (r < 0.236 || r > 0.286) return float3(0.0);
    float2 angle = float2(cos(phase * 6.0), sin(phase * 6.0));
    float2 grid = float2(dot(plane, angle), dot(plane, float2(-angle.y, angle.x))) * 135.0;
    float2 cell = floor(grid);
    float seed = random_cell(cell + 3.2);
    float2 offset = float2(random_cell(cell), random_cell(cell + 7.5));
    float radius = length(frac(grid) - lerp(0.16, 0.84, offset)) / 135.0;
    float rock = 1.0 - smoothstep(0.00013, 0.00083 + 0.6 * pixel, radius);
    float falloff = 1.0 - smoothstep(0.005, 0.025, abs(r - 0.261));
    return float3(0.27, 0.20, 0.13) * (falloff * rock * seed * seed);
}

float3 orbital_scene(float3 sky, float2 pos, float pixel, float phase) {
    float2 p = float2(dot(pos, AXIS), dot(pos, float2(-AXIS.y, AXIS.x)));
    float2 plane = p / float2(1.0, TILT);
    float radius = length(plane);
    if (radius > 0.54) return sky;
    float3 space = sky + asteroid_belt(plane, phase, pixel);
    float depth = -2.0;
    float4 foreground = float4(0.0);
    for (int id = 0; id < 8; ++id) {
        float4 orbit = PLANETS[id];
        // Reject the entire orbit outside the body's projected silhouette.
        float radialGap = abs(radius - orbit.x);
        if (radialGap * TILT > max(2.17 * orbit.y, 2.0 * pixel)) continue;
        float angle = orbit.z + phase * orbit.w;
        float2 axis = float2(cos(angle), sin(angle));
        float2 center = orbit.x * axis * float2(1.0, TILT);
        float z = -sqrt(1.0 - TILT * TILT) * orbit.x * axis.y;
        float line = 1.0 - smoothstep(0.28, 1.68, radialGap / pixel);
        float arc = saturate(dot(plane, axis) / orbit.x);
        space += line * (float3(0.020, 0.044, 0.066) + SURFACE[id] * 0.14 * pow(arc, 8.0));
        float2 q = (p - center) / orbit.y;
        float r = length(q);
        float softness = pixel / orbit.y;
        if (r > 2.17 || z < depth) continue;
        float3 sun = normalize(float3(-center, -z + 0.19 * orbit.x));
        if (id == 2) space = lunar_disk(space, q, sun, phase, softness);
        float daylight = saturate(dot(q, sun.xy));
        float rim = exp(-12.0 * abs(r - 1.0)) * daylight;
        space += SURFACE[id] * rim * 0.22;
        float disk = 1.0 - smoothstep(1.0 - softness, 1.0 + softness, r);
        float3 body = space;
        if (disk > 0.0) body = lerp(space, lit_body(id, q, sun, phase), disk);
        if (id == 5) body = saturn_rings(body, q, sun, softness);
        if (disk > 0.0 || any(body != space)) {
            foreground = float4(body, 1.0);
            depth = z;
        }
    }
    return lerp(space, foreground.rgb, foreground.a);
}

public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 area = d.central_area;
    float2 size = max(float2(d.viewport_size_pixels) * area.zw, float2(1.0));
    float2 uv = (t.pos - area.xy) / max(area.zw, float2(0.0001));
    float unit = min(1.40 * size.y, 0.78 * size.x);
    float2 pos = (uv - ORIGIN) * size / unit;
    float phase = d.wrapped_time(360u) * (TAU / 360.0);
    if (SEPARATE_COMPOSITOR) return float4(orbital_scene(color.rgb, pos, 1.0 / unit, phase), 1.0);

    // A direct .slang launch skips the pipeline's starfield, sun and text mask.
    if (any(uv < 0.0) || any(uv > 1.0)) return color;
    float3 base = d.background.rgb;
    float delta = min(length(color.rgb - base), length(color.rgb - base * color.a));
    float disk = 1.0 - smoothstep(0.042, 0.044, length(pos));
    float3 sun = float3(0.66, 0.32, 0.067) * (disk + 0.24 * exp(-160.0 * dot(pos, pos)));
    float3 light = orbital_scene(sun, pos, 1.0 / unit, phase);
    float paper = 1.0 - smoothstep(0.0015, 0.008, delta);
    return float4(saturate(color.rgb + paper * color.a * light), color.a);
}
