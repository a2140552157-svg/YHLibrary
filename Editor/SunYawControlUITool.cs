using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using YHLibrary.Showcase;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// 一键在当前场景生成可编辑的「太阳绕 Y 轴转动 UGUI 控制面板」。
    /// </summary>
    public static class SunYawControlUITool
    {
        private const string CanvasRootName = "--- Sun Rotation UGUI ---";

        [MenuItem("Tools/YHLibrary/一键生成太阳绕 Y 轴转动 UGUI 面板", false, 35)]
        public static void CreateOrSelectSunControlUI()
        {
            SunYawControlUI existing = Object.FindFirstObjectByType<SunYawControlUI>();
            if (existing != null)
            {
                existing.AutoFindSunLightIfNeeded();
                SunYawControlUI.BuildDefaultUguiInto(existing.gameObject, existing);
                existing.ApplyPanelScale();

                EditorUtility.SetDirty(existing.gameObject);
                EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
                Selection.activeGameObject = existing.gameObject;
                EditorGUIUtility.PingObject(existing.gameObject);
                Debug.Log($"[SunYawControlUITool] 已按最新大尺寸重新刷新太阳旋转 UGUI「{existing.gameObject.name}」（可在 Inspector 调 uiScale 实时改大小）。");
                return;
            }

            Undo.IncrementCurrentGroup();
            Undo.SetCurrentGroupName("创建太阳绕 Y 轴转动 UGUI 面板");

            GameObject canvasGo = new GameObject(CanvasRootName);
            Undo.RegisterCreatedObjectUndo(canvasGo, "创建太阳旋转 UGUI 画布");

            SunYawControlUI ctrl = Undo.AddComponent<SunYawControlUI>(canvasGo);
            SunYawControlUI.BuildDefaultUguiInto(canvasGo, ctrl);

            EditorUtility.SetDirty(canvasGo);
            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());

            Selection.activeGameObject = canvasGo;
            EditorGUIUtility.PingObject(canvasGo);
            Debug.Log($"[SunYawControlUITool] 已在场景中生成太阳绕 Y 轴转动 UGUI「{CanvasRootName}」（自动绑定方向光：{(ctrl.sunLight != null ? ctrl.sunLight.name : "未找到")}），点 Play 即可在 Game 视图右下角拖动滑块或自动旋转！");
        }
    }
}
