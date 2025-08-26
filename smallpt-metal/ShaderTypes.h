//
//  ShaderTypes.h
//  smallpt-metal
//
//  Created by Leo Battle on 26/08/2025.
//

#ifndef ShaderTypes_h
#define ShaderTypes_h

#include <simd/simd.h>

struct Uniforms {
    unsigned int frameIndex;
    unsigned int maxBounces;
    int visualiseBounces; // No bool in C so can't use in bridging header?
    float reflectance;
};

#endif /* ShaderTypes_h */
