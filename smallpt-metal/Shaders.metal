//
//  Shaders.metal
//  smallpt-metal
//
//  Created by Leo Battle on 25/08/2025.
//

#include "ShaderTypes.h"

#include <metal_stdlib>
using namespace metal;

constant unsigned int primes[] = {
    2,   3,  5,  7,
    11, 13, 17, 19,
    23, 29, 31, 37,
    41, 43, 47, 53,
    59, 61, 67, 71,
    73, 79, 83, 89
};

// Returns the i'th element of the Halton sequence using the d'th prime number as a
// base. The Halton sequence is a low discrepency sequence: the values appear
// random, but are more evenly distributed than a purely random sequence. Each random
// value used to render the image uses a different independent dimension, `d`,
// and each sample (frame) uses a different index `i`. To decorrelate each pixel,
// you can apply a random offset to `i`.
float halton(unsigned int i, unsigned int d) {
    unsigned int b = primes[d];

    float f = 1.0f;
    float invB = 1.0f / b;

    float r = 0;

    while (i > 0) {
        f = f * invB;
        r = r + f * (i % b);
        i = i / b;
    }

    return r;
}

// Uses the inversion method to map two uniformly random numbers to a 3D
// unit hemisphere, where the probability of a given sample is proportional to the cosine
// of the angle between the sample direction and the "up" direction (0, 1, 0).
inline float3 sampleCosineWeightedHemisphere(float2 u) {
    float phi = 2.0f * M_PI_F * u.x;

    float cos_phi;
    float sin_phi = sincos(phi, cos_phi);

    float cos_theta = sqrt(u.y);
    float sin_theta = sqrt(1.0f - cos_theta * cos_theta);

    return float3(sin_theta * cos_phi, cos_theta, sin_theta * sin_phi);
}

// Aligns a direction on the unit hemisphere such that the hemisphere's "up" direction
// (0, 1, 0) maps to the given surface normal direction.
inline float3 alignHemisphereWithNormal(float3 sample, float3 normal) {
    // Set the "up" vector to the normal
    float3 up = normal;

    // Find an arbitrary direction perpendicular to the normal, which becomes the
    // "right" vector.
    float3 right = normalize(cross(normal, float3(0.0072f, 1.0f, 0.0034f)));

    // Find a third vector perpendicular to the previous two, which becomes the
    // "forward" vector.
    float3 forward = cross(right, up);

    // Map the direction on the unit hemisphere to the coordinate system aligned
    // with the normal.
    return sample.x * right + sample.y * up + sample.z * forward;
}

struct Ray {
    float3 origin;
    float3 direction;
    
    float3 at(float t) const {
        return origin + t * direction;
    }
};

enum class MaterialType {
    Diffuse,
    Metallic
};

struct DiffuseMaterial {
    float3 albedo;
};

struct MetallicMaterial {
    float3 albedo;
    float fuzz;
};

struct Material {
    static Material Diffuse(float3 albedo) {
        Material mat;
        mat.type = MaterialType::Diffuse;
        mat.diffuse.albedo = albedo;
        return mat;
    }
    
    static Material Metallic(float3 albedo, float fuzz) {
        Material mat;
        mat.type = MaterialType::Metallic;
        mat.metallic.albedo = albedo;
        mat.metallic.fuzz = fuzz;
        return mat;
    }
    
    MaterialType type;
    union {
        DiffuseMaterial diffuse;
        MetallicMaterial metallic;
    };
};

struct Sphere {
    float3 center;
    float radius;
    
    Material mat;
    
    Sphere(float3 center, float radius, Material mat) : center(center), radius(radius), mat(mat) {}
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

#define NUM_SPHERES 4
constant Sphere spheres[NUM_SPHERES] = {
    Sphere(float3(0, 0, -1.2), 0.5, Material::Diffuse(float3(0.1, 0.2, 0.5))),
    Sphere(float3(0, -100.5, -1), 100, Material::Diffuse(float3(0.8, 0.8, 0))),
    Sphere(float3(-1, 0, -1), 0.5, Material::Metallic(float3(0.8, 0.8, 0.8), 0.3)),
    Sphere(float3(1, 0, -1), 0.5, Material::Metallic(float3(0.8, 0.6, 0.2), 0.5)),
};

struct RayHit {
    float t;
    int id;
};

RayHit raytrace(Ray ray) {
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
    RayHit hit;
    hit.t = minT;
    hit.id = sphereId;
    return hit;
}

kernel void rt_main(uint2 xy [[thread_position_in_grid]],
                    constant Uniforms& uniforms [[buffer(0)]],
                    texture2d<float, access::write> tex [[texture(0)]],
                    texture2d<float> prevTex [[texture(1)]],
                    texture2d<unsigned int> randomTex [[texture(2)]],
                    texture2d<float, access::read_write> bounceVisTex [[texture(3)]]) {
    uint width = tex.get_width();
    uint height = tex.get_height();
    float aspect_ratio = (float)width / (float)height;
    
    if (xy.x >= width || xy.y >= height) {
        return;
    }
    
    float2 pixel = float2(xy);
    unsigned int offset = randomTex.read(xy).x;

    // Add a random offset to the pixel coordinates for antialiasing.
    float2 r = float2(halton(offset + uniforms.frameIndex, 0),
                      halton(offset + uniforms.frameIndex, 1));
    pixel += r;
    
    float2 uv = (pixel / float2(width, height)) * 2.0 - 1.0;
    
    float3 camPos = float3(0.0, 0.0, 1.0);
    float3 target = float3(0, 0, 0);
    
    float3 forward = normalize(target - camPos);
    float3 right = cross(forward, float3(0, 1, 0));
    float3 up = cross(right, forward);
    
    Ray ray;
    ray.origin = camPos;
    ray.direction = forward + uv.x * aspect_ratio * right + uv.y * up;
    
    float3 color = float3(1);
    int bounce;
    for (bounce = 0; bounce < uniforms.maxBounces; bounce++) {
        RayHit hit = raytrace(ray);
        if (hit.id == -1) {
            color *= sky_color(ray);
            break;
        }
        float3 p = ray.at(hit.t);
        float3 n = normalize(p - spheres[hit.id].center);
        
        constant Sphere& sphere = spheres[hit.id];
        
        r = float2(halton(offset + uniforms.frameIndex, 2 + bounce * 5 + 3),
                   halton(offset + uniforms.frameIndex, 2 + bounce * 5 + 4));
        
        float3 worldSpaceSampleDirection = sampleCosineWeightedHemisphere(r);
        worldSpaceSampleDirection = alignHemisphereWithNormal(worldSpaceSampleDirection, n);
        
        float3 attenuation;
        if (sphere.mat.type == MaterialType::Diffuse) {
            constant DiffuseMaterial& mat = sphere.mat.diffuse;
            
            ray.origin = p + n * 1e-3f;
            ray.direction = n + worldSpaceSampleDirection;
            
            attenuation = mat.albedo;
        }
        else if (sphere.mat.type == MaterialType::Metallic) {
            constant MetallicMaterial& mat = sphere.mat.metallic;
            
            ray.origin = p + n * 1e-3f;
            ray.direction = reflect(ray.direction, n) + worldSpaceSampleDirection * mat.fuzz;
            
            attenuation = mat.albedo;
        }
        
        color *= attenuation;
    }
    
    if (bounce == uniforms.maxBounces) {
        color = float3(0);
    }
    
    if (true) {
        float prevBounces = bounceVisTex.read(xy).r;
        prevBounces *= uniforms.frameIndex;
        
        float bouncesf = ((float)bounce + prevBounces) / (uniforms.frameIndex + 1);
        bounceVisTex.write(bouncesf, xy);
    }
    
    // Average this frame's sample with all of the previous frames.
    if (uniforms.frameIndex > 0) {
        float3 prevColor = prevTex.read(xy).xyz;
        prevColor *= uniforms.frameIndex;

        color += prevColor;
        color /= (uniforms.frameIndex + 1);
    }
    
    tex.write(float4(color, 1.0f), xy);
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
    return float4(pow(color, 1/2.2), 1.0f);
}

#include "cmap.h"

fragment float4 visualiseBounces(VertexOut in [[stage_in]],
                                 constant Uniforms& uniforms [[buffer(0)]],
                                 texture2d<float> bounceVisTex [[texture(0)]]) {
    constexpr sampler textureSampler (mag_filter::nearest,
                                      min_filter::nearest);
    float bounces = bounceVisTex.sample(textureSampler, in.uv).r;
    return float4(viridis(bounces / uniforms.maxBounces), 1.0f);
}
