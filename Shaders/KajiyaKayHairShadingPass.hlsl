#ifndef KAJIYA_KAY_HAIR_SHADING_PASS_INCLUDED
#define KAJIYA_KAY_HAIR_SHADING_PASS_INCLUDED

    struct Attributes
    {
        float4 posOS : POSITION;
        float3 normalOS : NORMAL;
        float4 tangentOS : TANGENT;
        float2 uv : TEXCOORD0;
        float2 uv1 : TEXCOORD1;
        float3 color : COLOR;
    };

    struct Varyings
    {
        float2 uv : TEXCOORD0;
        float2 uv1 : TEXCOORD1;
        float3 posWS : TEXCOORD2;
        float3 normalWS : NORMAL;
        float4 tangentWS : TANGENT;
        float4 pos : SV_POSITION;
        float3 color : COLOR;
    };

    TEXTURE2D(_T_Shift);
    float4 _T_Shift_ST;
    TEXTURE2D(_T_AO);

    float _AlphaSoftness;
    float4 _Test;

    float _SpecularFactor;

    float _SpecularRShift;
    float _SpecularTRTShift;
    float _SpecularRGloss;
    float _SpecularTRTGloss;
    float4 _SpecularR_Tint;
    float4 _SpecularTRT_Tint;

    float _ShadowLuminance;

    float _ScatterPower;
    float _LightScale;

    Varyings vert (Attributes IN)
    {
        Varyings OUT;
        OUT.pos = TransformObjectToHClip(IN.posOS.xyz);
        OUT.posWS = TransformObjectToWorld(IN.posOS.xyz);
        OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS.xyz);
        OUT.tangentWS = float4(TransformObjectToWorldDir(IN.tangentOS.rgb), IN.tangentOS.w);
        OUT.uv = IN.uv;
        OUT.uv1 = IN.uv1;
        OUT.color = IN.color;
        return OUT;
    }

    half4 frag (Varyings IN, FRONT_FACE_TYPE isFrontFace : FRONT_FACE_SEMANTIC) : SV_Target
    {
        float3 normalWS_in = normalize(IN.normalWS);
        float4 tangentWS_in = float4(normalize(IN.tangentWS.xyz), IN.tangentWS.w);
        float distanceFromFragToCam = length(IN.posWS);

        ShadingSurface surf = GetShadingSurface(_BaseColorMap, _BaseColor.rgb, _S_Opacity, _T_Rmom, float3(_S_Roughness, _S_Metallic, _S_AO), _T_Normal, _S_Normal, normalWS_in, _T_DetailNormal, _S_DetailNormal, _DetailNormalTiling, _DetailVisibleDistance, distanceFromFragToCam, tangentWS_in, SamplerState_Linear_Repeat, IN.uv);

        #if defined(HAIR_SOFT_ALPHA)
            clip(surf.alpha - 0.02);
            float coreThreshold = max(_CutOffThreshold, 0.08);
            float outAlpha = saturate(smoothstep(0.02, coreThreshold, surf.alpha));
            outAlpha = pow(outAlpha, max(_AlphaSoftness, 0.1));
        #else
            clip(surf.alpha - _CutOffThreshold);
            float outAlpha = 1.0;
        #endif

        // Flip shading normals cleanly for backfaces using HDRP standard macro
        float signFace = IS_FRONT_VFACE(isFrontFace, 1.0, -1.0);
        surf.normalWS_high = normalize(surf.normalWS_high) * signFace;
        surf.normalWS_geom = normalWS_in * signFace;
        float3 hairTangent = normalize(surf.bitangentWS_geom);

        float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);
        float ao = SAMPLE_TEXTURE2D(_T_AO, SamplerState_Linear_Repeat, IN.uv).r;
        ao = lerp(1.0, ao, saturate(_S_AO));
        float aoSoft = lerp(1.0, ao, 0.6);

        float shift = (SAMPLE_TEXTURE2D(_T_Shift, SamplerState_Linear_Repeat, IN.uv * _T_Shift_ST.x).r - 0.5) * 0.35;

        // Direct lighting from directional lights
        float3 directionalLighting = 0;
        uint dirCount = min(_DirectionalLightCount, 4u);
        for (uint dl = 0; dl < dirCount; ++dl)
        {
            DirectionalLightData lightData = _DirectionalLightDatas[dl];
            ShadingInputs si = GetShadingInputs(surf.normalWS_high, IN.posWS, lightData, _WrapLighting);
            float3 lightCol = lightData.color.rgb * lightData.lightDimmer;

            float3 diffuse = saturate(si.NoL_wrap) * surf.baseColor * lightCol * aoSoft;
            float specMask = saturate(si.NoL * 0.65 + 0.35);
            float3 specular = KajiyaKaySpecular(shift + _SpecularRShift, shift + _SpecularTRTShift, hairTangent, surf.normalWS_high, si.H, _SpecularR_Tint.rgb, _SpecularTRT_Tint.rgb, _SpecularRGloss, _SpecularTRTGloss, _SpecularFactor) * specMask * lightCol * 0.65 * aoSoft;

            float fre = Fresnel_Schlick(0.046, si.NoV);
            float backRim = pow(saturate(dot(si.V, -si.L)), max(_ScatterPower, 1.0));
            float3 backlitScatter = (fre * 0.25 + backRim * _LightScale * 0.45) * lerp(surf.baseColor, _SpecularTRT_Tint.rgb, 0.4) * lightCol * aoSoft;

            directionalLighting += specular + diffuse + backlitScatter;
        }

        // Anisotropic cylindrical environment lighting
        float3 hairEnvNormal = GetHairAnisotropicNormal(hairTangent, V, surf.normalWS_high, 0.35);
        float3 envDiffuseNormal = normalize(lerp(surf.normalWS_geom, hairEnvNormal, 0.45));

        float3 irradiance_SH = max(EvaluateLightProbe(envDiffuseNormal), 0.0);
        float3 irradiance_Up = max(EvaluateLightProbe(float3(0.0, 1.0, 0.0)), 0.0);
        float3 diffuse_env = lerp(irradiance_SH, irradiance_Up, 0.35) * surf.baseColor * aoSoft * 1.2;

        float freEnv = Fresnel_Schlick(0.046, saturate(dot(hairEnvNormal, V)));
        float3 reflectDir = reflect(-V, hairEnvNormal);
        float3 irradiance_IBL = SampleSkyTexture(reflectDir, PerceptualRoughnessToMipmapLevel(max(surf.roughness, 0.22)), 0).rgb;
        float3 spec_env = irradiance_IBL * lerp(_SpecularTRT_Tint.rgb, _SpecularR_Tint.rgb, 0.55) * (0.14 + 0.48 * freEnv) * aoSoft;

        float3 col = directionalLighting + diffuse_env + spec_env;
        return half4(col, outAlpha);
    }

#endif
