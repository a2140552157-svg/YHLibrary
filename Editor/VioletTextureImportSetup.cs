using System;
using System.IO;
using UnityEditor;
using UnityEngine;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// 仅批量设置 Assets/YHLibrary/Textures/Violet 目录（含子目录）下的贴图导入参数。
    /// 不会修改工程内其他任何位置的资源。
    /// </summary>
    public static class VioletTextureImportSetup
    {
        private const string TargetFolder = "Assets/YHLibrary/Textures/Violet";

        // 脸部和头发默认保留 4K 清晰度；其余部位默认 2K 以节省显存（可按需修改）。
        private const int HeroMaxSize = 4096;
        private const int OtherMaxSize = 2048;

        private static readonly string[] NormalKeywords =
        {
            "_Normal",
            "_DetailNormal",
            "_CorneaNormal"
        };

        private static readonly string[] LinearDataKeywords =
        {
            "_RMOM",
            "_MaskMap",
            "_Roughness",
            "_AO",
            "_Height",
            "_Specular"
        };

        private static readonly string[] AlphaCutoutBaseColorKeywords =
        {
            "_Hair_BaseColor",
            "_Eyebrow_BaseColor",
            "_Top_BaseColor",
            "_Petal_BaseColor"
        };

        [MenuItem("Tools/YHLibrary/批量设置 Violet 贴图导入参数")]
        public static void ApplyImportSettings()
        {
            if (!AssetDatabase.IsValidFolder(TargetFolder))
            {
                EditorUtility.DisplayDialog(
                    "找不到目标目录",
                    $"工程中不存在目录：{TargetFolder}\n已取消操作。",
                    "知道了");
                return;
            }

            string[] guids = AssetDatabase.FindAssets("t:Texture2D", new[] { TargetFolder });
            if (guids.Length == 0)
            {
                EditorUtility.DisplayDialog("无贴图", $"{TargetFolder} 下没有找到 Texture2D 资源。", "知道了");
                return;
            }

            bool confirmed = EditorUtility.DisplayDialog(
                "批量设置 Violet 贴图导入参数",
                $"作用范围严格限定在：\n{TargetFolder}\n\n" +
                $"共扫描到 {guids.Length} 张贴图：\n" +
                "• 法线图：Normal map + 关闭 sRGB\n" +
                "• 数据图（RMOM / MaskMap / Roughness / AO / Height / Specular）：Default + 关闭 sRGB\n" +
                "• 颜色图（BaseColor）：Default + 开启 sRGB（发丝/眉毛/上衣/花瓣保留 Alpha）\n" +
                $"• 最大尺寸：face / hair 为 {HeroMaxSize}，其余为 {OtherMaxSize}\n\n是否继续？",
                "开始设置",
                "取消");

            if (!confirmed)
                return;

            int normalCount = 0;
            int linearCount = 0;
            int colorCount = 0;
            int changedCount = 0;
            int skippedCount = 0;

            string requiredPrefix = TargetFolder + "/";

            AssetDatabase.StartAssetEditing();
            try
            {
                foreach (string guid in guids)
                {
                    string assetPath = AssetDatabase.GUIDToAssetPath(guid).Replace('\\', '/');

                    // 二次硬校验：严格限定作用范围，绝不越界
                    if (!assetPath.StartsWith(requiredPrefix, StringComparison.OrdinalIgnoreCase))
                    {
                        skippedCount++;
                        continue;
                    }

                    TextureImporter importer = AssetImporter.GetAtPath(assetPath) as TextureImporter;
                    if (importer == null)
                    {
                        skippedCount++;
                        continue;
                    }

                    string fileName = Path.GetFileNameWithoutExtension(assetPath);
                    bool isHeroFolder = assetPath.IndexOf("/face/", StringComparison.OrdinalIgnoreCase) >= 0 ||
                                        assetPath.IndexOf("/hair/", StringComparison.OrdinalIgnoreCase) >= 0;
                    int desiredMaxSize = isHeroFolder ? HeroMaxSize : OtherMaxSize;

                    bool dirty = false;

                    if (ContainsAny(fileName, NormalKeywords))
                    {
                        dirty |= SetNormalSettings(importer, desiredMaxSize);
                        normalCount++;
                    }
                    else if (ContainsAny(fileName, LinearDataKeywords))
                    {
                        dirty |= SetLinearDataSettings(importer, desiredMaxSize);
                        linearCount++;
                    }
                    else if (fileName.IndexOf("_BaseColor", StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        bool hasAlpha = ContainsAny(fileName, AlphaCutoutBaseColorKeywords);
                        dirty |= SetBaseColorSettings(importer, desiredMaxSize, hasAlpha);
                        colorCount++;
                    }
                    else
                    {
                        skippedCount++;
                        Debug.Log($"[VioletTextureImportSetup] 未匹配规则，已跳过：{assetPath}");
                        continue;
                    }

                    if (dirty)
                    {
                        importer.SaveAndReimport();
                        changedCount++;
                    }
                }
            }
            finally
            {
                AssetDatabase.StopAssetEditing();
                AssetDatabase.Refresh();
            }

            string summary =
                $"批量设置完成（范围：{TargetFolder}）\n" +
                $"• 法线图：{normalCount} 张\n" +
                $"• 线性数据图：{linearCount} 张\n" +
                $"• 颜色图：{colorCount} 张\n" +
                $"• 实际修改并重导入：{changedCount} 张\n" +
                $"• 跳过：{skippedCount} 张";

            Debug.Log($"[VioletTextureImportSetup] {summary}");
            EditorUtility.DisplayDialog("完成", summary, "太棒了");
        }

        private static bool SetNormalSettings(TextureImporter importer, int maxSize)
        {
            bool dirty = false;
            if (importer.textureType != TextureImporterType.NormalMap)
            {
                importer.textureType = TextureImporterType.NormalMap;
                dirty = true;
            }
            if (importer.sRGBTexture)
            {
                importer.sRGBTexture = false;
                dirty = true;
            }
            if (importer.maxTextureSize != maxSize)
            {
                importer.maxTextureSize = maxSize;
                dirty = true;
            }
            return dirty;
        }

        private static bool SetLinearDataSettings(TextureImporter importer, int maxSize)
        {
            bool dirty = false;
            if (importer.textureType != TextureImporterType.Default)
            {
                importer.textureType = TextureImporterType.Default;
                dirty = true;
            }
            if (importer.sRGBTexture)
            {
                importer.sRGBTexture = false;
                dirty = true;
            }
            if (importer.maxTextureSize != maxSize)
            {
                importer.maxTextureSize = maxSize;
                dirty = true;
            }
            return dirty;
        }

        private static bool SetBaseColorSettings(TextureImporter importer, int maxSize, bool keepAlpha)
        {
            bool dirty = false;
            if (importer.textureType != TextureImporterType.Default)
            {
                importer.textureType = TextureImporterType.Default;
                dirty = true;
            }
            if (!importer.sRGBTexture)
            {
                importer.sRGBTexture = true;
                dirty = true;
            }

            TextureImporterAlphaSource desiredAlpha = keepAlpha
                ? TextureImporterAlphaSource.FromInput
                : TextureImporterAlphaSource.None;
            if (importer.alphaSource != desiredAlpha)
            {
                importer.alphaSource = desiredAlpha;
                dirty = true;
            }
            if (importer.alphaIsTransparency != keepAlpha)
            {
                importer.alphaIsTransparency = keepAlpha;
                dirty = true;
            }
            if (importer.maxTextureSize != maxSize)
            {
                importer.maxTextureSize = maxSize;
                dirty = true;
            }
            return dirty;
        }

        private static bool ContainsAny(string text, string[] keywords)
        {
            foreach (string kw in keywords)
            {
                if (text.IndexOf(kw, StringComparison.OrdinalIgnoreCase) >= 0)
                    return true;
            }
            return false;
        }
    }
}
