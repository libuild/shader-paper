#include <metal_stdlib>
using namespace metal;

// Watermark
//
// A sheet of laid paper held up to a window. The Okta aura is its watermark
// and the Auth0 shield its countermark, made the way a papermaker makes them:
// the sheet is thinner there, so more light comes through. Nothing is printed.
//
// The picture is one function of position: how much paper the light crosses.
// Formation, fibres, laid and chain lines and the two marks all add to or take
// from that one thickness, and the colour follows from absorption.
//
// By day the light is sun and sky through leaves. From dusk a lamp is lit
// behind the sheet. Saved time moves the leaves and the lamp; the local hour
// chooses the light. One unit is the short side of the screen, about 200 mm.

// BEGIN traced outlines (python3 -I scripts/trace_watermark.py)
// One ray of the aura pointing along +x, outer radius 1; the mark is this
// ray repeated every AURA_SECTOR radians, starting at AURA_PHASE.
constant float AURA_PHASE = -0.162223f;
constant float AURA_SECTOR = 0.3490659f;
constant int AURA_RAY_COUNT = 39;
constant float2 AURA_RAY[39] = {
    float2(0.98061f, -0.11187f), float2(0.98341f, -0.11184f), float2(0.98603f, -0.11125f), float2(0.98844f, -0.11014f),
    float2(0.99055f, -0.10859f), float2(0.99231f, -0.10664f), float2(0.99365f, -0.10436f), float2(0.99452f, -0.10180f),
    float2(0.99485f, -0.09901f), float2(0.99649f, 0.03645f), float2(0.99623f, 0.03923f), float2(0.99542f, 0.04180f),
    float2(0.99412f, 0.04412f), float2(0.99239f, 0.04611f), float2(0.99031f, 0.04771f), float2(0.98792f, 0.04888f),
    float2(0.98530f, 0.04955f), float2(0.98251f, 0.04966f), float2(0.73479f, 0.03260f), float2(0.73538f, 0.07437f),
    float2(0.73512f, 0.07717f), float2(0.73429f, 0.07977f), float2(0.73298f, 0.08209f), float2(0.73124f, 0.08409f),
    float2(0.72913f, 0.08569f), float2(0.72671f, 0.08685f), float2(0.72406f, 0.08749f), float2(0.72123f, 0.08756f),
    float2(0.47611f, 0.06738f), float2(0.47820f, 0.05057f), float2(0.47970f, 0.03383f), float2(0.48062f, 0.01716f),
    float2(0.48096f, 0.00057f), float2(0.48073f, -0.01592f), float2(0.47995f, -0.03231f), float2(0.47861f, -0.04858f),
    float2(0.47672f, -0.06472f), float2(0.98063f, -0.11181f), float2(0.98064f, -0.11187f)
};
// The four pieces of the shield, centred, half height 1.
constant int SHIELD_TOP_LEFT_COUNT = 69;
constant float2 SHIELD_TOP_LEFT[69] = {
    float2(-0.67363f, 0.14584f), float2(-0.64499f, 0.15149f), float2(-0.61675f, 0.15831f), float2(-0.58896f, 0.16627f),
    float2(-0.56162f, 0.17534f), float2(-0.53476f, 0.18551f), float2(-0.50841f, 0.19675f), float2(-0.48258f, 0.20903f),
    float2(-0.45730f, 0.22233f), float2(-0.43259f, 0.23663f), float2(-0.40848f, 0.25189f), float2(-0.38498f, 0.26811f),
    float2(-0.36212f, 0.28525f), float2(-0.33993f, 0.30329f), float2(-0.31841f, 0.32220f), float2(-0.29761f, 0.34197f),
    float2(-0.27754f, 0.36256f), float2(-0.25822f, 0.38396f), float2(-0.23967f, 0.40613f), float2(-0.22193f, 0.42906f),
    float2(-0.20500f, 0.45271f), float2(-0.18892f, 0.47708f), float2(-0.17370f, 0.50212f), float2(-0.15938f, 0.52782f),
    float2(-0.14596f, 0.55416f), float2(-0.13348f, 0.58110f), float2(-0.12196f, 0.60863f), float2(-0.11141f, 0.63672f),
    float2(-0.10187f, 0.66534f), float2(-0.09336f, 0.69448f), float2(-0.08589f, 0.72411f), float2(-0.07949f, 0.75420f),
    float2(-0.07419f, 0.78472f), float2(-0.04953f, 0.94418f), float2(-0.04905f, 0.95552f), float2(-0.05097f, 0.96622f),
    float2(-0.05502f, 0.97598f), float2(-0.06093f, 0.98447f), float2(-0.06844f, 0.99142f), float2(-0.07727f, 0.99650f),
    float2(-0.08716f, 0.99941f), float2(-0.09783f, 0.99985f), float2(-0.14157f, 0.99551f), float2(-0.18487f, 0.98982f),
    float2(-0.22761f, 0.98292f), float2(-0.26965f, 0.97494f), float2(-0.35117f, 0.95629f), float2(-0.42842f, 0.93497f),
    float2(-0.50040f, 0.91205f), float2(-0.56612f, 0.88863f), float2(-0.62457f, 0.86578f), float2(-0.67476f, 0.84461f),
    float2(-0.69596f, 0.83329f), float2(-0.71504f, 0.81899f), float2(-0.73176f, 0.80203f), float2(-0.74593f, 0.78275f),
    float2(-0.75732f, 0.76149f), float2(-0.76571f, 0.73858f), float2(-0.77091f, 0.71434f), float2(-0.77269f, 0.68913f),
    float2(-0.77269f, 0.18510f), float2(-0.77157f, 0.17436f), float2(-0.76838f, 0.16452f), float2(-0.76337f, 0.15581f),
    float2(-0.75682f, 0.14849f), float2(-0.74898f, 0.14278f), float2(-0.74012f, 0.13892f), float2(-0.73049f, 0.13715f),
    float2(-0.72035f, 0.13771f)
};
constant int SHIELD_TOP_RIGHT_COUNT = 69;
constant float2 SHIELD_TOP_RIGHT[69] = {
    float2(0.07418f, 0.78475f), float2(0.07948f, 0.75422f), float2(0.08588f, 0.72413f), float2(0.09335f, 0.69450f),
    float2(0.10186f, 0.66537f), float2(0.11140f, 0.63674f), float2(0.12195f, 0.60865f), float2(0.13347f, 0.58113f),
    float2(0.14595f, 0.55418f), float2(0.15936f, 0.52785f), float2(0.17369f, 0.50215f), float2(0.18891f, 0.47711f),
    float2(0.20499f, 0.45274f), float2(0.22191f, 0.42909f), float2(0.23966f, 0.40616f), float2(0.25821f, 0.38399f),
    float2(0.27753f, 0.36259f), float2(0.29760f, 0.34200f), float2(0.31840f, 0.32224f), float2(0.33992f, 0.30332f),
    float2(0.36211f, 0.28528f), float2(0.38497f, 0.26814f), float2(0.40847f, 0.25193f), float2(0.43259f, 0.23666f),
    float2(0.45729f, 0.22236f), float2(0.48258f, 0.20906f), float2(0.50840f, 0.19678f), float2(0.53476f, 0.18554f),
    float2(0.56162f, 0.17537f), float2(0.58896f, 0.16629f), float2(0.61675f, 0.15833f), float2(0.64499f, 0.15151f),
    float2(0.67363f, 0.14586f), float2(0.72035f, 0.13771f), float2(0.73049f, 0.13715f), float2(0.74012f, 0.13891f),
    float2(0.74898f, 0.14277f), float2(0.75682f, 0.14848f), float2(0.76337f, 0.15581f), float2(0.76838f, 0.16451f),
    float2(0.77157f, 0.17435f), float2(0.77269f, 0.18510f), float2(0.77269f, 0.68913f), float2(0.77091f, 0.71435f),
    float2(0.76571f, 0.73858f), float2(0.75732f, 0.76150f), float2(0.74593f, 0.78276f), float2(0.73176f, 0.80203f),
    float2(0.71504f, 0.81899f), float2(0.69596f, 0.83329f), float2(0.67476f, 0.84461f), float2(0.62457f, 0.86581f),
    float2(0.56610f, 0.88867f), float2(0.50037f, 0.91209f), float2(0.42838f, 0.93500f), float2(0.35112f, 0.95632f),
    float2(0.26961f, 0.97495f), float2(0.22757f, 0.98293f), float2(0.18484f, 0.98982f), float2(0.14155f, 0.99551f),
    float2(0.09782f, 0.99985f), float2(0.08715f, 0.99942f), float2(0.07726f, 0.99652f), float2(0.06842f, 0.99145f),
    float2(0.06090f, 0.98452f), float2(0.05498f, 0.97603f), float2(0.05093f, 0.96627f), float2(0.04902f, 0.95555f),
    float2(0.04953f, 0.94417f)
};
constant int SHIELD_BOTTOM_RIGHT_COUNT = 75;
constant float2 SHIELD_BOTTOM_RIGHT[75] = {
    float2(0.67364f, -0.01219f), float2(0.64499f, -0.01784f), float2(0.61676f, -0.02466f), float2(0.58896f, -0.03261f),
    float2(0.56162f, -0.04169f), float2(0.53477f, -0.05186f), float2(0.50841f, -0.06309f), float2(0.48258f, -0.07538f),
    float2(0.45730f, -0.08868f), float2(0.43260f, -0.10297f), float2(0.40848f, -0.11824f), float2(0.38498f, -0.13446f),
    float2(0.36213f, -0.15160f), float2(0.33993f, -0.16964f), float2(0.31842f, -0.18855f), float2(0.29762f, -0.20832f),
    float2(0.27754f, -0.22891f), float2(0.25822f, -0.25031f), float2(0.23968f, -0.27248f), float2(0.22193f, -0.29541f),
    float2(0.20500f, -0.31906f), float2(0.18892f, -0.34343f), float2(0.17371f, -0.36847f), float2(0.15938f, -0.39417f),
    float2(0.14596f, -0.42051f), float2(0.13348f, -0.44745f), float2(0.12196f, -0.47498f), float2(0.11142f, -0.50307f),
    float2(0.10188f, -0.53169f), float2(0.09336f, -0.56083f), float2(0.08589f, -0.59046f), float2(0.07949f, -0.62054f),
    float2(0.07419f, -0.65107f), float2(0.04346f, -0.96229f), float2(0.04383f, -0.97238f), float2(0.04675f, -0.98137f),
    float2(0.05175f, -0.98895f), float2(0.05839f, -0.99479f), float2(0.06619f, -0.99858f), float2(0.07469f, -1.00000f),
    float2(0.08344f, -0.99872f), float2(0.09197f, -0.99444f), float2(0.09253f, -0.99408f), float2(0.13145f, -0.96548f),
    float2(0.17522f, -0.93181f), float2(0.22290f, -0.89328f), float2(0.27354f, -0.85008f), float2(0.32620f, -0.80241f),
    float2(0.37994f, -0.75046f), float2(0.43382f, -0.69442f), float2(0.48688f, -0.63450f), float2(0.53820f, -0.57090f),
    float2(0.56291f, -0.53777f), float2(0.58682f, -0.50380f), float2(0.60983f, -0.46900f), float2(0.63181f, -0.43340f),
    float2(0.65265f, -0.39702f), float2(0.67222f, -0.35990f), float2(0.69041f, -0.32205f), float2(0.70710f, -0.28350f),
    float2(0.72218f, -0.24427f), float2(0.73552f, -0.20439f), float2(0.74701f, -0.16388f), float2(0.75653f, -0.12276f),
    float2(0.76396f, -0.08107f), float2(0.76919f, -0.03882f), float2(0.76905f, -0.03068f), float2(0.76720f, -0.02313f),
    float2(0.76383f, -0.01638f), float2(0.75918f, -0.01063f), float2(0.75346f, -0.00610f), float2(0.74688f, -0.00299f),
    float2(0.73967f, -0.00151f), float2(0.73203f, -0.00186f), float2(0.67371f, -0.01206f)
};
constant int SHIELD_BOTTOM_LEFT_COUNT = 73;
constant float2 SHIELD_BOTTOM_LEFT[73] = {
    float2(-0.07410f, -0.65076f), float2(-0.07940f, -0.62024f), float2(-0.08580f, -0.59015f), float2(-0.09326f, -0.56052f),
    float2(-0.10178f, -0.53138f), float2(-0.11132f, -0.50276f), float2(-0.12186f, -0.47467f), float2(-0.13338f, -0.44714f),
    float2(-0.14586f, -0.42020f), float2(-0.15928f, -0.39387f), float2(-0.17360f, -0.36817f), float2(-0.18882f, -0.34312f),
    float2(-0.20490f, -0.31876f), float2(-0.22183f, -0.29510f), float2(-0.23958f, -0.27218f), float2(-0.25812f, -0.25001f),
    float2(-0.27744f, -0.22861f), float2(-0.29752f, -0.20802f), float2(-0.31832f, -0.18826f), float2(-0.33983f, -0.16934f),
    float2(-0.36203f, -0.15130f), float2(-0.38489f, -0.13416f), float2(-0.40839f, -0.11794f), float2(-0.43250f, -0.10268f),
    float2(-0.45721f, -0.08838f), float2(-0.48249f, -0.07508f), float2(-0.50832f, -0.06279f), float2(-0.53467f, -0.05156f),
    float2(-0.56153f, -0.04139f), float2(-0.58887f, -0.03231f), float2(-0.61667f, -0.02435f), float2(-0.64490f, -0.01753f),
    float2(-0.67354f, -0.01188f), float2(-0.73626f, -0.00085f), float2(-0.74306f, -0.00052f), float2(-0.74949f, -0.00183f),
    float2(-0.75535f, -0.00461f), float2(-0.76046f, -0.00866f), float2(-0.76461f, -0.01379f), float2(-0.76763f, -0.01982f),
    float2(-0.76931f, -0.02657f), float2(-0.76947f, -0.03384f), float2(-0.76443f, -0.07632f), float2(-0.75714f, -0.11825f),
    float2(-0.74771f, -0.15959f), float2(-0.73628f, -0.20033f), float2(-0.72295f, -0.24044f), float2(-0.70785f, -0.27990f),
    float2(-0.69110f, -0.31867f), float2(-0.67282f, -0.35674f), float2(-0.65313f, -0.39407f), float2(-0.63215f, -0.43065f),
    float2(-0.61000f, -0.46646f), float2(-0.58679f, -0.50145f), float2(-0.56266f, -0.53562f), float2(-0.53772f, -0.56893f),
    float2(-0.48588f, -0.63290f), float2(-0.43225f, -0.69315f), float2(-0.37778f, -0.74948f), float2(-0.32344f, -0.80170f),
    float2(-0.27019f, -0.84960f), float2(-0.21898f, -0.89300f), float2(-0.17079f, -0.93169f), float2(-0.12657f, -0.96546f),
    float2(-0.08729f, -0.99413f), float2(-0.07950f, -0.99806f), float2(-0.07151f, -0.99930f), float2(-0.06375f, -0.99814f),
    float2(-0.05664f, -0.99484f), float2(-0.05060f, -0.98967f), float2(-0.04604f, -0.98289f), float2(-0.04338f, -0.97477f),
    float2(-0.04305f, -0.96559f)
};
// END traced outlines

struct Varying {
    float4 position [[position]];
    float2 uv;
};

vertex Varying vertex_main(uint id [[vertex_id]]) {
    float2 uv = float2(float((id << 1u) & 2u), float(id & 2u));
    Varying out;
    out.position = float4(uv * 2.0f - 1.0f, 0.0f, 1.0f);
    out.uv = uv;
    return out;
}

// ---------------------------------------------------------------- noise

static uint pcg(uint v) {
    uint state = v * 747796405u + 2891336453u;
    uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}

// Two independent values in [0, 1) for a lattice cell.
static float2 hash2(int2 cell) {
    uint a = pcg(uint(cell.x) ^ pcg(uint(cell.y) + 0x9e3779b9u));
    return float2(float(a & 0xffffu), float(a >> 16u)) * (1.0f / 65536.0f);
}

static float2 gradient(int2 cell) {
    return hash2(cell) * 2.0f - 1.0f;
}

// Gradient noise in about [-0.7, 0.7].
static float gnoise(float2 p) {
    float2 base = floor(p);
    float2 f = p - base;
    float2 u = f * f * f * (f * (f * 6.0f - 15.0f) + 10.0f);
    int2 c = int2(base);
    float a = dot(gradient(c), f);
    float b = dot(gradient(c + int2(1, 0)), f - float2(1.0f, 0.0f));
    float d = dot(gradient(c + int2(0, 1)), f - float2(0.0f, 1.0f));
    float e = dot(gradient(c + int2(1, 1)), f - float2(1.0f, 1.0f));
    return mix(mix(a, b, u.x), mix(d, e, u.x), u.y);
}

// Detail finer than about two pixels is left out rather than aliased.
static float resolved(float cyclesPerUnit, float px) {
    return smoothstep(0.50f, 0.16f, cyclesPerUnit * px);
}

// ---------------------------------------------------------------- marks

static float sdPolygon(constant float2 *v, int count, float2 p) {
    float d = dot(p - v[0], p - v[0]);
    float sign = 1.0f;
    for (int i = 0, j = count - 1; i < count; j = i, ++i) {
        float2 e = v[j] - v[i];
        float2 w = p - v[i];
        float2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0f, 1.0f);
        d = min(d, dot(b, b));
        bool3 c = bool3(p.y >= v[i].y, p.y < v[j].y, e.x * w.y > e.y * w.x);
        if (all(c) || all(!c)) sign = -sign;
    }
    return sign * sqrt(d);
}

// Signed distance to the aura, outer radius 1. Exact near the rays; a lower
// bound far from them, which is all the soft edges need.
static float sdAura(float2 p) {
    float r = length(p);
    if (r < 0.42f) return 0.476f - r;
    if (r > 1.06f) return r - 0.997f;
    float a = atan2(p.y, p.x) - AURA_PHASE;
    float local = a - AURA_SECTOR * round(a / AURA_SECTOR);
    float d = sdPolygon(AURA_RAY, AURA_RAY_COUNT, r * float2(cos(local), sin(local)));
    // The gap between two rays is not radial, so also measure the nearer neighbour.
    float next = local - (local >= 0.0f ? AURA_SECTOR : -AURA_SECTOR);
    return min(d, sdPolygon(AURA_RAY, AURA_RAY_COUNT, r * float2(cos(next), sin(next))));
}

// Signed distance to the shield, half height 1.
static float sdShield(float2 p) {
    float2 box = abs(p) - float2(0.78f, 1.0f);
    float outside = length(max(box, 0.0f));
    if (outside > 0.12f) return outside;
    float d = (p.y > 0.0f)
        ? (p.x < 0.0f ? sdPolygon(SHIELD_TOP_LEFT, SHIELD_TOP_LEFT_COUNT, p)
                      : sdPolygon(SHIELD_TOP_RIGHT, SHIELD_TOP_RIGHT_COUNT, p))
        : (p.x < 0.0f ? sdPolygon(SHIELD_BOTTOM_LEFT, SHIELD_BOTTOM_LEFT_COUNT, p)
                      : sdPolygon(SHIELD_BOTTOM_RIGHT, SHIELD_BOTTOM_RIGHT_COUNT, p));
    return d;
}

// ---------------------------------------------------------------- paper

// A few fibres long enough to see, lying where they fell.
static float strands(float2 q, float px) {
    const float cell = 0.050f;
    int2 base = int2(floor(q / cell));
    float width = max(0.00042f, 0.55f * px);
    float sum = 0.0f;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            int2 c = base + int2(x, y);
            float2 h = hash2(c + int2(311, 17));
            float2 k = hash2(c + int2(-57, 233));
            if (k.x > 0.62f) continue;
            float2 centre = (float2(c) + 0.30f + 0.40f * h) * cell;
            float angle = 6.2831853f * k.y;
            float2 along = float2(cos(angle), sin(angle));
            float2 d = q - centre;
            float a = dot(d, along), b = dot(d, float2(-along.y, along.x));
            float reach = cell * (0.16f + 0.44f * h.x);
            b -= (h.y - 0.5f) * 0.9f * (a * a - reach * reach) / reach;
            float gap = length(float2(max(abs(a) - reach, 0.0f), b));
            float weight = (k.x < 0.40f ? 1.0f : -0.7f) * (0.45f + 0.55f * h.y);
            sum += weight * smoothstep(width * 1.9f, width * 0.35f, gap) * (0.00042f / width);
        }
    }
    return sum;
}

// How much paper the light has to cross here, about 1.
static float sheet(float2 q, float2 extent, float px, thread float &laidRelief) {
    // Formation: pulp settles in soft clouds from a hand down to a hair.
    float2 w = q + 0.010f * float2(gnoise(q * 8.0f + 2.3f), gnoise(q * 8.0f + 6.9f));
    const float2x2 turn = float2x2(float2(0.80f, 0.60f), float2(-0.60f, 0.80f));
    float formation = 0.30f * gnoise(w * 15.0f);
    w = turn * w;
    formation += 0.34f * gnoise(w * 36.0f + 9.4f) * resolved(36.0f, px);
    w = turn * w;
    formation += 0.30f * gnoise(w * 82.0f + 5.8f) * resolved(82.0f, px);
    w = turn * w;
    formation += 0.27f * gnoise(w * 185.0f + 1.2f) * resolved(185.0f, px);
    w = turn * w;
    formation += 0.22f * gnoise(w * 410.0f + 7.7f) * resolved(410.0f, px);

    // The felt of short fibres, lying every way.
    float felt = 0.0f;
    for (int i = 0; i < 4; ++i) {
        float angle = 0.35f + 0.7853982f * float(i);
        float2 along = float2(cos(angle), sin(angle));
        float2 f = float2(dot(q, along), dot(q, float2(-along.y, along.x)));
        float n = gnoise(f * float2(21.0f, 205.0f) + 17.0f * float(i));
        float strand = 1.0f - min(abs(n) * 3.0f, 1.0f);
        felt += (i % 2 == 0 ? 1.0f : -0.85f) * strand * strand;
    }
    felt *= resolved(205.0f, px);

    // Laid lines: the mould's fine wires. Each has its own weight, and none
    // is quite straight.
    const float laidPerUnit = 125.0f;
    float line = q.y * laidPerUnit + 0.30f * gnoise(q * float2(3.6f, 9.0f) + 21.0f);
    float index = floor(line);
    float across = line - index;
    float weight = (0.80f + 0.40f * hash2(int2(int(index), 913)).x)
                 * (0.85f + 0.50f * gnoise(q * float2(1.7f, 2.9f) + 40.0f));
    float laidSeen = resolved(laidPerUnit * 1.2f, px);
    float wire = (0.5f - 0.5f * cos(6.2831853f * across)) * weight;
    float laid = (wire - 0.5f) * laidSeen;
    laidRelief = sin(6.2831853f * across) * weight * laidSeen;

    // Chain lines: the heavier wires the laid wires are sewn to, a thumb's
    // length apart. Pulp gathers along both sides of each.
    const float chainSpacing = 0.142f;
    float chainIndex = round(q.x / chainSpacing);
    float chainOffset = (hash2(int2(int(chainIndex), 77)).x - 0.5f) * 0.09f
                      + 0.040f * gnoise(float2(chainIndex * 7.31f, q.y * 1.3f));
    float chainDistance = (q.x / chainSpacing - chainIndex - chainOffset) * chainSpacing;
    float chainWidth = max(0.00150f, 0.9f * px);
    float chainLine = exp(-0.5f * chainDistance * chainDistance / (chainWidth * chainWidth));
    chainLine *= (0.70f + 0.60f * gnoise(float2(chainIndex * 3.1f, q.y * 14.0f))) * (0.00150f / chainWidth);
    float chainShadow = exp(-0.5f * chainDistance * chainDistance / (0.0095f * 0.0095f));

    // The marks. Wire sewn to the mould leaves the sheet thinner over the
    // design and pushes a little pulp to its edge.
    float ragged = 0.0011f * gnoise(q * 95.0f + 13.0f) * resolved(95.0f, px);
    const float auraRadius = 0.215f;
    float auraDistance = sdAura(q / auraRadius) * auraRadius + ragged;
    const float shieldHalfHeight = 0.046f;
    float2 shieldCentre = float2(extent.x - 0.150f, -extent.y + 0.140f);
    float shieldDistance = sdShield((q - shieldCentre) / shieldHalfHeight) * shieldHalfHeight + 0.6f * ragged;
    float edge = max(0.0026f, 1.2f * px);
    float aura = smoothstep(edge, -edge, auraDistance);
    float shield = smoothstep(edge * 0.6f, -edge * 0.6f, shieldDistance);
    float nearest = min(auraDistance, shieldDistance);
    float rim = exp(-0.5f * pow((nearest - 0.0046f) / 0.0032f, 2.0f)) * step(0.0f, nearest);
    float uneven = 1.0f + 0.9f * formation;

    return 1.0f
        + 0.185f * formation
        + 0.034f * felt
        + 0.040f * strands(q, px)
        - 0.075f * laid
        - 0.140f * chainLine
        + 0.058f * chainShadow
        - 0.215f * aura * uneven
        - 0.190f * shield * uneven
        + 0.034f * rim;
}

// ---------------------------------------------------------------- light

static float sdVesica(float2 p, float halfLength, float halfWidth) {
    float r = 0.5f * (halfLength * halfLength / halfWidth + halfWidth);
    float d = r - halfWidth;
    p = abs(p);
    return ((p.y - halfLength) * d > p.x * halfLength)
        ? length(p - float2(0.0f, halfLength))
        : length(p - float2(-d, 0.0f)) - r;
}

// Where the branch reaches: thick at the upper left, thinning toward the middle.
static float canopy(float2 q, float2 extent) {
    float2 n = q / extent;
    float reach = 0.5f * (n.y - n.x)
                + 0.26f * sin(q.x * 4.1f + 1.3f) * sin(q.y * 3.3f + 0.4f)
                + 0.12f * sin(q.x * 8.7f - q.y * 6.1f + 2.0f);
    return smoothstep(0.02f, 0.80f, reach);
}

// The sun let through one layer of slender leaves, 0 to 1. Leaves far from
// the sheet cast a wide, weak blur; near ones keep their shape.
static float leaves(float2 q, float2 extent, float t, float cell, float blur, int seed) {
    int2 base = int2(floor(q / cell));
    float light = 1.0f;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            int2 c = base + int2(x, y);
            float2 h = hash2(c + int2(seed * 37, seed * 91));
            float2 k = hash2(c + int2(101 + seed * 53, 7 - seed * 29));
            float2 home = (float2(c) + 0.5f) * cell;
            if (k.y > 1.25f * canopy(home, extent) - 0.10f) continue;
            // The whole spray leans with the air; each leaf also turns a little.
            float2 sway = 0.012f * float2(sin(t * 0.31f + home.y * 3.0f), sin(t * 0.23f + home.x * 2.0f))
                        + 0.006f * float2(sin(t * (0.6f + 0.5f * h.x) + 6.2831853f * h.y),
                                          sin(t * (0.5f + 0.4f * h.y) + 6.2831853f * k.x));
            float2 centre = home + 0.40f * cell * (h * 2.0f - 1.0f) + sway;
            float hang = -1.15f + 0.55f * sin(home.x * 5.3f + home.y * 3.1f + float(seed) * 2.4f) + 1.5f * (k.x - 0.5f)
                       + 0.09f * sin(t * (0.42f + 0.35f * k.x) + 6.2831853f * h.x);
            float2 axis = float2(cos(hang), sin(hang));
            float2 d = q - centre;
            float2 local = float2(dot(d, float2(-axis.y, axis.x)), dot(d, axis));
            float halfLength = cell * (0.34f + 0.20f * h.x);
            float gap = sdVesica(local, halfLength, halfLength * (0.24f + 0.10f * h.y));
            light *= 1.0f - 0.94f * smoothstep(blur, -blur, gap);
        }
    }
    return light;
}

fragment float4 fragment_main(Varying in [[stage_in]],
                              constant float &time [[buffer(0)]],
                              constant float &localHour [[buffer(1)]]) {
    float2 resolution = 1.0f / max(float2(abs(dfdx(in.uv.x)), abs(dfdy(in.uv.y))), 1e-6f);
    float px = 1.0f / min(resolution.x, resolution.y);
    float2 extent = 0.5f * resolution * px;
    float2 q = (in.uv - 0.5f) * resolution * px;

    float laidRelief;
    float thickness = sheet(q, extent, px, laidRelief);
    // Cotton rag absorbs blue first, so thicker paper is both darker and warmer.
    float3 transmittance = exp(-thickness * float3(0.40f, 0.47f, 0.62f));

    // The local hour chooses the light. Dawn runs 06:30 to 09:00 and dusk
    // 17:00 to 20:30: first the sky, then a low gold sun, then white daylight.
    float day = smoothstep(6.5f, 9.0f, localHour) * (1.0f - smoothstep(17.0f, 20.5f, localHour));
    float sunUp = smoothstep(0.15f, 0.55f, day);
    float high = smoothstep(0.55f, 1.0f, day);
    float golden = sunUp * (1.0f - high);
    float3 sky = mix(float3(0.016f, 0.022f, 0.040f), float3(0.200f, 0.250f, 0.390f), smoothstep(0.0f, 0.25f, day));
    sky = mix(sky, float3(0.640f, 0.570f, 0.580f), smoothstep(0.25f, 0.55f, day));
    sky = mix(sky, float3(0.790f, 0.790f, 0.800f), high);
    float3 sunColour = mix(float3(1.240f, 0.950f, 0.650f), float3(1.130f, 1.085f, 0.990f), high);

    // Sun through a spray of leaves. A low sun throws their shadows further
    // across the sheet, softens them, and is strongest toward its own side.
    float2 thrown = q + golden * float2(-0.10f, 0.05f);
    float sun = leaves(thrown, extent, time, 0.300f, 0.085f + 0.03f * golden, 0)
              * leaves(thrown + 0.07f, extent, time * 1.17f, 0.215f, 0.036f + 0.02f * golden, 1)
              * leaves(thrown - 0.04f, extent, time * 0.91f, 0.165f, 0.015f + 0.02f * golden, 2);
    float glow = 1.0f + 0.26f * golden * dot(q / extent, float2(-0.94f, 0.34f));
    float cloud = 1.0f + 0.045f * sin(time * 0.045f) + 0.025f * sin(time * 0.021f + 1.7f);
    float3 behind = cloud * mix(sky, sunColour * glow, sunUp * sun);

    // From dusk to dawn, a lamp a hand's width behind the sheet.
    float lamp = 1.0f - smoothstep(0.12f, 0.50f, day);
    float2 lampCentre = float2(-0.085f, -0.060f) + 0.004f * float2(sin(time * 0.13f), cos(time * 0.11f));
    float reach = length(q - lampCentre) / 0.25f;
    float pool = pow(1.0f + reach * reach, -1.5f);
    float breath = 1.0f + 0.030f * sin(time * 0.37f) + 0.018f * sin(time * 0.83f + 1.3f);
    behind += lamp * breath * pool * float3(1.25f, 0.80f, 0.42f);

    // A little room light on the near face shows the tooth and the laid ribs.
    float tooth = gnoise(q * 330.0f) * resolved(330.0f, px);
    float relief = 1.0f + 0.20f * laidRelief + 0.30f * tooth;
    float3 room = mix(float3(0.0045f, 0.0055f, 0.0090f), float3(0.085f, 0.084f, 0.081f), day);
    float3 colour = behind * transmittance + float3(0.82f, 0.79f, 0.72f) * room * relief;

    // The eye's own falloff toward the corners.
    colour *= 1.0f - 0.07f * smoothstep(0.55f, 1.40f, length(q / extent));
    return float4(colour, 1.0f);
}
