using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditorInternal;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.HighDefinition;
using UnityEngine.SceneManagement;
using YHLibrary.Showcase;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// Violet 角色特写相机工作台：
    /// 基于场景中 Violet Evergarden 模型的实际 Transform 与精确五官/体表坐标，
    /// 一键生成 6 个 HDRP 物理特写相机，并支持 Game 预览切换、Scene 视图同步、视角反向保存。
    /// </summary>
    public class VioletCameraRigTool : EditorWindow
    {
        private const string RigRootName = "--- Violet Showcase Cameras ---";
        private const string DefaultCharacterName = "Violet Evergarden";

        private enum EarSide
        {
            LeftEarBacklit = 0,
            RightEarBacklit = 1
        }

        private struct CameraPreset
        {
            public string objectName;
            public string displayLabel;
            public string description;
            public Vector3 targetLocal;
            public float azimuthFromFrontDeg; // 0=+Z正前, +90=+X右侧, -90=-X左侧, ±180=-Z正后
            public float pitchDeg;            // 正值俯拍(相机偏高), 负值仰拍(相机偏低)
            public float distance;
            public float focalLength;
            public float aperture;
        }

        private Transform _characterRoot;
        private EarSide _earSide = EarSide.LeftEarBacklit;
        private bool _disableConflictingDisplay1Cameras = true;
        private Vector2 _scrollPos;

        [MenuItem("Tools/YHLibrary/Violet 特写相机工作台")]
        public static void OpenWindow()
        {
            VioletCameraRigTool window = GetWindow<VioletCameraRigTool>("Violet 特写相机");
            window.minSize = new Vector2(440f, 500f);
            window.AutoBindCharacterIfNeeded();
            window.Show();
        }

        [MenuItem("Tools/YHLibrary/一键生成 6 个 Violet 特写相机")]
        public static void QuickGenerateAndOpen()
        {
            VioletCameraRigTool window = GetWindow<VioletCameraRigTool>("Violet 特写相机");
            window.minSize = new Vector2(440f, 540f);
            window.AutoBindCharacterIfNeeded();
            window.GenerateOrResetCameras(showDialog: false);
            window.Show();
        }

        [MenuItem("Tools/YHLibrary/一键挂载 Scene & Game 辉光区分脚本")]
        public static void QuickAttachBloomAdapter()
        {
            HDRPBloomViewAdapter adapter = EnsureBloomAdapterAttached();
            if (adapter != null)
            {
                Selection.activeGameObject = adapter.gameObject;
                EditorGUIUtility.PingObject(adapter.gameObject);
                InternalEditorUtility.RepaintAllViews();
                Debug.Log($"[VioletCameraRigTool] 已挂载 HDRPBloomViewAdapter 到「{adapter.gameObject.name}」，Scene 保持原版柔光，4K Game 自动补偿。");
            }
        }

        private void OnEnable()
        {
            AutoBindCharacterIfNeeded();
        }

        private void AutoBindCharacterIfNeeded()
        {
            if (_characterRoot != null)
                return;

            GameObject found = GameObject.Find(DefaultCharacterName);
            if (found != null)
            {
                _characterRoot = found.transform;
            }
        }

        private CameraPreset[] BuildPresets()
        {
            // 坐标系基准（Violet Evergarden 本地空间）：
            // +Z = 正脸朝向, +Y = 身高(脚底 0.00 ~ 发顶 2.465), +X = 角色右手/右耳侧, -X = 角色左手/左耳侧
            // 物理传感器 36x24mm + Vertical GateFit，垂直取景高度 H = distance * 24 / focalLength
            bool useLeftEar = (_earSide == EarSide.LeftEarBacklit);

            Vector3 earTarget = useLeftEar
                ? new Vector3(-0.098f, 2.248f, -0.132f) // 左耳：主光直照正面零遮挡、耳后下方无发髻阻挡
                : new Vector3(+0.100f, 2.248f, -0.132f); // 右耳备选

            float earAzimuth = useLeftEar ? -116f : +114f; // 从后外侧往前看耳背，吃满次表面散射透光
            float earPitch = useLeftEar ? -13f : -10f;     // 略微仰拍避开后侧编发与发髻

            return new[]
            {
                new CameraPreset
                {
                    objectName = "01_Cam_HalfBody",
                    displayLabel = "1. 半身特写",
                    description = "85mm 人像 | 头顶至腰际，完整收纳面部、机械手与绿宝石胸针",
                    targetLocal = new Vector3(0.025f, 2.055f, -0.045f),
                    azimuthFromFrontDeg = 14f,
                    pitchDeg = 2f,
                    distance = 3.35f,
                    focalLength = 85f,
                    aperture = 8.0f
                },
                new CameraPreset
                {
                    objectName = "02_Cam_EyeCloseUp",
                    displayLabel = "2. 眼睛特写",
                    description = "85mm 微距 | 0.335m 落入 8K 阴影级联 0，兼顾虹膜视差、泪线与睫毛投影",
                    targetLocal = new Vector3(0.036f, 2.257f, -0.015f),
                    azimuthFromFrontDeg = 22f,
                    pitchDeg = -4f,
                    distance = 0.335f,
                    focalLength = 85f,
                    aperture = 16.0f
                },
                new CameraPreset
                {
                    objectName = "03_Cam_FaceCloseUp",
                    displayLabel = "3. 面部特写",
                    description = "85mm 人像 | 微 3/4 构图展现皮肤毛孔、眉毛、蓝眸、红唇与发丝光影",
                    targetLocal = new Vector3(0.004f, 2.240f, -0.028f),
                    azimuthFromFrontDeg = 12f,
                    pitchDeg = -2f,
                    distance = 1.35f,
                    focalLength = 85f,
                    aperture = 8.0f
                },
                new CameraPreset
                {
                    objectName = "04_Cam_EarSSS_Back",
                    displayLabel = "4. 耳朵次表面散射特写（后→前）",
                    description = useLeftEar
                        ? "85mm 微距 | 从左耳后下方往前逆光取景，避开发髻直击红润耳廓透光"
                        : "85mm 微距 | 从右耳后下方往前逆光取景，展示耳廓透光与丝带发丝",
                    targetLocal = earTarget,
                    azimuthFromFrontDeg = earAzimuth,
                    pitchDeg = earPitch,
                    distance = 0.54f,
                    focalLength = 85f,
                    aperture = 16.0f
                },
                new CameraPreset
                {
                    objectName = "05_Cam_FullBody",
                    displayLabel = "5. 全身特写",
                    description = "45mm 标准 | 5.20m 完整收纳头顶至靴底与花瓣，且全程位于 6m 阴影范围内",
                    targetLocal = new Vector3(0.035f, 1.265f, -0.110f),
                    azimuthFromFrontDeg = 12f,
                    pitchDeg = -3f,
                    distance = 5.20f,
                    focalLength = 45f,
                    aperture = 11.0f
                },
                new CameraPreset
                {
                    objectName = "06_Cam_SideProfile",
                    displayLabel = "6. 侧脸特写",
                    description = "85mm 人像 | 经典右侧颜剪影，囊括鼻唇线条、蓝眸侧影、右耳与机械指尖",
                    targetLocal = new Vector3(0.015f, 2.220f, -0.065f),
                    azimuthFromFrontDeg = 84f,
                    pitchDeg = -1f,
                    distance = 1.80f,
                    focalLength = 85f,
                    aperture = 8.0f
                }
            };
        }

        private void OnGUI()
        {
            EditorGUILayout.Space(6);
            EditorGUILayout.LabelField("Violet 特写相机工作台", EditorStyles.boldLabel);
            EditorGUILayout.HelpBox(
                "所有相机均根据场景中角色当前的位置和朝向自动计算（HDRP 全画幅 36×24mm 物理相机 + High TAA + 0.01m 防近裁剪）。\n" +
                "不覆盖未保存的场景改动，支持 Ctrl+Z 撤销；微调满意后按 Ctrl+S 保存场景即可。",
                MessageType.Info);

            EditorGUILayout.Space(4);
            using (new EditorGUILayout.VerticalScope(EditorStyles.helpBox))
            {
                _characterRoot = (Transform)EditorGUILayout.ObjectField(
                    new GUIContent("目标角色根节点", "自动绑定场景中的 Violet Evergarden"),
                    _characterRoot,
                    typeof(Transform),
                    true);

                _earSide = (EarSide)EditorGUILayout.EnumPopup(
                    new GUIContent("耳朵透光机位侧别", "当前太阳从左前方射来，左耳正面吃光更满且耳后无发髻遮挡"),
                    _earSide);

                _disableConflictingDisplay1Cameras = EditorGUILayout.ToggleLeft(
                    new GUIContent("生成时停用冲突的旧 Display 1 相机（避免重复渲染浪费性能）",
                        "仅禁用场景中非 Violet 相机组的 Display 1 相机组件，不删除对象且可撤销"),
                    _disableConflictingDisplay1Cameras);

                EditorGUILayout.Space(4);
                using (new EditorGUILayout.HorizontalScope())
                {
                    GUI.backgroundColor = new Color(0.45f, 0.78f, 1.0f);
                    if (GUILayout.Button("一键生成 / 重置 6 个特写相机", GUILayout.Height(32f)))
                    {
                        GenerateOrResetCameras(showDialog: false);
                    }
                    GUI.backgroundColor = Color.white;

                    if (GUILayout.Button("重新查找角色", GUILayout.Width(100f), GUILayout.Height(32f)))
                    {
                        _characterRoot = null;
                        AutoBindCharacterIfNeeded();
                    }
                }
            }

            EditorGUILayout.Space(6);

            VioletCameraSwitcher switcher = FindRigSwitcher();
            if (switcher == null || switcher.cameras == null || switcher.cameras.Length == 0)
            {
                EditorGUILayout.HelpBox("当前场景还未生成特写相机组，点击上方蓝色按钮即可一键创建 6 个机位。", MessageType.Warning);
                return;
            }

            CameraPreset[] presets = BuildPresets();
            EditorGUILayout.LabelField("已生成的特写机位（点击可实时切 Game 画面或对齐 Scene 视图）", EditorStyles.boldLabel);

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
                    GUI.backgroundColor = new Color(0.75f, 0.96f, 0.82f);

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
                            ActivateShowcaseCamera(switcher, i);
                        }

                        if (GUILayout.Button("Scene 对齐", GUILayout.Height(24f)))
                        {
                            AlignSceneViewToCamera(cam);
                        }

                        if (GUILayout.Button("存回当前 Scene 视角", GUILayout.Height(24f)))
                        {
                            CaptureSceneViewToCamera(cam, _characterRoot);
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

            EditorGUILayout.Space(4);
            DrawBloomViewAdapterControl();
            DrawGlobalDofControl();
            EditorGUILayout.HelpBox(
                "运行（Play）模式快捷键：按键盘 1~6 或 ← / → 切换特写机位，按 H 隐藏/显示左上角提示。",
                MessageType.None);
        }

        private static void DrawBloomViewAdapterControl()
        {
            HDRPBloomViewAdapter adapter = UnityEngine.Object.FindFirstObjectByType<HDRPBloomViewAdapter>();
            using (new EditorGUILayout.VerticalScope(EditorStyles.helpBox))
            {
                if (adapter == null)
                {
                    using (new EditorGUILayout.HorizontalScope())
                    {
                        EditorGUILayout.LabelField("Scene / Game 辉光区分：未挂载", EditorStyles.miniBoldLabel);
                        GUI.backgroundColor = new Color(0.55f, 0.88f, 0.72f);
                        if (GUILayout.Button("一键挂载 4K 适配脚本", GUILayout.Width(150f), GUILayout.Height(22f)))
                        {
                            QuickAttachBloomAdapter();
                        }
                        GUI.backgroundColor = Color.white;
                    }
                    EditorGUILayout.LabelField("挂上后 Scene 保持原版清透柔光不炸白，4K Game 自动补偿光晕半径。", EditorStyles.wordWrappedMiniLabel);
                    return;
                }

                using (new EditorGUILayout.HorizontalScope())
                {
                    EditorGUI.BeginChangeCheck();
                    bool enabled = EditorGUILayout.ToggleLeft("Scene / Game 辉光区分（4K Game 自动补偿）", adapter.enableAdapter, EditorStyles.miniBoldLabel);
                    if (EditorGUI.EndChangeCheck())
                    {
                        Undo.RecordObject(adapter, "切换辉光适配开关");
                        adapter.enableAdapter = enabled;
                        EditorUtility.SetDirty(adapter);
                        EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
                        InternalEditorUtility.RepaintAllViews();
                    }

                    if (GUILayout.Button("选中", GUILayout.Width(48f), GUILayout.Height(18f)))
                    {
                        Selection.activeGameObject = adapter.gameObject;
                        EditorGUIUtility.PingObject(adapter.gameObject);
                    }
                }

                if (adapter.enableAdapter)
                {
                    EditorGUI.BeginChangeCheck();
                    float scatter = EditorGUILayout.Slider(new GUIContent("4K Game 扩散度 (Scatter)", "仅影响高分屏 Game 视图，Scene 视图纹丝不动"), adapter.gameHighResScatter, 0.25f, 0.80f);
                    float mult = EditorGUILayout.Slider(new GUIContent("4K Game 强度倍率", "1.0 为沿用 Volume 原强度"), adapter.gameIntensityMultiplier, 0.4f, 1.6f);
                    if (EditorGUI.EndChangeCheck())
                    {
                        Undo.RecordObject(adapter, "调整 4K Game 辉光参数");
                        adapter.gameHighResScatter = scatter;
                        adapter.gameIntensityMultiplier = mult;
                        EditorUtility.SetDirty(adapter);
                        EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
                        InternalEditorUtility.RepaintAllViews();
                    }
                }
            }
        }

        private static HDRPBloomViewAdapter EnsureBloomAdapterAttached()
        {
            HDRPBloomViewAdapter existing = UnityEngine.Object.FindFirstObjectByType<HDRPBloomViewAdapter>();
            if (existing != null)
                return existing;

            GameObject host = null;
            Volume[] volumes = UnityEngine.Object.FindObjectsByType<Volume>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            foreach (Volume vol in volumes)
            {
                if (vol != null && vol.isGlobal)
                {
                    host = vol.gameObject;
                    break;
                }
            }

            if (host == null)
                host = GameObject.Find(RigRootName);

            if (host == null)
            {
                host = new GameObject("HDRP_BloomViewAdapter");
                Undo.RegisterCreatedObjectUndo(host, "创建辉光区分节点");
            }

            HDRPBloomViewAdapter added = Undo.AddComponent<HDRPBloomViewAdapter>(host);
            EditorUtility.SetDirty(added);
            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
            return added;
        }

        private static void DrawGlobalDofControl()
        {
            Volume[] volumes = UnityEngine.Object.FindObjectsByType<Volume>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            DepthOfField dof = null;
            VolumeProfile profile = null;
            foreach (Volume vol in volumes)
            {
                if (vol != null && vol.isGlobal && vol.sharedProfile != null && vol.sharedProfile.TryGet(out DepthOfField found))
                {
                    dof = found;
                    profile = vol.sharedProfile;
                    break;
                }
            }

            if (dof == null)
                return;

            bool isDofOn = dof.active && dof.focusMode.value != DepthOfFieldMode.Off;
            using (new EditorGUILayout.HorizontalScope(EditorStyles.helpBox))
            {
                EditorGUILayout.LabelField(
                    isDofOn ? $"全局景深：开启（{dof.focusMode.value}）" : "全局景深：已关闭（画面锐利清晰）",
                    EditorStyles.miniLabel);

                if (GUILayout.Button(isDofOn ? "关闭景深" : "开启物理相机景深", GUILayout.Width(130f), GUILayout.Height(20f)))
                {
                    Undo.RecordObject(dof, "切换全局景深");
                    if (isDofOn)
                    {
                        dof.active = false;
                    }
                    else
                    {
                        dof.active = true;
                        dof.focusMode.overrideState = true;
                        dof.focusMode.value = DepthOfFieldMode.UsePhysicalCamera;
                        dof.focusDistanceMode.overrideState = true;
                        dof.focusDistanceMode.value = FocusDistanceMode.Camera;
                    }
                    EditorUtility.SetDirty(dof);
                    EditorUtility.SetDirty(profile);
                    AssetDatabase.SaveAssets();
                    InternalEditorUtility.RepaintAllViews();
                }
            }
        }

        private void GenerateOrResetCameras(bool showDialog)
        {
            AutoBindCharacterIfNeeded();
            if (_characterRoot == null)
            {
                EditorUtility.DisplayDialog(
                    "找不到角色对象",
                    $"当前场景中未找到名为「{DefaultCharacterName}」的对象。\n请先在窗口中手动拖入目标角色的根节点后再试。",
                    "知道了");
                return;
            }

            Undo.IncrementCurrentGroup();
            Undo.SetCurrentGroupName("生成 Violet 6 个特写相机");
            int undoGroup = Undo.GetCurrentGroup();

            GameObject rigRoot = GameObject.Find(RigRootName);
            if (rigRoot == null)
            {
                rigRoot = new GameObject(RigRootName);
                Undo.RegisterCreatedObjectUndo(rigRoot, "创建特写相机父节点");
            }

            VioletCameraSwitcher switcher = rigRoot.GetComponent<VioletCameraSwitcher>();
            if (switcher == null)
            {
                switcher = Undo.AddComponent<VioletCameraSwitcher>(rigRoot);
            }

            CameraPreset[] presets = BuildPresets();
            Camera[] createdCameras = new Camera[presets.Length];

            for (int i = 0; i < presets.Length; i++)
            {
                CameraPreset preset = presets[i];
                Transform existingChild = rigRoot.transform.Find(preset.objectName);
                GameObject camGo;
                if (existingChild != null)
                {
                    camGo = existingChild.gameObject;
                    Undo.RecordObject(camGo.transform, $"重置相机位置 {preset.objectName}");
                }
                else
                {
                    camGo = new GameObject(preset.objectName);
                    Undo.RegisterCreatedObjectUndo(camGo, $"创建相机 {preset.objectName}");
                    Undo.SetTransformParent(camGo.transform, rigRoot.transform, "设置相机父节点");
                }

                ConfigureCameraTransform(camGo.transform, _characterRoot, preset);
                Camera cam = ConfigureHdrpCamera(camGo, preset);
                createdCameras[i] = cam;
            }

            if (_disableConflictingDisplay1Cameras)
            {
                DisableConflictingDisplay1Cameras(rigRoot.transform);
            }

            Undo.RecordObject(switcher, "更新特写相机列表");
            switcher.cameras = createdCameras;
            int keepIndex = Mathf.Clamp(switcher.activeIndex, 0, createdCameras.Length - 1);
            ActivateShowcaseCamera(switcher, keepIndex);

            Undo.CollapseUndoOperations(undoGroup);
            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());

            Selection.activeGameObject = createdCameras[keepIndex].gameObject;
            EditorGUIUtility.PingObject(rigRoot);
            Repaint();

            Debug.Log($"[VioletCameraRigTool] 已生成/更新 {createdCameras.Length} 个特写相机，位于场景根节点「{RigRootName}」下。");
            if (showDialog)
            {
                EditorUtility.DisplayDialog("生成完成", $"已在「{RigRootName}」下生成 6 个 Violet 特写相机！", "太棒了");
            }
        }

        private static void ConfigureCameraTransform(Transform camTransform, Transform characterRoot, CameraPreset preset)
        {
            float azRad = preset.azimuthFromFrontDeg * Mathf.Deg2Rad;
            float pitchRad = preset.pitchDeg * Mathf.Deg2Rad;
            float cosPitch = Mathf.Cos(pitchRad);

            // 相机相对目标点的偏移方向（从目标点指向相机）
            Vector3 offsetDirLocal = new Vector3(
                cosPitch * Mathf.Sin(azRad),
                Mathf.Sin(pitchRad),
                cosPitch * Mathf.Cos(azRad)
            ).normalized;

            Vector3 targetWorld = characterRoot.TransformPoint(preset.targetLocal);
            Vector3 offsetDirWorld = characterRoot.TransformDirection(offsetDirLocal).normalized;
            Vector3 camPosWorld = targetWorld + offsetDirWorld * preset.distance;
            Vector3 upWorld = characterRoot.up;

            camTransform.position = camPosWorld;
            camTransform.rotation = Quaternion.LookRotation((targetWorld - camPosWorld).normalized, upWorld);
            camTransform.localScale = Vector3.one;
        }

        private static Camera ConfigureHdrpCamera(GameObject camGo, CameraPreset preset)
        {
            Camera cam = camGo.GetComponent<Camera>();
            if (cam == null)
            {
                cam = Undo.AddComponent<Camera>(camGo);
            }
            else
            {
                Undo.RecordObject(cam, "配置物理相机参数");
            }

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
            {
                hdData = Undo.AddComponent<HDAdditionalCameraData>(camGo);
            }
            else
            {
                Undo.RecordObject(hdData, "配置 HDRP 相机参数");
            }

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

        private static void DisableConflictingDisplay1Cameras(Transform rigRoot)
        {
            Camera[] allCameras = UnityEngine.Object.FindObjectsByType<Camera>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            foreach (Camera cam in allCameras)
            {
                if (cam == null || cam.transform.IsChildOf(rigRoot))
                    continue;

                if (cam.targetDisplay == 0 && cam.enabled)
                {
                    Undo.RecordObject(cam, "停用冲突的旧 Display 1 相机");
                    cam.enabled = false;
                    EditorUtility.SetDirty(cam);
                }
            }
        }

        private void ActivateShowcaseCamera(VioletCameraSwitcher switcher, int index)
        {
            if (switcher == null || switcher.cameras == null)
                return;

            Undo.RecordObject(switcher, "切换特写机位");
            foreach (Camera cam in switcher.cameras)
            {
                if (cam != null)
                    Undo.RecordObject(cam, "切换特写相机启用状态");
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
            Repaint();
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
                Debug.LogWarning("[VioletCameraRigTool] 当前未打开 Scene 视图窗口。");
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

        private static void CaptureSceneViewToCamera(Camera cam, Transform characterRoot)
        {
            if (cam == null)
                return;

            SceneView sceneView = SceneView.lastActiveSceneView;
            if (sceneView == null || sceneView.camera == null)
            {
                Debug.LogWarning("[VioletCameraRigTool] 找不到活动的 Scene 视图相机。");
                return;
            }

            Undo.RecordObject(cam.transform, $"从 Scene 视图更新 {cam.name}");
            cam.transform.position = sceneView.camera.transform.position;
            cam.transform.rotation = sceneView.camera.transform.rotation;

            // 同步更新对焦距离：优先计算相机沿视线到角色中心的合理投影距离，避免 sceneView.pivot 飘远导致景深失焦
            float focusDist = Vector3.Distance(sceneView.camera.transform.position, sceneView.pivot);
            if (characterRoot != null)
            {
                Vector3 headApprox = characterRoot.TransformPoint(new Vector3(0f, 2.20f, -0.05f));
                float proj = Vector3.Dot(headApprox - cam.transform.position, cam.transform.forward);
                if (proj > 0.05f && proj < 15f)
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
            Debug.Log($"[VioletCameraRigTool] 已将当前 Scene 视图视角保存回「{cam.name}」（对焦距离 {cam.focusDistance:F2}m）。");
        }

        private static VioletCameraSwitcher FindRigSwitcher()
        {
            GameObject rigRoot = GameObject.Find(RigRootName);
            if (rigRoot != null)
            {
                VioletCameraSwitcher sw = rigRoot.GetComponent<VioletCameraSwitcher>();
                if (sw != null)
                    return sw;
            }
            return UnityEngine.Object.FindFirstObjectByType<VioletCameraSwitcher>();
        }
    }
}
