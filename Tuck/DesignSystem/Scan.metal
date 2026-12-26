#include <metal_stdlib>
using namespace metal;

// Canvas paints only the strip around the scan head. Coordinates are in points.
[[ stitchable ]] half4 tuckScanLight(float2 position, float width, float head,
                                    half4 cobalt, half4 white) {
    float y = position.y - head;
    float x = position.x / max(width, 1.0f);
    float edge = smoothstep(0.0f, 0.08f, min(x, 1.0f - x));

    // A fine highlight with a longer falloff behind the moving lens.
    float core = 1.0f - smoothstep(0.25f, 1.25f, abs(y));
    float halo = exp2(-0.05f * y * y);
    float trail = exp2(-abs(y) * (y < 0.0f ? 0.09f : 0.23f));
    half4 light = mix(cobalt, white, half(core * 0.93f + halo * 0.07f));
    return light * half(edge * (0.50f * core + 0.30f * halo + 0.19f * trail));
}

// Pull samples towards the lens axis, returning to the original image on both sides.
[[ stitchable ]] float2 tuckScanRefraction(float2 position, float4 bounds, float phase) {
    float y = (position.y - bounds.y - bounds.w * phase) / 12.0f;
    position.y -= 3.8f * y * exp2(-1.5f * y * y);
    return position;
}
