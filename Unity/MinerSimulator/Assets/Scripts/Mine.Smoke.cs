using System.Collections;
using UnityEngine;

namespace Yard
{
    public sealed partial class Mine
    {
        bool checking;

        // Exercise the actual player build with --mine-check. Use the same raycasts
        // and collision meshes as ordinary input, without changing a player's save.
        IEnumerator Smoke()
        {
            for(int i=0;i<20;i++) yield return null;
            yield return new WaitForEndOfFrame();
            Capture("yard");
            for(int stroke=0;stroke<3;stroke++)
            {
                eye.transform.LookAt(new Vector3(0,-stroke,3));
                nextHit=0;
                Interact(true,false,false,false);
                yield return new WaitForSeconds(.55f);
            }
            var pieces=FindObjectsByType<LooseOre>(FindObjectsSortMode.None);
            if(pieces.Length==0 || shift.Count!=0) { Fail("dig or manual pickup"); yield break; }
            eye.transform.LookAt(new Vector3(0,-1,3));
            Interact(false,false,false,false);
            yield return new WaitForEndOfFrame();
            Capture("pit");
            miner.enabled=false;
            miner.transform.position=new Vector3(0,.55f,1.3f);
            miner.enabled=true;
            foreach(var piece in pieces)
            {
                if(!piece) continue;
                eye.transform.LookAt(piece.transform.position);
                Interact(false,false,false,false);
                if(shift.Count==0 && prompt.Contains("가방에 넣기"))
                {
                    yield return new WaitForEndOfFrame();
                    Capture("aim");
                }
                Interact(false,true,false,false);
                yield return null;
            }
            if (shift.Count==0) { Fail("loot ray");yield break; }
            int expected=shift.Value;
            miner.enabled=false;
            miner.transform.position=new Vector3(0,.65f,3);
            miner.enabled=true;
            float deadline=Time.time+4;
            do
            {
                Move(false,false,false,Vector3.zero);
                yield return null;
            } while(!miner.isGrounded && Time.time<deadline);
            Move(true,false,false,Vector3.zero);
            if(ladders.Count!=1) { Fail("ladder placement at "+miner.transform.position);yield break; }
            deadline=Time.time+6;
            while(Depth>.01f && Time.time<deadline)
            {
                Move(false,true,false,Vector3.zero);
                yield return null;
            }
            if(Depth>.01f) { Fail("climb");yield break; }
            miner.enabled=false;
            miner.transform.position=Counter+Vector3.forward*2;
            miner.enabled=true;
            eye.transform.LookAt(Counter+Vector3.up*1.6f);
            Interact(false,false,true,false);
            Interact(false,false,false,false);
            if(shift.Cash!=expected || shift.Count!=0) { Fail("counter");yield break; }
            yield return new WaitForEndOfFrame();
            Capture("shop");
            Debug.Log("PASS: standalone digging, loose ore, pickup, ladder climb, sale "+expected);
            Application.Quit(0);
        }

        static void Fail(string reason)
        {
            Debug.LogError("FAIL: "+reason);
            Application.Quit(1);
        }

        static void Capture(string name)
        {
            var texture=new Texture2D(Screen.width,Screen.height,TextureFormat.RGB24,false);
            texture.ReadPixels(new Rect(0,0,Screen.width,Screen.height),0,0);
            texture.Apply();
            var path=System.IO.Path.Combine(Application.temporaryCachePath,"mine-"+name+".png");
            System.IO.File.WriteAllBytes(path,texture.EncodeToPNG());
            Debug.Log("Capture "+path);
            Destroy(texture);
        }
    }
}
