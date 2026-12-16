// UrhoX / Urho3D GLSL Shader Port: Real-Time 3D Pixel-Quantized Holographic Card
// 1:1 optical math parity with godot_client/shaders/pixel_holo_card.gdshader
// Intended for TapTap制造 UrhoX custom Technique / Material pipeline.

#include "Uniforms.glsl"
#include "Samplers.glsl"
#include "Transform.glsl"

varying vec2 vTexCoord;
varying vec3 vWorldPos;
varying vec3 vNormal;
varying vec4 vTangent;

#ifdef COMPILEVS
void VS()
{
    mat4 modelMatrix = iModelMatrix;
    vec3 worldPos = GetWorldPos(modelMatrix);
    gl_Position = GetClipPos(worldPos);
    vWorldPos = worldPos;
    vTexCoord = GetTexCoord(iTexCoord);
    vNormal = GetWorldNormal(modelMatrix);
    vTangent = GetWorldTangent(modelMatrix);
}
#endif

#ifdef COMPILEPS
// Sampler bindings:
// sDiffMap (0) = card_tex, sNormalMap (1) = foil_mask_tex,
// sSpecMap (2) = pattern_tex, sEmissiveMap (3) = palette_tex (1D LUT), sEnvMap (4) = wear_tex
uniform int cHoloMode;
uniform float cHoloStrength;
uniform float cPatternFreq;
uniform float cPaletteSteps;
uniform float cParallaxDepth;
uniform float cGrime;
uniform float cCrease;
uniform float cWhitening;
uniform float cPolish;

void PS()
{
    vec2 pixelGrid = vec2(96.0, 128.0);
    vec2 pUV = (floor(vTexCoord * pixelGrid) + 0.5) / pixelGrid;

    vec3 N = normalize(vNormal);
    vec3 T = normalize(vTangent.xyz);
    vec3 B = cross(N, T) * vTangent.w;
    vec3 V = normalize(cCameraPosPS - vWorldPos);

    vec3 vTS = normalize(vec3(dot(V, T), dot(V, B), max(dot(V, N), 0.25)));
    vec2 holoUV = pUV - (vTS.xy / max(vTS.z, 0.3)) * cParallaxDepth;
    holoUV = (floor(holoUV * pixelGrid) + 0.5) / pixelGrid;

    vec4 baseCol = texture2D(sDiffMap, pUV);
    vec3 mask = texture2D(sNormalMap, pUV).rgb;
    float pat = texture2D(sSpecMap, holoUV * cPatternFreq).r;
    vec3 wear = texture2D(sEnvMap, pUV).rgb;

    float foilW = (cHoloMode >= 3) ? max(mask.r, (cHoloMode >= 4 ? mask.g : 0.0)) : mask.b;
    float ndotv = clamp(dot(N, V), 0.0, 1.0);
    float azim = atan(vTS.y, vTS.x) / 6.2831853;
    float creaseF = wear.g * cCrease;

    float phase = fract(pat * 1.15 + ndotv * 1.65 + azim * 0.85 + creaseF * 0.45);
    float qPhase = (floor(phase * cPaletteSteps) + 0.5) / cPaletteSteps;
    vec3 holoRGB = texture2D(sEmissiveMap, vec2(qPhase, 0.5)).rgb;

    vec3 litCol = baseCol.rgb;
    if (cHoloMode > 0)
    {
        float luma = dot(litCol, vec3(0.299, 0.587, 0.114));
        float keepInk = smoothstep(0.08, 0.22, luma);
        litCol = mix(litCol, litCol * 0.62 + holoRGB * 0.68, foilW * cHoloStrength * (0.45 + 0.55 * cPolish) * keepInk);
    }

    // Physical wear overlays (grime, crease, edge whitening)
    litCol = mix(litCol, vec3(0.56, 0.50, 0.36), step(0.35, wear.r) * cGrime * 0.62);
    litCol = mix(litCol, vec3(0.92, 0.90, 0.84), step(0.55, wear.g) * cCrease * 0.75);
    litCol = mix(litCol, vec3(0.94, 0.93, 0.88), step(0.45, wear.b * cWhitening));

    gl_FragColor = vec4(litCol, baseCol.a);
}
#endif
