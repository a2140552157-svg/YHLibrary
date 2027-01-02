using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// 剑星联动 NIKKE 红莲（Scarlet）Unity HDRP 一键装配工具：
    /// 1. 批量设置 Assets/YHLibrary/Textures/Scarlet 下全部 4K 贴图的导入规范（法线/灰度转法线/MaskMap/透明色图）；
    /// 2. 自动创建全部 29 个材质球（复用工程内自研 PISSS 皮肤、抖动深度 Marschner 头发、柔化眉毛、湿润眼层及 HDRP/Lit 铠甲武器）；
    /// 3. 自动将 29 个材质球 Remap 绑定到 Scarlet.fbx，并可一键放入当前场景。
    /// </summary>
    public static class ScarletUnitySetupTool
    {
        private const string TexFolder = "Assets/YHLibrary/Textures/Scarlet";
        private const string MatFolder = "Assets/YHLibrary/Materials/Scarlet";
        private const string FbxPath   = "Assets/YHLibrary/Models/Scarlet/Scarlet.fbx";

        private const string VioletSkinTemplateMat     = "Assets/YHLibrary/Materials/M_PRC_Skin 1.mat";
        private const string VioletHairTemplateMat     = "Assets/YHLibrary/Materials/M_Violet_Hair_Marschner.mat";
        private const string VioletEyebrowTemplateMat  = "Assets/YHLibrary/Materials/M_Violet_Eyebrow.mat";
        private const string VioletEyelashesTemplateMat = "Assets/YHLibrary/Materials/M_Violet_Eyelashes.mat";
        private const string VioletEyeCorneaTemplateMat = "Assets/YHLibrary/Materials/M_Violet_Eye_Cornea.mat";
        private const string VioletEyeGlossTemplateMat  = "Assets/YHLibrary/Materials/M_Violet_Eye_Gloss.mat";
        private const string ScarletEyeShaderName        = "PRC/Scarlet_Eyes";
        private const string ScarletOutfitShaderName     = "PRC/Scarlet_OutfitMetal";

        [MenuItem("Tools/YHLibrary/一键装配剑星红莲 (Scarlet) 贴图与材质")]
        public static void SetupScarletAll()
        {
            if (!File.Exists(FbxPath))
            {
                EditorUtility.DisplayDialog("找不到红莲模型", $"未找到模型文件：\n{FbxPath}", "知道了");
                return;
            }

            if (!AssetDatabase.IsValidFolder(TexFolder))
            {
                EditorUtility.DisplayDialog("找不到红莲贴图目录", $"未找到贴图目录：\n{TexFolder}", "知道了");
                return;
            }

            EnsureFolder("Assets/YHLibrary/Materials", "Scarlet");

            // 1. 批量配置贴图导入设置
            int texUpdated = ConfigureScarletTextures();

            // 2. 创建并连接 29 个材质球
            Dictionary<string, Material> remapDict = BuildAllScarletMaterials();

            // 3. 绑定材质到 Scarlet.fbx
            RemapFbxMaterials(FbxPath, remapDict);

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();

            bool spawnNow = EditorUtility.DisplayDialog(
                "剑星红莲装配完成",
                $"已自动完成红莲（Scarlet）的 Unity HDRP 装配：\n" +
                $"• 已配置 4K 贴图：{texUpdated} 张（法线/凹凸转法线/MaskMap/透明色图）\n" +
                $"• 已生成并绑定材质球：{remapDict.Count} 个\n" +
                $"• 模型路径：{FbxPath}\n\n" +
                $"是否立即将红莲放入当前场景中（放在薇尔莉特身旁，不覆盖你未保存的改动）？",
                "立即放入场景",
                "稍后我自己拖");

            if (spawnNow)
            {
                SpawnScarletInScene();
            }
            else
            {
                UnityEngine.Object fbxAsset = AssetDatabase.LoadAssetAtPath<UnityEngine.Object>(FbxPath);
                Selection.activeObject = fbxAsset;
                EditorGUIUtility.PingObject(fbxAsset);
            }
        }

        [MenuItem("Tools/YHLibrary/仅刷新剑星红莲 (Scarlet) 皮肤质感与次表面散射")]
        public static void RefreshScarletSkinOnly()
        {
            if (!AssetDatabase.IsValidFolder(TexFolder))
            {
                EditorUtility.DisplayDialog("找不到红莲贴图目录", $"未找到贴图目录：\n{TexFolder}", "知道了");
                return;
            }

            EnsureFolder("Assets/YHLibrary/Materials", "Scarlet");
            AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

            // 仅配置红莲皮肤专属贴图（绝不触碰薇尔莉特任何资产）
            int texCount = ConfigureScarletSkinTexturesOnly();
            BuildScarletSkinMaterialsOnly();

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();
            SceneView.RepaintAll();

            EditorUtility.DisplayDialog(
                "红莲皮肤写实升级完成",
                $"已为剑星红莲（Scarlet）单独完成写实皮肤与完整次表面散射装配：\n" +
                $"• 已导入/校准红莲专属皮肤贴图：{texCount} 张（4K 去噪细毛孔法线 + 3D 烘焙曲率/厚度/AO/粗糙度）\n" +
                $"• 已更新红莲 5 个皮肤材质球（脸部、嘴唇、颈部躯干、双臂、双腿）\n" +
                $"• 薇尔莉特的所有贴图、材质与 Shader 均保持零改动。\n\n" +
                $"Scene / Game 视图已自动刷新，可拉近脸部和脖子看效果！",
                "太棒了");
        }

        [MenuItem("Tools/YHLibrary/仅刷新剑星红莲 (Scarlet) 眼睛（薇尔莉特备份眼球Shader）")]
        public static void RefreshScarletEyesOnly()
        {
            if (!File.Exists(FbxPath))
            {
                EditorUtility.DisplayDialog("找不到红莲模型", $"未找到模型文件：\n{FbxPath}", "知道了");
                return;
            }

            EnsureFolder("Assets/YHLibrary/Materials", "Scarlet");
            AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

            Shader eyeShader = Shader.Find(ScarletEyeShaderName);
            if (eyeShader == null)
            {
                EditorUtility.DisplayDialog("找不到红莲眼球 Shader", $"请等待 Unity 完成编译后再点：\nAssets/YHLibrary/Shaders/S_PRC_Scarlet_Eyes.shader", "知道了");
                return;
            }

            // 仅刷新红莲眼睛 5 个材质球（虹膜、巩膜、瞳孔、角膜壳、泪线），完全不触碰皮肤和薇尔莉特！
            var eyeRemap = new Dictionary<string, Material>();
            BuildScarletEyeMaterialsInto(eyeRemap);

            // 仅增量更新 Scarlet.fbx 上的眼睛材质 Remap（保留你已经调好的皮肤/头发/衣服材质）
            RemapFbxMaterials(FbxPath, eyeRemap);

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();
            SceneView.RepaintAll();

            EditorUtility.DisplayDialog(
                "红莲眼球升级完成",
                $"已为剑星红莲（Scarlet）换上从薇尔莉特备份适配的专属眼球 Shader（PRC/Scarlet_Eyes）：\n" +
                $"• 虹膜（M_Scarlet_Eye_Iris）：12 步斯涅尔角膜折射深瞳视差 + 凹面琥珀焦散 + 瞳缘过渡 + 上眼睑投影\n" +
                $"• 巩膜（M_Scarlet_Eye_Sclera）：暖色次表面散射 + 上眼睑投影 + 眼角自然阴影\n" +
                $"• 瞳孔（M_Scarlet_Eye_Pupil）：光学深黑 + 连续角膜高光反射\n" +
                $"• 角膜壳（M_Scarlet_Eye_Cornea）与下眼睑泪线（M_Scarlet_Eye_Tearline）已拆开独立调透亮\n\n" +
                $"你的红莲皮肤参数与薇尔莉特全部资产均保持零改动！",
                "太棒了");
        }

        [MenuItem("Tools/YHLibrary/仅刷新剑星红莲 (Scarlet) 服装、斗笠、铠甲与金属武器")]
        public static void RefreshScarletOutfitAndMetalOnly()
        {
            if (!AssetDatabase.IsValidFolder(TexFolder))
            {
                EditorUtility.DisplayDialog("找不到红莲贴图目录", $"未找到贴图目录：\n{TexFolder}", "知道了");
                return;
            }

            EnsureFolder("Assets/YHLibrary/Materials", "Scarlet");
            AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

            Shader outfitShader = Shader.Find(ScarletOutfitShaderName);
            if (outfitShader == null)
            {
                EditorUtility.DisplayDialog("找不到红莲服装金属 Shader", $"请等待 Unity 完成编译后再点：\nAssets/YHLibrary/Shaders/S_PRC_Scarlet_OutfitMetal.shader", "知道了");
                return;
            }

            // 仅刷新红莲 4 套服装/斗笠/铠甲/武器材质，绝不动皮肤、眼睛、头发与薇尔莉特！
            var dummy = new Dictionary<string, Material>();
            BuildScarletOutfitAndMetalMaterialsInto(dummy);

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();
            SceneView.RepaintAll();

            EditorUtility.DisplayDialog(
                "红莲服装与金属升级完成",
                $"已为剑星红莲（Scarlet）换上从薇尔莉特金属 Shader 备份升级的专属服装金属着色器（PRC/Scarlet_OutfitMetal）：\n" +
                $"• 太刀与刀鞘（M_Scarlet_Weapon）：高对比棚拍拉丝精钢 + 锐利刀刃倒角高光\n" +
                $"• 鎏金铠甲与紫袖（M_Scarlet_Armor_03）：金属甲片高亮鎏金反光 + 丝绸袖套柔绒光泽\n" +
                $"• 主体和风服饰（M_Scarlet_Outfit_01）：真丝绒面侧光光泽 + 金属扣饰高亮对比 + 双面受光\n" +
                $"• 大斗笠（M_Scarlet_Hat_02）：鎏金笠顶垂饰金属质感 + 竹编质感立体法线\n\n" +
                $"红莲的皮肤/眼睛参数与薇尔莉特全部资产均保持零改动！",
                "太棒了");
        }

        [MenuItem("Tools/YHLibrary/将剑星红莲 (Scarlet) 放入当前场景")]
        public static void SpawnScarletInScene()
        {
            GameObject prefab = AssetDatabase.LoadAssetAtPath<GameObject>(FbxPath);
            if (prefab == null)
            {
                EditorUtility.DisplayDialog("找不到模型", $"无法加载：\n{FbxPath}\n请先等待 Unity 导入完成。", "知道了");
                return;
            }

            GameObject existing = GameObject.Find("Nikke_Scarlet");
            if (existing != null)
            {
                Selection.activeGameObject = existing;
                EditorGUIUtility.PingObject(existing);
                SceneView.FrameLastActiveSceneView();
                return;
            }

            GameObject instance = (GameObject)PrefabUtility.InstantiatePrefab(prefab);
            instance.name = "Nikke_Scarlet";
            Undo.RegisterCreatedObjectUndo(instance, "放入剑星红莲角色");

            // 若当前场景有 Violet Evergarden，自动摆在她旁边 1.25m 处方便对比或单独打光
            GameObject violet = GameObject.Find("Violet Evergarden");
            if (violet != null)
            {
                instance.transform.position = violet.transform.position + new Vector3(1.25f, 0f, 0f);
                instance.transform.rotation = violet.transform.rotation;
            }
            else
            {
                instance.transform.position = Vector3.zero;
                instance.transform.rotation = Quaternion.identity;
            }

            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
            Selection.activeGameObject = instance;
            EditorGUIUtility.PingObject(instance);
            SceneView.FrameLastActiveSceneView();
            Debug.Log("[ScarletUnitySetupTool] 已将剑星红莲（Nikke_Scarlet）放入当前场景，记得按 Ctrl+S 保存场景。");
        }

        private static int ConfigureScarletTextures()
        {
            string[] guids = AssetDatabase.FindAssets("t:Texture2D", new[] { TexFolder });
            int count = 0;

            AssetDatabase.StartAssetEditing();
            try
            {
                foreach (string guid in guids)
                {
                    string path = AssetDatabase.GUIDToAssetPath(guid).Replace('\\', '/');
                    TextureImporter imp = AssetImporter.GetAtPath(path) as TextureImporter;
                    if (imp == null)
                        continue;

                    string fn = Path.GetFileName(path);
                    string fnNoExt = Path.GetFileNameWithoutExtension(path);
                    bool dirty = false;

                    // 1) 标准 OpenGL 切线法线图
                    if (fnNoExt.EndsWith("_Normal_GL", StringComparison.OrdinalIgnoreCase) ||
                        fnNoExt.Equals("MMX-BE4-G8-Iris-009-N", StringComparison.OrdinalIgnoreCase))
                    {
                        dirty |= SetNormal(imp, fromGrayscale: false, heightScale: 0.05f, maxSize: 4096);
                    }
                    // 2) DAZ 高度凹凸图 -> 嘴部/牙齿用柔和凹凸（皮肤已改用专属 4K 去噪 Scarlet_*_Normal_GL.png）
                    else if (fnNoExt.StartsWith("G8FBase", StringComparison.OrdinalIgnoreCase) &&
                             fnNoExt.IndexOf("MapB_", StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        dirty |= SetNormal(imp, fromGrayscale: true, heightScale: 0.005f, maxSize: 4096);
                    }
                    // 3) 线性数据图（MaskMap / ORM / RMOM / Curvature / Thickness / AO / 原始DX法线 / Specular / Mask / ADIR）
                    else if (fnNoExt.EndsWith("_MaskMap", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_RMOM", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_Curvature", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_Thickness", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_ORM", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_AO", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_N", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_Mask", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_WP_M", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.EndsWith("_ADIR", StringComparison.OrdinalIgnoreCase) ||
                             fnNoExt.IndexOf("MapS_", StringComparison.OrdinalIgnoreCase) >= 0 ||
                             fnNoExt.EndsWith("-B", StringComparison.OrdinalIgnoreCase))
                    {
                        dirty |= SetLinear(imp, maxSize: 4096);
                    }
                    // 4) sRGB 颜色贴图（带 Alpha 透明或镂空的自动保留 Alpha）
                    else
                    {
                        bool keepAlpha =
                            fnNoExt.Equals("CH_M_NA_961_03_A", StringComparison.OrdinalIgnoreCase) ||
                            fnNoExt.StartsWith("Scarlet_Hair_BaseColor", StringComparison.OrdinalIgnoreCase) ||
                            fnNoExt.StartsWith("Scarlet_Fur_BaseColor", StringComparison.OrdinalIgnoreCase) ||
                            fnNoExt.StartsWith("Scarlet_Eyebrow_BaseColor", StringComparison.OrdinalIgnoreCase) ||
                            fnNoExt.StartsWith("Scarlet_Eyelashes_BaseColor", StringComparison.OrdinalIgnoreCase);
                        dirty |= SetColor(imp, keepAlpha, maxSize: 4096);
                    }

                    if (dirty)
                    {
                        imp.SaveAndReimport();
                    }
                    count++;
                }
            }
            finally
            {
                AssetDatabase.StopAssetEditing();
                AssetDatabase.Refresh();
            }

            return count;
        }

        private static Dictionary<string, Material> BuildAllScarletMaterials()
        {
            var map = new Dictionary<string, Material>();

            // === A. 剑星 4K 服装 / 斗笠 / 铠甲 / 武器（薇尔莉特金属备份升级版 PRC/Scarlet_OutfitMetal）===
            BuildScarletOutfitAndMetalMaterialsInto(map);

            // === B. 红莲头发 & 斗笠毛领 (PRC/Hair_Marschner_Dither 零乱序抖动深度发丝) ===
            Material matHair = CreateOrUpdateHairDither(
                "M_Scarlet_Hair",
                LoadTex("Scarlet_Hair_BaseColor.png"),
                LoadTex("Scarlet_Hair_AO.png"),
                baseTint: new Color(0.84f, 0.76f, 0.88f, 1f),      // 红莲标志性淡丁香银紫白发
                scatterTint: new Color(0.90f, 0.82f, 0.94f, 1f),
                specR: new Color(1.0f, 0.98f, 1.0f, 1f),
                specTRT: new Color(0.86f, 0.74f, 0.92f, 1f),
                opacity: 1.25f, cutoff: 0.62f, softness: 0.85f);
            map["MI_CH_M_NA_961_Hair"] = matHair;

            Material matFur = CreateOrUpdateHairDither(
                "M_Scarlet_HatFluff",
                LoadTex("Scarlet_Fur_BaseColor.png"),
                LoadTex("Scarlet_Fur_AO.png"),
                baseTint: new Color(0.95f, 0.94f, 0.96f, 1f),      // 斗笠蓬松纯白毛领
                scatterTint: new Color(0.98f, 0.96f, 0.98f, 1f),
                specR: new Color(1.0f, 1.0f, 1.0f, 1f),
                specTRT: new Color(0.92f, 0.90f, 0.95f, 1f),
                opacity: 1.35f, cutoff: 0.58f, softness: 0.80f);
            map["MI_CH_M_NA_961_Fur"] = matFur;

            // === C. 眉毛 (PRC/Eyebrow) & 眼睫毛 (PRC/Hair_Marschner 软透明) ===
            Material matBrow = CreateOrUpdateEyebrow(
                "M_Scarlet_Eyebrow",
                LoadTex("Scarlet_Eyebrow_BaseColor.png"));
            map["MI_CH_M_NA_961_Eyebrow"] = matBrow;

            Material matLash = CreateOrUpdateEyelashes(
                "M_Scarlet_Eyelashes",
                LoadTex("Scarlet_Eyelashes_BaseColor.png"));
            map["Eyelashes-1"] = matLash;

            // === D. 红莲写实皮肤（专属 4K 去噪法线 + 3D 烘焙曲率/厚度/RMOM + 完整 PISSS 次表面散射！）===
            BuildScarletSkinMaterialsInto(map);

            Material matFingernails = CreateOrUpdateHdrpLit(
                "M_Scarlet_Fingernails",
                LoadTex("Scarlet_Arms_D.png"),
                LoadTex("G8FBaseArmsMapB_1004.jpg"),
                null,
                doubleSided: false, alphaClip: false, alphaCutoff: 0.5f, normalScale: 0.3f,
                fixedMetallic: 0.0f, fixedSmoothness: 0.82f);
            map["Fingernails-2"] = matFingernails;

            Material matToenails = CreateOrUpdateHdrpLit(
                "M_Scarlet_Toenails",
                LoadTex("Scarlet_Legs_D.png"),
                LoadTex("G8FBaseLegsMapB_1003.jpg"),
                null,
                doubleSided: false, alphaClip: false, alphaCutoff: 0.5f, normalScale: 0.3f,
                fixedMetallic: 0.0f, fixedSmoothness: 0.80f);
            map["Toenails-2"] = matToenails;

            // === E. 红莲眼睛（使用薇尔莉特备份适配版 PRC/Scarlet_Eyes + 独立角膜与泪线）& 牙齿 ===
            BuildScarletEyeMaterialsInto(map);

            Material matTeeth = CreateOrUpdateHdrpLit(
                "M_Scarlet_Teeth",
                LoadTex("G8FBaseMouthMapD_1005.jpg"),
                LoadTex("G8FBaseMouthMapB_1005.jpg"),
                null,
                doubleSided: false, alphaClip: false, alphaCutoff: 0.5f, normalScale: 0.5f,
                fixedMetallic: 0.0f, fixedSmoothness: 0.75f);
            map["Teeth-2"] = matTeeth;

            return map;
        }

        private static void BuildScarletOutfitAndMetalMaterialsInto(Dictionary<string, Material> map)
        {
            Shader outfitShader = Shader.Find(ScarletOutfitShaderName) ?? Shader.Find("HDRP/Lit");

            // 1) 主体服饰 & 绑腿（84% 真丝/织物/皮革 + 16% 金属扣饰金线）
            Material mat01 = CreateOrUpdateScarletOutfitMetal(
                outfitShader,
                "M_Scarlet_Outfit_01",
                LoadTex("CH_M_NA_961_01_A.png"),
                LoadTex("CH_M_NA_961_01_Normal_GL.png"),
                LoadTex("CH_M_NA_961_01_MaskMap.png"),
                normalScale: 1.08f,
                metalRoughMin: 0.06f, metalRoughMax: 0.27f, aniso: 0.42f, edgePolish: 1.25f, metalSat: 1.16f,
                clothRoughMin: 0.22f, clothRoughMax: 0.88f, clothWrap: 0.18f,
                sheenStr: 0.48f, sheenRough: 0.46f, sheenCol: new Color(1.0f, 0.97f, 0.95f, 1f),
                clothSpec: 0.92f, studioBlend: 0.80f, studioInt: 1.58f, studioContrast: 2.05f,
                aoContrast: 1.75f, alphaClip: false, clipCutoff: 0.45f);
            map["MI_CH_M_NA_961_01-2.001"] = mat01;
            map["MI_CH_M_NA_961_01-3.001"] = mat01;

            // 2) 标志性大斗笠（72% 编织竹笠/漆面 + 28% 鎏金笠顶与垂饰金属）
            Material mat02 = CreateOrUpdateScarletOutfitMetal(
                outfitShader,
                "M_Scarlet_Hat_02",
                LoadTex("CH_M_NA_961_02_A.png"),
                LoadTex("CH_M_NA_961_02_Normal_GL.png"),
                LoadTex("CH_M_NA_961_02_MaskMap.png"),
                normalScale: 1.15f,
                metalRoughMin: 0.055f, metalRoughMax: 0.26f, aniso: 0.45f, edgePolish: 1.30f, metalSat: 1.18f,
                clothRoughMin: 0.24f, clothRoughMax: 0.86f, clothWrap: 0.14f,
                sheenStr: 0.28f, sheenRough: 0.56f, sheenCol: new Color(0.98f, 0.95f, 0.90f, 1f),
                clothSpec: 0.95f, studioBlend: 0.82f, studioInt: 1.65f, studioContrast: 2.10f,
                aoContrast: 1.85f, alphaClip: false, clipCutoff: 0.45f);
            map["MI_CH_M_NA_961_02"] = mat02;

            // 3) 鎏金铠甲、护腕 & 深紫丝绸袖套（34% 鎏金/精钢甲片 + 66% 丝绸织物）
            Material mat03 = CreateOrUpdateScarletOutfitMetal(
                outfitShader,
                "M_Scarlet_Armor_03",
                LoadTex("CH_M_NA_961_03_A.png"),
                LoadTex("CH_M_NA_961_03_Normal_GL.png"),
                LoadTex("CH_M_NA_961_03_MaskMap.png"),
                normalScale: 1.12f,
                metalRoughMin: 0.055f, metalRoughMax: 0.26f, aniso: 0.48f, edgePolish: 1.32f, metalSat: 1.18f,
                clothRoughMin: 0.20f, clothRoughMax: 0.88f, clothWrap: 0.16f,
                sheenStr: 0.44f, sheenRough: 0.48f, sheenCol: new Color(0.90f, 0.84f, 1.0f, 1f),
                clothSpec: 0.95f, studioBlend: 0.82f, studioInt: 1.65f, studioContrast: 2.10f,
                aoContrast: 1.95f, alphaClip: true, clipCutoff: 0.45f);
            map["MI_CH_M_NA_961_03"]       = mat03;
            map["MI_CH_M_NA_961_03-2.001"] = mat03;
            map["MI_CH_M_NA_961_03-3.001"] = mat03;

            // 4) 红莲太刀与刀鞘（99.9% 高抛光锻造精钢 + 鎏金刀装）
            Material matWp = CreateOrUpdateScarletOutfitMetal(
                outfitShader,
                "M_Scarlet_Weapon",
                LoadTex("CH_M_NA_961_WP_A.png"),
                LoadTex("CH_M_NA_961_WP_Normal_GL.png"),
                LoadTex("CH_M_NA_961_WP_MaskMap.png"),
                normalScale: 1.18f,
                metalRoughMin: 0.045f, metalRoughMax: 0.24f, aniso: 0.55f, edgePolish: 1.45f, metalSat: 1.12f,
                clothRoughMin: 0.25f, clothRoughMax: 0.75f, clothWrap: 0.08f,
                sheenStr: 0.0f, sheenRough: 0.50f, sheenCol: Color.white,
                clothSpec: 1.0f, studioBlend: 0.84f, studioInt: 1.72f, studioContrast: 2.15f,
                aoContrast: 2.15f, alphaClip: false, clipCutoff: 0.45f);
            map["MI_CH_M_NA_961_WP"]     = matWp;
            map["MA_CH_M_NA_961_Weapon"] = matWp;
        }

        private static Material CreateOrUpdateScarletOutfitMetal(
            Shader shader,
            string matName,
            Texture2D baseColor,
            Texture2D normalMap,
            Texture2D maskMap,
            float normalScale,
            float metalRoughMin,
            float metalRoughMax,
            float aniso,
            float edgePolish,
            float metalSat,
            float clothRoughMin,
            float clothRoughMax,
            float clothWrap,
            float sheenStr,
            float sheenRough,
            Color sheenCol,
            float clothSpec,
            float studioBlend,
            float studioInt,
            float studioContrast,
            float aoContrast,
            bool alphaClip,
            float clipCutoff)
        {
            Material mat = LoadOrCreateMaterial(matName, shader);
            mat.shader = shader;

            mat.SetTexture("_BaseColorMap", baseColor);
            mat.SetColor("_BaseColor", Color.white);
            mat.SetTexture("_T_MaskMap", maskMap);
            mat.SetTexture("_T_NormalMap", normalMap);
            mat.SetFloat("_NormalStrength", normalScale);

            mat.SetFloat("_MetalRoughMin", metalRoughMin);
            mat.SetFloat("_MetalRoughMax", metalRoughMax);
            mat.SetFloat("_Anisotropy", aniso);
            mat.SetFloat("_EdgePolishStrength", edgePolish);
            mat.SetFloat("_EdgePolishRough", 0.030f);
            mat.SetFloat("_MetalF0Boost", 1.12f);
            mat.SetFloat("_MetalSatBoost", metalSat);

            mat.SetFloat("_ClothRoughMin", clothRoughMin);
            mat.SetFloat("_ClothRoughMax", clothRoughMax);
            mat.SetFloat("_ClothWrap", clothWrap);
            mat.SetFloat("_ClothSheenStrength", sheenStr);
            mat.SetFloat("_ClothSheenRoughness", sheenRough);
            mat.SetColor("_ClothSheenColor", sheenCol);
            mat.SetFloat("_ClothSpecStrength", clothSpec);
            mat.SetFloat("_ClothEnvDiffuse", 1.06f);

            mat.SetFloat("_AOStrength", 1.02f);
            mat.SetFloat("_AOContrast", aoContrast);
            mat.SetFloat("_StudioBlend", studioBlend);
            mat.SetFloat("_StudioIntensity", studioInt);
            mat.SetFloat("_StudioContrast", studioContrast);
            mat.SetFloat("_StudioRotation", 0.65f);
            mat.SetFloat("_EnvSkyStrength", 0.88f);
            mat.SetFloat("_DirectSpecStrength", 1.55f);
            mat.SetFloat("_ShadowFloor", 0.15f);

            mat.SetFloat("_AlphaClipEnable", alphaClip ? 1f : 0f);
            mat.SetFloat("_ClipThreshold", clipCutoff);
            // 同步给 HDRP ShadowCaster 内置的 _AlphaCutoff / _AlphaCutoffShadow
            mat.SetFloat("_AlphaCutoffEnable", alphaClip ? 1f : 0f);
            mat.SetFloat("_AlphaCutoff", clipCutoff);
            mat.SetFloat("_AlphaCutoffShadow", clipCutoff);
            SetKeyword(mat, "_ALPHATEST_ON", alphaClip);

            mat.SetFloat("_ReceiveDirectionalShadow", 1f);
            SetKeyword(mat, "RECEIVE_DIRECTIONAL_SHADOW", true);

            // 恢复标准不透明渲染队列（避免从 HDRP/Lit 切过来残留自定义队列）
            mat.renderQueue = -1;
            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static Material CreateOrUpdateHdrpLit(
            string matName,
            Texture2D baseColor,
            Texture2D normalMap,
            Texture2D maskMap,
            bool doubleSided,
            bool alphaClip,
            float alphaCutoff,
            float normalScale,
            float fixedMetallic = 0f,
            float fixedSmoothness = 0.5f,
            Color? baseTint = null)
        {
            Shader lit = Shader.Find("HDRP/Lit");
            Material mat = LoadOrCreateMaterial(matName, lit);
            mat.shader = lit;

            Color tint = baseTint ?? Color.white;
            mat.SetColor("_BaseColor", tint);
            mat.SetColor("_Color", tint);
            mat.SetTexture("_BaseColorMap", baseColor);
            mat.SetTexture("_MainTex", baseColor);

            mat.SetFloat("_SurfaceType", 0f); // Opaque
            mat.SetFloat("_DoubleSidedEnable", doubleSided ? 1f : 0f);
            mat.SetFloat("_DoubleSidedNormalMode", 1f); // Flip
            mat.SetVector("_DoubleSidedConstants", new Vector4(1f, 1f, -1f, 0f));
            mat.SetFloat("_CullMode", doubleSided ? 0f : 2f);
            mat.SetFloat("_CullModeForward", doubleSided ? 0f : 2f);
            mat.SetFloat("_OpaqueCullMode", doubleSided ? 0f : 2f);
            SetKeyword(mat, "_DOUBLESIDED_ON", doubleSided);

            mat.SetFloat("_AlphaCutoffEnable", alphaClip ? 1f : 0f);
            mat.SetFloat("_AlphaCutoff", alphaCutoff);
            mat.SetFloat("_Cutoff", alphaCutoff);
            mat.SetFloat("_AlphaCutoffShadow", alphaCutoff);
            SetKeyword(mat, "_ALPHATEST_ON", alphaClip);

            if (normalMap != null)
            {
                mat.SetTexture("_NormalMap", normalMap);
                mat.SetFloat("_NormalScale", normalScale);
                mat.SetFloat("_NormalMapSpace", 0f);
                SetKeyword(mat, "_NORMALMAP", true);
                SetKeyword(mat, "_NORMALMAP_TANGENT_SPACE", true);
            }
            else
            {
                mat.SetTexture("_NormalMap", null);
                SetKeyword(mat, "_NORMALMAP", false);
            }

            if (maskMap != null)
            {
                mat.SetTexture("_MaskMap", maskMap);
                mat.SetFloat("_Metallic", 1f);
                mat.SetFloat("_MetallicRemapMin", 0f);
                mat.SetFloat("_MetallicRemapMax", 1f);
                mat.SetFloat("_Smoothness", 1f);
                mat.SetFloat("_SmoothnessRemapMin", 0.05f);
                mat.SetFloat("_SmoothnessRemapMax", 0.96f);
                mat.SetFloat("_AORemapMin", 0.15f);
                mat.SetFloat("_AORemapMax", 1f);
                SetKeyword(mat, "_MASKMAP", true);
            }
            else
            {
                mat.SetTexture("_MaskMap", null);
                mat.SetFloat("_Metallic", fixedMetallic);
                mat.SetFloat("_Smoothness", fixedSmoothness);
                SetKeyword(mat, "_MASKMAP", false);
            }

            mat.SetFloat("_EnableGeometricSpecularAA", 1f);
            SetKeyword(mat, "_ENABLE_GEOMETRIC_SPECULAR_AA", true);

            ValidateHdrpLitMaterial(mat);
            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static int ConfigureScarletSkinTexturesOnly()
        {
            string[] parts = { "Head", "Torso", "Legs", "Arms" };
            int count = 0;

            AssetDatabase.StartAssetEditing();
            try
            {
                foreach (string part in parts)
                {
                    // 4K 去噪细腻皮肤 OpenGL 法线
                    string normPath = $"{TexFolder}/Scarlet_{part}_Normal_GL.png";
                    TextureImporter normImp = AssetImporter.GetAtPath(normPath) as TextureImporter;
                    if (normImp != null)
                    {
                        if (SetNormal(normImp, fromGrayscale: false, heightScale: 0.05f, maxSize: 4096))
                            normImp.SaveAndReimport();
                        count++;
                    }

                    // 线性次表面散射与表面通道贴图（RMOM / Curvature / Thickness）
                    string[] linearSuffixes = { "RMOM", "Curvature", "Thickness" };
                    foreach (string suf in linearSuffixes)
                    {
                        string linPath = $"{TexFolder}/Scarlet_{part}_{suf}.png";
                        TextureImporter linImp = AssetImporter.GetAtPath(linPath) as TextureImporter;
                        if (linImp != null)
                        {
                            if (SetLinear(linImp, maxSize: 2048))
                                linImp.SaveAndReimport();
                            count++;
                        }
                    }

                    // 皮肤 sRGB 漫反射贴图保持 4K 清晰
                    string diffPath = $"{TexFolder}/Scarlet_{part}_D.png";
                    TextureImporter diffImp = AssetImporter.GetAtPath(diffPath) as TextureImporter;
                    if (diffImp != null)
                    {
                        if (SetColor(diffImp, keepAlpha: false, maxSize: 4096))
                            diffImp.SaveAndReimport();
                        count++;
                    }
                }
            }
            finally
            {
                AssetDatabase.StopAssetEditing();
                AssetDatabase.Refresh();
            }

            return count;
        }

        private static void BuildScarletSkinMaterialsOnly()
        {
            var dummy = new Dictionary<string, Material>();
            BuildScarletSkinMaterialsInto(dummy);
        }

        private static void BuildScarletSkinMaterialsInto(Dictionary<string, Material> map)
        {
            // 脸部：去噪 4K 细毛孔法线 + 真实 3D 曲率/厚度/AO/粗糙度 + 细腻双瓣高光与桃绒光晕
            Material matFace = CreateOrUpdateSkin(
                "M_Scarlet_Skin_Head",
                albedo:      LoadTex("Scarlet_Head_D.png"),
                normalMap:   LoadTex("Scarlet_Head_Normal_GL.png"),
                rmomMap:     LoadTex("Scarlet_Head_RMOM.png"),
                curvMap:     LoadTex("Scarlet_Head_Curvature.png"),
                thickMap:    LoadTex("Scarlet_Head_Thickness.png"),
                normalScale: 1.05f,
                detailScale: 0.18f,
                detailTile:  32.0f,
                roughScale:  0.84f,
                specScale:   1.15f,
                oilLobe:     0.18f,
                envSpec:     0.68f,
                fuzzStr:     0.32f,
                curvScale:   0.78f,
                transStr:    1.10f,
                transDiffuse: 0.75f);
            map["Face-2"]      = matFace;
            map["EyeSocket-2"] = matFace;

            // 嘴唇：保留细腻唇纹（降低面部毛孔细节叠加），水润自然光泽 + 柔和红润透光
            Material matLips = CreateOrUpdateSkin(
                "M_Scarlet_Skin_Lips",
                albedo:      LoadTex("Scarlet_Head_D.png"),
                normalMap:   LoadTex("Scarlet_Head_Normal_GL.png"),
                rmomMap:     LoadTex("Scarlet_Head_RMOM.png"),
                curvMap:     LoadTex("Scarlet_Head_Curvature.png"),
                thickMap:    LoadTex("Scarlet_Head_Thickness.png"),
                normalScale: 1.15f,
                detailScale: 0.06f,
                detailTile:  32.0f,
                roughScale:  0.56f,
                specScale:   1.50f,
                oilLobe:     0.34f,
                envSpec:     0.88f,
                fuzzStr:     0.14f,
                curvScale:   0.82f,
                transStr:    0.95f,
                transDiffuse: 0.30f);
            map["Lips-2"] = matLips;

            // 颈部与躯干：彻底消除原凹凸图块状坑洼，与下颌线无缝衔接的丝滑瓷肌
            Material matTorso = CreateOrUpdateSkin(
                "M_Scarlet_Skin_Torso",
                albedo:      LoadTex("Scarlet_Torso_D.png"),
                normalMap:   LoadTex("Scarlet_Torso_Normal_GL.png"),
                rmomMap:     LoadTex("Scarlet_Torso_RMOM.png"),
                curvMap:     LoadTex("Scarlet_Torso_Curvature.png"),
                thickMap:    LoadTex("Scarlet_Torso_Thickness.png"),
                normalScale: 0.85f,
                detailScale: 0.14f,
                detailTile:  30.0f,
                roughScale:  0.86f,
                specScale:   1.10f,
                oilLobe:     0.14f,
                envSpec:     0.64f,
                fuzzStr:     0.28f,
                curvScale:   1.00f,
                transStr:    1.35f);
            map["Torso-3"]         = matTorso;
            map["Torso-5"]         = matTorso;
            map["GP_Torso-1"]      = matTorso;
            map["GP_Torso_Back-1"] = matTorso;

            Material matArms = CreateOrUpdateSkin(
                "M_Scarlet_Skin_Arms",
                albedo:      LoadTex("Scarlet_Arms_D.png"),
                normalMap:   LoadTex("Scarlet_Arms_Normal_GL.png"),
                rmomMap:     LoadTex("Scarlet_Arms_RMOM.png"),
                curvMap:     LoadTex("Scarlet_Arms_Curvature.png"),
                thickMap:    LoadTex("Scarlet_Arms_Thickness.png"),
                normalScale: 0.90f,
                detailScale: 0.14f,
                detailTile:  30.0f,
                roughScale:  0.86f,
                specScale:   1.10f,
                oilLobe:     0.14f,
                envSpec:     0.64f,
                fuzzStr:     0.28f,
                curvScale:   1.00f,
                transStr:    1.45f);
            map["Arms-2"] = matArms;

            Material matLegs = CreateOrUpdateSkin(
                "M_Scarlet_Skin_Legs",
                albedo:      LoadTex("Scarlet_Legs_D.png"),
                normalMap:   LoadTex("Scarlet_Legs_Normal_GL.png"),
                rmomMap:     LoadTex("Scarlet_Legs_RMOM.png"),
                curvMap:     LoadTex("Scarlet_Legs_Curvature.png"),
                thickMap:    LoadTex("Scarlet_Legs_Thickness.png"),
                normalScale: 0.90f,
                detailScale: 0.14f,
                detailTile:  30.0f,
                roughScale:  0.85f,
                specScale:   1.12f,
                oilLobe:     0.15f,
                envSpec:     0.65f,
                fuzzStr:     0.28f,
                curvScale:   1.00f,
                transStr:    1.30f);
            map["Legs-2"] = matLegs;
        }

        private static Material CreateOrUpdateSkin(
            string matName,
            Texture2D albedo,
            Texture2D normalMap,
            Texture2D rmomMap,
            Texture2D curvMap,
            Texture2D thickMap,
            float normalScale,
            float detailScale,
            float detailTile,
            float roughScale,
            float specScale,
            float oilLobe,
            float envSpec,
            float fuzzStr,
            float curvScale,
            float transStr,
            float transDiffuse = 0.45f)
        {
            Material tpl = AssetDatabase.LoadAssetAtPath<Material>(VioletSkinTemplateMat);
            Shader skinShader = tpl != null ? tpl.shader : Shader.Find("PRC/Skin_PISSS");
            Material mat = LoadOrCreateMaterial(matName, skinShader);
            // 仅读取模板中的预积分 LUT 引用与基础结构，绝不修改模板自身
            if (tpl != null)
                mat.CopyPropertiesFromMaterial(tpl);
            else
                mat.shader = skinShader;

            mat.SetTexture("_BaseColorMap", albedo);
            mat.SetTexture("_T_Normal", normalMap);
            mat.SetTexture("_T_Rmom", rmomMap);
            mat.SetTexture("_T_Curvature", curvMap);
            mat.SetTexture("_T_Thickness", thickMap);

            // 细腻写实表皮法线 + 微距超细毛孔（避免粗糙颗粒感）
            mat.SetFloat("_S_Normal", normalScale);
            mat.SetFloat("_LowNormalSmoothness", 0.80f);
            mat.SetFloat("_DetailNormal_K", detailScale > 0.001f ? 1.0f : 0.0f);
            SetKeyword(mat, "DETAIL_NORMAL_K", detailScale > 0.001f);
            mat.SetFloat("_S_DetailNormal", detailScale);
            mat.SetFloat("_DetailNormalTiling", detailTile);
            mat.SetFloat("_DetailVisibleDistance", 2.2f);

            // 表面粗糙度与真实 3D AO（修复原 _S_AO=0.35 导致的环境光与高光发灰发死问题）
            mat.SetFloat("_S_Roughness", roughScale);
            mat.SetFloat("_S_Metallic", 0.0f);
            mat.SetFloat("_S_AO", 0.95f);

            // 肤色保真：自然白皙清透，保留红莲自带淡腮红与唇部渐变
            mat.SetFloat("_SkinFairness", 0.16f);
            mat.SetColor("_BaseColorTint", new Color(1.0f, 0.99f, 0.985f, 1.0f));

            // 写实双瓣 GGX 高光 + 桃绒柔和侧光
            mat.SetFloat("_SpecularScale", specScale);
            mat.SetFloat("_OilLobeWeight", oilLobe);
            mat.SetFloat("_FuzzStrength", fuzzStr);
            mat.SetColor("_FuzzColor", new Color(1.0f, 0.96f, 0.93f, 1.0f));
            mat.SetFloat("_EnvDiffuseStrength", 1.15f);
            mat.SetFloat("_EnvSpecularStrength", envSpec);
            mat.SetFloat("_EnvLodBias", 2.5f);

            // 完整预积分次表面散射 (Pre-Integrated SSS) + 克制阴影暖色渗光（避免鼻头过红发糊）
            mat.SetFloat("_CurvatureScale", curvScale);
            mat.SetFloat("_ShadowSoftness", 0.28f);
            mat.SetColor("_WrapLightingRGB", new Color(0.20f, 0.15f, 0.12f, 1.0f));
            mat.SetFloat("_ReceiveDirectionalShadow", 1.0f);
            SetKeyword(mat, "RECEIVE_DIRECTIONAL_SHADOW", true);

            // 完整 3D 厚度透光散射（克制耳廓与鼻翼微透光，避免正面/侧背光下鼻头发红发光）
            mat.SetFloat("_ThicknessScale", 0.22f);
            mat.SetFloat("_MinThicknessNormalized", 0.0f);
            mat.SetColor("_TransmittanceTint", new Color(0.90f, 0.34f, 0.20f, 1.0f));
            mat.SetFloat("_TransmittanceStrength", transStr);
            mat.SetFloat("_TransmittanceDistortion", 0.45f);
            mat.SetFloat("_TransmittancePower", 2.8f);
            mat.SetFloat("_TransmittanceDiffuse", transDiffuse);
            mat.SetFloat("_TransmittanceMaskPower", 3.0f);
            mat.SetFloat("_TransmittanceEnvStrength", 0.08f);

            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static Material CreateOrUpdateHairDither(
            string matName,
            Texture2D baseColor,
            Texture2D aoMap,
            Color baseTint,
            Color scatterTint,
            Color specR,
            Color specTRT,
            float opacity,
            float cutoff,
            float softness)
        {
            Material tpl = AssetDatabase.LoadAssetAtPath<Material>(VioletHairTemplateMat);
            Shader ditherShader = Shader.Find("PRC/Hair_Marschner_Dither") ?? Shader.Find("PRC/Hair_Marschner");
            Material mat = LoadOrCreateMaterial(matName, ditherShader);
            if (tpl != null)
                mat.CopyPropertiesFromMaterial(tpl);
            mat.shader = ditherShader;

            mat.SetTexture("_BaseColorMap", baseColor);
            mat.SetTexture("_T_AO", aoMap);
            mat.SetTexture("_T_Normal", null);
            mat.SetTexture("_T_Rmom", null);

            mat.SetColor("_BaseColor", baseTint);
            mat.SetColor("_ScatterTint", scatterTint);
            mat.SetColor("_SpecularRColor", specR);
            mat.SetColor("_SpecularTRTColor", specTRT);

            mat.SetFloat("_S_Opacity", opacity);
            mat.SetFloat("_CutOffThreshold", cutoff);
            mat.SetFloat("_AlphaSoftness", softness);
            mat.SetFloat("_AlphaCutoffShadow", 0.55f);
            mat.SetFloat("_S_Normal", 0.0f);
            mat.SetFloat("_S_Roughness", 0.42f);
            mat.SetFloat("_RoughnessMin", 0.42f);
            mat.SetFloat("_RootDarken", 0.12f);
            mat.SetFloat("_HairDesaturate", 0.06f);
            mat.SetFloat("_StrandAOContrast", 2.0f);
            mat.SetFloat("_ShadowFloor", 0.52f);

            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static Material CreateOrUpdateEyebrow(string matName, Texture2D baseColor)
        {
            Material tpl = AssetDatabase.LoadAssetAtPath<Material>(VioletEyebrowTemplateMat);
            Shader browShader = Shader.Find("PRC/Eyebrow");
            Material mat = LoadOrCreateMaterial(matName, browShader);
            if (tpl != null)
                mat.CopyPropertiesFromMaterial(tpl);
            mat.shader = browShader;

            mat.SetTexture("_BaseColorMap", baseColor);
            mat.SetTexture("_T_Normal", null);
            mat.SetTexture("_T_AO", null);
            mat.SetTexture("_T_Rmom", null);

            mat.SetFloat("_AtlasRows", 1f);
            mat.SetFloat("_Density", 1.15f);
            mat.SetFloat("_AlphaSoftness", 0.65f);
            mat.SetFloat("_PurifyStrength", 0.35f);
            mat.SetFloat("_SkinBlend", 0.28f);
            mat.SetColor("_BrowColor", new Color(0.55f, 0.48f, 0.60f, 1f));
            mat.SetColor("_RootColor", new Color(0.42f, 0.35f, 0.48f, 1f));
            mat.SetColor("_TipColor", new Color(0.68f, 0.62f, 0.72f, 1f));

            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static Material CreateOrUpdateEyelashes(string matName, Texture2D baseColor)
        {
            Material tpl = AssetDatabase.LoadAssetAtPath<Material>(VioletEyelashesTemplateMat);
            Shader lashShader = Shader.Find("PRC/Hair_Marschner");
            Material mat = LoadOrCreateMaterial(matName, lashShader);
            if (tpl != null)
                mat.CopyPropertiesFromMaterial(tpl);
            mat.shader = lashShader;

            mat.SetTexture("_BaseColorMap", baseColor);
            mat.SetTexture("_T_Normal", null);
            mat.SetTexture("_T_AO", null);
            mat.SetTexture("_T_Rmom", null);

            mat.SetColor("_BaseColor", new Color(0.10f, 0.08f, 0.12f, 1f));
            mat.SetColor("_ScatterTint", new Color(0.14f, 0.11f, 0.16f, 1f));
            mat.SetFloat("_S_Opacity", 1.25f);
            mat.SetFloat("_CutOffThreshold", 0.55f);
            mat.SetFloat("_AlphaSoftness", 0.65f);

            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static void BuildScarletEyeMaterialsInto(Dictionary<string, Material> map)
        {
            Shader eyeShader = Shader.Find(ScarletEyeShaderName) ?? Shader.Find("PRC/Eyes");

            // 1) 虹膜：12 步斯涅尔角膜折射深瞳视差 + 凹面琥珀焦散 + 瞳缘黑环 + 上眼睑柔影 + 晶莹眼神光
            Material matIris = LoadOrCreateMaterial("M_Scarlet_Eye_Iris", eyeShader);
            matIris.shader = eyeShader;
            matIris.SetFloat("_EyePartMode", 0f);
            matIris.SetFloat("_EyeUVCenterY", 0.2545f);
            matIris.SetFloat("_EyeUVRadius", 0.1945f);
            matIris.SetTexture("_BaseColorMap", LoadTex("Brown Eyes.png"));
            matIris.SetTexture("_T_Normal", LoadTex("MMX-BE4-G8-Iris-009-N.jpg"));
            matIris.SetTexture("_T_Height", LoadTex("MMX-BE4-G8-Iris-009-B.jpg"));
            matIris.SetTexture("_T_IrisSpecular", LoadTex("MMX-BE4-G8-Iris-009-B.jpg"));
            matIris.SetTexture("_T_Rmom", null);
            matIris.SetTexture("_T_Normal_Outer", null);

            matIris.SetColor("_BaseColorTint", Color.white);
            matIris.SetFloat("_S_Normal", 0.35f);
            matIris.SetFloat("_S_AO", 1.0f);
            matIris.SetFloat("_S_Height", 0.056f);
            matIris.SetFloat("_CorneaIOR", 1.376f);

            matIris.SetColor("_IrisTint", new Color(1.08f, 0.94f, 0.84f, 1f));
            matIris.SetFloat("_IrisBrightness", 1.24f);
            matIris.SetColor("_IrisGlowColor", new Color(1.0f, 0.58f, 0.24f, 1f));
            matIris.SetFloat("_IrisGlowStrength", 0.65f);
            matIris.SetFloat("_IrisWarmCaustic", 0.85f);
            matIris.SetFloat("_PupilDarken", 0.94f);
            matIris.SetFloat("_UpperEyelidShadow", 0.62f);
            matIris.SetFloat("_SocketShadow", 0.42f);

            matIris.SetColor("_LimbusColor", new Color(0.12f, 0.09f, 0.08f, 1f));
            matIris.SetFloat("_LimbusDarken", 0.62f);
            matIris.SetFloat("_LimbusSmooth", 0.22f);
            matIris.SetFloat("_LimbusFeather", 0.58f);

            matIris.SetFloat("_S_Normal_Outer", 0.0f);
            matIris.SetFloat("_S_Roughness_Outer", 0.022f);
            matIris.SetFloat("_S_Metallic_Outer", 0.036f);
            matIris.SetFloat("_CorneaReflectStrength", 0.78f);
            matIris.SetFloat("_CatchlightStrength", 1.35f);
            matIris.SetFloat("_WindowReflectStrength", 0.88f);
            matIris.SetVector("_WindowReflectDir", new Vector4(0.36f, 0.52f, 0.78f, 0f));
            matIris.SetFloat("_EnvDiffuseStrength", 0.98f);
            matIris.SetFloat("_EyeShadowFloor", 0.48f);
            matIris.SetFloat("_WrapLighting", 0.58f);
            matIris.SetFloat("_CausticIntensity", 1.35f);
            matIris.SetFloat("_CausticContrast", 2.2f);
            matIris.SetFloat("_ConcaveStrength", 0.60f);

            matIris.SetFloat("_ReceiveDirectionalShadow", 1f);
            matIris.SetFloat("_DetailNormal_K", 0f);
            matIris.SetFloat("_ScleraSSS", 1f);
            matIris.SetFloat("_IrisParallax", 1f);
            matIris.SetFloat("_UseHeightMap", 1f);
            matIris.SetFloat("_IrisCaustic", 1f);
            matIris.SetFloat("_ProceduralLimbus", 1f);
            SetKeyword(matIris, "RECEIVE_DIRECTIONAL_SHADOW", true);
            SetKeyword(matIris, "DETAIL_NORMAL_K", false);
            SetKeyword(matIris, "SCLERA_SSS", true);
            SetKeyword(matIris, "IRIS_PARALLAX", true);
            SetKeyword(matIris, "USE_EYE_HEIGHT_MAP", true);
            SetKeyword(matIris, "IRIS_CAUSTIC", true);
            SetKeyword(matIris, "PROCEDURAL_LIMBUS", true);
            matIris.renderQueue = -1;
            EditorUtility.SetDirty(matIris);
            map["Irises-2"] = matIris;

            // 2) 巩膜：暖粉次表面散射 + 上眼睑柔影 + 眼角眼眶自然遮蔽 + 湿润球面反光
            Material matSclera = LoadOrCreateMaterial("M_Scarlet_Eye_Sclera", eyeShader);
            matSclera.shader = eyeShader;
            matSclera.SetFloat("_EyePartMode", 1f);
            matSclera.SetFloat("_EyeUVCenterY", 0.7501f);
            matSclera.SetFloat("_EyeUVRadius", 0.2352f);
            matSclera.SetTexture("_BaseColorMap", LoadTex("MMX-BE4-Sclera-007.jpg"));
            matSclera.SetTexture("_T_Normal", null);
            matSclera.SetTexture("_T_Height", null);
            matSclera.SetTexture("_T_IrisSpecular", null);
            matSclera.SetTexture("_T_Rmom", null);
            matSclera.SetTexture("_T_Normal_Outer", null);

            matSclera.SetColor("_BaseColorTint", Color.white);
            matSclera.SetColor("_ScleraTint", new Color(0.93f, 0.96f, 1.03f, 1f));
            matSclera.SetFloat("_ScleraBrightness", 0.90f);
            matSclera.SetFloat("_ScleraSSSStrength", 0.72f);
            matSclera.SetFloat("_LimbusFeather", 0.65f);
            matSclera.SetFloat("_UpperEyelidShadow", 0.62f);
            matSclera.SetFloat("_SocketShadow", 0.44f);
            matSclera.SetFloat("_S_Roughness_Outer", 0.045f);
            matSclera.SetFloat("_S_Metallic_Outer", 0.030f);
            matSclera.SetFloat("_CorneaReflectStrength", 0.56f);
            matSclera.SetFloat("_CatchlightStrength", 1.05f);
            matSclera.SetFloat("_WindowReflectStrength", 0.52f);
            matSclera.SetVector("_WindowReflectDir", new Vector4(0.36f, 0.52f, 0.78f, 0f));
            matSclera.SetFloat("_EnvDiffuseStrength", 0.94f);
            matSclera.SetFloat("_EyeShadowFloor", 0.48f);
            matSclera.SetFloat("_WrapLighting", 0.64f);

            matSclera.SetFloat("_ReceiveDirectionalShadow", 1f);
            matSclera.SetFloat("_DetailNormal_K", 0f);
            matSclera.SetFloat("_ScleraSSS", 1f);
            matSclera.SetFloat("_IrisParallax", 0f);
            matSclera.SetFloat("_UseHeightMap", 0f);
            matSclera.SetFloat("_IrisCaustic", 0f);
            matSclera.SetFloat("_ProceduralLimbus", 0f);
            SetKeyword(matSclera, "RECEIVE_DIRECTIONAL_SHADOW", true);
            SetKeyword(matSclera, "DETAIL_NORMAL_K", false);
            SetKeyword(matSclera, "SCLERA_SSS", true);
            SetKeyword(matSclera, "IRIS_PARALLAX", false);
            SetKeyword(matSclera, "USE_EYE_HEIGHT_MAP", false);
            SetKeyword(matSclera, "IRIS_CAUSTIC", false);
            SetKeyword(matSclera, "PROCEDURAL_LIMBUS", false);
            matSclera.renderQueue = -1;
            EditorUtility.SetDirty(matSclera);
            map["Sclera-2"] = matSclera;

            // 3) 瞳孔：光学深黑内腔 + 与虹膜完全连贯的角膜高光眼神光与环境倒影
            Material matPupil = LoadOrCreateMaterial("M_Scarlet_Eye_Pupil", eyeShader);
            matPupil.shader = eyeShader;
            matPupil.SetFloat("_EyePartMode", 2f);
            matPupil.SetFloat("_EyeUVCenterY", 0.2545f);
            matPupil.SetFloat("_EyeUVRadius", 0.1945f);
            matPupil.SetTexture("_BaseColorMap", null);
            matPupil.SetTexture("_T_Normal", null);
            matPupil.SetTexture("_T_Height", null);
            matPupil.SetTexture("_T_IrisSpecular", null);
            matPupil.SetTexture("_T_Rmom", null);
            matPupil.SetTexture("_T_Normal_Outer", null);

            matPupil.SetFloat("_PupilDarken", 0.98f);
            matPupil.SetFloat("_UpperEyelidShadow", 0.62f);
            matPupil.SetFloat("_SocketShadow", 0.0f);
            matPupil.SetFloat("_S_Roughness_Outer", 0.022f);
            matPupil.SetFloat("_S_Metallic_Outer", 0.036f);
            matPupil.SetFloat("_CorneaReflectStrength", 0.78f);
            matPupil.SetFloat("_CatchlightStrength", 1.35f);
            matPupil.SetFloat("_WindowReflectStrength", 0.88f);
            matPupil.SetVector("_WindowReflectDir", new Vector4(0.36f, 0.52f, 0.78f, 0f));
            matPupil.SetFloat("_EnvDiffuseStrength", 0.98f);
            matPupil.SetFloat("_EyeShadowFloor", 0.48f);
            matPupil.SetFloat("_ReceiveDirectionalShadow", 1f);
            SetKeyword(matPupil, "RECEIVE_DIRECTIONAL_SHADOW", true);
            SetKeyword(matPupil, "IRIS_PARALLAX", false);
            SetKeyword(matPupil, "IRIS_CAUSTIC", false);
            SetKeyword(matPupil, "SCLERA_SSS", false);
            SetKeyword(matPupil, "PROCEDURAL_LIMBUS", false);
            matPupil.renderQueue = -1;
            EditorUtility.SetDirty(matPupil);
            map["Pupils-2"] = matPupil;

            // 4) 外层晶莹角膜壳（EyeMoisture-3，复制自薇尔莉特纯透明角膜壳，零发白雾感）
            Material matCornea = CreateOrUpdateEyeLayer("M_Scarlet_Eye_Cornea", VioletEyeCorneaTemplateMat, baseOpacity: 0.0f, wetEnv: 0.28f, wetSpec: 2.2f, wetRough: 0.014f, meniscusGlint: 0.0f);
            map["EyeMoisture-3"] = matCornea;

            // 5) 下眼睑水润泪膜（EyeMoisture-4，零灰雾清澈基底 + 弯月双水光丝）
            Material matTear = CreateOrUpdateEyeLayer("M_Scarlet_Eye_Tearline", VioletEyeGlossTemplateMat, baseOpacity: 0.008f, wetEnv: 1.35f, wetSpec: 2.8f, wetRough: 0.014f, meniscusGlint: 1.75f);
            map["EyeMoisture-4"] = matTear;
        }

        private static Material CreateOrUpdateEyeLayer(string matName, string templatePath, float baseOpacity, float wetEnv, float wetSpec, float wetRough, float meniscusGlint = 0.0f)
        {
            Material tpl = AssetDatabase.LoadAssetAtPath<Material>(templatePath);
            Shader eyelineShader = Shader.Find("PRC/Eyeline");
            Material mat = LoadOrCreateMaterial(matName, eyelineShader);
            if (tpl != null)
                mat.CopyPropertiesFromMaterial(tpl);
            mat.shader = eyelineShader;
            mat.SetTexture("_T_Normal", null);
            mat.SetFloat("_S_Normal", 0.0f);
            mat.SetFloat("_WetBaseOpacity", baseOpacity);
            mat.SetFloat("_WetEnvStrength", wetEnv);
            mat.SetFloat("_WetSpecIntensity", wetSpec);
            mat.SetFloat("_WetRoughness", wetRough);
            mat.SetFloat("_MeniscusGlintStrength", meniscusGlint);
            mat.SetFloat("_MeniscusSharpness", 88.0f);
            mat.SetVector("_MeniscusLightDir", new Vector4(0.28f, 0.68f, 0.68f, 0f));
            if (meniscusGlint > 0.001f)
            {
                mat.SetFloat("_WetF0", 0.065f);
                mat.SetFloat("_WetFresnelPower", 3.0f);
                mat.SetFloat("_WetSpecAlphaBoost", 0.55f);
                mat.SetFloat("_WetHDRKnee", 0.12f);
            }
            EditorUtility.SetDirty(mat);
            return mat;
        }

        private static void RemapFbxMaterials(string fbxPath, Dictionary<string, Material> remapDict)
        {
            ModelImporter importer = AssetImporter.GetAtPath(fbxPath) as ModelImporter;
            if (importer == null)
            {
                Debug.LogError($"[ScarletUnitySetupTool] 无法获取 ModelImporter: {fbxPath}");
                return;
            }

            importer.materialImportMode = ModelImporterMaterialImportMode.ImportStandard;
            importer.materialLocation = ModelImporterMaterialLocation.InPrefab;

            foreach (KeyValuePair<string, Material> kv in remapDict)
            {
                if (kv.Value == null)
                    continue;
                var id = new AssetImporter.SourceAssetIdentifier(typeof(Material), kv.Key);
                importer.AddRemap(id, kv.Value);
            }

            importer.SaveAndReimport();
            Debug.Log($"[ScarletUnitySetupTool] 已成功将 {remapDict.Count} 个材质球绑定到 {fbxPath}");
        }

        private static Material LoadOrCreateMaterial(string matName, Shader shader)
        {
            string assetPath = $"{MatFolder}/{matName}.mat";
            Material existing = AssetDatabase.LoadAssetAtPath<Material>(assetPath);
            if (existing != null)
                return existing;

            Material created = new Material(shader);
            AssetDatabase.CreateAsset(created, assetPath);
            return created;
        }

        private static Texture2D LoadTex(string fileName)
        {
            string path = $"{TexFolder}/{fileName}";
            Texture2D tex = AssetDatabase.LoadAssetAtPath<Texture2D>(path);
            if (tex == null)
            {
                Debug.LogWarning($"[ScarletUnitySetupTool] 未找到贴图：{path}");
            }
            return tex;
        }

        private static void EnsureFolder(string parent, string child)
        {
            string full = $"{parent}/{child}";
            if (!AssetDatabase.IsValidFolder(full))
            {
                AssetDatabase.CreateFolder(parent, child);
            }
        }

        private static void SetKeyword(Material mat, string kw, bool enable)
        {
            if (enable) mat.EnableKeyword(kw);
            else mat.DisableKeyword(kw);
        }

        private static void ValidateHdrpLitMaterial(Material mat)
        {
            // 反射调用 HDRP 内置 LitAPI.ValidateMaterial（兼容 Unity 6 各小版本，零编译依赖风险）
            try
            {
                Type litApiType = Type.GetType("UnityEditor.Rendering.HighDefinition.LitAPI, Unity.RenderPipelines.HighDefinition.Editor");
                if (litApiType != null)
                {
                    MethodInfo mi = litApiType.GetMethod("ValidateMaterial", BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static);
                    if (mi != null)
                    {
                        mi.Invoke(null, new object[] { mat });
                    }
                }
            }
            catch (Exception ex)
            {
                Debug.LogWarning($"[ScarletUnitySetupTool] LitAPI.ValidateMaterial 调用跳过: {ex.Message}");
            }
        }

        private static bool SetNormal(TextureImporter imp, bool fromGrayscale, float heightScale, int maxSize)
        {
            bool dirty = false;
            if (imp.textureType != TextureImporterType.NormalMap) { imp.textureType = TextureImporterType.NormalMap; dirty = true; }
            if (imp.sRGBTexture) { imp.sRGBTexture = false; dirty = true; }
            if (imp.convertToNormalmap != fromGrayscale) { imp.convertToNormalmap = fromGrayscale; dirty = true; }
            if (fromGrayscale && Mathf.Abs(imp.heightmapScale - heightScale) > 0.001f)
            {
                imp.heightmapScale = heightScale;
                imp.normalmapFilter = TextureImporterNormalFilter.Standard;
                dirty = true;
            }
            if (imp.maxTextureSize != maxSize) { imp.maxTextureSize = maxSize; dirty = true; }
            return dirty;
        }

        private static bool SetLinear(TextureImporter imp, int maxSize)
        {
            bool dirty = false;
            if (imp.textureType != TextureImporterType.Default) { imp.textureType = TextureImporterType.Default; dirty = true; }
            if (imp.sRGBTexture) { imp.sRGBTexture = false; dirty = true; }
            if (imp.maxTextureSize != maxSize) { imp.maxTextureSize = maxSize; dirty = true; }
            return dirty;
        }

        private static bool SetColor(TextureImporter imp, bool keepAlpha, int maxSize)
        {
            bool dirty = false;
            if (imp.textureType != TextureImporterType.Default) { imp.textureType = TextureImporterType.Default; dirty = true; }
            if (!imp.sRGBTexture) { imp.sRGBTexture = true; dirty = true; }
            TextureImporterAlphaSource desired = keepAlpha ? TextureImporterAlphaSource.FromInput : TextureImporterAlphaSource.None;
            if (imp.alphaSource != desired) { imp.alphaSource = desired; dirty = true; }
            if (imp.alphaIsTransparency != keepAlpha) { imp.alphaIsTransparency = keepAlpha; dirty = true; }
            if (imp.maxTextureSize != maxSize) { imp.maxTextureSize = maxSize; dirty = true; }
            return dirty;
        }
    }
}
