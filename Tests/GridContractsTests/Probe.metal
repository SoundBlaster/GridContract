#include <metal_stdlib>
using namespace metal;

kernel void readGrid(texture2d<float, access::read> cells [[texture(0)]],
                     texture2d<float, access::read> schools [[texture(1)]],
                     device float4 *output [[buffer(0)]]) {
    output[0] = round(cells.read(uint2(0)) * 255.0f);
    output[1] = schools.read(uint2(1, 0));
}
