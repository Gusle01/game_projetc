using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace Yard
{
    public sealed class MineArt : MonoBehaviour
    {
        public Material[] Strata {get; private set;}
        public Material[] Ores {get; private set;}
        readonly List<Object> owned=new List<Object>();
        Material source,wood,iron,brass,stone;
        public Mesh[] OreMeshes {get; private set;}
        Mesh crown;

        Mesh Mineral(int kind)
        {
            var vertices=new List<Vector3>();
            var indices=new List<int>();
            void Face(Vector3 a,Vector3 b,Vector3 c)
            {
                int n=vertices.Count;
                vertices.Add(a); vertices.Add(b); vertices.Add(c);
                indices.Add(n); indices.Add(n+1); indices.Add(n+2);
            }
            const int sides=7;
            var lower=new Vector3[sides];
            var upper=new Vector3[sides];
            for(int i=0;i<sides;i++)
            {
                var axis=Quaternion.Euler(0,i*360f/sides,0)*Vector3.right;
                lower[i]=axis*Random.Range(.34f,.52f)-Vector3.up*Random.Range(.16f,.32f);
                upper[i]=axis*Random.Range(.32f,.49f)+Vector3.up*Random.Range(.12f,.3f);
            }
            for(int i=0;i<sides;i++)
            {
                int j=(i+1)%sides;
                Face(lower[i],lower[j],upper[i]);
                Face(upper[i],lower[j],upper[j]);
                Face(upper[i],upper[j],new Vector3(.08f,kind==1 ? .64f : .43f,0));
                Face(lower[j],lower[i],Vector3.down*.43f);
            }
            var mesh=new Mesh {name="Ore "+kind};
            mesh.SetVertices(vertices); mesh.SetTriangles(indices,0); mesh.RecalculateNormals();
            owned.Add(mesh);
            return mesh;
        }
        readonly List<GameObject> fragments=new List<GameObject>();
        float lastChip;

        Material Finish(string hex,float shine=.17f,float metal=0)
        {
            var mat=new Material(source);
            ColorUtility.TryParseHtmlString("#"+hex,out Color color);
            mat.SetColor("_BaseColor",color);
            mat.SetFloat("_Smoothness",shine);
            mat.SetFloat("_Metallic",metal);
            owned.Add(mat);
            return mat;
        }

        // Tileable height and colour textures. Blend the four shifted copies
        // at the tile boundaries before calculating the surface derivatives.
        static float Noise(float x,float y,float f)
        {
            return Mathf.Lerp(
                Mathf.Lerp(Mathf.PerlinNoise(x*f,y*f),Mathf.PerlinNoise((x+1)*f,y*f),1-x),
                Mathf.Lerp(Mathf.PerlinNoise(x*f,(y+1)*f),Mathf.PerlinNoise((x+1)*f,(y+1)*f),1-x),1-y);
        }

        void Texture(Material mat,int kind)
        {
            const int size=256;
            var map=new Texture2D(size,size,TextureFormat.RGBA32,true);
            var bump=new Texture2D(size,size,TextureFormat.RGBA32,true,true);
            var h=new float[size,size];
            for(int y=0;y<size;y++)
            for(int x=0;x<size;x++)
            {
                float u=x/(float)size,v=y/(float)size;
                float a=Noise(u,v,4),b=Noise(u,v,19),c=Noise(u,v,93);
                float r=kind==2 ? Mathf.Abs(Mathf.Sin((v*6+a*.84f+b*.16f)*Mathf.PI)) : a;
                h[x,y]=.4f*a+.23f*b+.16f*c+.21f*r;
                float shade=.37f+h[x,y]*.9f;
                map.SetPixel(x,y,new Color(shade,shade,shade));
            }
            for(int y=0;y<size;y++)
            for(int x=0;x<size;x++)
            {
                Vector3 n=new Vector3(h[(x+255)%size,y]-h[(x+1)%size,y],h[x,(y+255)%size]-h[x,(y+1)%size],.25f).normalized;
                bump.SetPixel(x,y,new Color(n.x*.5f+.5f,n.y*.5f+.5f,n.z*.5f+.5f,1));
            }
            map.Apply(true,true); bump.Apply(true,true);
            mat.SetTexture("_BaseMap",map);
            mat.SetTexture("_BumpMap",bump);
            mat.EnableKeyword("_NORMALMAP");
            owned.Add(map); owned.Add(bump);
        }

        GameObject Part(Transform parent,Vector3 pos,Vector3 size,Material mat,bool solid=false,PrimitiveType type=PrimitiveType.Cube)
        {
            var obj=GameObject.CreatePrimitive(type);
            obj.transform.SetParent(parent,false);
            obj.transform.localPosition=pos;
            obj.transform.localScale=size;
            obj.GetComponent<Collider>().enabled=solid;
            obj.GetComponent<Renderer>().sharedMaterial=mat;
            return obj;
        }

        public void Build()
        {
            source=Resources.Load<Material>("MineLit");
            Strata=new[]{Finish("748447"),Finish("986343"),Finish("868584",.37f)};
            for(int i=0;i<3;i++) Texture(Strata[i],i);
            OreMeshes=new[]{Mineral(0),Mineral(1),Mineral(2)};
            Ores=new[]{Finish("D27642",.42f,.55f),Finish("6ADAF1",.79f,.25f),Finish("FFC444",.48f,.72f)};
            wood=Finish("74452C"); iron=Finish("394247",.45f,.42f); brass=Finish("C68941",.4f,.52f);
            stone=Strata[2];
            var foliage=new[]{Finish("203E32"),Finish("345844"),Finish("4B6741")};
            crown=new Mesh {name="Fir canopy"};
            var verts=new List<Vector3>();
            var triangles=new List<int>();
            for(int i=0;i<12;i++)
            {
                var a=Quaternion.Euler(0,i*30,0)*Vector3.right;
                var b=Quaternion.Euler(0,(i+1)*30,0)*Vector3.right;
                int j=verts.Count;
                verts.Add(a); verts.Add(b); verts.Add(Vector3.up*2.4f); verts.Add(Vector3.zero);
                triangles.AddRange(new[]{j,j+1,j+2,j+1,j,j+3});
            }
            crown.SetVertices(verts); crown.SetTriangles(triangles,0); crown.RecalculateNormals();
            owned.Add(crown);
            for(int i=0;i<78;i++)
            {
                float angle=i*2.4f;
                var pos=new Vector3(Mathf.Sin(angle),0,Mathf.Cos(angle))*Random.Range(15.8f,19.3f);
                float size=Random.Range(.9f,2.2f);
                Part(transform,pos+Vector3.up*(size+.5f),new Vector3(.3f,size,.3f),wood,false,PrimitiveType.Cylinder);
                for(int j=0;j<3;j++)
                {
                    var obj=new GameObject("Fir");
                    obj.transform.SetParent(transform,false);
                    obj.transform.position=pos+Vector3.up*(.5f+size*(.7f+j*.83f));
                    obj.transform.localScale=Vector3.one*size*(1.05f-.11f*j);
                    obj.AddComponent<MeshFilter>().sharedMesh=crown;
                    obj.AddComponent<MeshRenderer>().sharedMaterial=foliage[i%3];
                }
            }
            Workshop();
            foreach(float x in new[]{-2.3f,2.3f})
            {
                Part(transform,new Vector3(x,2.2f,3),new Vector3(.26f,3.4f,.26f),wood);
                Part(transform,new Vector3(x,3.44f,3),new Vector3(.31f,.22f,.31f),iron);
            }
            Part(transform,new Vector3(0,3.85f,3),new Vector3(5.35f,.3f,.31f),wood);
            for(int i=0;i<10;i++)
            {
                var chip=Part(transform,Vector3.zero,Vector3.one*.055f,stone);
                chip.SetActive(false);
                fragments.Add(chip);
            }
            RenderSettings.fog=true;
            RenderSettings.fogMode=FogMode.ExponentialSquared;
            RenderSettings.fogDensity=.038f;
            RenderSettings.fogColor=new Color(.54f,.63f,.67f);
        }

        void Workshop()
        {
            var p=Mine.Counter;
            Part(transform,p+new Vector3(0,.49f,-.5f),new Vector3(4,.98f,.9f),wood,true);
            Part(transform,p+new Vector3(0,1,-.5f),new Vector3(4.3f,.13f,1.18f),brass);
            for(int j=0;j<13;j++)
                Part(transform,p+new Vector3(0,.13f+j*.24f,-3.45f),new Vector3(5,.222f,.24f),wood,true);
            foreach(float side in new[]{-1,1})
            {
                Part(transform,p+new Vector3(side*2,1.6f,-.48f),new Vector3(.24f,3.2f,.24f),wood,true);
                Part(transform,p+new Vector3(side*1.35f,3.59f,-1.8f),new Vector3(3.03f,.2f,4.4f),iron).transform.localRotation=Quaternion.Euler(0,0,-side*19);
            }
            Part(transform,p+new Vector3(0,2.62f,-.43f),new Vector3(4.3f,.67f,.25f),iron);
            var sign=new GameObject("Assay office").AddComponent<TextMesh>();
            sign.transform.SetParent(transform,false);
            sign.transform.position=p+new Vector3(0,2.62f,-.28f);
            sign.transform.rotation=Quaternion.Euler(0,180,0);
            sign.font=Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            sign.GetComponent<Renderer>().sharedMaterial=sign.font.material;
            sign.anchor=TextAnchor.MiddleCenter;
            sign.fontSize=56; sign.characterSize=.062f; sign.text="ORE   /   TOOLS";
            sign.color=new Color(1,.84f,.48f);
            var light=new GameObject("Counter lantern").AddComponent<Light>();
            light.transform.SetParent(transform,false);
            light.transform.position=p+new Vector3(0,2,-1.4f);
            light.range=5; light.intensity=3; light.color=new Color(1,.64f,.28f);
        }

        public Transform Shovel(Transform camera)
        {
            var tool=new GameObject("Spade").transform;
            tool.SetParent(camera,false);
            tool.localPosition=new Vector3(.35f,-.33f,.52f);
            Part(tool,Vector3.zero,new Vector3(.033f,.21f,.033f),wood,false,PrimitiveType.Cylinder);
            var blade=new GameObject("Steel blade");
            blade.transform.SetParent(tool,false);
            var vertices=new List<Vector3>();
            var indices=new List<int>();
            for(int i=0;i<=12;i++)
            {
                float x=(i-6)/6f;
                float z=-.021f*x*x;
                vertices.Add(new Vector3(.069f*x,.19f,z));
                vertices.Add(new Vector3(.064f*x,.366f-.053f*x*x,z+.014f));
                int n=2*i;
                if(i>0) indices.AddRange(new[]{n-2,n-1,n,n,n-1,n+1});
            }
            var mesh=new Mesh {name="Spade"};
            mesh.SetVertices(vertices); mesh.SetTriangles(indices,0); mesh.RecalculateNormals();
            owned.Add(mesh);
            blade.AddComponent<MeshFilter>().sharedMesh=mesh;
            blade.AddComponent<MeshRenderer>().sharedMaterial=iron;
            Part(tool,new Vector3(0,.204f,-.013f),new Vector3(.04f,.056f,.04f),iron,false,PrimitiveType.Cylinder);
            Part(tool,new Vector3(0,.154f,-.013f),new Vector3(.043f,.009f,.043f),brass,false,PrimitiveType.Cylinder);
            foreach(float x in new[]{-.049f,.049f})
                Part(tool,new Vector3(x,.207f,-.012f),Vector3.one*.012f,brass,false,PrimitiveType.Sphere);
            foreach(var r in tool.GetComponentsInChildren<Renderer>()) r.shadowCastingMode=ShadowCastingMode.Off;
            return tool;
        }

        public void Ladder(Vector3 p)
        {
            float height=1.45f-p.y;
            var root=new GameObject("Ladder").transform;
            root.SetParent(transform,false);
            root.position=p+Vector3.forward*.44f;
            foreach(float side in new[]{-.32f,.32f})
                Part(root,new Vector3(side,height*.5f,0),new Vector3(.072f,height,.075f),wood);
            for(float y=.17f;y<height;y+=.34f)
                Part(root,new Vector3(0,y,0),new Vector3(.64f,.055f,.055f),brass);
        }

        public void Chips(Vector3 origin,Vector3 normal)
        {
            lastChip=Time.time;
            foreach(var chip in fragments)
            {
                chip.SetActive(true);
                chip.transform.position=origin+normal*.08f+Random.insideUnitSphere*.13f;
                chip.transform.rotation=Random.rotation;
            }
        }

        void Update()
        {
            float t=Time.time-lastChip;
            for(int i=0;i<fragments.Count;i++)
            {
                var chip=fragments[i];
                if(!chip.activeSelf) continue;
                if(t>.32f) chip.SetActive(false);
                else chip.transform.position+=Time.deltaTime*(new Vector3(Mathf.Sin(i*4),1.4f-9.8f*t,Mathf.Cos(i*4)));
            }
        }

        void OnDestroy()
        {
            foreach(var item in owned) Destroy(item);
        }
    }
}
