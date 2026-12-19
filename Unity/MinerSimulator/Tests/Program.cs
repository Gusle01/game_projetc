using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using Yard;
using Cell=Yard.Excavation.Cell;
using Triangle=Yard.Excavation.Triangle;

static void Check(bool ok,string text)
{
    if (!ok) throw new Exception(text);
}
var world = new Excavation();
var parts = new List<Triangle>[Excavation.Sections];
var changed = new List<Cell>();
var cells = new HashSet<Cell>();
var check = new List<Triangle>();
for (int i=0;i<parts.Length;i++) world.Mesh(i,parts[i]=new List<Triangle>());
Check(parts[0].All(t=>t.A.Y==.5f && Vector3.Cross(t.B-t.A,t.C-t.A).Y>0),"surface winding");
void Cut(Vector3 center,float radius)
{
    int mask=world.Dig(center,radius,changed);
    foreach(var c in changed) Check(cells.Add(c) && !world.Solid(c),"double yield");
    for (int i=0;i<parts.Length;i++)
    {
        if ((mask&(1<<i))!=0) world.Mesh(i,parts[i]);
        world.Mesh(i,check);
        Check(parts[i].SequenceEqual(check),"stale section");
    }
}
for (int y=0;y>=-Excavation.Depth;y--) Cut(new Vector3(0,y,3),1.25f);
Check(world.Solid(new Cell(0,-18,3)) && !world.Solid(new Cell(0,-17,3)),"floor");
Cut(new Vector3(0,-17,3),1.25f);
Check(changed.Count==0,"duplicate excavation");
for(int x=-10;x<=10;x++) Cut(new Vector3(x,-6,3),1.78f);
Check(world.Solid(new Cell(9,-6,3)) && world.Solid(new Cell(-9,-6,3)),"side limits");
var edges=new Dictionary<(Vector3,Vector3),int>();
foreach(var t in parts.SelectMany(a=>a))
{
    Check(Vector3.Cross(t.B-t.A,t.C-t.A).Length()>0.00001f,"degenerate triangle");
    foreach (var edge in new[]{(t.A,t.B),(t.B,t.C),(t.C,t.A)})
        edges[edge]=edges.GetValueOrDefault(edge)+1;
}
foreach(var pair in edges)
{
    var (a,b)=pair.Key;
    if (Math.Abs(a.X)>19 || Math.Abs(a.Z)>19) continue;
    Check(edges.GetValueOrDefault((b,a))==pair.Value,"open seam");
}
var shift=new Shift();
Check(!shift.Upgrade(),"free upgrade");
for(int y=0;y>=-6;y--) Check(shift.Collect(Shift.Ore(new Cell(0,y,3),42)),"starter seam");
Check(shift.Sell()==390 && shift.Sell()==0 && shift.Upgrade() && shift.Cash==170,"sale");
for(int i=0;i<Shift.Capacity;i++) Check(shift.Collect(2),"collect");
Check(!shift.Collect(2) && shift.Sell()==2250 && shift.Upgrade() && !shift.Upgrade(),"limits");
Console.WriteLine($"PASS: {cells.Count} excavated cells, {edges.Count} mesh edges, ore and trading");
