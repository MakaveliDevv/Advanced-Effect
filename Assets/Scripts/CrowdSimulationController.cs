using System.Runtime.InteropServices;
using UnityEngine;

[StructLayout(LayoutKind.Sequential)]
public struct CrowdAgent
{
    public Vector2 position;
    public Vector2 velocity;
    public float maxSpeed;
    public float speed01;
}

public class CrowdSimulationController : MonoBehaviour
{
    #region Fields
    
    [Header("Target")]
    [SerializeField] private Transform target;

    [Header("Simulation")]
    [SerializeField] private int agentCount = 100;
    [SerializeField] private float worldSize = 50f;

    [Header("Rendering")]
    [SerializeField] private Mesh agentMesh;
    [SerializeField] private Material agentMaterial;

    [Header("Compute")]
    [SerializeField] private ComputeShader crowdShader;

    private ComputeBuffer agentBuffer;
    private int moveKernel;
    private Bounds drawBounds;

    private const string MoveKernelName = "MoveAgents";
    static readonly int TargetPositionID = Shader.PropertyToID("targetPosition");
    static readonly int AgentCountID = Shader.PropertyToID("agentCount");
    static readonly int DeltaTimeID = Shader.PropertyToID("deltaTime");
    static readonly int AgentsID = Shader.PropertyToID("agents");

    #endregion

    private void Start()
    {
        InitializeAgents();
        InitializeCompute();
        InitializeRendering();
    }

    private void Update()
    {
        var pos = target.position;
        crowdShader.SetVector(TargetPositionID, new Vector4(pos.x, pos.z, 0, 0));
        crowdShader.SetFloat(DeltaTimeID, Time.deltaTime);

        DispatchSimulation();
        DrawAgents();
    }

    private void OnDestroy() => agentBuffer.Release();
    
    private void DrawAgents()
    {
        Graphics.DrawMeshInstancedProcedural
        (
            agentMesh,
            0,
            agentMaterial,
            drawBounds,
            agentCount
        );
    }

    private void DispatchSimulation()
    {
        var threadGroups = Mathf.CeilToInt(agentCount / 256f); 
        crowdShader.Dispatch(moveKernel, threadGroups, 1, 1); // Unity schedules the compute shader on the GPU
    }

    private void InitializeRendering()
    {
        agentMaterial.enableInstancing = true;
        agentMaterial.SetBuffer(AgentsID, agentBuffer);
        drawBounds = new Bounds(Vector3.zero, 2f * worldSize * Vector3.one);
    }

    private void InitializeCompute()
    {
        moveKernel = crowdShader.FindKernel(MoveKernelName); // Resolve kernel once and store the index
        crowdShader.SetInt(AgentCountID, agentCount); // How many agents exist
        crowdShader.SetBuffer(moveKernel, AgentsID, agentBuffer);// Bind the agent buffer
    }

    private void InitializeAgents()
    {
        // agentBuffer = new ComputeBuffer(agentCount, sizeof(float) * 7); // 7 because of the amount of floats in the CrowdAgent struct

        agentBuffer = new ComputeBuffer(agentCount, Marshal.SizeOf<CrowdAgent>());

        var agents = new CrowdAgent[agentCount];
        for (int i = 0; i < agentCount; i++)
        {
            agents[i] = new CrowdAgent
            {
                position = Random.insideUnitCircle * worldSize,
                velocity = Vector2.zero,
                maxSpeed = Random.Range(2f, 4f)
            };
        }

        agentBuffer.SetData(agents);
    }
}