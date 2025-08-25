//
//  Shaders.metal
//  smallpt-metal
//
//  Created by Leo Battle on 25/08/2025.
//

#include <metal_stdlib>
using namespace metal;

struct Ray {
    float3 origin;
    float3 direction;
    
    float3 at(float t) const {
        return origin + t * direction;
    }
};

struct Sphere {
    float3 center;
    float radius;
    
    Sphere(float3 center, float radius) : center(center), radius(radius) {}
};

bool ray_sphere(Ray r, Sphere sphere, thread float& t) {
    float3 oc = sphere.center - r.origin;
    float a = dot(r.direction, r.direction);
    float b = -2.0 * dot(r.direction, oc);
    float c = dot(oc, oc) - sphere.radius*sphere.radius;
    float discriminant = b*b - 4*a*c;
    if (discriminant >= 0) {
        t = (-b - sqrt(discriminant)) / (2 * a);
        if (t < 0) return false;
        return true;
    }
    return false;
}

float3 sky_color(Ray r) {
    float3 unit_direction = normalize(r.direction);
    float a = 0.5*(unit_direction.y + 1.0);
    return (1.0-a)*float3(1.0, 1.0, 1.0) + a*float3(0.5, 0.7, 1.0);
}

#define NUM_SPHERES 2
constant Sphere spheres[NUM_SPHERES] = {
    Sphere(float3(0, 0, -1), 0.5),
    Sphere(float3(0, -100.5, -1), 100)
};

kernel void rt_main(uint2 xy [[thread_position_in_grid]],
                    texture2d<float, access::write> color [[texture(0)]]) {
    uint width = color.get_width();
    uint height = color.get_height();
    float aspect_ratio = (float)width / (float)height;
    
    if (xy.x >= width || xy.y >= height) {
        return;
    }
    
    float2 uv = (float2(xy) / float2(width, height)) * 2.0 - 1.0;
    
    float3 camPos = float3(0.0, 0.0, 1.0);
    float3 target = float3(0, 0, 0);
    
    float3 forward = normalize(target - camPos);
    float3 right = cross(forward, float3(0, 1, 0));
    float3 up = cross(right, forward);
    
    Ray ray;
    ray.origin = camPos;
    ray.direction = forward + uv.x * aspect_ratio * right + uv.y * up;
    
    float minT = INFINITY;
    int sphereId = -1;
    for (int i = 0; i < NUM_SPHERES; i++) {
        float t;
        if (ray_sphere(ray, spheres[i], t)) {
            if (t < minT) {
                minT = t;
                sphereId = i;
            }
        }
    }
    if (sphereId == -1) {
        color.write(float4(sky_color(ray), 1.0f), xy);
    }
    else {
        float3 p = ray.at(minT);
        float3 n = normalize(p - spheres[sphereId].center);
        color.write(float4(0.5f * (n + 1), 1.0f), xy);
    }
}

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

constant float2 quadVertices[] = {
    float2(-1, -1),
    float2(-1,  1),
    float2( 1,  1),
    float2(-1, -1),
    float2( 1,  1),
    float2( 1, -1)
};

vertex VertexOut copyVertex(uint vertexId [[vertex_id]]) {
    VertexOut out;
    float2 position = quadVertices[vertexId];
    out.position = float4(position, 0.0f, 1.0f);
    out.uv = position * 0.5f + 0.5f;
    return out;
}

fragment float4 copyFragment(VertexOut in [[stage_in]],
                             texture2d<float> tex) {
    constexpr sampler sam(min_filter::nearest, mag_filter::nearest, mip_filter::none);
    float3 color = tex.sample(sam, in.uv).xyz;
    return float4(color, 1.0f);
}
