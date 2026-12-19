using System;
using System.Collections.Generic;
using V = System.Numerics.Vector3;

namespace Yard
{
    // Integer samples represent solid earth. The visible surface lies halfway
    // between solid and empty samples. Coordinates use Unity's Y-up convention.
    public sealed class Excavation
    {
        public const int Depth = 18, Extent = 20, Height = 6;
        public const int Sections = (Depth + Height - 1) / Height;
        public const float Surface = .5f;
        public readonly struct Cell : IEquatable<Cell>
        {
            public readonly int X, Y, Z;
            public Cell(int x,int y,int z) { X=x; Y=y; Z=z; }
            public bool Equals(Cell other) => X==other.X && Y==other.Y && Z==other.Z;
            public override bool Equals(object obj) => obj is Cell other && Equals(other);
            public override int GetHashCode() => unchecked((X*397 ^ Y)*397 ^ Z);
            public V Position => new V(X,Y,Z);
            public static Cell operator +(Cell a, Cell b) => new Cell(a.X+b.X,a.Y+b.Y,a.Z+b.Z);
            public static Cell operator -(Cell a, Cell b) => new Cell(a.X-b.X,a.Y-b.Y,a.Z-b.Z);
        }
        public readonly struct Triangle
        {
            public readonly V A,B,C;
            public Triangle(V a,V b,V c) { A=a; B=b; C=c; }
        }
        static readonly Cell[] Axes = { new Cell(1,0,0),new Cell(0,1,0),new Cell(0,0,1) };
        readonly bool[,,] empty = new bool[17,Depth,15];
        public static bool Inside(int x,int y,int z) => x>=-8 && x<=8 && y<=0 && y> -Depth && z>=-4 && z<=10;
        public bool Solid(Cell p) => p.Y<=0 && (!Inside(p.X,p.Y,p.Z) || !empty[p.X+8,-p.Y,p.Z+4]);

        public int Dig(V center,float radius,List<Cell> removed)
        {
            removed.Clear();
            int sections=0;
            for (int y=Math.Max(1-Depth,(int)Math.Ceiling(center.Y-radius)); y<=Math.Min(0,center.Y+radius); y++)
            for (int z=(int)Math.Ceiling(center.Z-radius); z<=center.Z+radius; z++)
            for (int x=(int)Math.Ceiling(center.X-radius); x<=center.X+radius; x++)
            {
                var p = new Cell(x,y,z);
                if (!Inside(x,y,z) || !Solid(p) || V.DistanceSquared(center,p.Position)>radius*radius) continue;
                empty[x+8,-y,z+4]=true;
                removed.Add(p);
                // A corner spans two sample layers. Refit both sides of a seam.
                for (int d=Math.Max(0,-y-1); d<=Math.Min(Depth-1,-y+1); d++)
                    sections |= 1 << (d/Height);
            }
            return sections;
        }

        // Surface nets. All cubes sharing a corner use the same midpoint average,
        // including the cubes in separately rebuilt physics sections.
        readonly Dictionary<Cell,V> corners=new Dictionary<Cell,V>();
        V Corner(Cell p)
        {
            if (corners.TryGetValue(p,out V saved)) return saved;
            V total = V.Zero;
            int count=0;
            for (int i=0;i<3;i++)
            for (int j=0;j<4;j++)
            {
                Cell q=p;
                if ((j&1)!=0) q+=Axes[(i+1)%3];
                if ((j&2)!=0) q+=Axes[(i+2)%3];
                if (Solid(q)==Solid(q+Axes[i])) continue;
                total+=q.Position+Axes[i].Position*.5f;
                count++;
            }
            return corners[p]=total/count;
        }

        public void Mesh(int section,List<Triangle> output)
        {
            output.Clear();
            corners.Clear();
            // Group a vertical crossing by the depth of its lower sample.
            // Include the immutable bottom layer when building the last section.
            int last = section==Sections-1 ? Depth : (section+1)*Height-1;
            for (int d=section*Height;d<=last;d++)
            for (int x=-Extent;x<=Extent;x++)
            for (int z=-Extent;z<=Extent;z++)
            {
                if (d>0 && (x < -9 || x>9 || z< -5 || z>11)) continue;
                var p=new Cell(x,-d,z);
                bool solid=Solid(p);
                for (int axis=0;axis<3;axis++)
                {
                    if (solid==Solid(p+Axes[axis])) continue;
                    var u=Axes[(axis+1)%3];
                    var v=Axes[(axis+2)%3];
                    V a=Corner(p),b=Corner(p-u),c=Corner(p-u-v),e=Corner(p-v);
                    if (!solid) (b,e)=(e,b);
                    output.Add(new Triangle(a,b,c));
                    output.Add(new Triangle(a,c,e));
                }
            }
        }
    }
}
