Shader "PRC/Eyeline"
{
    Properties
    {
        [Header(Wet Cornea and Tearline Surface)]
        [Space(10)]
        _BaseColorMap ("Optional Alpha Mask", 2D) = "white" {}
        _BaseColor ("Tint", Color) = (1, 0.96, 0.95, 1)
        _S_Opacity ("Opacity Mask Scale", Range(0, 1)) = 1
        _WetBaseOpacity ("Base Glass Opacity", Range(0, 0.5)) = 0.0
        _CutOffThreshold ("CutOff Threshold", Range(0, 1)) = 0.0
        _WrapLighting ("Wrap Lighting", Range(0, 5)) = 0.5

        [Space(10)]
        _T_Normal ("Normal Map", 2D) = "bump" {}
        _S_Normal ("Normal Scale", Range(0, 5)) = 0.35
        _LowNormalSmoothness ("Low Normal Smoothness", Range(0, 1)) = 0.6

        [Space(10)]
        _T_Rmom ("RMO", 2D) = "white" {}
        _S_Roughness ("Roughness Scale", Range(0, 5)) = 1
        _S_Metallic ("Metallic Scale", Range(0, 1)) = 0

        [Space(10)]
        _T_DetailNormal ("Detail Normal Map", 2D) = "bump" {}
        _S_DetailNormal ("Detail Normal Scale", Range(0, 10)) = 0
        _DetailNormalTiling ("Detail Normal Tiling", Float) = 1
        _DetailVisibleDistance ("Detail Visible Distance", Range(0.1, 100)) = 5

        [Space(16)]
        [Header(Water and Glass Optics)]
        _WetRoughness ("Wet Smoothness Roughness", Range(0.01, 0.4)) = 0.028
        _WetF0 ("Water / Cornea F0", Range(0.01, 0.15)) = 0.032
        _WetFresnelPower ("Fresnel Rim Power", Range(1.0, 8.0)) = 4.5
        _WetSpecIntensity ("Catchlight Specular Intensity", Range(0, 4)) = 1.0
        _WetEnvStrength ("Env Sky Reflection Strength", Range(0, 3)) = 0.55
        _WetSpecAlphaBoost ("Specular Alpha Weight", Range(0, 1)) = 0.55
        _WetHDRKnee ("HDR Soft Clamp Knee", Range(0.05, 1.5)) = 0.22

        [Space(12)]
        [Header(Tear Meniscus Highlight)]
        _MeniscusGlintStrength ("Tear Meniscus Glint", Range(0, 4)) = 0.0
        _MeniscusSharpness ("Meniscus Sharpness", Range(12, 256)) = 90.0
        _MeniscusLightDir ("Meniscus Highlight Dir (WS)", Vector) = (0.28, 0.68, 0.68, 0)

        [Space(10)]
        _Test ("Test", Vector) = (1,1,1,1)
    }

    HLSLINCLUDE

    #pragma target 4.5

    #pragma shader_feature_local _DEPTHOFFSET_ON
    #pragma shader_feature_local _DOUBLESIDED_ON
    #pragma shader_feature_local _ _VERTEX_DISPLACEMENT _PIXEL_DISPLACEMENT
    #pragma shader_feature_local_vertex _VERTEX_DISPLACEMENT_LOCK_OBJECT_SCALE
    #pragma shader_feature_local _DISPLACEMENT_LOCK_TILING_SCALE
    #pragma shader_feature_local_fragment _PIXEL_DISPLACEMENT_LOCK_OBJECT_SCALE
    #pragma shader_feature_local_raytracing _ _REFRACTION_PLANE _REFRACTION_SPHERE _REFRACTION_THIN

    #pragma shader_feature_local_fragment _ _EMISSIVE_MAPPING_PLANAR _EMISSIVE_MAPPING_TRIPLANAR _EMISSIVE_MAPPING_BASE
    #pragma shader_feature_local _ _MAPPING_PLANAR _MAPPING_TRIPLANAR
    #pragma shader_feature_local_raytracing _ _EMISSIVE_MAPPING_PLANAR _EMISSIVE_MAPPING_TRIPLANAR _EMISSIVE_MAPPING_BASE
    #pragma shader_feature_local_raytracing _NORMALMAP_TANGENT_SPACE

    #pragma shader_feature_local _ _REQUIRE_UV2 _REQUIRE_UV3
    #pragma shader_feature_local_raytracing _MASKMAP
    #pragma shader_feature_local_raytracing _BENTNORMALMAP
    #pragma shader_feature_local_raytracing _EMISSIVE_COLOR_MAP
    #pragma shader_feature_local_raytracing _DISABLE_SSR

    #define SUPPORT_GLOBAL_MIP_BIAS
    #define HAVE_RECURSIVE_RENDERING
    #define HAVE_VERTEX_MODIFICATION
    #define SUPPORT_BLENDMODE_PRESERVE_SPECULAR_LIGHTING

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
            "RenderPipeline"="HDRenderPipeline"
            "Queue" = "Transparent-10"
            "RenderType" = "Transparent"
        }
        LOD 100

        Pass
        {
            Name "Eyeline"
            Tags
            {
                "LightMode" = "ForwardOnly"
            }

            Cull Back
            ZWrite Off
            ZTest LEqual
            // Premultiplied glass blending: zero white fogging at 0 base opacity while preserving crisp wet catchlights!
            Blend One OneMinusSrcAlpha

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
            #include "K_ShadingInputs.hlsl"
            #include "K_ShadingSurface.hlsl"
            #include "K_Lighting.hlsl"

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

            float _WetBaseOpacity;
            float _WetRoughness;
            float _WetF0;
            float _WetFresnelPower;
            float _WetSpecIntensity;
            float _WetEnvStrength;
            float _WetSpecAlphaBoost;
            float _WetHDRKnee;
            float _MeniscusGlintStrength;
            float _MeniscusSharpness;
            float4 _MeniscusLightDir;
            float4 _Test;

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

            float3 WetSoftClampHDR(float3 c, float knee)
            {
                return c / (1.0 + c * knee);
            }

            float3 EvaluateWetGGX(float3 L, float3 V, float3 N, float a2, float3 F0)
            {
                float3 H = normalize(V + L);
                float NoL = saturate(dot(N, L));
                float NoV = max(dot(N, V), 1e-4);
                float NoH = saturate(dot(N, H));
                float VoH = saturate(dot(V, H));

                float D = NDF_GGX(a2, NoH);
                float3 F = Fresnel_Schlick(F0, VoH);
                float Vis = Vis_SmithJointApprox(a2, NoV, NoL);
                return min(D * F * Vis * NoL, 8.0);
            }

            half4 frag (Varyings IN) : SV_Target
            {
                float3 N_geom = normalize(IN.normalWS);
                float tanLenSq = dot(IN.tangentWS.xyz, IN.tangentWS.xyz);

                float4 maskTex = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, IN.uv);
                float maskAlpha = saturate(maskTex.a * _S_Opacity);
                if (maskAlpha <= 0.001)
                    discard;

                float3 N = N_geom;
                if (tanLenSq > 1e-6 && _S_Normal > 1e-4)
                {
                    float4 T_ws = float4(IN.tangentWS.xyz * rsqrt(tanLenSq), IN.tangentWS.w == 0 ? 1.0 : IN.tangentWS.w);
                    float3x3 m_tangentToWorld = GetTangentToWorldMatrix(N_geom, T_ws);
                    float3 normalTS = UnpackNormal_K(_T_Normal, SamplerState_Linear_Repeat, IN.uv, _S_Normal);
                    N = normalize(mul(m_tangentToWorld, normalTS));
                }
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);

                float rough = clamp(_WetRoughness, 0.012, 0.4);
                float a = rough * rough;
                float a2 = max(a * a, 1e-5);
                float3 F0 = _WetF0.xxx;

                // Direct specular catchlights (Directional + Point/Spot)
                float2 posSS = IN.pos.xy / _ScreenParams.xy;
                HDShadowContext shadowContext = InitShadowContext();
                float3 specDirect = 0;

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
                    float specShadow = lerp(0.35, 1.0, shadow);
                    float3 lightCol = lightData.color.rgb * lightData.lightDimmer;
                    specDirect += EvaluateWetGGX(L, V, N, a2, F0) * lightCol * specShadow;
                }

                uint pCount = min(_PunctualLightCount, 8u);
                for (uint pl = 0; pl < pCount; ++pl)
                {
                    LightData pLight = _LightDatas[pl];
                    if (pLight.lightType != GPULIGHTTYPE_POINT && pLight.lightType != GPULIGHTTYPE_SPOT)
                        continue;

                    float3 lightToSample = IN.posWS - pLight.positionRWS;
                    float distSq = max(dot(lightToSample, lightToSample), 0.02);
                    float distRcp = rsqrt(distSq);
                    float dist = distSq * distRcp;
                    float distProj = dot(lightToSample, pLight.forward);

                    float atten = PunctualLightAttenuation(float4(dist, distSq, distRcp, distProj),
                        pLight.rangeAttenuationScale, pLight.rangeAttenuationBias,
                        pLight.angleScale, pLight.angleOffset);

                    if (atten > 1e-4)
                    {
                        float3 L = -lightToSample * distRcp;
                        float3 lightCol = WetSoftClampHDR(pLight.color.rgb * (pLight.lightDimmer * atten * 0.25), _WetHDRKnee);
                        specDirect += EvaluateWetGGX(L, V, N, a2, F0) * lightCol;
                    }
                }
                specDirect *= _WetSpecIntensity;

                // Environment wet mirror reflection with physically soft grazing Fresnel
                float NoV = saturate(dot(N, V));
                float fresnel = _WetF0 + (1.0 - _WetF0) * pow(1.0 - NoV, _WetFresnelPower);
                float3 reflectDir = reflect(-V, N);
                float envMip = PerceptualRoughnessToMipmapLevel(rough);
                float3 skyReflect = WetSoftClampHDR(SampleSkyTexture(reflectDir, envMip, 0).rgb, _WetHDRKnee);
                float3 specEnv = skyReflect * fresnel * _WetEnvStrength;

                // Physically inspired curved Tear Meniscus specular ribbon (default 0 -> untouched on cornea/Violet!)
                float3 meniscusSpec = 0;
                [branch]
                if (_MeniscusGlintStrength > 1e-4)
                {
                    float3 irradianceEnv = max(EvaluateLightProbe(N_geom), 0.0);
                    float envScale = lerp(0.40, 1.25, saturate(Luminance_K(irradianceEnv) * 1.4));

                    float3 L_sky1 = normalize(dot(_MeniscusLightDir.xyz, _MeniscusLightDir.xyz) > 1e-4
                        ? _MeniscusLightDir.xyz
                        : float3(0.28, 0.68, 0.68));
                    float3 L_sky2 = normalize(float3(-L_sky1.x * 1.35, max(L_sky1.y * 1.05, 0.55), max(L_sky1.z * 0.78, 0.35)));

                    float3 H1 = normalize(V + L_sky1);
                    float3 H2 = normalize(V + L_sky2);
                    float NoH1 = saturate(dot(N, H1));
                    float NoH2 = saturate(dot(N, H2));

                    // Organic micro-bead breakup along eyelid margin so the tear highlight shimmers like real liquid
                    float bead = 0.72 + 0.28 * sin(IN.posWS.x * 420.0 + IN.posWS.z * 260.0) * cos(IN.posWS.y * 340.0 + IN.posWS.x * 180.0);

                    float sharpExp = max(_MeniscusSharpness, 12.0);
                    float core1 = pow(NoH1, sharpExp) * 1.55 + pow(NoH1, sharpExp * 0.16) * 0.24;
                    float core2 = pow(NoH2, sharpExp * 0.75) * 0.90 + pow(NoH2, sharpExp * 0.14) * 0.15;
                    float wetRim = pow(1.0 - NoV, 2.2) * saturate(N.y * 0.5 + 0.65) * 0.48;

                    float glint = (core1 + core2 + wetRim) * bead * envScale * _MeniscusGlintStrength;
                    meniscusSpec = float3(1.0, 0.985, 0.98) * min(glint, 4.5);
                }

                // Very subtle warm ambient tint only when _WetBaseOpacity > 0 (skip SH LightProbe entirely on cornea where _WetBaseOpacity == 0!)
                float baseAlpha = saturate(_WetBaseOpacity * maskAlpha);
                float3 baseTint = 0;
                [branch]
                if (baseAlpha > 1e-4)
                {
                    float3 irradianceSH = max(EvaluateLightProbe(N_geom), 0.0);
                    baseTint = _BaseColor.rgb * maskTex.rgb * irradianceSH * baseAlpha;
                }

                float3 totalSpec = (specDirect + specEnv + meniscusSpec) * maskAlpha;
                float3 outRGB = baseTint + totalSpec;

                // Premultiplied alpha: keeps iris/sclera crystal-clear while allowing bright catchlights & tearline glints to pop
                float specOpacity = saturate(Luminance_K(totalSpec) * _WetSpecAlphaBoost);
                float fresnelAlpha = (_MeniscusGlintStrength > 1e-4) ? (fresnel * 0.025) : (fresnel * 0.12);
                float outAlpha = saturate(baseAlpha + fresnelAlpha * maskAlpha + specOpacity);

                return half4(outRGB, outAlpha);
            }

            ENDHLSL
        }
    }
}
