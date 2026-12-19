using System;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Yard.Editor
{
    public static class MineChecks
    {
        public static void BuildMac()
        {
            Validate();
            var report=BuildPipeline.BuildPlayer(new[]{"Assets/Scenes/Mine.unity"},
                "Builds/MinerSimulator.app",BuildTarget.StandaloneOSX,BuildOptions.None);
            if(report.summary.result!=UnityEditor.Build.Reporting.BuildResult.Succeeded)
                throw new InvalidOperationException("macOS build failed.");
        }

        public static void Open()
        {
            EditorSceneManager.OpenScene("Assets/Scenes/Mine.unity");
        }

        [MenuItem("Mine/Validate prototype")]
        public static void Validate()
        {
            if (Application.isBatchMode) Open();
            var pipeline = GraphicsSettings.currentRenderPipeline;
            if (!pipeline || pipeline.GetType().Name!="UniversalRenderPipelineAsset")
                throw new InvalidOperationException("Expected URP on the active quality level.");
            var mat = Resources.Load<Material>("MineLit");
            if (!mat || !mat.shader || mat.shader.name!="Universal Render Pipeline/Lit")
                throw new InvalidOperationException("Missing URP material.");
            if (!Camera.main || !UnityEngine.Object.FindFirstObjectByType<Mine>())
                throw new InvalidOperationException("Open Assets/Scenes/Mine.unity.");
            var field = new Excavation();
            var cells = new System.Collections.Generic.List<Excavation.Cell>();
            if (field.Dig(new System.Numerics.Vector3(0,0,3),1.25f,cells)==0)
                throw new InvalidOperationException("Starter seam unavailable.");
            Debug.Log("PASS: Miner Simulator scene, URP and excavation");
        }
    }
}
