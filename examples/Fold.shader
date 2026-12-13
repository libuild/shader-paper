#include <metal_stdlib>
using namespace metal;

struct Vertex {
    float4 position [[position]];
    float2 uv;
};

vertex Vertex vertex_main(uint id [[vertex_id]]) {
    float2 uv = float2((id << 1) & 2, id & 2);
    return {float4(uv * 2.0 - 1.0, 0.0, 1.0), uv};
}

// A fold of warm paper under a slowly shifting strip of daylight.
fragment float4 fragment_main(Vertex in [[stage_in]], constant float &time [[buffer(0)]]) {
    float2 p = in.uv - 0.5;
    float fold = p.x + 0.38 * p.y - 0.12 * sin(0.13 * time);
    float shade = 0.38 * exp(-abs(fold) * 6.0) * smoothstep(-0.002, 0.002, fold);
    float light = 0.15 * exp(-abs(fold + 0.035) * 12.0);
    float3 paper = mix(float3(0.48, 0.51, 0.50), float3(0.84, 0.77, 0.64), in.uv.y);
    return float4(paper * (1.0 - shade) + light, 1.0);
}
