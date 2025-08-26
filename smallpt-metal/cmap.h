#ifndef CMAP_H
#define CMAP_H
#ifdef __METAL_VERSION__
#define CMAP_CONST constant
#else
#define CMAP_CONST const
#define saturate(x) ((x) < 0 ? 0 : (x) > 1 ? 1 : (x))
#define mix(x, y, a) ((x) + ((y) - (x)) * (a))
#endif

float3 _cmap_piecewise_linear(float x, CMAP_CONST float3* table, int n) {
    float scaled = saturate(x) * (n - 1);
    int i = (int)scaled;
    float t = scaled - i;
    return mix(table[i], table[i + 1], t);
}

CMAP_CONST float3 _table_viridis[] = {
    float3(0.267004, 0.004874, 0.329415),
    float3(0.277018, 0.050344, 0.375715),
    float3(0.282327, 0.094955, 0.417331),
    float3(0.282884, 0.13592, 0.453427),
    float3(0.278012, 0.180367, 0.486697),
    float3(0.269308, 0.218818, 0.509577),
    float3(0.257322, 0.25613, 0.526563),
    float3(0.243113, 0.292092, 0.538516),
    float3(0.225863, 0.330805, 0.547314),
    float3(0.210503, 0.363727, 0.552206),
    float3(0.19586, 0.395433, 0.555276),
    float3(0.182256, 0.426184, 0.55712),
    float3(0.168126, 0.459988, 0.558082),
    float3(0.15627, 0.489624, 0.557936),
    float3(0.144759, 0.519093, 0.556572),
    float3(0.133743, 0.548535, 0.553541),
    float3(0.123463, 0.581687, 0.547445),
    float3(0.119423, 0.611141, 0.538982),
    float3(0.12478, 0.640461, 0.527068),
    float3(0.143303, 0.669459, 0.511215),
    float3(0.180653, 0.701402, 0.488189),
    float3(0.226397, 0.728888, 0.462789),
    float3(0.281477, 0.755203, 0.432552),
    float3(0.344074, 0.780029, 0.397381),
    float3(0.421908, 0.805774, 0.35191),
    float3(0.496615, 0.826376, 0.306377),
    float3(0.575563, 0.844566, 0.256415),
    float3(0.657642, 0.860219, 0.203082),
    float3(0.751884, 0.874951, 0.143228),
    float3(0.83527, 0.886029, 0.102646),
    float3(0.916242, 0.896091, 0.100717),
    float3(0.993248, 0.906157, 0.143936),
};

float3 viridis(float x) {
    return _cmap_piecewise_linear(x, _table_viridis, sizeof(_table_viridis) / sizeof(float3));
}

#endif
