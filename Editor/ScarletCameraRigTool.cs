using System;
using System.Collections.Generic;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditorInternal;
using UnityEngine;
using UnityEngine.Rendering.HighDefinition;
using UnityEngine.SceneManagement;
using YHLibrary.Showcase;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// 剑星联动 NIKKE 红莲（Scarlet）独立特写相机标签页：
    /// 由 CharacterShowcaseCameraWorkbench 承载显示，保持红莲的网格测距、7 个机位与相机组完全独立。
    /// </summary>
    public class ScarletCameraPanel
    {
        private const string RigRootName = "--- Scarlet Showcase Cameras ---";
        private const string DefaultCharacterName = "Nikke_Scarlet";

        private enum EarSide
        {
            LeftEar = 0,
            RightEar = 1
        }

        private struct CameraPreset
        {
            public string objectName;
            public string displayLabel;
            public string description;
            public Vector3 targetLocal;
            public float azimuthFromFrontDeg;
            public float pitchDeg;
            public float distance;
            public float focalLength;
            public float aperture;
        }

        private struct ScarletMetrics
        {
            public Vector3 frontLocal;
            public Vector3 rightLocal;
            public Vector3 upLocal;

            public float bodyMinY;
            public float bodyMaxY;
            public float fullMaxY;
            public float fullWidth;
            public float bodyHeight;

            public Vector3 faceCenterLocal;
            public Vector3 eyeMidLocal;
            public Vector3 rightEyeLocal;
            public Vector3 leftEyeLocal;
            public Vector3 leftEarLocal;
            public Vector3 rightEarLocal;
            public Vector3 armorFocusLocal;
            public Vector3 fullCenterLocal;
            public bool measuredFromMesh;
        }

        private Transform _characterRoot;
        private EarSide _earSide = EarSide.RightEar;
        private bool _disableConflictingDisplay1Cameras = true;
        private Vector2 _scrollPos;
        private ScarletMetrics _cachedMetrics;
        private Transform _cachedMetricsRoot;
        private bool _hasCachedMetrics;

        private ScarletMetrics GetOrMeasureScarlet(bool forceRefresh = false)
        {
            if (!forceRefresh && _hasCachedMetrics && _cachedMetricsRoot == _characterRoot)
                return _cachedMetrics;

            _cachedMetrics = MeasureScarlet(_characterRoot);
            _cachedMetricsRoot = _characterRoot;
            _hasCachedMetrics = (_characterRoot != null);
            return _cachedMetrics;
        }

        public void AutoBindCharacterIfNeeded()
        {
            if (_characterRoot != null)
                return;

            GameObject found = GameObject.Find(DefaultCharacterName);
            if (found != null)
            {
                _characterRoot = found.transform;
                return;
            }

            GameObject fallback = GameObject.Find("Scarlet");
            if (fallback != null)
            {
                _characterRoot = fallback.transform;
            }
        }

        private static ScarletMetrics MeasureScarlet(Transform root)
        {
            ScarletMetrics m = new ScarletMetrics
            {
                frontLocal = Vector3.forward,
                rightLocal = Vector3.right,
                upLocal = Vector3.up,
                bodyMinY = 0f,
                bodyMaxY = 1.72f,
                fullMaxY = 2.00f,
                fullWidth = 1.65f,
                bodyHeight = 1.72f,
                faceCenterLocal = new Vector3(0f, 1.56f, 0.04f),
                eyeMidLocal = new Vector3(0f, 1.59f, 0.08f),
                rightEyeLocal = new Vector3(0.032f, 1.59f, 0.08f),
                leftEyeLocal = new Vector3(-0.032f, 1.59f, 0.08f),
                leftEarLocal = new Vector3(-0.080f, 1.57f, 0.01f),
                rightEarLocal = new Vector3(0.080f, 1.57f, 0.01f),
                armorFocusLocal = new Vector3(0.28f, 1.02f, 0.02f),
                fullCenterLocal = new Vector3(0f, 1.00f, 0f),
                measuredFromMesh = false
            };

            if (root == null)
                return m;

            Renderer[] renderers = root.GetComponentsInChildren<Renderer>(includeInactive: false);
            if (renderers == null || renderers.Length == 0)
                return m;

            Matrix4x4 worldToRoot = root.worldToLocalMatrix;

            Bounds fullLocalBounds = new Bounds();
            bool hasFullBounds = false;

            Bounds bodyLocalBounds = new Bounds();
            bool hasBodyBounds = false;

            Bounds faceLocalBounds = new Bounds();
            bool hasFaceBounds = false;

            List<Vector3> irisLocalPoints = new List<Vector3>(256);
            List<Vector3> weaponArmorPoints = new List<Vector3>(512);

            Mesh bakedTemp = new Mesh();
            try
            {
                foreach (Renderer r in renderers)
                {
                    if (r == null || !r.enabled)
                        continue;

                    Mesh meshToRead = null;
                    bool isBaked = false;
                    Transform rTransform = r.transform;

                    if (r is SkinnedMeshRenderer smr && smr.sharedMesh != null)
                    {
                        smr.BakeMesh(bakedTemp, true);
                        meshToRead = bakedTemp;
                        isBaked = true;
                    }
                    else if (r is MeshRenderer)
                    {
                        MeshFilter mf = r.GetComponent<MeshFilter>();
                        if (mf != null && mf.sharedMesh != null)
                        {
                            meshToRead = mf.sharedMesh;
                        }
                    }

                    if (meshToRead == null)
                        continue;

                    Vector3[] verts = meshToRead.vertices;
                    if (verts == null || verts.Length == 0)
                        continue;

                    Material[] mats = r.sharedMaterials;
                    int subCount = meshToRead.subMeshCount;

                    int stride = Mathf.Max(1, verts.Length / 4000);
                    for (int vi = 0; vi < verts.Length; vi += stride)
                    {
                        Vector3 worldPt = isBaked
                            ? (rTransform.position + rTransform.rotation * verts[vi])
                            : rTransform.TransformPoint(verts[vi]);
                        Vector3 localPt = worldToRoot.MultiplyPoint3x4(worldPt);

                        if (!hasFullBounds)
                        {
                            fullLocalBounds = new Bounds(localPt, Vector3.zero);
                            hasFullBounds = true;
                        }
                        else
                        {
                            fullLocalBounds.Encapsulate(localPt);
                        }
                    }

                    for (int s = 0; s < subCount; s++)
                    {
                        string matName = (mats != null && s < mats.Length && mats[s] != null) ? mats[s].name : "";
                        bool isIris = matName.IndexOf("Iris", StringComparison.OrdinalIgnoreCase) >= 0;
                        bool isFace = matName.IndexOf("Skin_Head", StringComparison.OrdinalIgnoreCase) >= 0
                                      || matName.IndexOf("Face", StringComparison.OrdinalIgnoreCase) >= 0;
                        bool isBodySkin = matName.IndexOf("Skin_", StringComparison.OrdinalIgnoreCase) >= 0
                                          || matName.IndexOf("Legs", StringComparison.OrdinalIgnoreCase) >= 0
                                          || matName.IndexOf("Torso", StringComparison.OrdinalIgnoreCase) >= 0;
                        bool isArmorOrWeapon = matName.IndexOf("Armor", StringComparison.OrdinalIgnoreCase) >= 0
                                               || matName.IndexOf("Weapon", StringComparison.OrdinalIgnoreCase) >= 0;

                        if (!isIris && !isFace && !isBodySkin && !isArmorOrWeapon)
                            continue;

                        int[] tris = meshToRead.GetTriangles(s);
                        if (tris == null || tris.Length == 0)
                            continue;

                        int triStep = isIris ? 3 : Mathf.Max(3, (tris.Length / 1500) * 3);
                        for (int ti = 0; ti < tris.Length; ti += triStep)
                        {
                            int idx = tris[ti];
                            if (idx < 0 || idx >= verts.Length)
                                continue;

                            Vector3 worldPt = isBaked
                                ? (rTransform.position + rTransform.rotation * verts[idx])
                                : rTransform.TransformPoint(verts[idx]);
                            Vector3 localPt = worldToRoot.MultiplyPoint3x4(worldPt);

                            if (isIris)
                            {
                                irisLocalPoints.Add(localPt);
                            }
                            if (isFace)
                            {
                                if (!hasFaceBounds)
                                {
                                    faceLocalBounds = new Bounds(localPt, Vector3.zero);
                                    hasFaceBounds = true;
                                }
                                else
                                {
                                    faceLocalBounds.Encapsulate(localPt);
                                }
                            }
                            if (isBodySkin)
                            {
                                if (!hasBodyBounds)
                                {
                                    bodyLocalBounds = new Bounds(localPt, Vector3.zero);
                                    hasBodyBounds = true;
                                }
                                else
                                {
                                    bodyLocalBounds.Encapsulate(localPt);
                                }
                            }
                            if (isArmorOrWeapon)
                            {
                                weaponArmorPoints.Add(localPt);
                            }
                        }
                    }
                }
            }
            finally
            {
                UnityEngine.Object.DestroyImmediate(bakedTemp);
            }

            if (!hasFullBounds)
                return m;

            m.measuredFromMesh = true;
            m.bodyMinY = hasBodyBounds ? bodyLocalBounds.min.y : fullLocalBounds.min.y;
            m.bodyMaxY = hasBodyBounds ? bodyLocalBounds.max.y : fullLocalBounds.max.y;
            m.fullMaxY = fullLocalBounds.max.y;
            m.bodyHeight = Mathf.Max(0.5f, m.bodyMaxY - m.bodyMinY);
            m.fullWidth = Mathf.Max(fullLocalBounds.size.x, fullLocalBounds.size.z);
            m.fullCenterLocal = new Vector3(
                fullLocalBounds.center.x,
                (m.bodyMinY + m.fullMaxY) * 0.5f,
                fullLocalBounds.center.z);

            if (hasFaceBounds)
            {
                m.faceCenterLocal = faceLocalBounds.center;
            }
            else
            {
                m.faceCenterLocal = new Vector3(0f, m.bodyMinY + m.bodyHeight * 0.90f, 0f);
            }

            if (irisLocalPoints.Count > 0)
            {
                Vector3 irisSum = Vector3.zero;
                for (int i = 0; i < irisLocalPoints.Count; i++)
                    irisSum += irisLocalPoints[i];
                m.eyeMidLocal = irisSum / irisLocalPoints.Count;

                if (hasFaceBounds)
                {
                    Vector3 faceToEye = m.eyeMidLocal - faceLocalBounds.center;
                    faceToEye.y = 0f;
                    if (faceToEye.sqrMagnitude > 1e-5f)
                    {
                        m.frontLocal = (Mathf.Abs(faceToEye.z) >= Mathf.Abs(faceToEye.x))
                            ? (faceToEye.z >= 0f ? Vector3.forward : Vector3.back)
                            : (faceToEye.x >= 0f ? Vector3.right : Vector3.left);
                        m.rightLocal = Vector3.Cross(m.upLocal, m.frontLocal).normalized;
                    }
                }

                Vector3 rightSum = Vector3.zero;
                int rightCount = 0;
                Vector3 leftSum = Vector3.zero;
                int leftCount = 0;

                for (int i = 0; i < irisLocalPoints.Count; i++)
                {
                    float side = Vector3.Dot(irisLocalPoints[i] - m.eyeMidLocal, m.rightLocal);
                    if (side >= 0f)
                    {
                        rightSum += irisLocalPoints[i];
                        rightCount++;
                    }
                    else
                    {
                        leftSum += irisLocalPoints[i];
                        leftCount++;
                    }
                }

                float fallbackIpdHalf = m.bodyHeight * 0.019f;
                m.rightEyeLocal = (rightCount > 0) ? (rightSum / rightCount) : (m.eyeMidLocal + m.rightLocal * fallbackIpdHalf);
                m.leftEyeLocal = (leftCount > 0) ? (leftSum / leftCount) : (m.eyeMidLocal - m.rightLocal * fallbackIpdHalf);
                m.faceCenterLocal = m.eyeMidLocal - m.upLocal * (m.bodyHeight * 0.018f) - m.frontLocal * (m.bodyHeight * 0.015f);
            }
            else
            {
                m.eyeMidLocal = m.faceCenterLocal + m.upLocal * (m.bodyHeight * 0.015f) + m.frontLocal * (m.bodyHeight * 0.045f);
                float ipdHalf = m.bodyHeight * 0.019f;
                m.rightEyeLocal = m.eyeMidLocal + m.rightLocal * ipdHalf;
                m.leftEyeLocal = m.eyeMidLocal - m.rightLocal * ipdHalf;
            }

            float headHalfW = hasFaceBounds
                ? Mathf.Clamp(Mathf.Abs(Vector3.Dot(faceLocalBounds.extents, m.rightLocal)) * 0.96f, m.bodyHeight * 0.036f, m.bodyHeight * 0.068f)
                : m.bodyHeight * 0.045f;
            float earBackOffset = m.bodyHeight * 0.048f;
            float earDropOffset = m.bodyHeight * 0.012f;

            Vector3 earCenterMid = m.eyeMidLocal - m.frontLocal * earBackOffset - m.upLocal * earDropOffset;
            m.rightEarLocal = earCenterMid + m.rightLocal * headHalfW;
            m.leftEarLocal = earCenterMid - m.rightLocal * headHalfW;

            Vector3 armorSum = Vector3.zero;
            int armorCount = 0;
            float armMinY = m.bodyMinY + m.bodyHeight * 0.48f;
            float armMaxY = m.bodyMinY + m.bodyHeight * 0.72f;

            for (int i = 0; i < weaponArmorPoints.Count; i++)
            {
                Vector3 p = weaponArmorPoints[i];
                float side = Vector3.Dot(p - m.fullCenterLocal, m.rightLocal);
                if (p.y >= armMinY && p.y <= armMaxY && side > m.bodyHeight * 0.08f)
                {
                    armorSum += p;
                    armorCount++;
                }
            }

            if (armorCount > 10)
            {
                m.armorFocusLocal = armorSum / armorCount;
            }
            else
            {
                m.armorFocusLocal = m.fullCenterLocal
                    + m.rightLocal * (m.bodyHeight * 0.24f)
                    + m.upLocal * (m.bodyMinY + m.bodyHeight * 0.59f - m.fullCenterLocal.y)
                    + m.frontLocal * (m.bodyHeight * 0.03f);
            }

            return m;
        }

        private CameraPreset[] BuildPresets(ScarletMetrics m)
        {
            float h = m.bodyHeight;
            bool useRightEar = (_earSide == EarSide.RightEar);

            Vector3 earTarget = useRightEar ? m.rightEarLocal : m.leftEarLocal;
            float earAzimuth = useRightEar ? +112f : -112f;

            float totalH = Mathf.Max(h, m.fullMaxY - m.bodyMinY);
            float distByH = (totalH * 1.15f) * (45f / 24f);
            float distByW = (m.fullWidth * 1.12f) * (45f / (24f * (16f / 9f)));
            float fullBodyDist = Mathf.Max(distByH, distByW);

            Vector3 halfBodyTarget = new Vector3(
                m.faceCenterLocal.x,
                m.bodyMinY + h * 0.78f,
                m.faceCenterLocal.z);

            return new[]
            {
                new CameraPreset
                {
                    objectName = "01_Scarlet_HalfBody",
                    displayLabel = "1. 半身斗笠人像",
                    description = "85mm 人像 | 囊括大斗笠帽檐、银发五官、紫金肩甲与腰际刀柄，展示整体质感",
                    targetLocal = halfBodyTarget,
                    azimuthFromFrontDeg = 12f,
                    pitchDeg = 1.5f,
                    distance = h * 1.52f,
                    focalLength = 85f,
                    aperture = 8.0f
                },
                new CameraPreset
                {
                    objectName = "02_Scarlet_EyeCloseUp",
                    displayLabel = "2. 琥珀眼眸微距",
                    description = "85mm 微距 | 精准对焦单眼虹膜中心，展示折射深瞳视差、泪线高光与睫毛投影",
                    targetLocal = m.rightEyeLocal,
                    azimuthFromFrontDeg = 20f,
                    pitchDeg = -3f,
                    distance = h * 0.145f,
                    focalLength = 85f,
                    aperture = 16.0f
                },
                new CameraPreset
                {
                    objectName = "03_Scarlet_FaceCloseUp",
                    displayLabel = "3. 面部皮肤特写",
                    description = "85mm 人像 | 微 3/4 构图展现细腻毛孔皮肤、琥珀双眸、水润红唇与发丝光影",
                    targetLocal = m.faceCenterLocal,
                    azimuthFromFrontDeg = 11f,
                    pitchDeg = -1.5f,
                    distance = h * 0.56f,
                    focalLength = 85f,
                    aperture = 8.0f
                },
                new CameraPreset
                {
                    objectName = "04_Scarlet_EarSSS_Back",
                    displayLabel = "4. 耳朵通透 SSS 特写",
                    description = useRightEar
                        ? "85mm 微距 | 从右耳侧后方取景，展现多散射耳廓红润透光与银发发丝"
                        : "85mm 微距 | 从左耳侧后方取景，展现多散射耳廓红润透光与银发发丝",
                    targetLocal = earTarget,
                    azimuthFromFrontDeg = earAzimuth,
                    pitchDeg = -6f,
                    distance = h * 0.24f,
                    focalLength = 85f,
                    aperture = 16.0f
                },
                new CameraPreset
                {
                    objectName = "05_Scarlet_MetalArmor",
                    displayLabel = "5. 护臂金属与太刀特写",
                    description = "85mm 器物 | 聚焦护臂紫金甲片与拉丝精钢太刀鞘，专秀高对比棚拍金属质感",
                    targetLocal = m.armorFocusLocal,
                    azimuthFromFrontDeg = 24f,
                    pitchDeg = 4f,
                    distance = h * 0.62f,
                    focalLength = 85f,
                    aperture = 11.0f
                },
                new CameraPreset
                {
                    objectName = "06_Scarlet_FullBody",
                    displayLabel = "6. 全身大斗笠展示",
                    description = "45mm 标准 | 按大斗笠宽度与全高自动算距，完整收纳超大斗笠、太刀与长靴不裁边",
                    targetLocal = m.fullCenterLocal,
                    azimuthFromFrontDeg = 10f,
                    pitchDeg = -2f,
                    distance = fullBodyDist,
                    focalLength = 45f,
                    aperture = 11.0f
                },
                new CameraPreset
                {
                    objectName = "07_Scarlet_SideProfile",
                    displayLabel = "7. 侧颜与斗笠剪影",
                    description = "85mm 人像 | 经典侧颜构图，勾勒鼻唇曲线、眼眸侧影、耳廓与斗笠垂坠层次",
                    targetLocal = m.faceCenterLocal - m.frontLocal * (h * 0.015f),
                    azimuthFromFrontDeg = 80f,
                    pitchDeg = -1f,
                    distance = h * 0.72f,
                    focalLength = 85f,
                    aperture = 8.0f
                }
            };
        }

        public void DrawGUI(Action repaintCallback)
        {
            AutoBindCharacterIfNeeded();

            EditorGUILayout.HelpBox(
                "红莲独立机位页（存放于「--- Scarlet Showcase Cameras ---」）。\n" +
                "实时测量 Nikke_Scarlet 网格坐标自动算距，与薇尔莉特相机组完全隔离，支持 Ctrl+Z 撤销。",
                MessageType.Info);

            using (new EditorGUILayout.VerticalScope(EditorStyles.helpBox))
            {
                _characterRoot = (Transform)EditorGUILayout.ObjectField(
                    new GUIContent("目标红莲根节点", "自动绑定场景中的 Nikke_Scarlet"),
                    _characterRoot,
                    typeof(Transform),
                    true);

                _earSide = (EarSide)EditorGUILayout.EnumPopup(
                    new GUIContent("耳朵 SSS 机位侧别", "可按当前主光方向自由切换左耳或右耳"),
                    _earSide);

                _disableConflictingDisplay1Cameras = EditorGUILayout.ToggleLeft(
                    new GUIContent("切换/生成时自动停用其他 Display 1 相机（避免多相机重叠渲染）",
                        "仅临时禁用其他相机组件与切换器，不删除薇尔莉特任何相机"),
                    _disableConflictingDisplay1Cameras);

                EditorGUILayout.Space(4);
                using (new EditorGUILayout.HorizontalScope())
                {
                    GUI.backgroundColor = new Color(0.82f, 0.58f, 1.0f);
                    if (GUILayout.Button("一键生成 / 重置 7 个红莲特写相机", GUILayout.Height(30f)))
                    {
                        GenerateOrResetCameras(showDialog: false, repaintCallback);
                    }
                    GUI.backgroundColor = Color.white;

                    if (GUILayout.Button("重新查找红莲", GUILayout.Width(100f), GUILayout.Height(30f)))
                    {
                        _characterRoot = null;
                        _hasCachedMetrics = false;
                        AutoBindCharacterIfNeeded();
                    }
                }
            }

            EditorGUILayout.Space(4);

            VioletCameraSwitcher switcher = FindRigSwitcher();
            if (switcher == null || switcher.cameras == null || switcher.cameras.Length == 0)
            {
                EditorGUILayout.HelpBox("当前场景还未生成红莲特写相机组，点击上方紫色按钮即可一键创建 7 个展示机位。", MessageType.Warning);
                return;
            }

            ScarletMetrics metrics = GetOrMeasureScarlet(forceRefresh: false);
            CameraPreset[] presets = BuildPresets(metrics);
            EditorGUILayout.LabelField("已生成的红莲特写机位（点 Game 预览 / Scene 对齐 / 存回微调视角）", EditorStyles.boldLabel);

            _scrollPos = EditorGUILayout.BeginScrollView(_scrollPos);
            for (int i = 0; i < switcher.cameras.Length; i++)
            {
                Camera cam = switcher.cameras[i];
                if (cam == null)
                    continue;

                bool isActive = cam.enabled && cam.gameObject.activeInHierarchy;
                string title = (i < presets.Length) ? presets[i].displayLabel : $"{i + 1}. {cam.name}";
                string desc = (i < presets.Length) ? presets[i].description : $"焦距 {cam.focalLength:F0}mm";

                Color prevBg = GUI.backgroundColor;
                if (isActive)
                    GUI.backgroundColor = new Color(0.84f, 0.78f, 1.0f);

                using (new EditorGUILayout.VerticalScope(EditorStyles.helpBox))
                {
                    GUI.backgroundColor = prevBg;
                    using (new EditorGUILayout.HorizontalScope())
                    {
                        EditorGUILayout.LabelField(isActive ? $"● {title}  [当前激活]" : title, EditorStyles.boldLabel);
                        GUILayout.FlexibleSpace();
                        EditorGUILayout.LabelField($"{cam.focalLength:F0}mm  f/{cam.aperture:F1}", EditorStyles.miniLabel, GUILayout.Width(86f));
                    }

                    EditorGUILayout.LabelField(desc, EditorStyles.wordWrappedMiniLabel);
                    EditorGUILayout.Space(2);

                    using (new EditorGUILayout.HorizontalScope())
                    {
                        if (GUILayout.Button("Game 预览", GUILayout.Height(24f)))
                        {
                            ActivateShowcaseCamera(switcher, i, repaintCallback);
                        }

                        if (GUILayout.Button("Scene 对齐", GUILayout.Height(24f)))
                        {
                            AlignSceneViewToCamera(cam);
                        }

                        if (GUILayout.Button("存回当前 Scene 视角", GUILayout.Height(24f)))
                        {
                            CaptureSceneViewToCamera(cam, _characterRoot, metrics);
                        }

                        if (GUILayout.Button("选中", GUILayout.Width(48f), GUILayout.Height(24f)))
                        {
                            Selection.activeGameObject = cam.gameObject;
                            EditorGUIUtility.PingObject(cam.gameObject);
                        }
                    }
                }
            }
            EditorGUILayout.EndScrollView();

            EditorGUILayout.HelpBox(
                "Play 模式快捷键：按键盘 1~7 或 ← / → 切换红莲特写机位，按 H 显隐提示。",
                MessageType.None);
        }

        public void GenerateOrResetCameras(bool showDialog, Action repaintCallback)
        {
            AutoBindCharacterIfNeeded();
            if (_characterRoot == null)
            {
                EditorUtility.DisplayDialog(
                    "找不到红莲模型",
                    $"当前场景中未找到名为「{DefaultCharacterName}」的对象。\n请先把红莲放入场景，或在窗口上方手动拖入红莲根节点后再试。",
                    "知道了");
                return;
            }

            ScarletMetrics metrics = GetOrMeasureScarlet(forceRefresh: true);
            CameraPreset[] presets = BuildPresets(metrics);

            Undo.IncrementCurrentGroup();
            Undo.SetCurrentGroupName("生成红莲 7 个特写相机");
            int undoGroup = Undo.GetCurrentGroup();

            GameObject rigRoot = GameObject.Find(RigRootName);
            if (rigRoot == null)
            {
                rigRoot = new GameObject(RigRootName);
                Undo.RegisterCreatedObjectUndo(rigRoot, "创建红莲特写相机父节点");
            }

            VioletCameraSwitcher switcher = rigRoot.GetComponent<VioletCameraSwitcher>();
            if (switcher == null)
            {
                switcher = Undo.AddComponent<VioletCameraSwitcher>(rigRoot);
            }
            Undo.RecordObject(switcher, "启用红莲相机切换器");
            switcher.enabled = true;

            Camera[] createdCameras = new Camera[presets.Length];
            for (int i = 0; i < presets.Length; i++)
            {
                CameraPreset preset = presets[i];
                Transform existingChild = rigRoot.transform.Find(preset.objectName);
                GameObject camGo;
                if (existingChild != null)
                {
                    camGo = existingChild.gameObject;
                    Undo.RecordObject(camGo.transform, $"重置红莲相机位置 {preset.objectName}");
                }
                else
                {
                    camGo = new GameObject(preset.objectName);
                    Undo.RegisterCreatedObjectUndo(camGo, $"创建红莲相机 {preset.objectName}");
                    Undo.SetTransformParent(camGo.transform, rigRoot.transform, "设置红莲相机父节点");
                }

                ConfigureCameraTransform(camGo.transform, _characterRoot, metrics, preset);
                Camera cam = ConfigureHdrpCamera(camGo, preset);
                createdCameras[i] = cam;
            }

            if (_disableConflictingDisplay1Cameras)
            {
                DisableConflictingDisplay1Cameras(rigRoot.transform, switcher);
            }

            Undo.RecordObject(switcher, "更新红莲特写相机列表");
            switcher.cameras = createdCameras;
            int keepIndex = Mathf.Clamp(switcher.activeIndex, 0, createdCameras.Length - 1);
            ActivateShowcaseCamera(switcher, keepIndex, repaintCallback);

            Undo.CollapseUndoOperations(undoGroup);
            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());

            Selection.activeGameObject = createdCameras[keepIndex].gameObject;
            EditorGUIUtility.PingObject(rigRoot);
            repaintCallback?.Invoke();

            Debug.Log($"[ScarletCameraPanel] 已为「{_characterRoot.name}」生成 {createdCameras.Length} 个特写相机（实测身高={metrics.bodyHeight:F2}m，含斗笠总高={metrics.fullMaxY - metrics.bodyMinY:F2}m，网格实测={metrics.measuredFromMesh}）。");
            if (showDialog)
            {
                EditorUtility.DisplayDialog("生成完成", $"已在「{RigRootName}」下生成 {createdCameras.Length} 个红莲特写相机！", "太棒了");
            }
        }

        private static void ConfigureCameraTransform(Transform camTransform, Transform characterRoot, ScarletMetrics m, CameraPreset preset)
        {
            float azRad = preset.azimuthFromFrontDeg * Mathf.Deg2Rad;
            float pitchRad = preset.pitchDeg * Mathf.Deg2Rad;
            float cosPitch = Mathf.Cos(pitchRad);

            Vector3 offsetDirLocal = (
                m.rightLocal * (cosPitch * Mathf.Sin(azRad)) +
                m.upLocal * Mathf.Sin(pitchRad) +
                m.frontLocal * (cosPitch * Mathf.Cos(azRad))
            ).normalized;

            Vector3 targetWorld = characterRoot.TransformPoint(preset.targetLocal);
            Vector3 offsetDirWorld = characterRoot.TransformDirection(offsetDirLocal).normalized;
            Vector3 camPosWorld = targetWorld + offsetDirWorld * preset.distance;
            Vector3 upWorld = characterRoot.TransformDirection(m.upLocal).normalized;

            camTransform.position = camPosWorld;
            camTransform.rotation = Quaternion.LookRotation((targetWorld - camPosWorld).normalized, upWorld);
            camTransform.localScale = Vector3.one;
        }

        private static Camera ConfigureHdrpCamera(GameObject camGo, CameraPreset preset)
        {
            Camera cam = camGo.GetComponent<Camera>();
            if (cam == null)
                cam = Undo.AddComponent<Camera>(camGo);
            else
                Undo.RecordObject(cam, "配置红莲物理相机参数");

            cam.orthographic = false;
            cam.usePhysicalProperties = true;
            cam.sensorSize = new Vector2(36f, 24f);
            cam.gateFit = Camera.GateFitMode.Vertical;
            cam.focalLength = preset.focalLength;
            cam.aperture = preset.aperture;
            cam.focusDistance = preset.distance;
            cam.iso = 200;
            cam.shutterSpeed = 0.005f;
            cam.nearClipPlane = 0.01f;
            cam.farClipPlane = 1000f;
            cam.cullingMask = ~0;
            cam.targetDisplay = 0;
            cam.depth = 10f;
            cam.allowMSAA = false;

            HDAdditionalCameraData hdData = camGo.GetComponent<HDAdditionalCameraData>();
            if (hdData == null)
                hdData = Undo.AddComponent<HDAdditionalCameraData>(camGo);
            else
                Undo.RecordObject(hdData, "配置红莲 HDRP 相机参数");

            hdData.clearColorMode = HDAdditionalCameraData.ClearColorMode.Sky;
            hdData.clearDepth = true;
            hdData.volumeLayerMask = ~0;
            hdData.probeLayerMask = ~0;
            hdData.antialiasing = HDAdditionalCameraData.AntialiasingMode.TemporalAntialiasing;
            hdData.TAAQuality = HDAdditionalCameraData.TAAQualityLevel.High;
            hdData.taaSharpenStrength = 0.18f;
            hdData.taaHistorySharpening = 0.25f;
            hdData.taaAntiFlicker = 0.35f;
            hdData.dithering = true;

            EditorUtility.SetDirty(cam);
            EditorUtility.SetDirty(hdData);
            return cam;
        }

        private static void DisableConflictingDisplay1Cameras(Transform rigRoot, VioletCameraSwitcher activeSwitcher)
        {
            Camera[] allCameras = UnityEngine.Object.FindObjectsByType<Camera>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            foreach (Camera cam in allCameras)
            {
                if (cam == null || cam.transform.IsChildOf(rigRoot))
                    continue;

                if (cam.targetDisplay == 0 && cam.enabled)
                {
                    Undo.RecordObject(cam, "临时停用冲突的 Display 1 相机");
                    cam.enabled = false;
                    EditorUtility.SetDirty(cam);
                }
            }

            VioletCameraSwitcher[] allSwitchers = UnityEngine.Object.FindObjectsByType<VioletCameraSwitcher>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            foreach (VioletCameraSwitcher sw in allSwitchers)
            {
                if (sw == null || sw == activeSwitcher)
                    continue;

                if (sw.enabled)
                {
                    Undo.RecordObject(sw, "切换激活角色相机组");
                    sw.enabled = false;
                    EditorUtility.SetDirty(sw);
                }
            }
        }

        private void ActivateShowcaseCamera(VioletCameraSwitcher switcher, int index, Action repaintCallback)
        {
            if (switcher == null || switcher.cameras == null)
                return;

            if (_disableConflictingDisplay1Cameras)
            {
                DisableConflictingDisplay1Cameras(switcher.transform, switcher);
            }

            Undo.RecordObject(switcher, "切换红莲特写机位");
            switcher.enabled = true;
            foreach (Camera cam in switcher.cameras)
            {
                if (cam != null)
                    Undo.RecordObject(cam, "切换红莲相机启用状态");
            }

            switcher.ActivateCamera(index);
            EditorUtility.SetDirty(switcher);
            foreach (Camera cam in switcher.cameras)
            {
                if (cam != null)
                    EditorUtility.SetDirty(cam);
            }

            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
            SceneView.RepaintAll();
            InternalEditorUtility.RepaintAllViews();
            repaintCallback?.Invoke();
        }

        private static void AlignSceneViewToCamera(Camera cam)
        {
            if (cam == null)
                return;

            SceneView sceneView = SceneView.lastActiveSceneView;
            if (sceneView == null && SceneView.sceneViews.Count > 0)
            {
                sceneView = SceneView.sceneViews[0] as SceneView;
            }
            if (sceneView == null)
            {
                Debug.LogWarning("[ScarletCameraPanel] 当前未打开 Scene 视图窗口。");
                return;
            }

            sceneView.orthographic = false;
            if (sceneView.cameraSettings != null)
            {
                sceneView.cameraSettings.fieldOfView = Mathf.Clamp(cam.fieldOfView, 4f, 120f);
                sceneView.cameraSettings.dynamicClip = false;
                sceneView.cameraSettings.nearClip = 0.01f;
            }
            sceneView.AlignViewToObject(cam.transform);
            sceneView.Repaint();
        }

        private static void CaptureSceneViewToCamera(Camera cam, Transform characterRoot, ScarletMetrics m)
        {
            if (cam == null)
                return;

            SceneView sceneView = SceneView.lastActiveSceneView;
            if (sceneView == null || sceneView.camera == null)
            {
                Debug.LogWarning("[ScarletCameraPanel] 找不到活动的 Scene 视图相机。");
                return;
            }

            Undo.RecordObject(cam.transform, $"从 Scene 视图更新 {cam.name}");
            cam.transform.position = sceneView.camera.transform.position;
            cam.transform.rotation = sceneView.camera.transform.rotation;

            float focusDist = Vector3.Distance(sceneView.camera.transform.position, sceneView.pivot);
            if (characterRoot != null)
            {
                Vector3 headWorld = characterRoot.TransformPoint(m.faceCenterLocal);
                float proj = Vector3.Dot(headWorld - cam.transform.position, cam.transform.forward);
                if (proj > 0.05f && proj < 25f)
                    focusDist = proj;
            }

            if (focusDist > 0.02f)
            {
                Undo.RecordObject(cam, $"更新 {cam.name} 对焦距离");
                cam.focusDistance = focusDist;
                EditorUtility.SetDirty(cam);
            }

            EditorUtility.SetDirty(cam.transform);
            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
            Debug.Log($"[ScarletCameraPanel] 已将当前 Scene 视图视角保存回「{cam.name}」（对焦距离 {cam.focusDistance:F2}m）。");
        }

        private static VioletCameraSwitcher FindRigSwitcher()
        {
            GameObject rigRoot = GameObject.Find(RigRootName);
            if (rigRoot != null)
            {
                return rigRoot.GetComponent<VioletCameraSwitcher>();
            }
            return null;
        }
    }

    /// <summary>
    /// 兼容旧版独立窗口：若编辑器里仍开着旧「红莲特写相机」窗口，编译后自动切到合并后的双标签工作台并关闭旧窗。
    /// </summary>
    public class ScarletCameraRigTool : EditorWindow
    {
        private bool _migrated;

        private void OnEnable()
        {
            if (_migrated) return;
            _migrated = true;
            EditorApplication.delayCall += () =>
            {
                CharacterShowcaseCameraWorkbench.OpenTab(1);
                if (this != null) Close();
            };
        }

        private void OnGUI()
        {
            if (GUILayout.Button("打开合并后的「角色特写相机工作台」", GUILayout.Height(30f)))
            {
                CharacterShowcaseCameraWorkbench.OpenTab(1);
                Close();
            }
        }
    }
}
