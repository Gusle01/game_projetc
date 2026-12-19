using System.Collections.Generic;
using UnityEngine;

namespace Yard
{
    // Playable slice. Gameplay state belongs to this scene and never opens a Godot save.
    public sealed partial class Mine : MonoBehaviour
    {
        readonly Shift shift=new Shift();
        readonly List<Excavation.Cell> removed=new List<Excavation.Cell>();
        readonly List<Vector3> ladders=new List<Vector3>();
        MineGround ground;
        MineArt art;
        CharacterController miner;
        Camera eye;
        Light lamp;
        Light sun;
        Transform shovel;
        AudioSource sound;
        AudioClip strike,pickup,sale;
        const string FirstHint="정면의 두 기둥 사이를 파세요   ·   왼쪽 클릭";
        int seed;
        float yaw,pitch=29f,fall,nextHit,swing,noticeUntil;
        bool paused,climbing;
        string notice="",prompt="";
        public static readonly Vector3 Counter=new Vector3(-2f,.5f,-6.5f);

        void Start()
        {
            checking=System.Array.IndexOf(System.Environment.GetCommandLineArgs(),"--mine-check")>=0;
            if(checking) Random.InitState(42);
            seed=Random.Range(1,100000000);
            art=gameObject.AddComponent<MineArt>();
            art.Build();
            ground=gameObject.AddComponent<MineGround>();
            ground.Initialize(art.Strata);
            miner=new GameObject("Miner").AddComponent<CharacterController>();
            miner.gameObject.layer=2; // Ignore Raycast: look past the capsule when aiming down.
            miner.height=1.8f;
            miner.center=Vector3.up*.9f;
            miner.radius=.32f;
            miner.stepOffset=.36f;
            miner.slopeLimit=52;
            miner.transform.position=new Vector3(0,.56f,0);
            eye=Camera.main;
            eye.transform.SetParent(miner.transform,false);
            eye.transform.localPosition=Vector3.up*1.58f;
            eye.transform.localRotation=Quaternion.Euler(pitch,0,0);
            eye.nearClipPlane=.035f;
            eye.fieldOfView=72;
            lamp=new GameObject("Headlamp").AddComponent<Light>();
            lamp.transform.SetParent(eye.transform,false);
            lamp.type=LightType.Spot;
            lamp.range=14;
            lamp.spotAngle=68;
            lamp.innerSpotAngle=28;
            lamp.color=new Color(1,.92f,.8f);
            lamp.intensity=6;
            lamp.shadows=LightShadows.Soft;
            foreach (var light in FindObjectsByType<Light>(FindObjectsSortMode.None))
                if (light.type==LightType.Directional) {sun=light;break;}
            RenderSettings.sun=sun;
            RenderSettings.ambientMode=UnityEngine.Rendering.AmbientMode.Flat;
            shovel=art.Shovel(eye.transform);
            sound=gameObject.AddComponent<AudioSource>();
            sound.playOnAwake=false;
            strike=Voice(112,.21f,true);
            pickup=Voice(784,.17f,false);
            sale=Voice(1175,.36f,false);
            Pause(false);
            if(checking)
            {
                Application.runInBackground=true;
                StartCoroutine(Smoke());
            }
            Say(FirstHint);
        }

        static AudioClip Voice(float hz,float seconds,bool grit)
        {
            const int rate=22050;
            var data=new float[(int)(seconds*rate)];
            for(int i=0;i<data.Length;i++)
            {
                float t=i/(float)rate;
                float tone=Mathf.Sin(2*Mathf.PI*hz*t*(grit ? 1-.8f*t : 1));
                data[i]=(.43f*tone+(grit ? Random.Range(-.3f,.3f) : 0))*Mathf.Exp(-6*t/seconds)*Mathf.Min(1,t*450);
            }
            var clip=AudioClip.Create("Mine",data.Length,1,rate,false);
            clip.SetData(data,0);
            return clip;
        }

        void Update()
        {
            if(checking) return;
            if(Input.GetKeyDown(KeyCode.Escape)) { Pause(!paused); return; }
            if(paused)
            {
                if(Input.GetMouseButtonDown(0)) Pause(false);
                return;
            }
            yaw+=Input.GetAxisRaw("Mouse X")*2.25f;
            pitch=Mathf.Clamp(pitch-Input.GetAxisRaw("Mouse Y")*2.25f,-85,89);
            miner.transform.rotation=Quaternion.Euler(0,yaw,0);
            eye.transform.localRotation=Quaternion.Euler(pitch,0,0);
            var dir=miner.transform.forward*Input.GetAxisRaw("Vertical")+miner.transform.right*Input.GetAxisRaw("Horizontal");
            Move(Input.GetKeyDown(KeyCode.G),Input.GetKey(KeyCode.Space),Input.GetKeyDown(KeyCode.Space),dir);
            if(Input.GetKeyDown(KeyCode.L)) lamp.enabled=!lamp.enabled;
            Interact(Input.GetMouseButton(0),Input.GetKeyDown(KeyCode.F),Input.GetKeyDown(KeyCode.E),Input.GetKeyDown(KeyCode.U));
        }

        void LateUpdate()
        {
            float deep=Mathf.SmoothStep(0,1,Depth/4);
            sun.intensity=Mathf.Lerp(1.25f,.04f,deep);
            RenderSettings.ambientLight=Color.Lerp(new Color(.55f,.61f,.68f),new Color(.115f,.13f,.16f),deep);
            lamp.intensity=Mathf.Lerp(.6f,7,deep);
            swing=Mathf.Max(0,swing-Time.deltaTime*3.5f);
            shovel.localRotation=Quaternion.Euler(5+Mathf.Sin(swing*Mathf.PI)*47,-12,18);
        }

        float Depth => Mathf.Max(0,Excavation.Surface-miner.transform.position.y);
        bool NearShop => Vector3.Distance(miner.transform.position,Counter)<2.9f;
        bool NearLadder()
        {
            var p=miner.transform.position;
            foreach (var foot in ladders)
                if(p.y>=foot.y-.8f && p.y<.7f && new Vector2(p.x-foot.x,p.z-foot.z).sqrMagnitude<1.45f) return true;
            return false;
        }

        void Move(bool place,bool climb,bool jump,Vector3 dir)
        {
            var p=miner.transform.position;
            if (place && Depth>.6f && miner.isGrounded)
            {
                if(NearLadder()) Say("사다리 근처에서 Space를 누르고 올라가세요");
                else if(Physics.SphereCast(p+Vector3.up*.55f,.32f,Vector3.up,out _,Depth+1.35f,1<<MineGroundLayer))
                    Say("위쪽이 막혀 있어요. 천장을 먼저 파세요");
                else
                {
                    ladders.Add(p);
                    art.Ladder(p);
                    Say("사다리 설치 완료   ·   Space를 길게 눌러 상승");
                }
            }
            dir=Vector3.ClampMagnitude(dir,1);
            climbing=NearLadder() && climb;
            if(climbing) fall=3.6f;
            else
            {
                if(miner.isGrounded) fall=jump ? 6.4f : -2;
                fall=Mathf.Max(-24,fall-18*Time.deltaTime);
            }
            Vector3 delta=(dir*4.2f+Vector3.up*fall)*Time.deltaTime;
            delta.x=Mathf.Clamp(p.x+delta.x,-15,15)-p.x;
            delta.z=Mathf.Clamp(p.z+delta.z,-15,15)-p.z;
            if((miner.Move(delta)&CollisionFlags.Above)!=0) fall=0;
        }

        void Interact(bool dig,bool collect,bool sellOre,bool improve)
        {
            prompt="";
            if(NearShop)
            {
                prompt="E  판매   "+shift.Value+"원     "+(shift.Maxed ? "최고 등급" : "U  삽 개량   "+shift.Price+"원");
                if(sellOre)
                {
                    int coins=shift.Sell();
                    Say(coins>0 ? "판매 완료   +"+coins+"원" : "가방이 비어 있어요");
                    if(coins>0) sound.PlayOneShot(sale);
                }
                if(improve && !shift.Maxed)
                {
                    if(shift.Upgrade()) { Say("삽 개량 완료   ·   채굴 범위와 속도 증가"); sound.PlayOneShot(sale); }
                    else Say((shift.Price-shift.Cash)+"원이 더 필요해요");
                }
            }
            else if(Depth>.65f) prompt=NearLadder() ? "Space 길게  사다리 상승" : "G  수직 통로에 사다리 설치";
            if(!Physics.Raycast(eye.transform.position,eye.transform.forward,out var hit,4.6f,1|(1<<MineGroundLayer))) return;
            var ore=hit.collider.GetComponent<LooseOre>();
            if(ore)
            {
                bool near=hit.distance<=3.8f;
                prompt=Shift.Names[ore.Kind]+(near ? "   ·   F  가방에 넣기" : "   ·   조금 더 가까이");
                if(near && collect)
                {
                    if(!shift.Collect(ore.Kind)) { Say("가방이 가득 찼어요. 지상 매입소로 돌아가세요");return; }
                    Destroy(ore.gameObject);
                    sound.PlayOneShot(pickup);
                    Say(Shift.Names[ore.Kind]+" 획득   ·   가방 가치 "+shift.Value+"원");
                }
                if(!dig) return;
                // A loose item underfoot must not block excavation of its support.
                if(!Physics.Raycast(eye.transform.position,eye.transform.forward,out hit,4.6f,1<<MineGroundLayer)) return;
            }
            if(hit.collider.GetComponentInParent<MineGround>()!=ground || !dig || Time.time<nextHit) return;
            nextHit=Time.time+shift.Interval;
            ground.Dig(hit.point-hit.normal*.4f,shift.Radius,removed);
            if(removed.Count==0) { Say("채굴 경계입니다   ·   기둥 안쪽, 최대 18m");return; }
            if(notice==FirstHint) noticeUntil=0;
            swing=1;
            sound.PlayOneShot(strike);
            art.Chips(hit.point,hit.normal);
            ground.Expose(removed,seed,art.Ores,art.OreMeshes);
            foreach(var cell in removed)
            {
                int id=Shift.Ore(cell,seed);
                if(id<0) continue;
                var item=new GameObject(Shift.Names[id]);
                item.transform.position=new Vector3(cell.X,cell.Y,cell.Z);
                item.AddComponent<LooseOre>().Drop(id,art.Ores[id],art.OreMeshes[id]);
                Physics.IgnoreCollision(miner,item.GetComponent<Collider>());
            }
            foreach(var loot in FindObjectsByType<LooseOre>(FindObjectsSortMode.None))
                if((loot.transform.position-hit.point).sqrMagnitude<16) loot.GetComponent<Rigidbody>().WakeUp();
        }

        public const int MineGroundLayer=8;
        void Say(string text) { notice=text; noticeUntil=Time.time+2.6f; }
        void Pause(bool value)
        {
            paused=value;
            Time.timeScale=value ? 0 : 1;
            Cursor.lockState=value || checking ? CursorLockMode.None : CursorLockMode.Locked;
            Cursor.visible=value || checking;
        }
        void OnApplicationFocus(bool focus) { if(!checking && !focus && eye) Pause(true); }
        void OnDestroy()
        {
            Time.timeScale=1;
            Cursor.lockState=CursorLockMode.None;
            Cursor.visible=true;
            if(font) Destroy(font);
            Destroy(strike); Destroy(pickup); Destroy(sale);
        }

        GUIStyle label;
        Font font;
        void Panel(Rect rect,string text,int size,Color ink)
        {
            GUI.color=new Color(.045f,.095f,.10f,.88f);
            GUI.DrawTexture(rect,Texture2D.whiteTexture);
            GUI.color=Color.white;
            label.fontSize=size;
            label.normal.textColor=ink;
            GUI.Label(rect,text,label);
        }

        void OnGUI()
        {
            if(!eye) return;
            if(label==null)
            {
                font=Font.CreateDynamicFontFromOSFont(new[]{"Apple SD Gothic Neo","Malgun Gothic","Noto Sans CJK KR","Arial"},19);
                label=new GUIStyle(GUI.skin.label) {font=font,alignment=TextAnchor.MiddleCenter};
            }
            var before=GUI.matrix;
            float scale=Mathf.Min(Screen.width/1280f,Screen.height/720f);
            GUI.matrix=Matrix4x4.TRS(new Vector3(Screen.width*.5f,Screen.height*.5f),Quaternion.identity,Vector3.one*scale);
            var gold=new Color(1,.81f,.47f);
            Panel(new Rect(-614,-338,310,45),$"깊이  {Depth:0.0} m     /     삽  +{shift.Rank}     /     {(lamp.enabled?"점등":"소등")}",17,Color.white);
            Panel(new Rect(246,-338,368,45),$"가방  {shift.Count} / {Shift.Capacity}     ·     {shift.Value}원     |     보유  {shift.Cash}원",17,gold);
            Vector3 offset=Counter-miner.transform.position;
            float bearing=Vector3.SignedAngle(miner.transform.forward,new Vector3(offset.x,0,offset.z),Vector3.up);
            string arrow=new[]{"↑","↗","→","↘","↓","↙","←","↖"}[(Mathf.RoundToInt(bearing/45)+8)%8];
            if(!NearShop) Panel(new Rect(-109,-336,218,36),$"{arrow}  지상 매입소   {offset.magnitude:0} m",16,gold);
            GUI.DrawTexture(new Rect(-2,-2,4,4),Texture2D.whiteTexture);
            if(prompt.Length>0) Panel(new Rect(-215,128,430,42),prompt,18,Color.white);
            if(Time.time<noticeUntil) Panel(new Rect(-300,215,600,42),notice,18,gold);
            Panel(new Rect(-448,296,896,40),"WASD 이동      좌클릭 채굴      F 줍기      G 사다리      Space 점프 / 상승      L 랜턴      Esc 일시정지",16,Color.white);
            if(paused) Panel(new Rect(-262,-48,524,96),"일시정지    ·    클릭해서 계속하기",21,gold);
            GUI.matrix=before;
        }
    }
}
