Shader "PRC/Eyebrow"
{
    Properties
    {
        [Header(Eyebrow Textures)]
        [Space(8)]
        _BaseColorMap ("Eyebrow Base Color (RGBA)", 2D) = "white" {}
        _T_Normal ("Eyebrow Normal Map", 2D) = "bump" {}
        _S_Normal ("Normal Scale", Range(0, 2)) = 0.35
        _T_Rmom ("RMOM Map", 2D) = "white" {}
        _T_AO ("AO Map", 2D) = "white" {}
        _S_AO ("AO Strength", Range(0, 1)) = 0.18

        [Space(14)]
        [Header(Warm Natural Brow Color)]
        _BrowColor ("Main Brow Color", Color) = (0.36, 0.27, 0.21, 1)
        _RootColor ("Root Depth Color", Color) = (0.24, 0.17, 0.13, 1)
        _TipColor ("Soft Tip Color", Color) = (0.46, 0.36, 0.28, 1)
        _PurifyStrength ("Anti-Grey Color Purify", Range(0, 1)) = 0.78
        _SkinBleedColor ("Underlying Skin Warm Tint", Color) = (0.88, 0.68, 0.60, 1)
        _SkinBlend ("Edge Skin Integration", Range(0, 0.7)) = 0.26

        [Space(14)]
        [Header(Feathery Continuous Strands)]
        _Density ("Strand Density / Opacity", Range(0.2, 2.0)) = 1.08
        _AlphaFloor ("Noise Floor Cut", Range(0.0, 0.2)) = 0.02
        _AlphaSoftness ("Feather Softness", Range(0.3, 2.0)) = 0.78
        _RootSoften ("Card Root Edge Feather", Range(0, 1)) = 0.65
        _AtlasRows ("Texture Atlas Rows (2 for Violet)", Float) = 2.0

        [Space(14)]
        [Header(Skin Matched Soft Lighting)]
        _WrapLighting ("Soft Skin Wrap", Range(0, 2.5)) = 0.85
        _BrowRoughness ("Matte Keratin Roughness", Range(0.35, 0.95)) = 0.72
        _SheenStrength ("Subtle Keratin Sheen", Range(0, 1)) = 0.12
        _EnvSheenStrength ("Env Sky Sheen (Keep Low)", Range(0, 0.5)) = 0.06
        _EnvDiffuseStrength ("Env Diffuse Match", Range(0, 2.5)) = 0.95
        _ShadowFloor ("Soft Shadow Floor", Range(0, 1)) = 0.42
        _ScatterWarmth ("Warm Translucency Lift", Range(0, 1)) = 0.22

        [Space(12)]
        [Toggle(RECEIVE_DIRECTIONAL_SHADOW)] _ReceiveDirectionalShadow ("Receive Directional Shadow", Float) = 1
    }

    HLSLINCLUDE

    #pragma target 4.5
    #define PREFER_HALF 0

    #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/ShaderVariables.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/RenderPipeline/ShaderPass/FragInputs.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/RenderPipeline/ShaderPass/ShaderPass.cs.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/LitProperties.hlsl"

    ENDHLSL

    SubShader
    {
        Tags
        {
            "RenderPipeline" = "HDRenderPipeline"
            // Strictly after opaque skin (2000) and before eyelashes/bangs (3000) so bangs always layer cleanly over eyebrows!
            "Queue" = "Transparent-20"
            "RenderType" = "Transparent"
        }
        LOD 100

        // Single-pass pure soft-alpha blending (NO DepthPrepass, NO ShadowCaster):
        // Eliminates fragmented hair cuts, depth-fighting specks, and harsh forehead card shadows!
        Pass
        {
            Name "EyebrowForward"
            Tags
            {
                "LightMode" = "ForwardOnly"
            }

            Cull Off
            ZWrite Off
            ZTest LEqual
            Blend SrcAlpha OneMinusSrcAlpha

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #pragma multi_compile_fragment DIRECTIONAL_SHADOW_LOW DIRECTIONAL_SHADOW_MEDIUM DIRECTIONAL_SHADOW_HIGH
            #pragma multi_compile_fragment RECEIVE_DIRECTIONAL_SHADOW _

            // Punctual/Area shadows are not sampled in this shader; single defaults eliminate 6x unused variants
            #define PUNCTUAL_SHADOW_LOW
            #define AREA_SHADOW_MEDIUM

            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/ShaderVariables.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Packing.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/EntityLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Lighting/Lighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/BuiltinGIUtilities.hlsl"

            #include "K_Utilities.hlsl"
            #include "K_BxDF.hlsl"

            // _T_Normal, _T_Rmom, _S_Normal, _S_AO, _WrapLighting are already declared in K_ShadingSurface.hlsl / K_ShadingInputs.hlsl via K_BxDF.hlsl
            TEXTURE2D(_T_AO);

            float4 _BrowColor;
            float4 _RootColor;
            float4 _TipColor;
            float _PurifyStrength;
            float4 _SkinBleedColor;
            float _SkinBlend;

            float _Density;
            float _AlphaFloor;
            float _AlphaSoftness;
            float _RootSoften;
            float _AtlasRows;

            float _BrowRoughness;
            float _SheenStrength;
            float _EnvSheenStrength;
            float _EnvDiffuseStrength;
            float _ShadowFloor;
            float _ScatterWarmth;

            struct Attributes
            {
                float4 posOS : POSITION;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
                float2 uv : TEXCOORD0;
            };

            struct Varyings
            {
                float2 uv : TEXCOORD0;
                float3 posWS : TEXCOORD1;
                float3 normalWS : NORMAL;
                float4 tangentWS : TANGENT;
                float4 pos : SV_POSITION;
            };

            Varyings vert (Attributes IN)
            {
                Varyings OUT;
                OUT.pos = TransformObjectToHClip(IN.posOS.xyz);
                OUT.posWS = TransformObjectToWorld(IN.posOS.xyz);
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS.xyz);
                OUT.tangentWS = float4(TransformObjectToWorldDir(IN.tangentOS.rgb), IN.tangentOS.w);
                OUT.uv = IN.uv;
                return OUT;
            }

            float3 BrowSoftClampHDR(float3 c, float knee)
            {
                return c / (1.0 + c * knee);
            }

            float3 EvaluateEyebrowLight(
                float3 L,
                float3 V,
                float3 N,
                float3 T_strand,
                float3 albedo,
                float rough,
                float rawShadow,
                float softShadow,
                float ao)
            {
                float NoL = dot(N, L);
                // Soft skin-matched wrap diffuse so brows blend seamlessly with forehead shading
                float wrapDiff = saturate((NoL + _WrapLighting) / (1.0 + _WrapLighting));
                // Gentle warm subsurface bounce through fine brow hairs
                float3 warmScatter = lerp(float3(1.0, 1.0, 1.0), float3(1.16, 0.94, 0.82), _ScatterWarmth * (1.0 - saturate(NoL)));
                float3 diffuse = albedo * wrapDiff * warmScatter * softShadow * ao;

                // Ultra-subtle matte keratin sheen (broad & warm, never plastic white glare!)
                float3 H = normalize(L + V);
                float ToH = dot(T_strand, H);
                float sinTH = sqrt(saturate(1.0 - ToH * ToH));
                float NoL_pos = saturate(NoL * 0.75 + 0.25);
                float specExp = lerp(6.0, 26.0, saturate(1.0 - rough));
                float sheen = pow(sinTH, specExp) * NoL_pos * _SheenStrength * 0.14;
                float3 sheenTint = lerp(albedo * 1.4 + 0.08, float3(0.95, 0.88, 0.80), 0.35);
                float3 spec = sheen * sheenTint * lerp(0.2, 1.0, rawShadow) * ao;

                return diffuse + spec;
            }

            half4 frag (Varyings IN, FRONT_FACE_TYPE isFrontFace : FRONT_FACE_SEMANTIC) : SV_Target
            {
                float2 uv = IN.uv * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
                float4 texCol = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, uv);

                // Local V along each brow strand card (atlas has 2 rows: localV=1 is root, localV=0 is wispy tip)
                float localV = frac(IN.uv.y * max(_AtlasRows, 1.0));

                // Smooth continuous strand alpha (zero hard clipping, feather root card edge cleanly into skin)
                float shapedA = saturate((texCol.a - _AlphaFloor) / max(1.0 - _AlphaFloor, 0.01));
                float outAlpha = saturate(pow(shapedA, max(_AlphaSoftness, 0.15)) * _Density);
                float rootEdgeFade = smoothstep(0.996, 0.91, localV);
                outAlpha *= lerp(1.0, rootEdgeFade, _RootSoften);

                if (outAlpha < 0.004)
                    discard;

                // Safe double-sided normal + subtle micro-strand normal perturbation
                float signFace = IS_FRONT_VFACE(isFrontFace, 1.0, -1.0);
                float3 N_geom = normalize(IN.normalWS) * signFace;
                float tanLenSq = dot(IN.tangentWS.xyz, IN.tangentWS.xyz);
                float3 safeT = tanLenSq > 1e-6
                    ? (IN.tangentWS.xyz * rsqrt(tanLenSq))
                    : normalize(abs(N_geom.y) < 0.99 ? cross(float3(0, 1, 0), N_geom) : cross(float3(1, 0, 0), N_geom));
                float4 T_ws = float4(safeT, IN.tangentWS.w == 0 ? 1.0 : IN.tangentWS.w);
                float3x3 m_tangentToWorld = GetTangentToWorldMatrix(N_geom, T_ws);

                float3 normalTS = UnpackNormal_K(_T_Normal, SamplerState_Linear_Repeat, uv, _S_Normal);
                float3 N = normalize(mul(m_tangentToWorld, normalTS));
                float3 T_strand = normalize(cross(N_geom, T_ws.xyz) * T_ws.w);
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);

                // Anti-grey color purification: strips neutral-grey mip bleed on thin edges while preserving natural fiber variation!
                float rawLuma = Luminance_K(texCol.rgb);
                float strandVar = lerp(0.84, 1.15, saturate(rawLuma * 4.0));

                // Natural root-to-tip brow gradient (slightly deeper at root, softly warmer at fine tip)
                float3 rootToMid = lerp(_BrowColor.rgb, _RootColor.rgb, smoothstep(0.55, 0.92, localV));
                float3 targetBrowCol = lerp(_TipColor.rgb, rootToMid, smoothstep(0.08, 0.48, localV)) * strandVar;
                float3 rawTinted = texCol.rgb * (_BrowColor.rgb * 3.2);
                float3 albedo = lerp(rawTinted, targetBrowCol, _PurifyStrength);

                // Subtle warm skin bleed on semi-transparent feather edges so strands look rooted in skin!
                float edgeSkinWeight = (1.0 - outAlpha) * _SkinBlend;
                albedo = lerp(albedo, albedo * 0.55 + _SkinBleedColor.rgb * 0.45, edgeSkinWeight);

                // Gentle AO (avoid darkening brow into mud)
                float aoRaw = SAMPLE_TEXTURE2D(_T_AO, SamplerState_Linear_Repeat, uv).r;
                float ao = lerp(1.0, saturate(aoRaw), saturate(_S_AO));

                float rmomRough = SAMPLE_TEXTURE2D(_T_Rmom, SamplerState_Linear_Repeat, uv).r;
                float rough = clamp(lerp(_BrowRoughness, max(rmomRough, _BrowRoughness), 0.5), 0.35, 0.95);

                // Direct Lighting (Directional + Punctual Point/Spot Lights)
                float2 posSS = IN.pos.xy / _ScreenParams.xy;
                HDShadowContext shadowContext = InitShadowContext();
                float3 directLighting = 0;

                uint dirCount = min(_DirectionalLightCount, 4u);
                for (uint dl = 0; dl < dirCount; ++dl)
                {
                    DirectionalLightData lightData = _DirectionalLightDatas[dl];
                    float3 L = -lightData.forward;

                    float shadow = 1.0;
                    #if defined(RECEIVE_DIRECTIONAL_SHADOW)
                        if (lightData.shadowIndex >= 0)
                        {
                            shadow = GetDirectionalShadowAttenuation(shadowContext,
                                posSS, IN.posWS, N_geom,
                                lightData.shadowIndex, L);
                        }
                    #endif
                    float softShadow = lerp(_ShadowFloor, 1.0, shadow);
                    float3 lightCol = lightData.color.rgb * lightData.lightDimmer;

                    directLighting += EvaluateEyebrowLight(L, V, N, T_strand, albedo, rough, shadow, softShadow, ao) * lightCol;
                }

                uint pCount = min(_PunctualLightCount, 8u);
                for (uint pl = 0; pl < pCount; ++pl)
                {
                    LightData pLight = _LightDatas[pl];
                    if (pLight.lightType != GPULIGHTTYPE_POINT && pLight.lightType != GPULIGHTTYPE_SPOT)
                        continue;

                    float3 lightToSample = IN.posWS - pLight.positionRWS;
                    float distSq = max(dot(lightToSample, lightToSample), 0.04);
                    float distRcp = rsqrt(distSq);
                    float dist = distSq * distRcp;
                    float distProj = dot(lightToSample, pLight.forward);

                    float atten = PunctualLightAttenuation(float4(dist, distSq, distRcp, distProj),
                        pLight.rangeAttenuationScale, pLight.rangeAttenuationBias,
                        pLight.angleScale, pLight.angleOffset);

                    if (atten > 1e-4)
                    {
                        float3 L = -lightToSample * distRcp;
                        float3 lightCol = BrowSoftClampHDR(pLight.color.rgb * (pLight.lightDimmer * atten * 0.25), 0.25);
                        float pShadow = saturate(dot(N_geom, L) * 0.5 + 0.5);
                        directLighting += EvaluateEyebrowLight(L, V, N, T_strand, albedo, rough, pShadow, lerp(_ShadowFloor, 1.0, pShadow), ao) * lightCol;
                    }
                }

                // Environment Diffuse matched to forehead skin + minimal non-white sky sheen
                float3 irradianceSH = max(EvaluateLightProbe(N_geom), 0.0);
                float3 envDiffuse = irradianceSH * albedo * ao * _EnvDiffuseStrength;

                float3 reflectDir = reflect(-V, N);
                float envMip = PerceptualRoughnessToMipmapLevel(rough);
                float3 skyEnv = BrowSoftClampHDR(SampleSkyTexture(reflectDir, envMip, 0).rgb, 0.55);
                float NoV = saturate(dot(N, V));
                float envFre = Fresnel_Schlick(0.035, NoV).r;
                float3 envSheen = skyEnv * (albedo * 1.3 + 0.06) * envFre * _EnvSheenStrength * ao;

                float3 col = directLighting + envDiffuse + envSheen;
                return half4(col, outAlpha);
            }

            ENDHLSL
        }
    }
}
