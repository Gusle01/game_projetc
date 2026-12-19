using System.Collections.Generic;
using UnityEngine;

namespace Yard
{
    public sealed class MineGround : MonoBehaviour
    {
        readonly Excavation field = new Excavation();
        readonly List<Excavation.Triangle> tris = new List<Excavation.Triangle>();
        readonly Mesh[] meshes = new Mesh[Excavation.Sections];
        readonly MeshCollider[] colliders = new MeshCollider[Excavation.Sections];
        readonly List<Vector3> positions = new List<Vector3>();
        readonly List<Vector2> uv = new List<Vector2>();
        readonly List<int>[] groups = {new List<int>(),new List<int>(),new List<int>()};

        public void Initialize(Material[] strata)
        {
            for (int i=0;i<meshes.Length;i++)
            {
                var section=new GameObject("Stratum "+i);
                section.layer=Mine.MineGroundLayer;
                section.transform.SetParent(transform,false);
                var mesh=meshes[i]=new Mesh {name="Mine "+i};
                mesh.MarkDynamic();
                section.AddComponent<MeshFilter>().sharedMesh=mesh;
                section.AddComponent<MeshRenderer>().sharedMaterials=strata;
                colliders[i]=section.AddComponent<MeshCollider>();
                Rebuild(i);
            }
        }

        public void Dig(Vector3 hit,float radius,List<Excavation.Cell> removed)
        {
            int mask=field.Dig(new System.Numerics.Vector3(hit.x,hit.y,hit.z),radius,removed);
            for (int i=0;i<meshes.Length;i++)
                if ((mask&(1<<i))!=0) Rebuild(i);
        }

        readonly Dictionary<Excavation.Cell,GameObject> embedded=new Dictionary<Excavation.Cell,GameObject>();
        static readonly Excavation.Cell[] Directions={
            new Excavation.Cell(1,0,0),new Excavation.Cell(-1,0,0),
            new Excavation.Cell(0,1,0),new Excavation.Cell(0,-1,0),
            new Excavation.Cell(0,0,1),new Excavation.Cell(0,0,-1)
        };

        public void Expose(List<Excavation.Cell> cut,int seed,Material[] ores,Mesh[] meshes)
        {
            foreach(var cell in cut)
            {
                if(embedded.TryGetValue(cell,out var prior))
                {
                    Destroy(prior);
                    embedded.Remove(cell);
                }
                foreach(var dir in Directions)
                {
                    var next=cell+dir;
                    if(!Excavation.Inside(next.X,next.Y,next.Z) || !field.Solid(next) || embedded.ContainsKey(next)) continue;
                    int id=Shift.Ore(next,seed);
                    if(id<0) continue;
                    // Surface hints are visual only. Loot is created once the solid cell breaks.
                    var hint=GameObject.CreatePrimitive(PrimitiveType.Sphere);
                    hint.GetComponent<MeshFilter>().sharedMesh=meshes[id];
                    hint.GetComponent<Collider>().enabled=false;
                    hint.GetComponent<MeshRenderer>().sharedMaterial=ores[id];
                    hint.transform.SetParent(transform,false);
                    hint.transform.position=Point(cell.Position+dir.Position*.54f);
                    hint.transform.localScale=Vector3.one*.35f;
                    embedded.Add(next,hint);
                }
            }
        }

        static Vector3 Point(System.Numerics.Vector3 p) => new Vector3(p.X,p.Y,p.Z);

        void Append(Vector3 p,int axis)
        {
            positions.Add(p);
            uv.Add((axis==1 ? new Vector2(p.x,p.z) : new Vector2(axis==0 ? p.z : p.x,p.y))*.58f);
        }

        void Rebuild(int index)
        {
            field.Mesh(index,tris);
            var mesh=meshes[index];
            colliders[index].sharedMesh=null;
            mesh.Clear();
            if (tris.Count==0) return;
            positions.Clear();
            uv.Clear();
            foreach(var group in groups) group.Clear();
            foreach(var tri in tris)
            {
                Vector3 a=Point(tri.A),b=Point(tri.B),c=Point(tri.C);
                var n=Vector3.Cross(b-a,c-a);
                if (n.sqrMagnitude<.000001f) continue;
                float y=(a.y+b.y+c.y)/3;
                int layer=y>.26f && n.y>0 ? 0 : y> -3.7f ? 1 : 2;
                int axis=Mathf.Abs(n.x)>Mathf.Abs(n.z) ? 0 : 2;
                if (Mathf.Abs(n.y)>Mathf.Abs(n[axis])) axis=1;
                int start=positions.Count;
                Append(a,axis); Append(b,axis); Append(c,axis);
                for (int j=0;j<3;j++) groups[layer].Add(start+j);
            }
            mesh.SetVertices(positions);
            mesh.SetUVs(0,uv);
            mesh.subMeshCount=groups.Length;
            for (int j=0;j<groups.Length;j++) mesh.SetTriangles(groups[j],j,false);
            mesh.RecalculateBounds();
            mesh.RecalculateNormals();
            mesh.RecalculateTangents();
            colliders[index].sharedMesh=mesh;
        }

        void OnDestroy()
        {
            foreach (var mesh in meshes) if (mesh) Destroy(mesh);
        }
    }
}
