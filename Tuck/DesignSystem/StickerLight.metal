#include <metal_stdlib>
using namespace metal;

// Sweep a soft reflection along the paper. SwiftUI supplies premultiplied
// colors, so the reflection preserves transparent holes and the cut edge.
[[ stitchable ]] half4 tuckReflection(float2 position, half4 color, float4 bounds,
                                     float center, float intensity, half4 light) {
    float2 uv = (position - bounds.xy) / max(bounds.zw, 1.0f);
    float d = uv.x + 0.36f * (uv.y - 0.5f) - center;
    float shine = 0.68f * exp2(-55.0f * d * d) + 0.32f * exp2(-380.0f * d * d);
    half weight = half(saturate(intensity * shine)) * color.a;
    color.rgb = mix(color.rgb, light.rgb * color.a, weight);
    return color;
}
