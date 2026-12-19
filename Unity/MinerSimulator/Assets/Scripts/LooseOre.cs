using UnityEngine;

namespace Yard
{
    public sealed class LooseOre : MonoBehaviour
    {
        public int Kind { get; private set; }
        public void Drop(int kind,Material material,Mesh mesh)
        {
            Kind=kind;
            var rock=GameObject.CreatePrimitive(PrimitiveType.Sphere);
            rock.GetComponent<MeshFilter>().sharedMesh=mesh;
            rock.transform.SetParent(transform,false);
            rock.transform.localScale=kind==1 ? new Vector3(.28f,.52f,.32f) : new Vector3(.43f,.32f,.39f);
            rock.GetComponent<Collider>().enabled=false;
            rock.GetComponent<MeshRenderer>().sharedMaterial=material;
            transform.rotation=Random.rotation;
            gameObject.AddComponent<SphereCollider>().radius=.2f;
            var physics=gameObject.AddComponent<Rigidbody>();
            physics.mass=1.4f;
            physics.collisionDetectionMode=CollisionDetectionMode.ContinuousDynamic;
            physics.angularVelocity=Random.insideUnitSphere*3f;
        }
    }
}
