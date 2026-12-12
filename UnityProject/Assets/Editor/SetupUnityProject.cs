#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using System.IO;

[InitializeOnLoad]
public static class SetupUnityProject
{
    static SetupUnityProject()
    {
        EditorApplication.delayCall += EnsureMainScene;
    }

    static void EnsureMainScene()
    {
        const string folder = "Assets/Scenes";
        const string scenePath = folder + "/Main.unity";
        if (!Directory.Exists(folder))
            Directory.CreateDirectory(folder);

        if (!File.Exists(scenePath))
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            EditorSceneManager.SaveScene(scene, scenePath);
        }

        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(scenePath, true)
        };

        PlayerSettings.companyName = "Prime Fishing UA";
        PlayerSettings.productName = "Пригоди Діда Петра";
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "ua.primefishing.didapetro");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
    }
}
#endif
