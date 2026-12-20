#define THREAD_GROUP_SIZE 64

struct PushConstants
{
    uint Iterations;
    uint ElementCount;
    uint ThreadStride;
    uint Pad;
};
[[vk::push_constant]] ConstantBuffer<PushConstants> pc;

[[vk::binding(0)]] RWStructuredBuffer<float> g_Out;
[[vk::binding(1)]] RWStructuredBuffer<float> g_In;

[numthreads(THREAD_GROUP_SIZE, 1, 1)]
void AluProbeCS(uint3 tid : SV_DispatchThreadID)
{
    uint i = tid.x;

    float a0 = (float)i * 0.123f + 1.0f;
    float a1 = (float)i * 0.456f + 2.0f;
    float a2 = (float)i * 0.789f + 3.0f;
    float a3 = (float)i * 0.321f + 4.0f;
    float a4 = (float)i * 0.654f + 5.0f;
    float a5 = (float)i * 0.987f + 6.0f;
    float a6 = (float)i * 0.213f + 7.0f;
    float a7 = (float)i * 0.546f + 8.0f;

    uint iterations = pc.Iterations;
    for (uint k = 0; k < iterations; k++)
    {
        a0 = mad(a0, 0.9999f, 0.1f);
        a1 = mad(a1, 0.9999f, 0.2f);
        a2 = mad(a2, 0.9999f, 0.3f);
        a3 = mad(a3, 0.9999f, 0.4f);
        a4 = mad(a4, 0.9999f, 0.5f);
        a5 = mad(a5, 0.9999f, 0.6f);
        a6 = mad(a6, 0.9999f, 0.7f);
        a7 = mad(a7, 0.9999f, 0.8f);
    }

    g_Out[i] = a0 + a1 + a2 + a3 + a4 + a5 + a6 + a7;
}

[numthreads(THREAD_GROUP_SIZE, 1, 1)]
void BandwidthProbeCS(uint3 tid : SV_DispatchThreadID)
{
    uint gid = tid.x;
    uint n = pc.ElementCount;
    uint stride = pc.ThreadStride;

    float acc = 0.0f;
    for (uint idx = gid; idx < n; idx += stride)
        acc += g_In[idx];

    g_Out[gid] = acc;
}
