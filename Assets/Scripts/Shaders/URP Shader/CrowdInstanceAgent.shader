Shader "Crowd/InstancedAgent"
{
    Properties 
    {
        [Header(Hologram Colors)]
        [HDR] _BaseColor("Base Color", Color) = (0, 1, 1, 1)
        [HDR] _LineColor("Scanline Color", Color) = (0, 1, 1, 1)
        [HDR] _RimColor("Rim Color", Color) = (0, 1, 1, 1)
        
        [Header(Rim Lighting)]
        _RimPower("Rim Power", Range(0.5, 10)) = 4
        
        [Header(Scanlines)]
        _ScanlineSpeed("Scanline Speed", Float) = 2
        _ScanlineDensity("Scanline Density", Float) = 50

        [Header(Transparency)]
        _BaseAlpha("Base Alpha", Range(0, 1)) = 0.05
        _RimAlpha("Rim Alpha", Range(0, 1)) = 0.75
        _ScanlineAlpha("Scanline Alpha", Range(0, 1)) = 0.25
        _PulseStrength("Pulse Strength", Range(0, 1)) = 0.1

        [Header(Falling Numbers)]
        [Toggle] _NumbersEnabled("Enable Numbers", Float) = 1
        [HDR] _NumberColor("Number Color", Color) = (0, 1, 1, 1)
        _NumberAlpha("Number Alpha", Range(0, 1)) = 0.8
        _NumberColumns("Number Columns", Float) = 12
        _NumberRows("Number Rows", Float) = 20
        _NumberSpeed("Number Speed", Float) = 0.5
        _NumberThickness("Number Thickness", Range(0.02, 0.2)) = 0.08
    }

    SubShader
    {
        Tags 
        { 
            "RenderPipeline" = "UniversalPipeline" 
            "RenderType" = "Transparent"
            "Queue" = "Transparent" 
        }

        Pass
        {
            Name "InstancedHologram"

            Tags
            {
                "LightMode" = "UniversalForward"
            }

            Blend SrcAlpha OneMinusSrcAlpha
            Cull Back
            ZWrite Off

            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag
            #pragma target 4.5
            #pragma multi_compile_instancing

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct CrowdAgent 
            {
                float2 position;
                float2 velocity;
                float maxSpeed;
                float speed01;
            };

            StructuredBuffer<CrowdAgent> agents;

            CBUFFER_START(UnityPerMaterial)

                half4 _BaseColor;
                half4 _LineColor;
                half4 _RimColor;
                half4 _NumberColor;

                float _RimPower;

                float _ScanlineSpeed;
                float _ScanlineDensity;

                float _BaseAlpha;
                float _RimAlpha;
                float _ScanlineAlpha;
                float _PulseStrength;

                float _NumbersEnabled;
                float _NumberAlpha;
                float _NumberColumns;
                float _NumberRows;
                float _NumberSpeed;
                float _NumberThickness;

            CBUFFER_END

            struct Attributes
            {
                float3 positionOS : POSITION;
                float3 normalOS : NORMAL;
                float2 uv : TEXCOORD0; 
                uint instanceID : SV_InstanceID;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;

                float3 positionWS : TEXCOORD0;
                half3 normalWS : TEXCOORD1;
                half3 viewDirectionWS : TEXCOORD2;
                float2 uv : TEXCOORD3;
                nointerpolation uint instanceID : TEXCOORD4;
                float speed01 : TEXCOORD5;
            };

            float Random(float2 value) 
            {
                return frac(sin(dot(value, float2(12.9898, 78.233))) * 43758.5453);
            }

            float Box(float2 uv, float2 center, float2 size) 
            {
                float2 distanceFromCenter = abs(uv - center);
                float2 halfSize = size * 0.5;
                
                float insideX = step(distanceFromCenter.x, halfSize.x);
                float insideY = step(distanceFromCenter.y, halfSize.y);

                return insideX * insideY;
            }

            float DrawDigit(float2 uv, int digit, float thickness)
            {
                float segmentA = Box(uv, float2(0.5, 0.88), float2(0.55, thickness));
                float segmentB = Box(uv, float2(0.78, 0.66), float2(thickness, 0.35));
                float segmentC = Box(uv, float2(0.78, 0.28), float2(thickness, 0.35));
                float segmentD = Box(uv, float2(0.5, 0.10), float2(0.55, thickness));
                float segmentE = Box(uv, float2(0.22, 0.28), float2(thickness, 0.35));
                float segmentF = Box(uv, float2(0.22, 0.66), float2(thickness, 0.35));
                float segmentG = Box(uv, float2(0.5, 0.49), float2(0.55, thickness));

                float result = 0;

                if (digit == 0)
                    result = max(max(max(segmentA, segmentB), max(segmentC, segmentD)), max(segmentE, segmentF));

                if (digit == 1)
                    result = max(segmentB, segmentC);

                if (digit == 2)
                    result = max(max(max(segmentA, segmentB), segmentG), max(segmentE, segmentD));

                if (digit == 3)
                    result = max(max(max(segmentA, segmentB), segmentG), max(segmentC, segmentD));

                if (digit == 4)
                    result = max(max(segmentF, segmentG), max(segmentB, segmentC));

                if (digit == 5)
                    result = max(max(max(segmentA, segmentF), segmentG), max(segmentC, segmentD));

                if (digit == 6)
                    result = max(max(max(segmentA, segmentF), max(segmentE, segmentD)), max(segmentC, segmentG));

                if (digit == 7)
                    result = max(max(segmentA, segmentB), segmentC);

                if (digit == 8)
                    result = max(max(max(segmentA, segmentB), max(segmentC, segmentD)), max(max(segmentE, segmentF), segmentG));

                if (digit == 9)
                    result = max(max(max(segmentA, segmentB), max(segmentC, segmentD)), max(segmentF, segmentG));

                return result;
            }

            Varyings vert(Attributes input)
            {
                Varyings output;
                CrowdAgent agent = agents[input.instanceID];

                float3 positionOS = input.positionOS;
                positionOS.x += agent.position.x;
                positionOS.z += agent.position.y;

                VertexPositionInputs positionInputs = GetVertexPositionInputs(positionOS);
                output.positionCS = positionInputs.positionCS;
                output.positionWS = positionInputs.positionWS;

                output.normalWS = normalize(TransformObjectToWorldNormal(input.normalOS));
                output.viewDirectionWS = GetWorldSpaceNormalizeViewDir(positionInputs.positionWS);

                output.uv = input.uv;
                output.instanceID = input.instanceID;

                return output;
                // Varyings o;
                // o.positionCS = TransformObjectToHClip(positionOS);
                // o.speed01 = agent.speed01;
                // return o;
            }

            half4 frag(Varyings input) : SV_Target
            {
                // half3 slowColor = half3(0.2, 0.4, 1.0); // blue
                // half3 fastColor = half3(1.0, 0.2, 0.2); // red

                // half3 color = lerp(slowColor, fastColor, v.speed01);
                // return half4(color, 1);

                half3 normalWS = normalize(input.normalWS);
                half3 viewDirectionWS = normalize(input.viewDirectionWS);
        
                half rim = 1.0 - saturate(dot(viewDirectionWS, normalWS));
                rim = pow(rim, _RimPower);
          
                half scanline = sin(input.positionWS.y * _ScanlineDensity + _Time.y * _ScanlineSpeed);
                scanline = scanline * 0.5h + 0.5h;

                half pulse = sin(_Time.y * 2.0h) * 0.5h + 0.5h;
                half3 hologramColor = _BaseColor.rgb * (rim + pulse * _PulseStrength);
                hologramColor += _RimColor.rgb * rim;
                hologramColor += _LineColor.rgb * scanline * 0.3h;

                half alpha = _BaseAlpha + rim * _RimAlpha + scanline * _ScanlineAlpha;
          
                if (_NumbersEnabled > 0.5)
                {
                    float2 gridUV = input.uv;

                    gridUV.y += _Time.y * _NumberSpeed;

                    float2 grid = gridUV * float2(_NumberColumns, _NumberRows);

                    float2 cellID = floor(grid);
                    float2 cellUV = frac(grid);

                    float2 instanceSeed = float2(
                        input.instanceID * 0.173,
                        input.instanceID * 0.619
                    );

                    float randomValue = Random(cellID + instanceSeed);

                    int digit = (int)floor(randomValue * 10.0);

                    float digitMask = DrawDigit(cellUV, digit, _NumberThickness);

                    float columnVariation = Random(float2(cellID.x, input.instanceID));

                    float numberFade = lerp(0.35, 1.0, columnVariation);

                    float numberIntensity = digitMask * numberFade * _NumberAlpha;

                    hologramColor += _NumberColor.rgb * numberIntensity;

                    alpha += numberIntensity;
                }

                return half4(
                    hologramColor,
                    saturate(alpha)
                );
            }
            ENDHLSL
        }
    }
}
